"""Tier 1 & Tier 2 Deterministic Rule Matchers.

Handles:
- Tier 1: Exact Transaction ID matching (Txn ID match with fee tolerance verification).
- Tier 2: Fuzzy Tolerance matching (Amount +- 2.5% fee tolerance + settlement date within 3 days).
"""

from __future__ import annotations

from datetime import datetime
from engine.models import (
    LedgerRecord,
    MatchResult,
    MatchTier,
    SettlementRecord,
)


def _parse_date(date_str: str) -> datetime:
    return datetime.fromisoformat(date_str.split("T")[0])


def match_tier1_exact(
    ledger_records: list[LedgerRecord],
    settlement_records: list[SettlementRecord],
    fee_tolerance_pct: float = 0.05,  # 5% max fee tolerance
) -> tuple[list[MatchResult], list[LedgerRecord], list[SettlementRecord]]:
    """Tier 1: Exact Txn ID match with amount sanity check."""
    matched_results: list[MatchResult] = []
    unmatched_ledger: list[LedgerRecord] = []
    unmatched_settlement: list[SettlementRecord] = []

    # Map settlements by matched_txn_id
    settlement_map: dict[str, list[SettlementRecord]] = {}
    for s in settlement_records:
        if s.matched_txn_id:
            settlement_map.setdefault(s.matched_txn_id, []).append(s)
        else:
            unmatched_settlement.append(s)

    for l in ledger_records:
        candidates = settlement_map.get(l.txn_id)
        if not candidates:
            unmatched_ledger.append(l)
            continue

        s = candidates.pop(0)
        if not candidates:
            del settlement_map[l.txn_id]

        # Sanity check: verify amount is reasonably close
        expected_deduction = s.fee_deducted + s.tax_deducted
        calc_gross = round(s.net_amount + expected_deduction, 2)
        diff = abs(l.amount - s.gross_amount)

        # Check if amounts match within fee tolerance
        if diff <= (l.amount * fee_tolerance_pct) or diff < 1.0:
            matched_results.append(
                MatchResult(
                    ledger_txn_id=l.txn_id,
                    settlement_payout_ref=s.payout_ref,
                    merchant_id=l.merchant_id,
                    ledger_amount=l.amount,
                    settlement_gross=s.gross_amount,
                    settlement_net=s.net_amount,
                    fee_deducted=expected_deduction,
                    amount_discrepancy=round(l.amount - s.gross_amount, 2),
                    match_tier=MatchTier.EXACT_ID,
                    confidence=1.0,
                    explanation=f"Exact Transaction ID match on {l.txn_id}. Fee: INR {expected_deduction:.2f}."
                )
            )
        else:
            # Significant discrepancy: pass through for exception handling
            unmatched_ledger.append(l)
            unmatched_settlement.append(s)

    # Collect remaining unmatched settlements
    for remaining_list in settlement_map.values():
        unmatched_settlement.extend(remaining_list)

    return matched_results, unmatched_ledger, unmatched_settlement


def match_tier2_fuzzy(
    ledger_records: list[LedgerRecord],
    settlement_records: list[SettlementRecord],
    amount_tolerance_pct: float = 0.03,  # 3% fee variation tolerance
    max_day_offset: int = 3,             # T+0 to T+3 settlement window
) -> tuple[list[MatchResult], list[LedgerRecord], list[SettlementRecord]]:
    """Tier 2: Fuzzy amount tolerance + Date offset matching."""
    matched_results: list[MatchResult] = []
    unmatched_ledger: list[LedgerRecord] = []
    available_settlements: list[SettlementRecord] = list(settlement_records)

    for l in ledger_records:
        l_date = _parse_date(l.txn_date)
        best_match: SettlementRecord | None = None
        best_diff = float("inf")
        best_idx = -1

        for idx, s in enumerate(available_settlements):
            # Must belong to the same merchant
            if s.merchant_id != l.merchant_id:
                continue

            s_date = _parse_date(s.settlement_date)
            day_diff = (s_date - l_date).days

            # Settlement date must be between T+0 and T+max_day_offset
            if not (0 <= day_diff <= max_day_offset):
                continue

            diff = abs(l.amount - s.gross_amount)
            if diff <= (l.amount * amount_tolerance_pct) or diff < 1.0:
                if diff < best_diff:
                    best_diff = diff
                    best_match = s
                    best_idx = idx

        if best_match and best_idx != -1:
            s = available_settlements.pop(best_idx)
            expected_deduction = s.fee_deducted + s.tax_deducted
            matched_results.append(
                MatchResult(
                    ledger_txn_id=l.txn_id,
                    settlement_payout_ref=s.payout_ref,
                    merchant_id=l.merchant_id,
                    ledger_amount=l.amount,
                    settlement_gross=s.gross_amount,
                    settlement_net=s.net_amount,
                    fee_deducted=expected_deduction,
                    amount_discrepancy=round(l.amount - s.gross_amount, 2),
                    match_tier=MatchTier.FUZZY_AMOUNT_DATE,
                    confidence=0.95,
                    explanation=f"Fuzzy match: Amount matched within tolerance (diff: INR {best_diff:.2f}) settled on {s.settlement_date}."
                )
            )
        else:
            unmatched_ledger.append(l)

    return matched_results, unmatched_ledger, available_settlements
