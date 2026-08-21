# Razorpay AI Finance Controller (Track 04)
### Automated 4-Tier Reconciliation, Merchant Portfolio, AI Audit & Grounded Settlement Q&A

**Builder:** Pratik Singh · NIT Jalandhar · ECE '27  
**Submission Track:** Track 04 (AI Finance Controller)

---

## 1. Real-World Product Architecture

The **Razorpay AI Finance Controller** is built as an enterprise-grade financial operations engine and developer CLI (`fin`). It closes the complete finance-operations loop:
1. **Reconciliation:** Matches ERP sales records against Bank/Payment Gateway settlement reports across 4 matching tiers in under **7ms**.
2. **Cash Position & Forecasting:** Calculates real-time liquid cash in bank, in-transit $T+1/T+2$ receivables, gateway fee drag, and holdbacks.
3. **Autonomous Books Close (`fin auto-close`):** Automates daily financial reconciliation sign-off and computes a **Financial Health Score (0-100)**.
4. **AI Anomaly Audit (`fin audit-ai`):** Identifies fee overcharges against contract schedules, trapped in-transit payouts, and orphan bank credits.
5. **Merchant Operations (`fin merchants`):** Manages portfolio accounts, customized fee tiers, settlement cycles, and risk profiles.
6. **Transaction Simulator (`fin simulate-txn`):** Simulates payments across UPI, Cards, and Netbanking, calculates MDR + 18% GST deductions, and balances the books dynamically.
7. **Dispute Manager (`fin disputes`):** Tracks and resolves chargeback holdbacks.
8. **Settlement Q&A (`fin ask`):** Delivers grounded explanations with **verified mathematical calculations** across Gemini, Claude, GPT-4o, Ollama, or deterministic fallback.
9. **Model Context Protocol (`fin mcp`):** Exposes 10 native tools to Claude Desktop, Cursor, Windsurf, and Claude Code.

```
Ledger Records (ERP) + Settlement Batch (Bank/Gateway)
 │
 ├── Tier 1: Deterministic Exact Match (Txn ID) ───────────► Confidence: 1.00 (Auto-Matched)
 │
 ├── Tier 2: Deterministic Fuzzy Tolerance ────────────────► Confidence: 0.95 (Auto-Matched)
 │           (Amount ± 3% fee tolerance & Date ≤ 3 days)
 │
 ├── Tier 3: Semantic ONNX Embedding + Cross-Encoder ──────► Confidence: 0.70 - 0.90 (Auto-Matched)
 │           (Fuzzy payout description matching)
 │
 └── Tier 4: Explicit Exception List (< 0.70) ─────────────► Never Guess On Money!
             (Structured reasons: pending payouts, decimal errors, gateway adjustments)
```

---

## 2. Benchmark Results (Automated Ground-Truth Evaluation)

Evaluated against 100 realistic records with labeled ground-truth edge cases:

| Metric | Measured Result | Target Threshold | Status |
| :--- | :--- | :--- | :---: |
| **Precision** | **98.89%** | $\ge 98.0\%$ | **PASSED** |
| **Recall** | **98.89%** | $\ge 95.0\%$ | **PASSED** |
| **F1-Score** | **98.89%** | $\ge 95.0\%$ | **PASSED** |
| **Execution Latency** | **6.70 ms** | $< 500\text{ ms}$ | **PASSED** |
| **Auto-Match Rate** | **92.78%** | $> 90.0\%$ | **PASSED** |
| **Exception Catch Rate** | **90.0%** (9/10 true anomalies flagged) | $\ge 90.0\%$ | **PASSED** |

---

## 3. Production CLI Guide (`fin`)

### 1. Autonomous Books Close & Daily Sign-Off
```bash
fin auto-close
```

### 2. Deep AI Anomaly Audit (Fee Leakage & Trapped Funds)
```bash
fin audit-ai
```

### 3. Check Live Cash Position (Settled Cash vs In-Transit)
```bash
fin cash-position
```

### 4. Ingest Live Simulated Payment with Instant Fee Deduction
```bash
fin simulate-txn 50000 --instrument credit_card --merchant merch_001
```

### 5. View Merchant Accounts & Contract Fee Tiers
```bash
fin merchants
```

### 6. View & Resolve Payment Disputes
```bash
fin disputes
fin disputes --resolve disp_001 --outcome won
```

### 7. Run 4-Tier Reconciliation & Export Reports
```bash
fin reconcile --export report.csv
```

### 8. Ask Plain-English Settlement Questions
```bash
fin ask "Why did I receive ₹9,400 instead of ₹10,000 on my recent payout batch?" --merchant merch_001
```

### 9. View & Set LLM Provider Configuration
```bash
fin config
fin config --provider openai --key sk-your-key --model gpt-4o-mini
fin config --provider gemini --key your-gemini-key --model gemini-2.5-flash
fin config --provider ollama --model ollama/llama3.2
```

### 10. Build Frontend & Launch Operations OS Dashboard (Port 8010)
```bash
# 1. Build Vite + React + TypeScript Frontend (outputs to static_dist/)
cd frontend
npm install
npm run build
cd ..

# 2. Launch FastAPI Server with React SPA (Static Files + SSE Streaming)
fin serve --port 8010
```

### 11. Run Automated Benchmarks
```bash
fin benchmark
```

### 12. Run Native Model Context Protocol (MCP) Stdio Server
```bash
fin mcp
```

---

## 4. Model Context Protocol (MCP) Integration

Connect **Claude Desktop**, **Cursor**, or **Windsurf** by adding this to `claude_desktop_config.json`:

```json
{
  "mcpServers": {
    "razorpay-finance-controller": {
      "command": "fin",
      "args": ["mcp"]
    }
  }
}
```

### 🛠️ Complete MCP Tool Catalog Exposed to LLMs:
1. **`finance_reconcile_batch`**: Runs 4-tier batch reconciliation across ERP ledger and bank settlement reports.
2. **`finance_ask_settlement`**: Delivers grounded, zero-hallucination settlement explanations for any merchant.
3. **`finance_get_cash_position`**: Retrieves liquid cash in bank, in-transit receivables ($T+1/T+2$), and fee drag.
4. **`finance_auto_audit`**: Detects fee overcharges against contract schedules, trapped in-transit payouts, and calculates Financial Health Score (0-100).
5. **`finance_list_merchants`**: Retrieves merchant portfolio accounts, contract fee tiers, and settlement cycles.
6. **`finance_simulate_transaction`**: Ingests new transactions across UPI/Cards, applies dynamic fee schedules + GST, and balances the books.
7. **`finance_list_disputes`**: Lists active chargebacks, customer dispute reasons, and reserve holdback statuses.
8. **`finance_resolve_dispute`**: Resolves an active dispute (won/lost) and releases reserve holdbacks.
9. **`finance_get_exceptions`**: Retrieves unresolved anomalies with structured reasons and recommended actions.
10. **`finance_simulate_fees`**: Calculates exact MDR fee and 18% GST deduction for any amount across payment rails.
