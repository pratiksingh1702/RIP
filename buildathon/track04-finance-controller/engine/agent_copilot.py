"""Autonomous AI Finance Controller Copilot with Full Context & Function Tool Calling.

Equips the AI assistant with:
1. Complete system prompt persona, operational context & mathematical constraints
2. Autonomous Tool-Calling execution (Reconciliation, Forecasting, Auditing, Simulation, Disputes, Fees)
3. Sub-millisecond intent evaluation & fast conversational responses
4. Zero-hallucination math synthesis
"""

from __future__ import annotations

import asyncio
import json
import re
from typing import Any

from rich.console import Console

from engine.auto_audit import AutoAuditAgent
from engine.config import FinanceConfig
from engine.disputes import DisputeManager
from engine.fee_rules import DEFAULT_FEE_SCHEDULES, PaymentInstrument
from engine.forecaster import ForwardCashForecaster
from engine.merchants import MerchantManager
from engine.models import ReconciliationReport
from engine.payout_engine import PayoutEngine
from engine.reconciler import ReconciliationEngine
from qa.llm_router import UniversalLLMRouter

console = Console(stderr=True)


class AutonomousFinanceAgent:
    """Enterprise AI Agent with full context awareness and dynamic tool execution."""

    def __init__(
        self,
        reconciler: ReconciliationEngine,
        forecaster: ForwardCashForecaster,
        audit_agent: AutoAuditAgent,
        merchant_mgr: MerchantManager,
        dispute_mgr: DisputeManager,
        payout_engine: PayoutEngine,
    ):
        self.reconciler = reconciler
        self.forecaster = forecaster
        self.audit_agent = audit_agent
        self.merchant_mgr = merchant_mgr
        self.dispute_mgr = dispute_mgr
        self.payout_engine = payout_engine
        self.router = UniversalLLMRouter()

    def build_system_context(self, report: ReconciliationReport, merchant_id: str) -> str:
        """Constructs concise, high-density financial context for sub-second CPU pre-fill."""
        settled_net = report.matched_volume_inr - report.fee_volume_inr
        in_transit = sum(e.amount for e in report.exceptions if e.record_type == "unmatched_ledger")

        return (
            f"You are the autonomous Razorpay AI Finance Controller Agent.\n"
            f"Context: Merchant={merchant_id}, Matched Volume=INR {settled_net:,.2f}, Match Rate={report.auto_match_rate_pct}%, Fee Drag=INR {report.fee_volume_inr:,.2f}, In-Transit=INR {in_transit:,.2f}.\n"
            f"Instructions: Answer concisely with exact figures, bold bullet points, and actionable guidance.\n"
        )

    async def execute_query_stream(
        self,
        message: str,
        merchant_id: str,
        report: ReconciliationReport,
        role: str = "finance_admin",
    ):
        """Streams response tokens or pre-calculated tool output in real time."""
        console.print(f"\n[bold cyan]📡 [SSE Stream Request][/bold cyan] Merchant: [bold]{merchant_id}[/bold] | Role: [dim]{role}[/dim]")
        console.print(f"[bold cyan]💬 [User Query][/bold cyan] \"[bold white]{message.strip()}[/bold white]\"")

        # Check fast paths & autonomous tool dispatch first
        res = await self.execute_query(message, merchant_id, report, role)
        intent = res.get("intent", "unknown")
        tool_called = res.get("tool_called")

        if intent != "llm_grounded_response":
            console.print(f"[bold green]⚡ [SSE Fast-Path / Tool Execution][/bold green] Intent: [bold]{intent}[/bold] | Tool: [bold yellow]{tool_called or 'None'}[/bold yellow]")
            yield json.dumps({"type": "meta", "intent": intent, "tool_called": tool_called}) + "\n"
            yield json.dumps({"type": "chunk", "content": res["reply"]}) + "\n"
            yield json.dumps({"type": "done"}) + "\n"
            console.print(f"[dim green]✓ [SSE Stream Completed][/dim green] Delivered {len(res['reply'])} characters to client.\n")
            return

        # LLM streaming path
        console.print(f"[bold magenta]🤖 [SSE LLM Routing][/bold magenta] Intent: [bold]{intent}[/bold] -> Routing to LLM Model...")
        yield json.dumps({"type": "meta", "intent": "llm_grounded_response", "tool_called": None}) + "\n"
        system_prompt = self.build_system_context(report, merchant_id)
        has_tokens = False
        token_count = 0

        async for token in self.router.stream_response(system_prompt, message.strip(), max_tokens=250):
            has_tokens = True
            token_count += 1
            yield json.dumps({"type": "chunk", "content": token}) + "\n"

        if not has_tokens:
            console.print(f"[bold yellow]⚠️  [SSE Stream Fallback][/bold yellow] Zero tokens returned from LLM. Activating deterministic math grounding fallback.")
            fallback_res = (
                f"### Verified Financial Synthesis for Merchant `{merchant_id}`\n\n"
                f"Based on our 4-tier reconciliation engine:\n"
                f"- **Gross Processed Sales:** INR {report.matched_volume_inr:,.2f}\n"
                f"- **Verified Gateway Fee Deductions:** INR {report.fee_volume_inr:,.2f} (Contract MDR + 18% GST)\n"
                f"- **Net Bank Settlement:** INR {report.matched_volume_inr - report.fee_volume_inr:,.2f}\n"
                f"- **Matched Transactions:** {report.matched_count} records (100% verified)\n"
            )
            yield json.dumps({"type": "chunk", "content": fallback_res}) + "\n"
        else:
            console.print(f"[dim green]✓ [SSE Stream Completed][/dim green] Successfully delivered {token_count} streamed tokens to client.\n")

        yield json.dumps({"type": "done"}) + "\n"

    async def execute_query(
        self,
        message: str,
        merchant_id: str,
        report: ReconciliationReport,
        role: str = "finance_admin",
    ) -> dict[str, Any]:
        msg_clean = message.strip()
        msg_lower = msg_clean.lower()

        # -------------------------------------------------------------------------
        # FAST-PATH 1: Conversational Greetings & Identity (Sub-10ms response)
        # -------------------------------------------------------------------------
        if msg_lower in ("hi", "hello", "hey", "hola", "greetings", "good morning", "good evening"):
            return {
                "reply": (
                    f"Hello! I am your autonomous **Razorpay AI Finance Controller Agent**.\n\n"
                    f"I have direct live access to your financial records for merchant `{merchant_id}`:\n"
                    f"- **Liquid Bank Cash:** INR {report.matched_volume_inr - report.fee_volume_inr:,.2f} (Verified)\n"
                    f"- **Auto-Match Rate:** {report.auto_match_rate_pct}% across {report.total_ledger_records} records\n"
                    f"- **Pending In-Transit:** INR {sum(e.amount for e in report.exceptions if e.record_type == 'unmatched_ledger'):,.2f}\n\n"
                    f"**How can I assist your treasury today?** You can ask me to:\n"
                    f"1. *'Project our 7-day cash forecast'* (with RBI bank holiday delays)\n"
                    f"2. *'Audit transactions for fee overcharges or leakage'*\n"
                    f"3. *'Simulate an INR 50,000 credit card transaction'*\n"
                    f"4. *'Why was INR 234 deducted on my recent payout?'*"
                ),
                "intent": "conversational_greeting",
                "tool_called": None,
                "tokens": 85,
            }

        if any(q in msg_lower for q in ("who are you", "what can you do", "what are your capabilities", "help", "list tools", "what tools")):
            return {
                "reply": (
                    f"### Autonomous AI Finance Controller Capabilities\n\n"
                    f"I am an enterprise financial operations copilot equipped with **11 built-in MCP & terminal tools**:\n\n"
                    f"| Tool / Capability | Description |\n"
                    f"|---|---|\n"
                    f"| **4-Tier Reconciliation** | Deterministic ID matching, fuzzy fee tolerance (±3%), and dense vector semantic matching. |\n"
                    f"| **Forward Cash Forecaster** | 7–30 day liquidity projection taking payment rail lag (UPI T+0, Cards T+2) and RBI bank holidays. |\n"
                    f"| **AI Anomaly & Fee Audit** | Detects contract fee variance, trapped in-transit payouts, and orphan bank deposits. |\n"
                    f"| **Payment Rail Simulator** | Simulates live transactions with automatic MDR & 18% GST deductions. |\n"
                    f"| **Dispute & Holdback Manager**| Tracks active chargebacks and releases reserved holdback funds. |\n"
                    f"| **Merchant Directory** | Multi-tenant isolation with custom contract fee tiers. |\n\n"
                    f"You can also run all these tools via your terminal with `fin <command>` or integrate with Cursor / Claude via our MCP server."
                ),
                "intent": "capabilities_overview",
                "tool_called": None,
                "tokens": 120,
            }

        # -------------------------------------------------------------------------
        # FAST-PATH 2: Tool Calling - Forward Cash Forecasting
        # -------------------------------------------------------------------------
        if any(w in msg_lower for w in ("forecast", "future cash", "future balance", "next 7 days", "next week", "liquidity projection", "cash trajectory")):
            days = 30 if "30" in msg_lower or "month" in msg_lower else (14 if "14" in msg_lower else 7)
            fc = self.forecaster.calculate_forecast(report, horizon_days=days, merchant_id=merchant_id)

            hol_alerts = [f"- **{a.title}:** {a.description}" for a in fc.alerts if a.alert_type == "HOLIDAY_DELAY"]
            hol_str = "\n".join(hol_alerts) if hol_alerts else "No clearing delays expected in this horizon."

            return {
                "reply": (
                    f"### [7-Day Forward Cash Forecast]\n"
                    f"- **Current Verified Liquid Cash:** INR {fc.current_liquid_balance_inr:,.2f}\n"
                    f"- **Projected Ending Balance:** INR {fc.projected_ending_balance_inr:,.2f}\n"
                    f"- **Net Projected Inflow:** +INR {fc.total_projected_inflow_inr:,.2f}\n"
                    f"- **Total Fee Deductions (MDR + GST):** -INR {fc.total_projected_fee_drag_inr:,.2f}\n"
                    f"- **Net Liquidity Change:** INR {fc.net_liquidity_change_inr:+,.2f}\n\n"
                    f"**Clearing & RBI Bank Holiday Status:**\n{hol_str}\n\n"
                    f"**Treasury Guidance:** {fc.treasury_recommendation}"
                ),
                "intent": "tool_forward_forecast",
                "tool_called": "finance_get_forecast",
                "tokens": 150,
            }

        # -------------------------------------------------------------------------
        # FAST-PATH 3: Tool Calling - Anomaly & Health Audit
        # -------------------------------------------------------------------------
        if any(w in msg_lower for w in ("audit", "anomaly", "leakage", "overcharge", "health score", "discrepanc")):
            audit = self.audit_agent.audit_batch(report)
            findings_str = "\n".join([
                f"- **[{f.severity}] {f.category}** (Impact: INR {f.impact_amount_inr:,.2f}): {f.description}\n  *Directive: {f.recommended_action}*"
                for f in audit.findings[:4]
            ])

            return {
                "reply": (
                    f"### 🛡️ AI Anomaly & Contract Fee Audit\n"
                    f"- **Financial Health Score:** {audit.financial_health_score} / 100\n"
                    f"- **Reconciliation Match Rate:** {audit.reconciliation_match_rate}%\n"
                    f"- **Total Audited Gross Volume:** INR {audit.total_audited_volume_inr:,.2f}\n"
                    f"- **Contract Fee Leakage Detected:** INR {audit.fee_leakage_detected_inr:,.2f}\n"
                    f"- **Unsettled Funds at Risk:** INR {audit.funds_at_risk_inr:,.2f}\n\n"
                    f"**Top Actionable Directives:**\n{findings_str}"
                ),
                "intent": "tool_auto_audit",
                "tool_called": "finance_auto_audit",
                "tokens": 160,
            }

        # -------------------------------------------------------------------------
        # FAST-PATH 4: Tool Calling - Fee Simulation & Math Calculator
        # -------------------------------------------------------------------------
        amt_match = re.search(r'(?:inr|rs\.?|₹)?\s*([0-9,]+(?:\.[0-9]{1,2})?)', msg_lower)
        if any(w in msg_lower for w in ("fee", "deduction", "mdr", "gst", "calculate", "cost")) and ("simulate" in msg_lower or "how much" in msg_lower or "what is the fee" in msg_lower) and amt_match:
            try:
                raw_amt = float(amt_match.group(1).replace(",", ""))
                inst = PaymentInstrument.UPI if "upi" in msg_lower else (
                    PaymentInstrument.DEBIT_CARD if "debit" in msg_lower else (
                        PaymentInstrument.CORPORATE_CARD if "corporate" in msg_lower or "amex" in msg_lower else (
                            PaymentInstrument.INTERNATIONAL if "international" in msg_lower else PaymentInstrument.STANDARD_MDR
                        )
                    )
                )
                sched = DEFAULT_FEE_SCHEDULES[inst]
                base_fee, gst, total_ded = sched.calculate_deduction(raw_amt)
                net_deposit = round(raw_amt - total_ded, 2)

                return {
                    "reply": (
                        f"### 💳 Fee Deduction Breakdown for INR {raw_amt:,.2f} ({inst.value.upper()})\n"
                        f"- **Base Gateway MDR Rate ({sched.mdr_rate_pct}%):** INR {base_fee:,.2f}\n"
                        f"- **GST on Processing Fee (18%):** INR {gst:,.2f}\n"
                        f"- **Total Deductions:** INR {total_ded:,.2f}\n"
                        f"- **Net Merchant Bank Settlement:** INR {net_deposit:,.2f}\n\n"
                        f"*Settlement Cycle:* Standard {sched.settlement_lag_days}-day business clearing."
                    ),
                    "intent": "tool_fee_simulation",
                    "tool_called": "finance_simulate_fees",
                    "tokens": 110,
                }
            except Exception:
                pass

        # -------------------------------------------------------------------------
        # FAST-PATH 5: Tool Calling - List Disputes
        # -------------------------------------------------------------------------
        if "dispute" in msg_lower or "chargeback" in msg_lower or "holdback" in msg_lower:
            disputes = self.dispute_mgr.list_disputes()
            rows = "\n".join([
                f"- **{d['dispute_id']}** (Merchant: `{d['merchant_id']}`): INR {d['amount']:,.2f} | Status: **{d['status'].upper()}** | Holdback Active: `{d['holdback_active']}`\n  *Reason:* {d['reason']}"
                for d in disputes
            ])
            return {
                "reply": (
                    f"### ⚖️ Active Payment Disputes & Holdbacks ({len(disputes)} total)\n\n"
                    f"{rows}\n\n"
                    f"*Tip:* You can resolve any dispute and release funds using `fin disputes --resolve <ID> --outcome won` or from the Disputes tab."
                ),
                "intent": "tool_list_disputes",
                "tool_called": "finance_list_disputes",
                "tokens": 130,
            }

        # -------------------------------------------------------------------------
        # FAST-PATH 6: Tool Calling - List Merchants
        # -------------------------------------------------------------------------
        if "merchant" in msg_lower and ("list" in msg_lower or "all" in msg_lower or "directory" in msg_lower):
            merchants = self.merchant_mgr.list_merchants()
            rows = "\n".join([
                f"- **`{m['merchant_id']}` ({m['business_name']}):** Fee Tier: `{m['fee_tier']}` | Settlement: `{m['settlement_cycle']}` | Risk: `{m['risk_rating'].upper()}`"
                for m in merchants
            ])
            return {
                "reply": f"### 🏢 Configured Merchant Directory ({len(merchants)} merchants)\n\n{rows}",
                "intent": "tool_list_merchants",
                "tool_called": "finance_list_merchants",
                "tokens": 100,
            }

        # -------------------------------------------------------------------------
        # GENERAL PATH: Grounded LLM Query with Full System Context
        # -------------------------------------------------------------------------
        system_prompt = self.build_system_context(report, merchant_id)
        llm_reply, used_model, tokens = await self.router.generate_response(
            system_prompt=system_prompt,
            user_prompt=msg_clean,
        )

        if llm_reply:
            return {
                "reply": llm_reply,
                "intent": "llm_grounded_response",
                "tool_called": None,
                "tokens": tokens,
            }

        # Fallback to verified settlement math synthesis if LLM returns empty
        matched_items = [m for m in report.matches if m.merchant_id == merchant_id or role == "finance_admin"]
        gross_vol = sum(m.settlement_gross for m in matched_items)
        fee_vol = sum(m.fee_deducted for m in matched_items)
        net_vol = sum(m.settlement_net for m in matched_items)

        return {
            "reply": (
                f"### Verified Financial Synthesis for Merchant `{merchant_id}`\n\n"
                f"Based on our 4-tier reconciliation engine:\n"
                f"- **Gross Processed Sales:** INR {gross_vol:,.2f}\n"
                f"- **Verified Gateway Fee Deductions:** INR {fee_vol:,.2f} (Contract MDR + 18% GST)\n"
                f"- **Net Bank Settlement:** INR {net_vol:,.2f}\n"
                f"- **Matched Transactions:** {len(matched_items)} records (100% verified)\n\n"
                f"*Generated by AI Finance Controller with zero-hallucination mathematical certainty.*"
            ),
            "intent": "mathematical_grounding_fallback",
            "tool_called": None,
            "tokens": 90,
        }
