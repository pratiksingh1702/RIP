# RIP Mobile Application — Comprehensive Architectural Walkthrough & Feature Reference

> **Repository Intelligence Platform (RIP) Flutter Client (`rip_app`)**  
> **Source Directory**: [`rip_app/lib/presentation`](file:///c:/Users/Dell/Downloads/RIP/rip_app/lib/presentation)  
> **Target Platform**: Cross-Platform (Android / iOS / Web / Desktop)

---

## 1. Executive Summary & Design System Architecture

The **RIP Mobile Client (`rip_app`)** is a state-of-the-art Flutter mobile application engineered to provide software developers, engineering leads, and AI researchers with direct mobile access to repository intelligence, autonomous AI agent execution, visual pipeline building, context gateway management, and full-featured code editing.

### Design System & Token Foundation
- **Theme Standard**: Material 3 Dark Theme via `AppTheme` ([`lib/core/theme.dart`](file:///c:/Users/Dell/Downloads/RIP/rip_app/lib/core/theme.dart)).
- **Typography**: Google Fonts `Inter` for UI elements and system sans-serif; custom Monospace (`Fira Code` / `Roboto Mono`) for code rendering, syntax highlighting, and logs.
- **Palette Tokens (`AppColors`)**:
  - **Canvas Background**: `#0D0D0D` (Pure obsidian dark canvas)
  - **Surface Fills**: `#161616` (Primary Surface), `#1E1E1E` (Surface Variant), `#2A2A2A` (Borders/Dividers)
  - **Brand Accent**: `#7C3AED` (Primary Violet Accent), `#2E1B4E` (Primary Container), `#E0D7FA` (On Primary Text)
  - **Status Indicators**: `#22C55E` (Success/Green), `#F59E0B` (Warning/Amber), `#EF4444` (Error/Red), `#3B82F6` (Info/Blue), `#8B5CF6` (AI Sparkle/Violet)
- **Signature Aesthetics**: Modern glassmorphic translucency (`BackdropFilter` frosted glass), smooth staggered opacity entrance animations, dynamic haptic cues (`HapticFeedback`), and node-based pan/zoom canvas rendering.

---

## 2. Navigation Architecture & Route Registry

Navigation is governed centrally via `GoRouter` in [`app_router.dart`](file:///c:/Users/Dell/Downloads/RIP/rip_app/lib/presentation/router/app_router.dart). It handles route resolution, deep links, URL parameters, exception recovery, and automated OAuth callbacks.

| Route Path | Screen Class | Primary Purpose |
| :--- | :--- | :--- |
| `/splash` | `SplashScreen` | App launch, connectivity check, active project initialization |
| `/setup` | `SetupScreen` | First-time server credentials entry & gateway connection |
| `/chat` | `ChatScreen` | Flagship conversational AI workspace, slash commands & streaming |
| `/workspace` | `WorkspaceDashboard` | Project overview stats, token budget metrics, recent activity |
| `/projects` | `ProjectsScreen` | Repository project catalog, search & project creation |
| `/projects/:projectId` | `ProjectDetailsScreen` | Code graph overview, file tree, dependencies & dead code triage |
| `/workflows` | `WorkflowsScreen` | Desktop-grade visual node graph builder & pipeline engine |
| `/agent-runs` | `AgentRunsScreen` | Historical & live execution trace logs with human authorization |
| `/agents` | `AgentsScreen` | Multi-agent registry, capability toggles, and delegation |
| `/pods` | `PodsScreen` | Autonomous multi-agent project pod orchestration |
| `/pods/:podId` | `PodDetailScreen` | Pod execution telemetry, agent logs, and workspace tasks |
| `/sources` | `GatewaySourcesScreen` | Integrations (GitHub, Jira, Slack) & project MCP tool endpoints |
| `/activity` | `GatewayActivityScreen` | Live gateway telemetry, token savings metrics & session logs |
| `/audit` | `GatewayAuditScreen` | Security triage access control logs (Allowed vs Blocked) |
| `/sandbox` | `SandboxScreen` | Cyber-themed isolated docker container with embedded terminal |
| `/llm-settings` | `LlmSettingsScreen` | Multi-provider LLM configuration (OpenAI, Anthropic, Gemini, Ollama) |
| `/mcp-export` | `McpExportScreen` | One-tap JSON config generator for Claude Desktop & VS Code |
| `/profile` | `ProfileScreen` | User profile, token usage summary, security credentials & team settings |
| `/oauth-callback` | `_OAuthCallbackWidget` | Handshake handler for GitHub OAuth redirection |

---

## 3. Screen-by-Screen Exhaustive Feature Exploration

---

### 3.1 Splash Screen (`splash_screen.dart`)
- **Location**: [`lib/presentation/screens/splash_screen.dart`](file:///c:/Users/Dell/Downloads/RIP/rip_app/lib/presentation/screens/splash_screen.dart)
- **Route**: `/splash`
- **Core Functionality**:
  - Serves as the high-speed application launch vector.
  - Initializes state providers, checks active gateway server connectivity via `connectionNotifierProvider`, and loads cached project credentials.
  - Automatically handles session logic: routes verified users with valid server settings directly to `/chat` or redirects unconfigured devices to `/setup`.
- **UI Highlights**: Centered 180×180 rounded icon card with `#7C3AED` glow backdrop, subtitle typography, and smooth page transition curves.

---

### 3.2 Setup Screen (`setup_screen.dart`)
- **Location**: [`lib/presentation/screens/setup_screen.dart`](file:///c:/Users/Dell/Downloads/RIP/rip_app/lib/presentation/screens/setup_screen.dart)
- **Route**: `/setup`
- **Core Functionality**:
  - Serves as the primary onboarding and connection config screen.
  - Allows users to enter the **Gateway Server URL** (e.g., `http://localhost:8000`), **API Key / Secret Token**, **Admin Password**, **Token Budget**, and **Context Overhead Reserve %**.
  - Includes a real-time connection diagnostic runner that validates endpoint health before persisting credentials to secure storage.
- **UI Highlights**: Styled text fields with prefix icons (`Icons.link`, `Icons.key`), clear error notification cards, and high-visibility connection test button.

---

### 3.3 Workspace Dashboard (`workspace_dashboard.dart`)
- **Location**: [`lib/presentation/screens/workspace_dashboard.dart`](file:///c:/Users/Dell/Downloads/RIP/rip_app/lib/presentation/screens/workspace_dashboard.dart)
- **Route**: `/workspace`
- **Core Functionality**:
  - High-level command center for the active repository.
  - Features 3 real-time metric cards: **Tokens Used**, **Context Saved %** (verifying up to 65% token savings), and **Allocated Budget**.
  - Displays smart AI codebase suggestions (e.g., dead code removal opportunities, unindexed file alerts, dependency optimizations).
  - Includes a timeline list of recent repository activity (indexing runs, agent executions, file edits).
- **UI Highlights**: Pull-to-refresh (`RefreshIndicator`), project stat header card with entity and file counts, status-coded activity tiles.

---

### 3.4 Chat Screen — Flagship Conversational Workspace (`chat_screen.dart`)
- **Location**: [`lib/presentation/screens/chat_screen.dart`](file:///c:/Users/Dell/Downloads/RIP/rip_app/lib/presentation/screens/chat_screen.dart)
- **Route**: `/chat`
- **Core Functionality**:
  - Primary AI interaction screen designed with mobile ergonomics and power-user commands.
  - **Slash Command System (`/`)**: Type `/` to trigger interactive auto-complete sheets for repository tools:
    - `/search <query>`: Hybrid vector + graph code discovery.
    - `/trace <symbol>`: Traces symbol definition, callers, and call tree.
    - `/impact <file>`: Analyzes blast radius of modifying a given file.
    - `/workflow <id>`: Injects a visual node pipeline directly into chat.
    - `/explain <prompt>`: Architectural explanation with dependency graph.
  - **Project Context Card (`_ProjectContextCard`)**: Floating banner displaying indexed file count, entity count, primary programming languages, and last index timestamp.
  - **Streaming Execution**: Live streaming of AI text, tool calls, and pipeline trace steps.
  - **Human-in-the-Loop JIT Auth**: Renders floating authorization cards when AI agents request permission to execute terminal commands or overwrite files.
- **UI Highlights**: Floating glassmorphic header (`_FloatingHeader`), smooth staggered entrance animations for bubbles (`TweenAnimationBuilder`), expandable composer bar with haptic feedback.

---

### 3.5 Visual Workflows Canvas (`workflows_screen.dart`)
- **Location**: [`lib/presentation/screens/workflows_screen.dart`](file:///c:/Users/Dell/Downloads/RIP/rip_app/lib/presentation/screens/workflows_screen.dart)
- **Route**: `/workflows`
- **Core Functionality**:
  - Desktop-grade node-based visual pipeline builder optimized for mobile touch screens.
  - **Infinite Canvas & Bezier Wires**: Drag-and-drop nodes with smooth bezier curve connections (`_WirePainter`), grid snap toggles, and pan/zoom controls.
  - **Node Palette**: Add custom blocks:
    - *Input/Trigger Nodes* (Webhook, Schedule, File Event)
    - *LLM / Agent Nodes* (Prompt Executor, Code Generator, Code Reviewer)
    - *Repository Query Nodes* (Graph Trace, Vector Search, Impact Analysis)
    - *Control Flow Nodes* (Condition Branch, Parallel Split, Loop)
  - **Minimap Radar (`_Minimap`)**: Bottom-left interactive minimap showing real-time spatial positioning of canvas nodes.
  - **Undo/Redo Stack & Serialization**: Full history stack for canvas edits with JSON export/import capability.
  - **Live Execution Monitor (`_RunPanel`)**: Live panel displaying node execution status, step logs, and human approval pause points.
- **UI Highlights**: Floating top control bar, bottom-right dock menu, interactive port pickers, node selection boundary boxes.

---

### 3.6 Agent Runs Screen (`agent_runs_screen.dart`)
- **Location**: [`lib/presentation/screens/agent_runs_screen.dart`](file:///c:/Users/Dell/Downloads/RIP/rip_app/lib/presentation/screens/agent_runs_screen.dart)
- **Route**: `/agent-runs`
- **Core Functionality**:
  - Live and historical tracking system for background autonomous AI agent executions.
  - Displays status badges for runs: `Running` (orange sync), `Completed` (green check), `Requires Authorization` (amber lock), and `Failed` (red cross).
  - **Detail Bottom Sheet (`_AgentRunDetailSheet`)**: Slide-up modal showing step-by-step pipeline execution traces, prompt inputs, generated patches, tool calls, and execution duration.
  - **Tool Authorization Center**: Provides high-visibility `Approve` and `Reject` buttons with amber warning containers when an agent requires shell or file write permission.
- **UI Highlights**: Compact list tiles with chevron indicators, status chip filtering, draggable scrollable detail sheets.

---

### 3.7 Projects Screen & Project Details (`projects_screen.dart`, `project_details_screen.dart`)
- **Locations**:
  - [`lib/presentation/screens/projects_screen.dart`](file:///c:/Users/Dell/Downloads/RIP/rip_app/lib/presentation/screens/projects_screen.dart)
  - [`lib/presentation/screens/project_details_screen.dart`](file:///c:/Users/Dell/Downloads/RIP/rip_app/lib/presentation/screens/project_details_screen.dart)
- **Routes**: `/projects` and `/projects/:projectId`
- **Core Functionality**:
  - **Projects Catalog (`projects_screen.dart`)**: Lists all registered repositories, indexing status, file count, line count, language breakdown, and last sync timestamp. Includes search bar and "Register New Project" dialog (Git URL or Local Path).
  - **Project Details Screen (`project_details_screen.dart`)**:
    - **Tab 1: File Tree & Explorer**: Interactive file tree viewer with file size, language icons, and direct tap-to-open in `CodeEditorScreen`.
    - **Tab 2: Symbol & Call Graph**: Visual symbol browser displaying classes, functions, routes, and tree-sitter parsed entities.
    - **Tab 3: Dead Code & Risk Metrics**: Lists top-risk files, dead functions, circular dependencies, and high-complexity functions.
    - **Tab 4: Indexing Operations**: Triggers full index, smart incremental index, or graph re-build with live progress bar.
- **UI Highlights**: Multi-tab navigation bar, syntax language color chips, search filtering, action buttons for re-indexing.

---

### 3.8 Multi-Agent Orchestration — Pods & Agents (`pods_screen.dart`, `pod_detail_screen.dart`, `agents_screen.dart`)
- **Locations**:
  - [`lib/presentation/screens/pods_screen.dart`](file:///c:/Users/Dell/Downloads/RIP/rip_app/lib/presentation/screens/pods_screen.dart)
  - [`lib/presentation/screens/pod_detail_screen.dart`](file:///c:/Users/Dell/Downloads/RIP/rip_app/lib/presentation/screens/pod_detail_screen.dart)
  - [`lib/presentation/screens/agents_screen.dart`](file:///c:/Users/Dell/Downloads/RIP/rip_app/lib/presentation/screens/agents_screen.dart)
- **Routes**: `/pods`, `/pods/:podId`, `/agents`
- **Core Functionality**:
  - **Agents Registry (`agents_screen.dart`)**: Catalog of specialised AI agents (e.g. `Architect Agent`, `Refactoring Agent`, `Security Auditor`, `Test Generator`, `Docs Writer`). Allows toggling agent capabilities, modifying system prompts, and viewing agent history.
  - **Pods Screen (`pods_screen.dart`)**: Manages multi-agent team units ("Pods") assigned to complex software engineering goals.
  - **Pod Detail Screen (`pod_detail_screen.dart`)**:
    - Real-time communication feed between agents in the pod.
    - Task dispatching board showing `To Do`, `In Progress`, `Review`, and `Done` task states.
    - Subagent task assignment sheets (`agent_assignment_sheet.dart` and `dispatch_task_sheet.dart`).
- **UI Highlights**: Agent avatar badges, role-based color coding, real-time message stream, interactive task assignment bottom sheets.

---

### 3.9 Code Editor Screen — AI Refactoring Studio (`code_editor_screen.dart`)
- **Location**: [`lib/presentation/screens/code_editor_screen.dart`](file:///c:/Users/Dell/Downloads/RIP/rip_app/lib/presentation/screens/code_editor_screen.dart)
- **Core Functionality**:
  - Fullscreen high-performance code editor built with dynamic syntax highlighting (`highlight` package).
  - **5 Vivid Syntax Themes**: Atom One Dark, VS Code Dark, Dracula, Monokai, and Cyberpunk.
  - **AI Context Gateway Integration (`/gateway/api/context`)**:
    - *Overview Action*: Generates instant architectural summary of the file.
    - *Suggest Refactor Action*: Analyzes code for clean architecture, performance, and formatting fixes.
    - *Security Audit Action*: Scans code for vulnerability patterns and insecure calls.
    - *One-Tap Apply AI Refactor*: Automatically replaces editor text with AI-suggested code.
  - **Git Save & Commit Dialog**: Saves file back to disk with an optional git commit message.
  - **Editor Controls**: Line numbers, text wrapping toggle, one-tap copy to clipboard.
- **UI Highlights**: Floating header with scroll opacity lerp, AI sparkle drawer modal (`_openAiAssistantModal`), line number gutter.

---

### 3.10 Sandbox & Container Terminal (`sandbox_screen.dart`, `sandbox_setup_screen.dart`)
- **Location**: [`lib/presentation/screens/sandbox_screen.dart`](file:///c:/Users/Dell/Downloads/RIP/rip_app/lib/presentation/screens/sandbox_screen.dart)
- **Route**: `/sandbox`
- **Core Functionality**:
  - Provides an isolated container environment for executing code, running tests, and evaluating shell commands.
  - **Cyber-Dark Theme Palette**: Intentionally uses deep space background `#0F0F23` and terminal header `#16213E` to signal execution isolation.
  - **Environment Templates**: Pick container runtime (Docker, Python 3.11, Node.js 20, Go 1.22, Rust).
  - **Interactive Terminal View (`TerminalView`)**: Renders real-time streaming CLI terminal output with interactive input line and command history.
- **UI Highlights**: Resource usage indicators (CPU/RAM), container snapshot button, terminal clear/restart actions.

---

### 3.11 Gateway Integration, Telemetry & Security Audit (`gateway_sources_screen.dart`, `gateway_activity_screen.dart`, `gateway_audit_screen.dart`)
- **Locations**:
  - [`lib/presentation/screens/gateway_sources_screen.dart`](file:///c:/Users/Dell/Downloads/RIP/rip_app/lib/presentation/screens/gateway_sources_screen.dart)
  - [`lib/presentation/screens/gateway_activity_screen.dart`](file:///c:/Users/Dell/Downloads/RIP/rip_app/lib/presentation/screens/gateway_activity_screen.dart)
  - [`lib/presentation/screens/gateway_audit_screen.dart`](file:///c:/Users/Dell/Downloads/RIP/rip_app/lib/presentation/screens/gateway_audit_screen.dart)
- **Routes**: `/sources`, `/activity`, `/audit`
- **Core Functionality**:
  - **Gateway Sources (`gateway_sources_screen.dart`)**: Manages external OAuth connections (GitHub, Jira, Slack) and project-level custom MCP tool endpoints. Includes form sheet (`_CustomMcpSheet`) for adding local or remote MCP servers.
  - **Gateway Activity (`gateway_activity_screen.dart`)**: Real-time telemetry monitoring active sessions, total tokens retrieved vs delivered, session intents, and conflict occurrences.
  - **Gateway Audit Log (`gateway_audit_screen.dart`)**: Security triage viewer showing access control decisions (green check for allowed actions, amber block icon for security rejections with role, source, and reason).
- **UI Highlights**: OAuth status chips, tool capability tag pills (`_SourceToolChip`), security audit status icons.

---

### 3.12 LLM Settings, MCP Export & User Profile (`llm_settings_screen.dart`, `mcp_export_screen.dart`, `profile_screen.dart`)
- **Locations**:
  - [`lib/presentation/screens/llm_settings_screen.dart`](file:///c:/Users/Dell/Downloads/RIP/rip_app/lib/presentation/screens/llm_settings_screen.dart)
  - [`lib/presentation/screens/mcp_export_screen.dart`](file:///c:/Users/Dell/Downloads/RIP/rip_app/lib/presentation/screens/mcp_export_screen.dart)
  - [`lib/presentation/screens/profile_screen.dart`](file:///c:/Users/Dell/Downloads/RIP/rip_app/lib/presentation/screens/profile_screen.dart)
- **Routes**: `/llm-settings`, `/mcp-export`, `/profile`
- **Core Functionality**:
  - **LLM Settings (`llm_settings_screen.dart`)**: Configure LLM providers (OpenAI, Anthropic Claude, Google Gemini, Ollama local instance). Allows setting API keys, custom model identifiers, and base URLs via bottom sheet forms.
  - **MCP Export (`mcp_export_screen.dart`)**: Generates pre-formatted JSON configuration snippets for Claude Desktop, Cursor, or VS Code MCP clients, featuring a one-tap copy button with SnackBar feedback.
  - **Profile Screen (`profile_screen.dart`)**: User account management, token usage statistics, connected device list, security API keys, and theme preferences.
- **UI Highlights**: Provider status key icons, selectable monospace JSON block, user avatar header with rank badges.

---

## 4. Key Interactive Widget Components (`lib/presentation/widgets`)

| Widget File | Purpose & UI Role |
| :--- | :--- |
| [`rip_message.dart`](file:///c:/Users/Dell/Downloads/RIP/rip_app/lib/presentation/widgets/chat/rip_message.dart) | Rich Markdown message renderer supporting syntax code blocks, math formatting, tool status badges, and inline copy buttons. |
| [`jit_auth_widget.dart`](file:///c:/Users/Dell/Downloads/RIP/rip_app/lib/presentation/widgets/chat/jit_auth_widget.dart) | Just-In-Time human-in-the-loop authorization card for approving dangerous agent commands (file writes, shell execution). |
| [`mid_edit_review_modal.dart`](file:///c:/Users/Dell/Downloads/RIP/rip_app/lib/presentation/widgets/chat/mid_edit_review_modal.dart) | Interactive review sheet for inspecting in-flight AI code edits before finalizing changes to repository files. |
| [`pipeline_trace_widgets.dart`](file:///c:/Users/Dell/Downloads/RIP/rip_app/lib/presentation/widgets/chat/pipeline_trace_widgets.dart) | Visual step trace renderer showing context retrieval, vector search scoring, and graph node traversal steps in real time. |
| [`supervisor_chat_sheet.dart`](file:///c:/Users/Dell/Downloads/RIP/rip_app/lib/presentation/widgets/chat/supervisor_chat_sheet.dart) | Slide-up supervisor chat overlay enabling direct user steering during long-running agent workflows. |
| [`dispatch_task_sheet.dart`](file:///c:/Users/Dell/Downloads/RIP/rip_app/lib/presentation/widgets/dispatch_task_sheet.dart) | Task dispatch sheet for defining sub-goals, assigning agents, and setting token execution budgets. |
| [`agent_assignment_sheet.dart`](file:///c:/Users/Dell/Downloads/RIP/rip_app/lib/presentation/widgets/agent_assignment_sheet.dart) | Modal sheet for delegating workspace tasks to specialized multi-agent pod members. |

---

## 5. State Management & Provider Architecture

State is managed cleanly using **Riverpod 2.x** in [`lib/presentation/providers`](file:///c:/Users/Dell/Downloads/RIP/rip_app/lib/presentation/providers):

- **`ripClientProvider`**: Singleton client for communicating with the RIP FastAPI backend and Context Gateway.
- **`connectionNotifierProvider`**: Manages gateway server state (`connected`, `connecting`, `disconnected`), auto-pinging endpoint health.
- **`settingsNotifierProvider`**: Manages persisted application configuration (Server URL, API Key, Token Budget, Theme Mode).
- **`projectsProvider` / `activeProjectProvider`**: Fetches registered project lists and maintains active project selection.
- **`chatProvider`**: Manages message streams, session memory, slash command execution, and pending tool approvals.
- **`workflowsProvider`**: Manages canvas node graph state, active node selections, wire connections, and undo/redo history.

---

## 6. Summary

The **RIP Mobile Client (`rip_app`)** represents a fully-realized mobile interface for developer tools:
1. **20+ Dedicated Screens** covering setup, chat, visual workflows, project details, code editing, agent pods, sandboxes, and security audit logs.
2. **Desktop-Grade Capabilities on Mobile**: Includes an infinite visual node graph canvas with minimap and a full-featured syntax-highlighted code editor with AI refactoring integrations.
3. **Enterprise Security & Human-in-the-Loop**: Built-in Just-In-Time authorization cards for agent execution approval and full security audit triage logs.
