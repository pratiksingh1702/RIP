# The Razorpay AI Buildathon — Complete Playbook
### Track 04 (AI Finance Controller) + Open Track (AI Dev Context OS)
**Builder:** Pratik Singh · NIT Jalandhar · ECE '27
**Goal:** Not just participate — win an offer.

---

## PART 0 — Read This First (Why This Document Exists)

This is written like a documentary script, not a spec sheet. The idea is simple: if someone with zero context — a friend, a junior, even a non-technical person — reads this file top to bottom, they should understand:

1. What Razorpay is actually running and why.
2. What "winning" looks like from the judges' side of the table.
3. What we are building for Track 04, in plain words, and exactly how.
4. What we are building for the Open Track, in plain words, and exactly how.
5. How we test, break, fix, and polish both, before the deadline.

If at any point a sentence needs a computer science degree to understand, that sentence has failed. Rewrite it.

---

## PART 1 — What Is the Razorpay AI Buildathon

### 1.1 The one-line version

Razorpay is not looking at resumes. They are looking at **what you can actually build with AI, in the real world, on real (test-mode) money problems.** If your build has "signal," you skip every traditional hiring step and go straight to a panel interview.

### 1.2 Why Razorpay is doing this

Razorpay is a payments company. Every year they hire interns the normal way — resume, shortlist, aptitude test, interview. This buildathon throws that away and replaces it with one filter: **can you ship something real, alone, under a deadline, in a domain (payments/finance) that has zero tolerance for sloppy work?**

They are betting that a working prototype tells them more about a candidate in five minutes than a resume tells them in five reads.

### 1.3 The four-step process

| Step | What it means | What it actually requires |
|---|---|---|
| 1. Pick a track | Choose one of 5 problem areas | A decision, not a build |
| 2. Build something real | Working code, not a slide deck | Actual running software |
| 3. Show your work | Public GitHub repo + 5-min pitch video + architecture | Proof it's real and proof you understand it |
| 4. Get called in | If it has "signal" | Judges' subjective call based on the above |

There is **no resume screening**. The resume is collected but it is explicitly the *last* thing they read, if at all. This means the entire hiring decision is made on the strength of the repo + video + explanation of what broke.

### 1.4 The offer, if selected

- ₹75,000/month stipend
- 6 or 12 months, your choice
- In-person, Bangalore, starting September
- Shortlisted builders skip straight to a panel — no aptitude test, no group discussion

### 1.5 The application form (12 things, ~15 minutes)

**About you:** Full name, College, Graduation year, In-person availability from September (yes/no), 6 or 12 months preference, Resume file.

**About the build:** Track chosen, Project name, What it solves, Public GitHub repo URL, 5-minute pitch video (unlisted YouTube is fine), and — this is explicitly called out as **the one they read first** — *"What broke, and how you got out of it."*

> **This is the single most important line in the entire brief.** Razorpay is telling you, in writing, that the story of your failure and recovery is read *before* anything else. This is not a formality question. It is the primary signal they are grading on. We will treat it that way throughout this document.

### 1.6 What the judges are actually scoring

| Dimension | What it really means |
|---|---|
| **Problem taste** | Did you pick something that genuinely matters, or a toy problem that's easy to demo but pointless? |
| **Build quality** | Does the code run? Is it structured sanely? Would a senior engineer trust it in production, or does it look like a hackathon hack? |
| **AI judgment** | Did you use AI (LLMs, embeddings, agents) *where it actually helps*, and — just as important — did you *avoid* using AI where a simple rule/script would have been better and more reliable? |
| **Failure recovery** | Something *will* go wrong during a real build. Did you notice it, understand why, and fix it — or did you get lucky and never hit a real wall (which is itself suspicious to a judge)? |

### 1.7 Deadline

Applications close **5 September 2026**. Internship starts in September, in-person, Bangalore.

### 1.8 What "winning" means for us, concretely

We are entering **two builds**:
1. **Track 04 — AI Finance Controller** (the official, safe, on-brand choice)
2. **Open Track — an AI Developer Context OS** (our own problem, personally lived, harder to copy)

Track 04 proves we can solve *their* problem, in *their* domain, the way they'd want an intern to. Open Track proves we can spot and solve a problem *nobody assigned us* — which is a stronger, rarer signal. Together they cover both axes judges care about: "can follow a brief" and "can originate value."

---

## PART 2 — TRACK 04: AI Finance Controller — Full Deep Dive

### 2.1 The problem, explained like you're five

Imagine a company has money moving in and out constantly. That money gets written down in **more than one place** — a bank statement, an internal accounting ledger, a payment gateway's settlement report. In a perfect world, these all match perfectly, always.

They never do. A payment shows up in the bank two days late. A ledger entry has a typo in the amount. A fee got deducted somewhere and nobody updated the other sheet. A refund exists in one system but not the other.

Right now, at most companies, a human being opens two spreadsheets side-by-side and manually eyeballs which rows match. This is slow, boring, and error-prone — exactly the kind of task that should be automated but usually isn't, because "just automate it" is easy to say and surprisingly hard to do *reliably*.

**Our job:** build a system that does this matching automatically, for a batch of at least 50 records, and — critically — is *honest* about the ones it isn't sure about instead of silently guessing.

### 2.2 Why this track exists (in Razorpay's own words, simplified)

Razorpay's own brief says the 2026 "builder consensus" is that **verification capacity, not generation speed, is the bottleneck.** Translation: anyone can get an LLM to *generate* a plausible-looking answer. The hard, valuable skill is building a system that can *check* whether an answer is actually correct, at scale, and flag what it can't check. That is precisely what reconciliation is — verification at scale.

### 2.3 Which exact sub-problem we are building: Settlement Q&A + Reconciliation (combined)

We are building an agent that does two connected things:

1. **Reconciliation engine** — takes two lists of financial records (e.g., "internal ledger" vs "bank/gateway settlement report") and matches entries between them automatically, even when they don't match perfectly (different formatting, slight amount differences due to fees, date offsets).
2. **Settlement Q&A layer** — sits on top of the reconciled data so a merchant can ask a plain-English question like *"Why did I only receive ₹9,400 instead of ₹10,000 this week?"* and get a correct, explainable answer built from real numbers — not a hallucinated guess.

We picked this combination (instead of just one) because it demonstrates both **hard verification logic** (the matching engine, judged on precision/recall-style accuracy) and **AI judgment** (the Q&A layer, judged on whether we used the LLM only where language understanding is genuinely needed).

### 2.4 Reusing RIP and Context Gateway — exact modules, files, and functions

This is not a vague "we'll reuse our old projects" claim. We ran a full code-level audit of both repos and identified the *specific, already-working* modules that transfer to Track 04 almost as-is, and exactly what changes when we repoint them at financial data instead of source code.

**Reuse map — precise, file-level:**

| Real module (file path) | What it does today, verbatim | What it does in Track 04 |
|---|---|---|
| `core/search/embedder.py` — `EmbeddingPipeline` | Generates 384-dim ONNX embeddings (`BAAI/bge-small-en-v1.5`) for code entities, with a **PostgreSQL SHA-256 cache** so identical content is never re-embedded ([`embedder.py:L146-L205`](file:///c:/Users/Dell/Downloads/RIP/core/search/embedder.py#L146-L205)) | Swap `prepare_text()` to serialize a transaction/ledger row (amount + date + description + merchant) instead of code. Same caching means re-running reconciliation on an unchanged batch costs near-zero extra embedding calls |
| `core/search/reranker.py` — `CrossEncoderReranker` | `cross-encoder/ms-marco-MiniLM-L-6-v2` model scores `(query, text)` pairs and reorders up to 100 candidates down to top-`k` ([`reranker.py:L57-L63`](file:///c:/Users/Dell/Downloads/RIP/core/search/reranker.py#L57-L63)) | Reranks the candidate fuzzy-matches for a given ledger entry — e.g. 5 possible settlement rows that could correspond to it — so the true best match is scored highest before we accept/reject it |
| `core/search/searcher.py` — `Searcher._merge_candidate()` | Rule-based score-merge logic: keeps the higher-scoring duplicate, backfills missing fields ([`searcher.py:L101-L113`](file:///c:/Users/Dell/Downloads/RIP/core/search/searcher.py#L101-L113)) | Directly reusable pattern for merging a "deterministic rule match" candidate with an "embedding similarity match" candidate for the same transaction pair, keeping whichever has the higher confidence |
| `gateway/gateway/core/ranker/compressor.py` — `ContextCompressor.compress()` | **Fully implemented, real token budget enforcement.** Greedy-sorts scored items by score, packs them into a hard `token_budget` using exact `tiktoken` counts, and falls back to LLM summarization for items that don't fit ([`compressor.py:L17-L62`](file:///c:/Users/Dell/Downloads/RIP/gateway/gateway/core/ranker/compressor.py#L17-L62)) | Used as-is in the Settlement Q&A layer: when a merchant's question could pull in many matched/exception records, this trims to the highest-relevance records that fit the LLM's budget instead of dumping everything in |
| `gateway/gateway/core/tokenizer/counter.py` | Exact token counting via `tiktoken` (`cl100k_base`) | Used directly by the Q&A layer to guarantee the LLM prompt never silently exceeds budget — no guessing on token count |
| `gateway/gateway/core/classifier/rules.py` + `patterns.py` | Keyword-scored intent classifier (`bug_fix`, `feature_addition`, etc.) with confidence score, LLM fallback below 0.70 confidence ([`rules.py:L17-L44`](file:///c:/Users/Dell/Downloads/RIP/gateway/gateway/core/classifier/rules.py#L17-L44)) | Same pattern, new keyword sets: classifies an incoming merchant question as `settlement_breakdown` ("why was I paid less") vs `reconciliation_status` ("where is my missing payment") vs `general_query`, and routes accordingly — cheap and fast for the 90% obvious cases, LLM fallback only for ambiguous ones |
| `gateway/gateway/core/permissions/engine.py` — `PermissionEngine.filter_context()` | Enforces role-based access (`junior_dev`, `developer`, `senior_dev`, `ci_agent`) and blocks sensitive domains, writing every decision to a PostgreSQL `audit_logs` table ([`engine.py:L26-L74`](file:///c:/Users/Dell/Downloads/RIP/gateway/gateway/core/permissions/engine.py#L26-L74)) | Repointed roles: `merchant` (can only see their own settlement records), `support_agent` (can see multiple merchants, not raw bank credentials), `finance_admin` (full access). Every Q&A answer gets an audit log row — which merchant, which records were used, when. This is a strong, concrete "explainable and gated" story for the money-handling requirement the brief keeps repeating |
| Session schema pattern from `gateway/gateway/storage/models.py` (`sessions` table: `tokens_retrieved`, `tokens_delivered`, `tokens_saved`, `status`) | Tracks per-session token economics for AI orchestration | Reused schema shape to track, per Q&A query: records retrieved, tokens spent, tokens saved by compression — gives us a real, honest efficiency metric to show in the demo, not just "it works" |

**What we deliberately do NOT bring over, and why (all backed by the actual audit, not assumption):**
- **Neo4j graph (`core/graph/`, `builder.py`, `schema.py`)** — this exists specifically to model *code relationships*: `CALLS`, `IMPORTS`, `EXTENDS`, function call graphs. Financial ledger/settlement records are flat rows with no meaningful graph structure to traverse — forcing Neo4j in here would be complexity for its own sake. A Postgres table with a handful of indexed columns does the matching job better and faster. This is a real "chose not to use a tool" decision, not a hypothetical one.
- **The 15-tool MCP server (`mcp/server.py`)** — built so *other AI agents* can call RIP's capabilities (`repo_search`, `repo_trace`, `repo_impact`, etc.). Track 04 needs one clean internal pipeline, not agent-to-agent tool exposure. We note this as a natural v2 extension (a `finance_reconcile` MCP tool) in the README rather than building it now.
- **The Planner/Executor DAG and Feature Pods (Gateway's multi-agent orchestration layer)** — designed to coordinate multiple concurrent AI agent sessions across a large engineering org. Also worth noting honestly: per our own audit, Feature Pods are only **partially built** in Context Gateway itself, so this was never a candidate for reuse here anyway. Track 04 is one agent doing one job well.
- **`ConflictDetector` (`gateway/gateway/core/memory/conflict_detector.py`)** — this is real, working, and genuinely well-suited to detecting *concurrent* edits to the *same resource*. Track 04's reconciliation batch is a single offline run, not multiple concurrent agents touching the same ledger row at once, so there's nothing for it to detect here. (We use this exact module in the **Open Track** build instead — see Part 3.4, where it's the perfect fit.)

**Why this framing matters for judging:** every row above points to a real file and a real function that already runs, not an aspirational description. The brief explicitly scores "AI judgment — the right tool in the right place, and where you chose not to use one." We can now demonstrate that with actual file paths instead of a vague claim, and be equally specific about the modules we *audited and rejected* for this track, with the honest reasoning why.

### 2.5 Core working — how the system actually behaves, step by step

**Step 1 — Data ingestion.**
We generate (or use) synthetic financial data: two tables — say, `ledger.csv` (internal records) and `settlement.csv` (what the gateway/bank actually paid out). Minimum 50+ records, deliberately messy: some rows match perfectly, some have small amount differences (fees), some have date mismatches, some exist in one table but not the other (true exceptions).

**Step 2 — Deterministic matching first (this is the "verification capacity" part).**
Before any LLM is involved, we run **rule-based matching**: exact match on transaction ID if available, then fuzzy match on amount + date + merchant name within a tolerance window. This layer alone should resolve the majority of "easy" matches — fast, cheap, and 100% explainable, because it's just logic, not a model guessing.

**Step 3 — Embedding-based matching for the hard cases.**
For rows that don't match on exact rules (e.g., description text differs: "RZP settlement batch 44" vs "Payout ref 44-B"), we use **semantic similarity** — `EmbeddingPipeline` (ONNX, `bge-small-en-v1.5`, PostgreSQL-cached) generates embeddings for both sides, and `CrossEncoderReranker` scores and reorders the top candidates so the true best match surfaces first. Both are real, working modules lifted directly from RIP's `core/search/` layer, repointed at transaction text instead of code symbols.

**Step 4 — Confidence scoring + exception list.**
Every match gets a confidence score, using the same "keep the higher-scoring candidate, merge missing fields" logic as `Searcher._merge_candidate()`. Above a threshold → auto-matched. Below a threshold → **not guessed** — it goes into an explicit **exception list** with a reason ("amount mismatch of ₹120, no matching date within 3 days"). This is the single most important design decision in the whole build: *never let the system silently guess on money.*

**Step 5 — The Settlement Q&A layer.**
Once data is reconciled, a FastAPI endpoint accepts a natural-language question. `ContextCompressor.compress()` (real, working, `tiktoken`-exact token budgeting from Context Gateway) trims the retrieved matched/exception records down to what fits the LLM's budget — never the whole dataset. `PermissionEngine.filter_context()` gates which records the asking role is even allowed to see, and logs the decision. The prompt is tightly constrained: "Using only these numbers, explain the settlement breakdown in plain language. Do not invent numbers not present in the context." The LLM's job here is language, not math — the math already happened in Step 2–4.

**Step 6 — Reporting.**
At the end, the system outputs three honest numbers: **match rate** (% auto-matched), **accuracy on a held-out labeled subset** (we deliberately mislabel a few rows ourselves to check the system catches them), and **the exception list** with human-readable reasons.

### 2.6 Our core responsibilities in this build

- **Never let the LLM touch the actual money-matching decision.** Matching is deterministic + embedding-similarity + threshold logic. The LLM only *explains* results in language, after the fact. This directly satisfies "AI judgment — the right tool in the right place, and where you chose not to use one," which is a named scoring criterion.
- **Make wrongness visible, not hidden.** Every exception must have a human-readable reason. A system that hides 10% of records because it "wasn't sure" without saying so is worse than one that's upfront about its limits.
- **Measure honestly.** We will deliberately include a labeled test subset (records where we know the correct match ourselves) and report real accuracy on it — not cherry-pick the 5 cleanest examples for the demo. The brief explicitly warns: *"One cherry-picked match proves nothing."*
- **Keep the architecture explainable in under 2 minutes**, because that's roughly what the pitch video budget for this track will be.

### 2.7 Build plan (what we do, in order)

| Phase | What we do | Output |
|---|---|---|
| 1. Data | Script a synthetic dataset generator: 50–100 record pairs across ledger + settlement, with deliberate mismatches, fee deductions, and a few "impossible to match" rows | `generate_data.py`, `ledger.csv`, `settlement.csv` |
| 2. Rule engine | Write deterministic matcher: exact ID match → fuzzy amount/date match within tolerance | `matcher_rules.py` |
| 3. Embedding layer | Add semantic similarity fallback for description-only matches — **adapted from RIP's hybrid retrieval + reranking engine** | `matcher_semantic.py` |
| 4. Confidence + exceptions | Combine both layers into a single pipeline with a confidence score and exception reasons | `pipeline.py` |
| 5. Q&A layer | FastAPI endpoint: question in → relevant reconciled data retrieved → LLM explains → answer out — **built on Context Gateway's FastAPI structure, intent classification, and token-budget optimization logic** | `app.py` |
| 6. Metrics | Run the full 50+ batch, compute match rate + accuracy on labeled subset, print exception list | `report.py`, `metrics.json` |
| 7. Polish | README, architecture diagram, clean repo structure, sample queries | `README.md`, `architecture.png` |
| 8. Pitch video | 5-minute walkthrough: problem → demo → metrics → what broke and how we fixed it | video file |

### 2.8 How we validate, test, and refine it

**Validation strategy:**
- We label a **held-out subset ourselves** (say 15 of the 50+ records) with the "ground truth" correct match before running the pipeline, so we can measure real precision/recall instead of just eyeballing outputs.
- We deliberately inject **edge cases**: a duplicate transaction, a transaction with a typo'd amount, a transaction that genuinely exists in only one system (true exception, not a matching failure).

**Testing strategy:**
- Unit-test the rule-based matcher in isolation first (does exact-ID matching work? does the amount-tolerance window behave correctly at the boundary?).
- Test the embedding matcher separately by hand-checking 10 semantic matches for sanity before wiring it into the pipeline.
- Load-test the batch run (does it complete cleanly on 50+ records without crashing or silently dropping rows?).
- Adversarially test the Q&A layer: ask it a question where the honest answer is "I don't have enough data" and confirm it says that instead of hallucinating a number.

**Refinement loop:**
1. Run the full pipeline end to end.
2. Look at every row in the exception list — is the reason actually correct, or is our tolerance threshold miscalibrated?
3. Adjust thresholds, re-run, re-check.
4. Repeat until the match rate stabilizes and the remaining exceptions are genuinely ambiguous (not bugs).
5. **This iteration itself becomes our "what broke, and how we got out of it" story** — we will document the real threshold-tuning or matching bug we hit, because that answer is read first by judges.

### 2.9 What "winning" looks like for Track 04 specifically

A submission that says: *"We matched 50 records with 94% auto-match rate, 100% accuracy on our labeled test subset, and here are the 3 genuine exceptions with clear reasons — and here's the LLM answering a merchant's real question using only verified numbers."* That is a complete, honest, well-scoped answer to exactly what the track asked for — no more, no less.

---

## PART 3 — OPEN TRACK: The AI Developer Context OS — Full Deep Dive

### 3.1 The problem, explained like you're five

You (Pratik) use multiple AI coding tools — Claude, Codex, others — while building a project. Every one of these tools starts from **zero memory** each time you open a new session. So every single time, you have to re-explain: what the project is, what you're trying to do right now, and — worse — things like *"we hit this exact bug before, here's how we solved it, don't suggest that broken approach again."* That knowledge lives in your head, not in any tool, and it evaporates constantly.

On top of that, two more real pains show up the moment more than one person (or more than one AI agent) touches the same codebase:

1. **Conflict detection** — Person A is using Codex, Person B is using Claude, both edit the same file, both push to Git, and now there's a merge conflict. Right now, resolving it is 100% manual, and neither person/agent has any idea *why* the other one made their change — the intent is lost, only the diff remains.

2. **Token budgeting** — Every AI call costs money and has a context-window limit. Right now, most people either dump way too much context in (wasteful, expensive, sometimes exceeds the limit) or too little (the AI gives a bad answer because it's missing something important). Nobody is *actively managing* a fixed budget to get the best possible result within it.

**Our job:** build a working piece of infrastructure that solves at least one of these cleanly — with the other two acknowledged as the fuller vision.

### 3.2 Why this is a strong Open Track pick

This is not a hypothetical problem we invented for a hackathon — it's something Pratik hits personally, every single day, while building RIP and Context Gateway. That is exactly the kind of "problem taste" judges are trained to look for: **you understand the problem because you live inside it, not because it sounded good on paper.**

It also directly reuses **real, already-running code** from RIP (retrieval via `EmbeddingPipeline`/`CrossEncoderReranker`) and Context Gateway (`ConflictDetector.detect()`, `ContextCompressor.compress()`, the `pod_file_locks` table) — but sharpened into one specific, demoable slice instead of presented as a sprawling platform. That distinction matters: submitting "our whole existing platform" reads as a resume dump; submitting "one sharp tool that solves one real pain, extending code we've already proven works" reads as a genuine, credible build (see 3.4 for the full audit).

### 3.3 Which exact slice we are building: **Persistent Project Memory + Conflict-Aware Handoff**

Out of the three pains (context loss, conflict detection, token budgeting), we are going deep on **one primary feature — persistent, cross-tool project memory** — with **conflict detection as the second, closely connected feature**, because these two are naturally the same underlying system: *a memory layer that knows what changed, why, and by whom (or which AI tool).* Token budgeting becomes a smaller, supporting feature layered on top once the memory exists, rather than a third separate system — this keeps the build tight enough to actually finish and demo well, instead of three shallow half-built things.

### 3.4 The big discovery: two of the three pains already have working code behind them

We ran a full code-level audit of Context Gateway specifically to check this, and the result changes the whole framing of this build: **this isn't "we'll build conflict detection and token budgeting from scratch." Real, working versions of both already exist in our own codebase.** This is a materially stronger story for judges than starting from zero — it means the Open Track build is "take proven infrastructure and repoint/extend it for a new use case," not "write it all in three weeks."

| Pain | Real existing module | What it actually does today | What changes for this Open Track build |
|---|---|---|---|
| **Conflict detection** | `gateway/gateway/core/memory/conflict_detector.py` — `ConflictDetector.detect()` | Fully working. When a session retrieves context, its `files_accessed` are recorded. `detect()` queries all other sessions with `status == "in_progress"` in PostgreSQL and computes `set(current_files) & set(other_session.files_accessed)`. If non-empty, it builds a `Conflict` object, flagged `"high"` risk if any overlapping path contains `payment`, `auth`, `security`, or `core` | Extend it to fire **before** a Git push, not just at context-retrieval time, and to pull in the *intent* behind each session (see memory capture below) so the conflict warning explains *why* the other session touched that file, not just *that* it did |
| **Concurrent-edit locking** | `pod_file_locks` table — `UniqueConstraint("file_path")` ([`gateway/gateway/storage/models.py:L683-L693`](file:///c:/Users/Dell/Downloads/RIP/gateway/gateway/storage/models.py#L683-L693)) | A real, enforced database-level unique constraint that prevents two Feature Pods from holding a lock on the same file simultaneously | Reused directly as the "is someone else already on this file" check — a hard, DB-enforced signal rather than something we'd need to invent |
| **Token budgeting** | `gateway/gateway/core/ranker/compressor.py` — `ContextCompressor.compress()` + `gateway/gateway/core/tokenizer/counter.py` (`tiktoken`, `cl100k_base`) | Fully working, not aspirational. Greedy-sorts scored items, packs them into a hard token budget using exact token counts, and falls back to LLM summarization for items that don't fit within budget | Used as-is: when injecting relevant project memory into a session, this is exactly the mechanism that decides which memory entries fit the current tool's context window, trimming or summarizing the rest |

**What's genuinely new work for this build (not already solved):**
- **Cross-tool intent capture** — Context Gateway's sessions know *what files* were touched, but not a rich "here's what I changed and *why*" note. We add a structured capture step (Step 3 below) that's new.
- **Firing at the right moment** — today `ConflictDetector` runs when context is *retrieved*; we need it to also run as a Git pre-push hook, which is new integration work, not new detection logic.
- **The memory store itself as a standalone, lightweight tool** — Context Gateway's session table lives inside a larger orchestration platform. We're extracting the pattern into a small, standalone SQLite-backed tool anyone can run locally without spinning up the full Gateway stack.

**Why this matters for the pitch:** we can honestly say "conflict detection isn't a concept we're proposing — here's the exact function, `ConflictDetector.detect()`, already running in our own infrastructure; here's what we're extending it to do." That is a far more credible signal of build quality and AI judgment than a fresh implementation would be, and it's backed by a real file path, not a claim.

### 3.5 Core working — how the system actually behaves, step by step

**Step 1 — The memory store.**
A lightweight local database (SQLite/Postgres, nothing fancy) that stores structured "memory entries" for a project: what the project is, current architecture decisions, past issues and how they were resolved, and ongoing task state. Think of it as a project's long-term memory that survives across every AI tool session.

**Step 2 — The universal context injector.**
A small local service that any AI coding tool can call (via a simple API, a CLI wrapper, or an MCP tool) to fetch **only the relevant slice** of project memory for the current task. Retrieval uses the same "retrieve only what's relevant" pattern as RIP's `Searcher`/`EmbeddingPipeline`, and — since the retrieved set still needs to fit the calling tool's context window — the results are packed using the real, already-working `ContextCompressor.compress()` from Context Gateway (`gateway/gateway/core/ranker/compressor.py`), so token budgeting is solved from day one, not bolted on later.

**Step 3 — Automatic memory capture.**
After a coding session (or a Git commit), the system captures a short structured summary: what was changed, why, and — if it was a bug fix — what the actual root cause and solution were. This can be semi-automated: the AI tool itself is prompted to write a short structured note at the end of a session, which gets saved into memory. Over time this becomes a searchable "we've solved this before" log. This is the genuinely new piece of engineering in this build — Context Gateway's sessions track *which files* were touched, but not a rich *why*.

**Step 4 — Conflict-aware Git hook.**
A Git pre-push hook wraps the real, already-working `ConflictDetector.detect()` from `gateway/gateway/core/memory/conflict_detector.py`: it checks the current push's changed files against other `in_progress` sessions' `files_accessed`, using the same `set(current_files) & set(other_session.files_accessed)` intersection logic that's already proven in Context Gateway. If there's overlap, instead of just flagging risk level (`high` if the path contains `payment`/`auth`/`security`/`core`, exactly as it does today), the hook now also pulls the **stated intent** from the memory store (captured in Step 3) and surfaces it *before* the conflict happens — e.g., "Codex session from 2 hours ago modified this function to fix a race condition — here's why, before you overwrite it." The `pod_file_locks` table's `UniqueConstraint("file_path")` gives us a hard, DB-enforced version of the same check as a fallback.

**Step 5 — Token budget advisor (no longer a stretch — already working).**
Because `ContextCompressor.compress()` is real and already handles exact `tiktoken`-based budgeting with a summarization fallback, this isn't a "if time allows" feature — it's already active as part of Step 2. The only remaining work is exposing the budget as a configurable parameter per tool/session (e.g., a smaller model gets a tighter budget) rather than a single global default.

### 3.6 Our core responsibilities in this build

- **Keep it a real, runnable tool** — not a slide deck describing a vision. Even a CLI-based demo (`memoryctl remember "..."`, `memoryctl recall "..."`, a Git hook that actually fires) is far stronger than a mockup.
- **Show it solving a real, reproducible scenario** in the demo: e.g., simulate two "sessions" (representing Claude and Codex) editing the same file, show the conflict-aware hook catching it and explaining both sides' intent.
- **Be honest about scope.** We are not claiming to have solved all of AI-assisted software engineering. We are showing one working slice (memory + conflict awareness) with a clear, credible extension path (token budgeting) — which is exactly what "the bar" for Open Track asks: real problem, working product, evidence of value, same execution bar as other tracks.
- **Make the "why now" case explicit in the pitch:** multi-agent, multi-tool development is becoming the default workflow in 2026 (Claude Code, Codex, Cursor, etc. all running in parallel on the same repo) — and there is currently no shared memory layer across them. That's a real, timely gap.

### 3.7 Build plan (what we do, in order)

| Phase | What we do | Output |
|---|---|---|
| 1. Schema design | Design the memory-entry schema: project, decision/issue, resolution, timestamp, source tool, affected files | `schema.sql` |
| 2. Memory store | Build the storage layer (SQLite to start — simple, zero-setup, demo-friendly) | `memory_store.py` |
| 3. Context injector API | Small FastAPI service: `POST /remember`, `GET /recall?query=...&budget=...` | `injector_api.py` |
| 4. Retrieval logic | Embedding-based relevance ranking for `recall`, reusing the RIP retrieval pattern | `retrieval.py` |
| 5. Git hook | Pre-push/pre-merge hook script that checks memory for overlapping recent changes on touched files | `pre-push-hook.sh` |
| 6. Simulated demo scenario | Script that simulates two tool-sessions editing the same file, triggers the hook, shows the conflict-aware warning | `demo_scenario.py` |
| 7. (Stretch) budget advisor | Add a token-budget parameter to `recall` that trims/ranks results to fit | `budget.py` |
| 8. Polish | README, architecture diagram explaining the memory flow, sample recordings | `README.md`, `architecture.png` |
| 9. Pitch video | 5-minute walkthrough: the personal pain → the demo (conflict caught live) → what broke while building it | video file |

### 3.8 How we validate, test, and refine it

**Validation strategy:**
- Validate the **core promise** first: after storing 10–15 realistic memory entries (real issues from RIP/Context Gateway development, if available, or realistic synthetic ones), does `recall` actually return the *relevant* one for a new query, and not noise? This is the single most important thing to get right — irrelevant recall makes the whole tool useless.
- Validate the **conflict scenario** is genuinely reproducible on demand — not a one-time fluke we can't show live.

**Testing strategy:**
- Unit test the retrieval ranking on a small hand-labeled set of (query → expected relevant entry) pairs.
- Test the Git hook in isolation on a throwaway repo before wiring it into the real demo — hooks are easy to get subtly wrong (wrong trigger point, blocking when it shouldn't, silent failure).
- Stress-test with a slightly larger memory store (50+ entries) to make sure recall stays relevant and fast, not just working on 5 toy entries.

**Refinement loop:**
1. Run the two-session conflict simulation.
2. If the hook doesn't fire correctly, or the surfaced "intent" is unhelpful/generic, that's a real signal to refine the memory-capture prompt (Step 3) so summaries are actually useful, not vague.
3. Iterate on the summary-capture prompt until the recalled context would genuinely have saved a real re-explanation — test this by having someone unfamiliar with a change read only the captured memory and see if they understand it.
4. **Document the real failure we hit here too** — likely candidate: early on, naive embedding recall probably surfaces the wrong entries until the schema/ranking is tuned; that's a legitimate, honest "what broke" story.

### 3.9 What "winning" looks like for the Open Track specifically

A submission that opens with the personal story (*"I kept re-explaining the same context to Claude and Codex, and once I hit a real Git conflict between two AI-assisted sessions, I decided to fix it"*), shows a **live, reproducible demo** of a conflict being caught and explained, and is honest that this is one sharp slice of a bigger vision — not an overclaim. That is precisely the kind of build that stands out among submissions that force-fit a generic "AI agent" idea into the Open Track without a real personal stake in it.

---

## PART 4 — The Meta Strategy: How We Actually Win This

### 4.1 The single biggest lever: "What broke, and how you got out of it"

This question is read *first*, before the repo, before the video. For **both** builds, we will:
- Deliberately keep a build log while working (even a rough `NOTES.md`) so we capture the real failure in the moment, not a reconstructed/sanitized version afterward.
- Pick a failure that's *specific and technical* (a wrong threshold, a bad embedding match, a Git hook firing at the wrong time) — not vague ("we had time management issues"). Specific failures read as real; vague ones read as filler.

### 4.2 Repo hygiene checklist (applies to both builds)

- [ ] Clean root-level `README.md`: problem, why now, architecture diagram, how to run it, metrics/results, what broke.
- [ ] No dead code, no commented-out experiments left in — clean history or at least a clean final state.
- [ ] A single command (or very close to it) to run the demo end to end. Judges will not debug your environment for you.
- [ ] Requirements/dependencies pinned and documented.
- [ ] Sample data included (synthetic, clearly labeled as such) so the repo is runnable without needing external accounts/keys where possible.

### 4.3 The 5-minute pitch video — structure for both

| Time | Content |
|---|---|
| 0:00–0:45 | The real problem, stated sharply — for Track 04, the reconciliation pain; for Open Track, the personal multi-tool context pain |
| 0:45–1:15 | Why now / why it matters (tie to the track's stated "why now" reasoning) |
| 1:15–3:30 | Live demo — actually run it, show real output, show the numbers (match rate/accuracy for T04; live conflict catch for Open Track) |
| 3:30–4:30 | Architecture, in plain language — what's AI, what's deterministic logic, and *why* we split it that way |
| 4:30–5:00 | What broke, and how we recovered — said out loud, specifically |

### 4.4 Timeline (work backwards from 5 September)

| Phase | Focus |
|---|---|
| Week 1 | Track 04: data generator + rule-based matcher working end to end |
| Week 1–2 | Open Track: memory store + context injector API working |
| Week 2 | Track 04: embedding fallback + confidence scoring + exception list; Open Track: Git hook + conflict demo |
| Week 3 | Track 04: Q&A layer + metrics report; Open Track: retrieval tuning + demo scenario polish |
| Week 3–4 | Both: README, architecture diagrams, repo cleanup |
| Final days | Record both pitch videos, do a full dry-run demo of each, submit early — not at the deadline |

### 4.5 The two things that separate a winning submission from an average one

1. **Restraint** — using AI only where it genuinely adds value (language understanding, semantic matching) and deterministic logic everywhere money or correctness is on the line. This is explicitly graded as "AI judgment... and where you chose *not* to use one."
2. **Honesty in metrics and failure** — real accuracy numbers, a real exception list, a real bug story — not a polished fiction. Judges reading dozens of submissions can tell the difference immediately, and the brief tells us directly that this is what they read first.

---

## PART 5 — One-Paragraph Summary (For Anyone Who Only Reads One Section)

Razorpay is hiring interns purely on the strength of what you build, not your resume. We're submitting two things: **Track 04**, a reconciliation + settlement Q&A agent that matches financial records using fast deterministic rules first and AI only for the parts that genuinely need language understanding — built by repointing real, working modules from RIP (`EmbeddingPipeline`, `CrossEncoderReranker`) and Context Gateway (`ContextCompressor`, `PermissionEngine`) at financial data instead of code; and an **Open Track** submission — a persistent memory and conflict-detection tool for multi-AI-tool software development, born from a real, personally-felt pain, and built by extending Context Gateway's already-working `ConflictDetector.detect()` and token-budget compressor rather than starting from zero. Both are being built with the same discipline: real data, real metrics, a real documented failure, and a tight, honest, runnable repo — because the brief tells us, in writing, that the story of what broke and how we recovered is the first thing anyone reads.
