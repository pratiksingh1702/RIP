import React from "react";
import Link from "next/link";
import { Eyebrow } from "@/components/shared/Eyebrow";
import { SectionWrapper } from "@/components/shared/SectionWrapper";
import { Button } from "@/components/ui/button";
import { Card } from "@/components/ui/card";
import { Badge } from "@/components/ui/badge";
import { ASTGraph } from "@/components/landing/ASTGraph";
import { PipelineScrubber } from "@/components/landing/PipelineScrubber";
import { InteractiveTerminal } from "@/components/landing/InteractiveTerminal";
import { QuickInstallBox } from "@/components/landing/QuickInstallBox";
import {
  Code2,
  Cpu,
  ShieldAlert,
  GitMerge,
  ArrowRight,
  Terminal,
  Layers,
  Sparkles,
  GitPullRequest,
  CheckCircle2,
  Database,
  Search,
  Zap,
  Globe,
  Lock,
  Boxes,
  Github,
  Trophy,
  BookOpen,
} from "lucide-react";

export default function HomePage() {
  const platformFeatures = [
    {
      title: "Knowledge Graph",
      desc: "Every file, class, function, and widget becomes a node. Calls, imports, and inheritance become typed edges in Neo4j and SQLite.",
      icon: Boxes,
      tag: "trace · impact · dependencies",
    },
    {
      title: "Semantic Search",
      desc: "Qdrant vector search finds code by what it does, not what it's named. Hybrid-ranked against the AST graph for surgical precision.",
      icon: Search,
      tag: "vector + lexical + graph rerank",
    },
    {
      title: "Agent-Native MCP",
      desc: "Ships as a Model Context Protocol server. Claude Code, Cursor, and Windsurf call rip_trace instead of reading files blind.",
      icon: Zap,
      tag: "MCP stdio · Context Gateway",
    },
    {
      title: "Impact Analysis",
      desc: "Before you touch a symbol, know exactly what breaks across downstream services. Risk-scored blast radius before you commit.",
      icon: ShieldAlert,
      tag: "blast-radius before you commit",
    },
    {
      title: "Six Languages",
      desc: "Python, TypeScript, Java, Go, Rust, and Dart/Flutter — parsed with Tree-Sitter into the exact same unified query schema.",
      icon: Code2,
      tag: "tree-sitter parsed syntax",
    },
    {
      title: "Local-First & Offline",
      desc: "Neo4j, Qdrant, and Postgres on your machine or private VPC. Works 100% offline with zero cloud telemetry.",
      icon: Database,
      tag: "zero Docker by default",
    },
  ];

  const communityWays = [
    {
      title: "Add a language parser",
      desc: "Tree-sitter grammars exist for 100+ languages. C#, Kotlin, Swift, and Ruby parser modules are open for contribution.",
      tag: "good first PR · core/parser/",
    },
    {
      title: "Improve the ranker",
      desc: "The Context Gateway's relevance scoring weights are transparent. Help optimize semantic signal ranking.",
      tag: "help wanted · gateway/core/ranker/",
    },
    {
      title: "Test on messy repos",
      desc: "Index complex real-world projects and report AST edge-cases. The most valuable signal comes from real codebases.",
      tag: "report issues · no code needed",
    },
    {
      title: "Write docs & guides",
      desc: "Help write walkthroughs, quickstart guides, and integration tutorials for IDEs and agent platforms.",
      tag: "content/docs/ · easy setup",
    },
    {
      title: "Build client plugins",
      desc: "The REST API and MCP server are stable contracts. Build JetBrains plugins, Zed extensions, or Obsidian tools.",
      tag: "server/ · mcp/ · stable APIs",
    },
    {
      title: "Run benchmarks",
      desc: "Benchmark token savings, AST query latency, and accuracy vs naive vector RAG across open-source codebases.",
      tag: "benchmarks · community credit",
    },
  ];

  return (
    <div className="pt-20 pb-16 font-sans">
      {/* ============ HERO SECTION ============ */}
      <SectionWrapper className="pt-10 md:pt-16 pb-16">
        <div className="grid grid-cols-1 lg:grid-cols-12 gap-10 items-center">
          <div className="lg:col-span-7 flex flex-col items-start">
            <Eyebrow tag="v1.0 · zero Docker by default" label="Repository Intelligence Platform" />
            <h1 className="font-serif text-4xl sm:text-5xl md:text-6xl lg:text-7xl text-ink font-normal tracking-tight leading-[1.04] mb-6">
              Your codebase, <br />
              <span className="text-signal font-medium">as a graph</span> you and your agents can actually query.
            </h1>
            <p className="text-base sm:text-lg text-ink-muted leading-relaxed max-w-xl mb-6">
              RIP turns any repository into a queryable knowledge graph with Tree-Sitter. Trace call chains, analyze blast radius before modifying code, and feed AI coding agents the exact context they need. Works <b className="text-ink font-semibold">100% offline</b> with <b className="text-ink font-semibold">zero Docker required</b>.
            </p>

            {/* Quick Install Bar */}
            <div className="mb-6 w-full">
              <QuickInstallBox />
            </div>

            <div className="flex flex-wrap items-center gap-3">
              <Link href="/docs/quickstart">
                <Button size="lg" variant="primary" className="gap-2">
                  <Sparkles className="w-4 h-4" />
                  <span>Get Started in 60s</span>
                  <ArrowRight className="w-4 h-4" />
                </Button>
              </Link>
              <Link href="/playground">
                <Button size="lg" variant="secondary" className="gap-2">
                  <Terminal className="w-4 h-4 text-signal" />
                  <span>Try the Simulator</span>
                </Button>
              </Link>
            </div>

            <div className="mt-8 flex flex-wrap items-center gap-4 text-xs font-mono text-ink-faint">
              <span className="flex items-center gap-1.5">
                <span className="w-2 h-2 rounded-full bg-graph" />
                6 Languages Parsed
              </span>
              <span>•</span>
              <span>MCP Native</span>
              <span>•</span>
              <span>Local-First · Zero Cloud</span>
              <span>•</span>
              <span>MIT Licensed</span>
            </div>
          </div>

          {/* AST 3D Graph Hero Visual */}
          <div className="lg:col-span-5 h-full flex items-center justify-center">
            <div className="w-full h-full bg-paper-raised border border-line-strong rounded-lg overflow-hidden shadow-xs relative">
              <ASTGraph />
            </div>
          </div>
        </div>
      </SectionWrapper>

      {/* ============ 01 — THREE STEPS FROM ZERO ============ */}
      <SectionWrapper id="get-started">
        <div className="mb-10">
          <Eyebrow tag="01 · get-started" label="Three Steps from Zero" />
          <h2 className="text-2xl sm:text-3xl md:text-4xl font-bold text-ink tracking-tight mb-2">
            No complex setup. No mandatory Docker.
          </h2>
          <p className="text-sm sm:text-base text-ink-muted max-w-xl">
            Get your repository indexed and queryable directly in your terminal in under a minute.
          </p>
        </div>

        <div className="grid grid-cols-1 md:grid-cols-3 gap-6 mb-8">
          <Card className="p-6 bg-paper-raised border-line flex flex-col justify-between">
            <div>
              <div className="w-7 h-7 rounded-sm bg-signal-dim text-signal font-mono font-bold text-xs flex items-center justify-center mb-4">
                1
              </div>
              <h3 className="font-bold text-base text-ink mb-1">Install RIP</h3>
              <p className="text-xs text-ink-muted leading-relaxed mb-4">
                Install via Python pip in a single command:
              </p>
              <div className="p-2.5 rounded bg-paper-sunken border border-line font-mono text-[11px] text-ink font-semibold mb-3 overflow-x-auto">
                pip install repo-intelligence
              </div>
            </div>
            <span className="font-mono text-[10px] text-ink-faint">Python 3.11+ required</span>
          </Card>

          <Card className="p-6 bg-paper-raised border-line flex flex-col justify-between">
            <div>
              <div className="w-7 h-7 rounded-sm bg-signal-dim text-signal font-mono font-bold text-xs flex items-center justify-center mb-4">
                2
              </div>
              <h3 className="font-bold text-base text-ink mb-1">Initialize Repository</h3>
              <p className="text-xs text-ink-muted leading-relaxed mb-4">
                Navigate to any repository and run init:
              </p>
              <div className="p-2.5 rounded bg-paper-sunken border border-line font-mono text-[11px] text-ink font-semibold mb-3 overflow-x-auto">
                repo init .
              </div>
            </div>
            <span className="font-mono text-[10px] text-ink-faint">Zero config · No setup</span>
          </Card>

          <Card className="p-6 bg-paper-raised border-line flex flex-col justify-between">
            <div>
              <div className="w-7 h-7 rounded-sm bg-signal-dim text-signal font-mono font-bold text-xs flex items-center justify-center mb-4">
                3
              </div>
              <h3 className="font-bold text-base text-ink mb-1">Index & Trace</h3>
              <p className="text-xs text-ink-muted leading-relaxed mb-4">
                Parse syntax trees and start tracing dependencies:
              </p>
              <div className="p-2.5 rounded bg-paper-sunken border border-line font-mono text-[11px] text-ink font-semibold mb-3 overflow-x-auto">
                repo index .
              </div>
            </div>
            <span className="font-mono text-[10px] text-ink-faint">Local-first by default</span>
          </Card>
        </div>

        {/* 3 Runtime Modes */}
        <div className="grid grid-cols-1 sm:grid-cols-3 border border-line rounded-lg overflow-hidden bg-paper-raised">
          <div className="p-4 border-b sm:border-b-0 sm:border-r border-line">
            <span className="font-mono text-xs text-signal font-bold block mb-1">LOCAL MODE</span>
            <h4 className="text-xs font-bold text-ink mb-0.5">100% Offline</h4>
            <p className="text-[11px] text-ink-muted leading-relaxed">
              Zero Docker, no external servers or internet required. Embedded SQLite AST graph.
            </p>
          </div>

          <div className="p-4 border-b sm:border-b-0 sm:border-r border-line">
            <span className="font-mono text-xs text-graph font-bold block mb-1">AUTO MODE</span>
            <h4 className="text-xs font-bold text-ink mb-0.5">Hybrid Probing</h4>
            <p className="text-[11px] text-ink-muted leading-relaxed">
              Detects local Neo4j, Qdrant, and Postgres on port 5433 automatically if running.
            </p>
          </div>

          <div className="p-4">
            <span className="font-mono text-xs text-flag font-bold block mb-1">SERVER MODE</span>
            <h4 className="text-xs font-bold text-ink mb-0.5">Team & Agent APIs</h4>
            <p className="text-[11px] text-ink-muted leading-relaxed">
              Exposes full REST API, WebSocket event streams, Context Gateway, and Flutter APK.
            </p>
          </div>
        </div>
      </SectionWrapper>

      {/* ============ 02 — WHAT IT DOES ============ */}
      <SectionWrapper id="what">
        <div className="mb-12">
          <Eyebrow tag="02 · platform" label="Understanding Engine" />
          <h2 className="text-2xl sm:text-3xl md:text-4xl font-bold text-ink tracking-tight mb-3">
            Not a chatbot wrapper. An understanding engine.
          </h2>
          <p className="text-ink-muted text-sm sm:text-base max-w-2xl leading-relaxed">
            Every query is answered from a real syntax graph traversal or vector search — not an LLM guessing at file contents. The model only narrates what the graph already proved.
          </p>
        </div>

        <div className="grid grid-cols-1 md:grid-cols-2 lg:grid-cols-3 gap-6">
          {platformFeatures.map((feat) => {
            const Icon = feat.icon;
            return (
              <Card key={feat.title} className="flex flex-col justify-between h-full bg-paper-raised p-6">
                <div>
                  <div className="p-2.5 rounded bg-signal-dim text-signal w-fit mb-4">
                    <Icon className="w-5 h-5" />
                  </div>
                  <h3 className="text-base font-bold text-ink mb-2">{feat.title}</h3>
                  <p className="text-xs sm:text-sm text-ink-muted leading-relaxed">
                    {feat.desc}
                  </p>
                </div>
                <span className="font-mono text-[10px] text-ink-faint mt-4 block">
                  {feat.tag}
                </span>
              </Card>
            );
          })}
        </div>
      </SectionWrapper>

      {/* ============ 03 — INTERACTIVE TERMINAL DEMO ============ */}
      <SectionWrapper id="demo">
        <div className="mb-10">
          <Eyebrow tag="03 · terminal-demo" label="CLI & Remote Git Indexing" />
          <h2 className="text-2xl sm:text-3xl md:text-4xl font-bold text-ink tracking-tight mb-2">
            Clone, isolate, index, and ask
          </h2>
          <p className="text-sm sm:text-base text-ink-muted max-w-xl">
            Watch real commands execute. Remote Git indexing allows cloning any GitHub repository and indexing only the subfolder (like <code className="bg-paper-sunken px-1 rounded font-mono">lib</code>) that matters.
          </p>
        </div>

        <InteractiveTerminal />
      </SectionWrapper>

      {/* ============ 04 — SCALE & STATS ============ */}
      <SectionWrapper id="stats">
        <div className="mb-10">
          <Eyebrow tag="04 · at-scale" label="Performance & Scale" />
          <h2 className="text-2xl sm:text-3xl md:text-4xl font-bold text-ink tracking-tight mb-2">
            Built for codebases that have outgrown grep
          </h2>
        </div>

        <div className="grid grid-cols-2 lg:grid-cols-4 gap-4 mb-8">
          <Card className="p-6 bg-paper-raised border-line text-left">
            <div className="font-mono text-3xl sm:text-4xl font-bold text-signal mb-1">
              60<span className="text-graph">×</span>
            </div>
            <div className="font-mono text-xs text-ink-muted">
              token reduction vs raw file context
            </div>
          </Card>

          <Card className="p-6 bg-paper-raised border-line text-left">
            <div className="font-mono text-3xl sm:text-4xl font-bold text-signal mb-1">
              6
            </div>
            <div className="font-mono text-xs text-ink-muted">
              languages parsed with Tree-Sitter
            </div>
          </Card>

          <Card className="p-6 bg-paper-raised border-line text-left">
            <div className="font-mono text-3xl sm:text-4xl font-bold text-signal mb-1">
              10k<span className="text-graph">+</span>
            </div>
            <div className="font-mono text-xs text-ink-muted">
              entities indexed in &lt;60s on real repos
            </div>
          </Card>

          <Card className="p-6 bg-paper-raised border-line text-left">
            <div className="font-mono text-3xl sm:text-4xl font-bold text-signal mb-1">
              4
            </div>
            <div className="font-mono text-xs text-ink-muted">
              interfaces: CLI · API · MCP · Mobile
            </div>
          </Card>
        </div>

        {/* 4-Stage Flow Strip */}
        <div className="grid grid-cols-1 sm:grid-cols-2 lg:grid-cols-4 border border-line rounded-lg overflow-hidden bg-paper-raised">
          <div className="p-4 border-b lg:border-b-0 lg:border-r border-line">
            <span className="font-mono text-xs text-signal font-bold block mb-1">01 · PARSE</span>
            <h4 className="text-xs font-bold text-ink mb-0.5">Exact Syntax Trees</h4>
            <p className="text-[11px] text-ink-muted leading-relaxed">
              Tree-Sitter builds an exact AST per file without regex heuristics.
            </p>
          </div>

          <div className="p-4 border-b sm:border-b-0 lg:border-r border-line">
            <span className="font-mono text-xs text-signal font-bold block mb-1">02 · GRAPH</span>
            <h4 className="text-xs font-bold text-ink mb-0.5">Call & Import Edges</h4>
            <p className="text-[11px] text-ink-muted leading-relaxed">
              Entities land in Neo4j/Postgres as typed nodes and caller-callee edges.
            </p>
          </div>

          <div className="p-4 border-b sm:border-b-0 lg:border-r border-line">
            <span className="font-mono text-xs text-signal font-bold block mb-1">03 · EMBED</span>
            <h4 className="text-xs font-bold text-ink mb-0.5">Semantic Vectors</h4>
            <p className="text-[11px] text-ink-muted leading-relaxed">
              Function bodies are vectorized in Qdrant for semantic search retrieval.
            </p>
          </div>

          <div className="p-4">
            <span className="font-mono text-xs text-signal font-bold block mb-1">04 · QUERY</span>
            <h4 className="text-xs font-bold text-ink mb-0.5">Unified Context</h4>
            <p className="text-[11px] text-ink-muted leading-relaxed">
              CLI, REST, MCP, and mobile receive the exact same proven answers.
            </p>
          </div>
        </div>
      </SectionWrapper>

      {/* ============ 05 — 7-STAGE CONTEXT GATEWAY ============ */}
      <SectionWrapper id="gateway">
        <div className="mb-10">
          <Eyebrow tag="05 · context-gateway" label="The 7-Stage Pipeline" />
          <h2 className="text-2xl sm:text-3xl md:text-4xl font-bold text-ink tracking-tight mb-2">
            Every agent query is classified, budgeted, and verified
          </h2>
          <p className="text-ink-muted text-sm sm:text-base max-w-2xl">
            Instead of raw vector dumps, the Context Gateway guarantees strict token budgeting, session concurrency locks, and role-based data redaction.
          </p>
        </div>

        <PipelineScrubber />
      </SectionWrapper>

      {/* ============ 06 — OPEN SOURCE & REVENUE SHARE ============ */}
      <SectionWrapper id="community">
        <div className="mb-10">
          <Eyebrow tag="06 · open-source" label="Community & Contribution" />
          <h2 className="text-2xl sm:text-3xl md:text-4xl font-bold text-ink tracking-tight mb-2">
            Built in the open. Rewarding every merged PR.
          </h2>
          <p className="text-ink-muted text-sm sm:text-base max-w-2xl leading-relaxed">
            RIP is MIT-licensed with no closed roadmap. We allocate up to 50% of platform net operating profits directly back to open-source contributors based on database-tracked merged pull requests.
          </p>
        </div>

        <div className="grid grid-cols-1 md:grid-cols-2 lg:grid-cols-3 gap-4 mb-12">
          {communityWays.map((item) => (
            <Card key={item.title} className="p-5 bg-paper-raised border-line flex flex-col justify-between">
              <div>
                <h3 className="text-sm font-bold text-ink mb-1.5">{item.title}</h3>
                <p className="text-xs text-ink-muted leading-relaxed">{item.desc}</p>
              </div>
              <span className="font-mono text-[10px] text-signal font-semibold mt-3 block">
                {item.tag}
              </span>
            </Card>
          ))}
        </div>

        {/* 3-Step Contribution Flow */}
        <div className="bg-paper-raised border border-line-strong rounded-lg p-6 sm:p-8 shadow-xs">
          <div className="grid grid-cols-1 md:grid-cols-3 gap-6 items-center">
            <div className="flex items-start gap-3">
              <div className="w-8 h-8 rounded-sm bg-signal-dim text-signal font-mono font-bold text-xs flex items-center justify-center shrink-0">
                01
              </div>
              <div>
                <h4 className="font-bold text-sm text-ink mb-1">Fork & Clone</h4>
                <p className="text-xs text-ink-muted leading-relaxed">
                  Standard GitHub workflow. Clone repo and install dependencies in minutes.
                </p>
              </div>
            </div>

            <div className="flex items-start gap-3">
              <div className="w-8 h-8 rounded-sm bg-signal-dim text-signal font-mono font-bold text-xs flex items-center justify-center shrink-0">
                02
              </div>
              <div>
                <h4 className="font-bold text-sm text-ink mb-1">Pick an Issue</h4>
                <p className="text-xs text-ink-muted leading-relaxed">
                  Look for <code className="font-mono bg-paper-sunken px-1 rounded">good first issue</code> or <code className="font-mono bg-paper-sunken px-1 rounded">help wanted</code> tags.
                </p>
              </div>
            </div>

            <div className="flex items-start gap-3">
              <div className="w-8 h-8 rounded-sm bg-signal-dim text-signal font-mono font-bold text-xs flex items-center justify-center shrink-0">
                03
              </div>
              <div>
                <h4 className="font-bold text-sm text-ink mb-1">Open a PR & Earn</h4>
                <p className="text-xs text-ink-muted leading-relaxed">
                  Merged PRs are logged automatically via webhook into the profit-share ledger.
                </p>
              </div>
            </div>
          </div>

          <div className="mt-8 pt-6 border-t border-line flex flex-wrap items-center justify-between gap-4">
            <div className="flex items-center gap-3">
              <Trophy className="w-5 h-5 text-signal" />
              <span className="text-xs font-semibold text-ink">
                Ready to earn points on the live ledger?
              </span>
            </div>

            <div className="flex items-center gap-3">
              <Link href="/contribute">
                <Button size="sm" variant="primary" className="gap-1.5 font-medium">
                  <span>Explore Profit-Share Program</span>
                  <ArrowRight className="w-3.5 h-3.5" />
                </Button>
              </Link>
              <Link href="/contribute/leaderboard">
                <Button size="sm" variant="secondary" className="font-mono text-xs">
                  View Public Ledger
                </Button>
              </Link>
            </div>
          </div>
        </div>
      </SectionWrapper>
    </div>
  );
}
