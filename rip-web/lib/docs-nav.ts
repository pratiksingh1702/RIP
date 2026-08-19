export interface NavItem {
  slug: string;
  title: string;
}

export interface NavCategory {
  category: string;
  items: NavItem[];
}

export const DOC_NAVIGATION: NavCategory[] = [
  {
    category: "Getting Started",
    items: [
      { slug: "introduction", title: "Introduction to RIP" },
      { slug: "quickstart", title: "Quickstart Guide" },
      { slug: "installation", title: "Installation & Setup" },
      { slug: "runtime-modes", title: "Runtime Modes (Local / Server)" },
      { slug: "configuration", title: "Configuration & Environment" },
    ],
  },
  {
    category: "CLI Command Reference",
    items: [
      { slug: "cli/overview", title: "CLI Overview & Flags" },
      { slug: "cli/indexing", title: "Indexing & Remote Git" },
      { slug: "cli/analysis", title: "Code Analysis & Impact" },
      { slug: "cli/projects", title: "Project & Key Management" },
      { slug: "cli/server", title: "Server & Maintenance" },
    ],
  },
  {
    category: "REST & WebSocket API",
    items: [
      { slug: "api/auth", title: "API Authentication" },
      { slug: "api/rip", title: "Core Intelligence Endpoints" },
      { slug: "api/projects", title: "Projects & Workspace API" },
      { slug: "api/keys", title: "API Key Management" },
      { slug: "api/gateway", title: "Context Gateway REST API" },
      { slug: "api/websockets", title: "Real-time WebSocket Streams" },
    ],
  },
  {
    category: "Context Gateway Deep-Dive",
    items: [
      { slug: "context-gateway/overview", title: "7-Stage Pipeline Overview" },
      { slug: "context-gateway/engines", title: "Core Engines & Pipeline Stages" },
      { slug: "context-gateway/sources", title: "Data Sources & Circuit Breakers" },
      { slug: "context-gateway/workflows", title: "Feature Pods & Custom Agents" },
    ],
  },
  {
    category: "Client Integrations",
    items: [
      { slug: "clients/vscode", title: "VS Code Extension" },
      { slug: "clients/flutter", title: "Flutter Mobile & Desktop App" },
      { slug: "clients/mcp", title: "Model Context Protocol (MCP)" },
    ],
  },
  {
    category: "System Architecture",
    items: [
      { slug: "architecture/system-design", title: "Complete System Architecture" },
      { slug: "architecture/project-isolation", title: "Multi-Tenant Project Isolation" },
      { slug: "architecture/security-rbac", title: "Security & Secret Redaction" },
    ],
  },
  {
    category: "Governance & Program",
    items: [
      { slug: "contribute-terms", title: "Contributor Profit-Share Terms" },
    ],
  },
];
