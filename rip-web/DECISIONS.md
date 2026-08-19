# Architecture and Implementation Decisions

### 1. Unified App Router Architecture
- **Decision:** Built as a single Next.js 15 application (`rip-web`) with Route Handlers for API endpoints (`/api/contributors`, `/api/webhooks/github`, `/api/points/adjust`) and Server Components for rendering.
- **Rationale:** Minimizes hosting overhead, aligns with solo-developer free-tier deployment (Vercel + Postgres), and unifies type definitions across client and backend.

### 2. Design System: Paper-White Signal
- **Decision:** Strictly light theme only with `--paper (#F6F4EF)`, `--ink (#16171A)`, `--signal (#3452FF)`, and diff-hunk monospace eyebrows (`JetBrains Mono`).
- **Rationale:** Focuses on the core domain of source code annotation and diffs, avoiding cliché neon dark modes and terracotta palettes.

### 3. Contributor Points Engine
- **Decision:** Implemented rolling 365-day active points calculation directly in `lib/points.ts` with comprehensive unit tests in Vitest.
- **Rationale:** Preserves historical data while ensuring active maintainer pool share percentages dynamically reflect trailing 12-month contributions.

### 4. GitHub Webhook Security
- **Decision:** Webhook signatures are verified using `@octokit/webhooks` HMAC SHA-256 with constant-time comparison before processing PR merge payloads.
