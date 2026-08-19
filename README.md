<h1 align="center">⚡ RIP — Repository Intelligence Platform & Context Gateway</h1>

<p align="center">
  <b>The Cascading, Deterministic-First Context Engine & Universal MCP Orchestrator for AI Coding Agents.</b>
</p>

<p align="center">
  <a href="#-architecture--the-cascading-deterministic-first-pipeline"><img src="https://img.shields.io/badge/Architecture-CDFP%20v3-6366f1?style=flat-square" alt="Architecture CDFP"></a>
  <a href="#-performance--sla-tiers"><img src="https://img.shields.io/badge/SLA%20Fast%20Path-~1--5ms-10b981?style=flat-square" alt="SLA Fast"></a>
  <a href="#-dual-tool-pools-native--dynamic-mcp"><img src="https://img.shields.io/badge/MCP-Universal%20v1.0-06b6d4?style=flat-square" alt="MCP Support"></a>
  <a href="#-token-budgeting--knapsack-compression"><img src="https://img.shields.io/badge/Token%20Counting-BPE%20tiktoken-f59e0b?style=flat-square" alt="Token Precision"></a>
  <a href="#-security-provenance--injection-defense"><img src="https://img.shields.io/badge/Security-Provenance%20%2B%20Injection%20Scan-f43f5e?style=flat-square" alt="Security"></a>
</p>

<p align="center">
  <a href="https://ripdev.netlify.app/">🌐 Live Product Site</a> •
  <a href="web/gateway_playground.html">🎮 Interactive Light-Theme Simulator</a> •
  <a href="web/doc.html">📖 Documentation</a> •
  <a href="documentation/cli.md">💻 CLI Guide</a>
</p>

---

## 🌟 What is RIP & The Context Gateway?

Modern AI coding agents face **Context Flooding** and **Prompt Bloat**: querying massive codebases and multiple Model Context Protocol (MCP) servers returns 80,000+ noisy tokens, incurring extreme latency, huge API costs, LLM "lost in the middle" hallucinations, and security vulnerabilities.

**RIP Context Gateway** is a standalone, high-performance context engine that decides **what context sources and tools are needed**, executes them in parallel, tags their provenance, scans for prompt injection attacks, detects multi-agent file conflicts, and compresses the context using knapsack token budgeting into dense, high-signal packages.

```
TRADITIONAL PROMPT INGESTION (Context Flooding)
[User Prompt] + [Full File Dumps] + [Raw MCP Dumps] + [Entire Git Logs]
  ❌ 80,000+ tokens | Latency: 15-30s | Hallucinations | Vulnerable to Injections

WITH RIP CONTEXT GATEWAY (Cascading Deterministic-First Engine)
[User Prompt] ➔ [Deterministic Router] ➔ [Parallel AST + Git + Memory + MCP] ➔ [Knapsack Ranker] ➔ [Synthesis]
  ✅ 2,000-4,000 dense tokens | Latency: ~1-3s (Fast path: ~1-5ms) | Zero Prompt Bloat | Hardened Security
```

---

## 🏢 System Separation: RIP Core vs. Multi-Project Separation vs. Context Gateway

To maintain a clean mental model and production isolation, the platform is strictly divided into **three decoupled layers**:

```
┌─────────────────────────────────────────────────────────────────────────┐
│ 1. CONTEXT GATEWAY (Agent & Orchestration Layer)                        │
│    • Universal MCP Server for AI coding assistants (Cursor, Claude, AGY)│
│    • Cascading Deterministic-First Router (Fast/Med/Deep paths)         │
│    • Knapsack Token Ranker, Security Scanner & Multi-Agent Conflict Lock│
└────────────────────────────────────┬────────────────────────────────────┘
                                     │ Scoped by `project_id`
                                     ▼
┌─────────────────────────────────────────────────────────────────────────┐
│ 2. MULTI-PROJECT SEPARATION (Workspace & Tenant Partitioning)          │
│    • `ProjectRef` metadata & isolated `.repo-intel` configs             │
│    • Partitioned Neo4j graph subgraphs (per-project entity isolation)   │
│    • Filtered Qdrant vector collections & PostgreSQL state              │
└────────────────────────────────────┬────────────────────────────────────┘
                                     │ Indexes & analyzes
                                     ▼
┌─────────────────────────────────────────────────────────────────────────┐
│ 3. RIP CORE (Code Intelligence Engine)                                  │
│    • Multi-Language Tree-sitter AST Parser (Dart, Python, TS/JS, Rust) │
│    • Code graph queries (trace, impact, dependencies, dead-code)       │
│    • Temporal Git commit/diff analytics & in-process search             │
└─────────────────────────────────────────────────────────────────────────┘
```

### 1. RIP Core (Code Intelligence Engine)
* **What it does**: The low-level analytical foundation. It parses source files using Tree-sitter, extracts symbols/calls/imports, builds Neo4j dependency graphs, and generates Qdrant semantic vector embeddings.
* **How it operates**: Runs either **offline locally** (`.repo-intel/local/`) with zero external service dependencies or in **server mode** backed by Neo4j and PostgreSQL.

### 2. Multi-Project Workspace Separation (`project_id`)
* **What it does**: Provides complete isolation between different codebases, microservices, or repositories.
* **How isolation is enforced**:
  - **Graph Isolation**: Neo4j entities and relationships are tagged with a unique `project_id` so graph queries never leak cross-repository code symbols.
  - **Vector Isolation**: Qdrant embedding searches apply strict `project_id` payload filters.
  - **Workspace Memory**: Decisions, active goals, and ADRs are stored per project.
* **Managing Projects via CLI**:
  ```bash
  # Initialize and register a new project in the workspace
  repo init --project-name "Auth-Service"

  # List all managed projects with file & symbol counts
  repo projects

  # Switch active project context
  repo use <project-id-or-name>

  # Index the active project (incremental / smart)
  repo index --smart
  ```

### 3. Context Gateway (Universal AI Agent Layer)
* **What it does**: Acts as the intelligent broker between user coding agents (Cursor, Claude Desktop, Antigravity) and one or more RIP projects.
* **How it works**:
  - Accepts tasks with an optional `project_id` (e.g. `{"task": "Why did payment fail?", "project_id": "payment-api"}`).
  - Resolves dependencies across both **Native RIP tools** (`code_ast`, `git_history`) and **External MCP tools** (`jira_mcp`, `github_mcp`).
  - Ensures outputs fit within the exact token budget without prompt bloat.

---

## 🚀 Key Features

* ⚡ **Cascading Deterministic-First Pipeline (CDFP)**: Bypasses LLM inference completely for known intents (*"who are you"*, *"list tools"*, *"who works on this repo"*), returning rich metadata in **1–5ms**.
* 🌳 **Multi-Source Code Intelligence**: Integrates **Tree-sitter AST symbol graphs**, **Git temporal changes & blame**, **persistent workspace memory/ADRs**, and **Docker sandbox environments**.
* 🔌 **Dual Tool Pools (Native & Dynamic MCP)**: Dispatches in-process Python tools (`code_ast`, `git_history`, `workspace_memory`) and remote MCP servers (`GitHub`, `Jira`, `Slack`, `Postgres`) concurrently via `asyncio.gather()`.
* 🛡️ **Provenance Tagging & Injection Defense**: Wraps all external tool outputs in `<tool_output>` XML containers and runs automated prompt injection scanners before context touches any LLM.
* ⚔️ **Cross-Agent Conflict Detection**: Monitors files touched across concurrent agent sessions to detect edit race conditions before code modifications occur.
* 📏 **Precision Knapsack Token Budgeting**: Uses exact BPE tokenization (`tiktoken`) and utility-based knapsack compression to pack maximum information strictly within user-configured token budgets.
* 🔒 **Role-Based Access Control (RBAC)**: Enforces role permissions (`junior_dev`, `developer`, `senior_dev`, `ci_agent`) with comprehensive audit logging.

---

## 🏗️ Architecture & Pipeline Flow

The Context Gateway is a self-contained core engine operating with clean input/output contracts:

```mermaid
flowchart TD
    User([User / MCP Agent Query]) --> FastMatch{Stage 0: Fast-Match?<br/><i>Greetings, Team, Tools, Identity</i>}
    
    FastMatch -- Match Found (1-5ms) --> FastExec[Fast Path Execution<br/><i>Memory + Goals + Tool Registry</i>]
    FastExec --> FinalPackage([ContextPackage Response])

    FastMatch -- No Match --> CacheCheck{Stage 0.5: Semantic Cache Hit?}
    CacheCheck -- Hit (5-20ms) --> PlanDirect[Reuse Route Decision]
    CacheCheck -- Miss --> Router[Stage 1: LLM Router<br/><i>Confidence & Tool Selection</i>]
    
    Router --> ClarifyCheck{Confidence < 0.40?}
    ClarifyCheck -- Yes --> ClarifyResp[Return Clarification Chips]
    ClarifyCheck -- No --> Classifier[Stage 2: Classifier Engine<br/><i>Intent, Domain, Confidence</i>]
    
    Classifier --> Planner[Stage 3: DAG Execution Planner<br/><i>Parallel Task Graph & Token Budget</i>]
    PlanDirect --> Planner
    
    Planner --> Executor[Stage 4: Parallel Tool Executor<br/><i>asyncio.gather across Native & MCP tools</i>]
    
    Executor --> Security[Stage 5: Security & Provenance<br/><i>Tagging & Prompt Injection Scanner</i>]
    Security --> Conflict[Stage 6: Conflict Detector<br/><i>Multi-session file write collision detection</i>]
    Conflict --> Ranker[Stage 7: Knapsack Ranker & Compression<br/><i>Relevance scoring strictly under max_tokens</i>]
    Ranker --> RBAC[Stage 8: Permissions & RBAC Filter<br/><i>Role-based context sanitization</i>]
    
    RBAC --> SynthCheck{Single Structured Tool<br/>or Fast Effort?}
    SynthCheck -- Yes --> SkipSynth[Skip LLM / Template Output]
    SynthCheck -- No --> Synthesis[Stage 9: Synthesis LLM<br/><i>qwen2.5 / OpenAI / Anthropic formatting</i>]
    
    SkipSynth --> MemRecord[Record to Workspace Memory]
    Synthesis --> MemRecord
    MemRecord --> FinalPackage
```

---

## ⏱️ Performance & SLA Tiers

| Tier | Target Latency | Execution Mechanism | Ideal Query Types |
| :--- | :--- | :--- | :--- |
| **FAST** | **`~1–10ms`** | Stage 0 Regex match or single memory/cache lookup (Zero LLM). | Identity, tool discovery, active teammates, greetings, status. |
| **MEDIUM** | **`~1–3s`** | Router LLM + Parallel Tool Execution + Conditional Synthesis. | Architecture questions, code search, AST symbol trace, PR diffs. |
| **DEEP** | **`~30–120s`** | Agent loop, container sandbox execution, deep AST sweep. | Refactoring verification, dead-code analysis, vulnerability scans. |

---

## 🧰 Dual Tool Pools: Native & Dynamic MCP

The Gateway pools and manages two types of tools under a single capability registry:

```
                          ┌───────────────────────────────┐
                          │   UNIFIED TOOL REGISTRY POOL  │
                          │       (SourceRegistry)        │
                          └──────────────┬────────────────┘
                                         │
                 ┌───────────────────────┴───────────────────────┐
                 ▼                                               ▼
   ┌───────────────────────────┐                   ┌───────────────────────────┐
   │   Gateway-Specific Pool   │                   │      MCP Added Pool       │
   │    (Native In-Process)    │                   │   (Universal Dynamic MCP) │
   ├───────────────────────────┤                   ├───────────────────────────┤
   │ • `code_ast`              │                   │ • `DynamicMCPSource`      │
   │ • `git_history`           │                   │ • `GitHub MCP` (PR/Issues)│
   │ • `workspace_memory`      │                   │ • `Jira MCP` (Tickets)    │
   │ • `workspace_knowledge`   │                   │ • `Slack MCP` (Channels)  │
   │ • `docker_terminal`       │                   │ • Custom Stdio/SSE MCPs   │
   └───────────────────────────┘                   └───────────────────────────┘
```

---

## 💻 Quick Start

### 1. Installation

```bash
# Clone the repository
git clone https://github.com/pratiksingh1702/RIP.git
cd RIP/gateway

# Install dependencies with uv (fast Python toolchain)
uv pip install -e .
```

### 2. Environment Configuration

```bash
cp .env.example .env
```

Configure your preferred LLM provider (Local Ollama or Cloud API) in `.env`:
```env
GATEWAY_LLM_PROVIDER=ollama
GATEWAY_LLM_MODEL=qwen2.5-coder:7b
GATEWAY_DEFAULT_MAX_TOKENS=12000
GATEWAY_HOST=127.0.0.1
GATEWAY_PORT=8001
```

### 3. Initialize Database & Run Migrations

```bash
uv run alembic upgrade head
```

### 4. Start the Gateway Server

```bash
# Start standalone FastAPI service
uv run gateway start
```

---

## 🔌 Connecting to AI Editors via MCP

Configure Context Gateway as an MCP server in **Cursor**, **Claude Desktop**, **Antigravity**, or **VS Code**:

### `mcp_config.json`
```json
{
  "mcpServers": {
    "context-gateway": {
      "command": "uv",
      "args": ["run", "python", "-m", "gateway.mcp.server"],
      "cwd": "C:/path/to/RIP/gateway"
    }
  }
}
```

### Exposed MCP Tools
* `get_context`: Primary endpoint — takes a task/query, routes retrieval, and returns an optimized `ContextPackage`.
* `search_codebase`: Performs AST-aware semantic and symbol discovery.
* `explain_architecture`: Generates structural knowledge graph dependencies.
* `validate_change`: Runs impact analysis and conflict checks on proposed code diffs.
* `record_action`: Persists decisions into long-term workspace memory.

---

## 🧪 Testing & Verification

RIP Context Gateway includes an automated unit and integration test suite:

```bash
# Run unit tests
cd gateway
uv run pytest tests/unit/

# Run CLI verification
uv run gateway query "Explain the token ranker architecture"
```

---

## 📂 Repository Structure

```
RIP/
├── gateway/                    # Context Gateway Core Service
│   ├── gateway/
│   │   ├── config.py           # Configuration & Settings (Pydantic)
│   │   ├── core/
│   │   │   ├── classifier/     # Intent & domain classifier engine
│   │   │   ├── router/         # Capability manifest & LLM Router
│   │   │   ├── planner/        # DAG execution plan & token budgeting
│   │   │   ├── executor/       # Parallel tool execution & circuit breakers
│   │   │   ├── ranker/         # Knapsack token ranking & compression
│   │   │   ├── security/       # Provenance tagger & prompt injection scanner
│   │   │   ├── memory/         # Session store, ADRs & conflict detector
│   │   │   ├── permissions/    # RBAC policy engine & audit logger
│   │   │   ├── sources/        # Native tools (RIP, Git, AST) & Dynamic MCP
│   │   │   ├── tokenizer/      # Precision BPE token counter (tiktoken)
│   │   │   └── pipeline.py     # End-to-end cascading orchestrator
│   │   ├── mcp/                # Official MCP Server implementation
│   │   ├── server/             # FastAPI REST & streaming endpoints
│   │   └── cli/                # Gateway CLI commands
│   └── tests/                  # Unit and integration test suite
├── core/                       # RIP Code Intelligence Engine
│   ├── parser/                 # Tree-sitter multi-language parsers
│   ├── graph/                  # Neo4j structural graph builder
│   ├── search/                 # Qdrant semantic vector search client
│   └── engine/                 # Thin runtime orchestrator
├── web/                        # Web Dashboard & Interactive Simulator
│   ├── gateway_playground.html # Interactive Light-Theme Pipeline Simulator
│   └── index.html              # Product Landing Page
└── documentation/              # Deep-dive architecture specs & guides
```

---

## 📄 License

Apache 2.0 License. Built with ❤️ for AI engineers and autonomous coding agents.
