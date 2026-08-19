"use client";

import React, { useState } from "react";
import { Badge } from "@/components/ui/badge";
import { Card } from "@/components/ui/card";
import {
  Sparkles,
  Database,
  Coins,
  Cpu,
  ShieldAlert,
  Minimize2,
  Lock,
  CheckCircle2,
  ChevronRight,
} from "lucide-react";

export const PIPELINE_STAGES = [
  {
    step: 1,
    id: "intent",
    engine: "ClassifierEngine",
    title: "Intent Classification",
    desc: "Analyzes the incoming prompt to categorize intent (REFACTOR, BUG_FIX, EXPLORATION), domain scope, and risk level before fetching code context.",
    icon: Sparkles,
    metrics: "Intent: REFACTOR · Confidence: 99.4%",
    badge: "Stage 01",
  },
  {
    step: 2,
    id: "session",
    engine: "SessionStore",
    title: "Session Tracking",
    desc: "Allocates a unique agent session in PostgreSQL to trace all accessed symbols, active locks, and historical query diffs.",
    icon: Database,
    metrics: "Session: #sess_99482 · DB: Postgres",
    badge: "Stage 02",
  },
  {
    step: 3,
    id: "budget",
    engine: "PlannerEngine",
    title: "Token Budgeting",
    desc: "Allocates the maximum token budget across disparate sources (e.g., 8k AST Symbols, 2k Git Diffs, 2k Reserve buffer).",
    icon: Coins,
    metrics: "Budget: 12,000 max tokens · Dynamic",
    badge: "Stage 03",
  },
  {
    step: 4,
    id: "execute",
    engine: "ExecutorEngine",
    title: "Parallel Execution",
    desc: "Fires concurrent asyncio queries across Tree-Sitter AST nodes, git blame metadata, and project dependency indices.",
    icon: Cpu,
    metrics: "Latency: 24ms · 4 Parallel Workers",
    badge: "Stage 04",
  },
  {
    step: 5,
    id: "lock",
    engine: "ConflictDetector",
    title: "Lock & Conflict Check",
    desc: "Cross-references accessed AST filepaths against active developer sessions. Emits early warnings if another agent is mutating the same symbol.",
    icon: ShieldAlert,
    metrics: "Active Locks: 0 Conflict · Clear",
    badge: "Stage 05",
  },
  {
    step: 6,
    id: "compress",
    engine: "RankerEngine",
    title: "Rank & Compress",
    desc: "Deduplicates syntax tree branches and semantic snippets down to the optimal representation without losing context.",
    icon: Minimize2,
    metrics: "Compression: 62% reduction · Lossless",
    badge: "Stage 06",
  },
  {
    step: 7,
    id: "rbac",
    engine: "PermissionEngine",
    title: "RBAC Permission Filter",
    desc: "Applies role-based access control rules, redacting unauthorized environment variables, proprietary keys, and restricted directories.",
    icon: Lock,
    metrics: "RBAC: Verified · Redacted: 0 secrets",
    badge: "Stage 07",
  },
];

export function PipelineScrubber() {
  const [activeStep, setActiveStep] = useState(1);
  const current = PIPELINE_STAGES[activeStep - 1];

  return (
    <div className="grid grid-cols-1 lg:grid-cols-12 gap-8 items-start">
      {/* Left Stepper List */}
      <div className="lg:col-span-5 flex flex-col gap-2">
        {PIPELINE_STAGES.map((stage) => {
          const isActive = stage.step === activeStep;
          const isDone = stage.step < activeStep;
          const Icon = stage.icon;

          return (
            <button
              key={stage.id}
              onClick={() => setActiveStep(stage.step)}
              className={`w-full text-left p-3.5 rounded-md border transition-all flex items-center justify-between cursor-pointer ${
                isActive
                  ? "bg-paper-raised border-signal shadow-xs"
                  : isDone
                  ? "bg-paper-raised/60 border-line text-ink-muted hover:border-line-strong"
                  : "bg-paper-sunken/40 border-transparent text-ink-muted hover:bg-paper-sunken"
              }`}
            >
              <div className="flex items-center gap-3">
                <div
                  className={`w-7 h-7 rounded-sm flex items-center justify-center font-mono text-xs font-bold ${
                    isActive
                      ? "bg-signal text-white"
                      : isDone
                      ? "bg-graph text-white"
                      : "bg-paper-sunken text-ink-faint border border-line"
                  }`}
                >
                  {isDone ? <CheckCircle2 className="w-4 h-4" /> : stage.step}
                </div>
                <div>
                  <div
                    className={`text-sm font-semibold ${
                      isActive ? "text-ink font-bold" : "text-ink-muted"
                    }`}
                  >
                    {stage.title}
                  </div>
                  <div className="font-mono text-[11px] text-ink-faint">
                    {stage.engine}
                  </div>
                </div>
              </div>
              <ChevronRight
                className={`w-4 h-4 transition-transform ${
                  isActive ? "text-signal translate-x-1" : "text-ink-faint"
                }`}
              />
            </button>
          );
        })}
      </div>

      {/* Right Stage Detail Panel */}
      <div className="lg:col-span-7">
        <Card className="p-8 bg-paper-raised border-line shadow-xs">
          <div className="flex items-center justify-between pb-6 border-b border-line mb-6">
            <div className="flex items-center gap-3">
              <div className="p-2.5 rounded-md bg-signal-dim text-signal">
                {React.createElement(current.icon, { className: "w-6 h-6" })}
              </div>
              <div>
                <Badge variant="signal">{current.badge}</Badge>
                <h3 className="text-xl font-bold text-ink mt-1 font-sans">
                  {current.title}
                </h3>
              </div>
            </div>
            <span className="font-mono text-xs text-signal-ink bg-signal-dim/80 px-2 py-1 rounded border border-signal/20">
              {current.engine}
            </span>
          </div>

          <p className="text-base text-ink-muted leading-relaxed mb-8">
            {current.desc}
          </p>

          <div className="p-4 rounded-md bg-paper-sunken border border-line font-mono text-xs text-ink flex items-center justify-between">
            <span className="text-ink-muted">Telemetry & Telemetry:</span>
            <span className="font-semibold text-graph">{current.metrics}</span>
          </div>

          <div className="mt-8 flex items-center justify-between pt-6 border-t border-line text-xs font-mono text-ink-faint">
            <span>Stage {activeStep} of 7 in Context Gateway Pipeline</span>
            <div className="flex gap-2">
              <button
                onClick={() => setActiveStep((prev) => Math.max(1, prev - 1))}
                disabled={activeStep === 1}
                className="px-2.5 py-1 rounded border border-line hover:border-line-strong disabled:opacity-30 cursor-pointer"
              >
                Previous
              </button>
              <button
                onClick={() => setActiveStep((prev) => Math.min(7, prev + 1))}
                disabled={activeStep === 7}
                className="px-2.5 py-1 rounded bg-signal text-white hover:bg-signal-ink disabled:opacity-30 cursor-pointer"
              >
                Next Stage
              </button>
            </div>
          </div>
        </Card>
      </div>
    </div>
  );
}
