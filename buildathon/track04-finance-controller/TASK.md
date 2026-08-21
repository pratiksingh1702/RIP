# Track 04: AI Finance Controller — Task Tracker

## Phase 1: Environment & Scaffolding
- [x] Standalone folder `buildathon/track04-finance-controller/`
- [x] Pinned `pyproject.toml` with `fin` and `financectl` executable entries
- [x] Global system tool installation via `uv tool install --editable buildathon/track04-finance-controller`
- [x] Directory structure (`data/`, `engine/`, `qa/`, `cli/`, `mcp/`, `eval/`, `tests/`)

## Phase 2: Synthetic Datasets & Ingestion Engine
- [x] `data/generate_synthetic_data.py` (Messy ledger/settlement pairs + ground truth matrix)
- [x] `fin load-data` (Batch generation and custom CSV ingestion)

## Phase 3: 4-Tier Reconciliation & Dynamic Fee Engine
- [x] Pydantic models in `engine/models.py`
- [x] Dynamic MDR Fee Schedule in `engine/fee_rules.py` (UPI 0%, Debit 0.9%, Credit 1.99%, Corporate 2.85%, International 3.5% + 18% GST)
- [x] Tier 1 & Tier 2 Rule Matchers in `engine/matcher_rules.py`
- [x] Tier 3 Semantic Vector Embedder & Cross-Encoder in `engine/embedder.py` and `engine/reranker.py` with SQLite SHA-256 caching
- [x] 4-Tier Reconciler in `engine/reconciler.py` (6.7ms latency, 98.89% precision)

## Phase 4: Cash Position, Merchant Portfolio & Anomaly Audits
- [x] `fin cash-position` (Liquid cash in bank, in-transit receivables, MDR fee drag, holdbacks)
- [x] `fin merchants` (Merchant accounts, fee tiers, settlement cycles, risk ratings)
- [x] `fin auto-close` (Autonomous end-to-end books closing and signed financial health sign-off)
- [x] `fin audit-ai` (AI anomaly scan for fee overcharges, trapped in-transit payouts, and orphan credits)
- [x] `fin simulate-txn` (Live transaction simulator with dynamic fee deductions and instant ledger balancing)
- [x] `fin disputes` (Track, flag, and resolve customer chargebacks and reserve holdbacks)

## Phase 5: Multi-LLM Routing & Grounded Settlement Q&A
- [x] Universal LLM Router in `qa/llm_router.py` (Gemini, Claude, GPT-4o, Ollama, OpenRouter, Groq with math-grounded fallback)
- [x] `fin config` (Switch providers, models, API keys, and default merchant)
- [x] Exact `tiktoken` budget compressor in `qa/compressor.py`
- [x] Role-Based Access Control & persistent SQLite audit logging in `qa/permissions.py`
- [x] Grounded Financial Explanation Agent in `qa/settlement_agent.py` (`fin ask "<question>"`)

## Phase 6: Standards-Compliant MCP Server & Web API
- [x] Native MCP Stdio Server in `mcp/server.py` (`fin mcp`) exposing 10 deep tools for Claude Desktop / Cursor
- [x] Interactive visual dashboard and REST API on Port 8010 (`fin serve`)
- [x] Automated Benchmark Suite in `eval/run_benchmarks.py` (`fin benchmark`)
- [x] Unit tests in `tests/test_reconciler.py` (Passed ✔)

## Phase 7: Documentation & Failure/Recovery Narrative
- [x] Comprehensive `README.md` with full CLI reference, MCP integration schema, and failure/recovery breakdown
