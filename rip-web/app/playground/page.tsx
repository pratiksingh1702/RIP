"use client";

import React, { useState } from "react";
import confetti from "canvas-confetti";
import { Eyebrow } from "@/components/shared/Eyebrow";
import { SectionWrapper } from "@/components/shared/SectionWrapper";
import { Button } from "@/components/ui/button";
import { Card } from "@/components/ui/card";
import { Badge } from "@/components/ui/badge";
import { PIPELINE_STAGES } from "@/components/landing/PipelineScrubber";
import {
  Play,
  RotateCcw,
  Sparkles,
  CheckCircle2,
  Loader2,
  Info,
  Layers,
  Terminal,
} from "lucide-react";

export default function PlaygroundPage() {
  const [prompt, setPrompt] = useState(
    "Refactor the authentication middleware in server/app.py to use JWT token verification and prevent race condition locks."
  );
  const [tokenBudget, setTokenBudget] = useState(12000);
  const [selectedModel, setSelectedModel] = useState("claude-3-5-sonnet");
  const [runningStep, setRunningStep] = useState<number | null>(null);
  const [completedSteps, setCompletedSteps] = useState<number[]>([]);
  const [isExecuting, setIsExecuting] = useState(false);

  const presets = [
    {
      label: "Refactor Auth Middleware",
      intent: "REFACTOR",
      prompt:
        "Refactor the authentication middleware in server/app.py to use JWT token verification and prevent race condition locks.",
    },
    {
      label: "Fix WebSocket Disconnect Bug",
      intent: "BUG_FIX",
      prompt:
        "Investigate and fix the WebSocket disconnect loop in server/routers/ws.py during high-concurrency client reconnects.",
    },
    {
      label: "Explore Call Graph Architecture",
      intent: "EXPLORATION",
      prompt:
        "Map the complete AST call graph between ClassifierEngine, SessionStore, and PlannerEngine in gateway/core.",
    },
    {
      label: "Audit RBAC Token Security",
      intent: "SECURITY_AUDIT",
      prompt:
        "Verify that PermissionEngine properly redacts environment secrets and private keys from the final prompt payload.",
    },
  ];

  const handleRunSimulation = () => {
    setIsExecuting(true);
    setCompletedSteps([]);
    setRunningStep(1);

    const steps = [1, 2, 3, 4, 5, 6, 7];
    steps.forEach((step, idx) => {
      setTimeout(() => {
        setRunningStep(step);
        setCompletedSteps((prev) => [...prev, step]);

        if (step === 7) {
          setIsExecuting(false);
          setRunningStep(null);
          // Restrained single celebratory burst
          confetti({
            particleCount: 40,
            spread: 60,
            origin: { y: 0.8 },
            colors: ["#3452FF", "#0F9B8E", "#DCE3FF"],
          });
        }
      }, (idx + 1) * 380);
    });
  };

  const handleReset = () => {
    setIsExecuting(false);
    setRunningStep(null);
    setCompletedSteps([]);
  };

  return (
    <div className="pt-24 pb-20 font-sans">
      <SectionWrapper>
        <div className="flex flex-col md:flex-row md:items-end justify-between gap-4 mb-8">
          <div>
            <Eyebrow tag="playground · simulator" label="Interactive Context Gateway Simulator" />
            <h1 className="font-serif text-3xl sm:text-4xl md:text-5xl text-ink font-normal tracking-tight">
              Context Gateway Simulator
            </h1>
            <p className="text-sm sm:text-base text-ink-muted mt-2 max-w-2xl">
              Simulate the 7-stage arbitration process. Submit a prompt and observe how the gateway classifies intent, budgets tokens, checks AST locks, and redacts secrets.
            </p>
          </div>

          <div className="flex items-center gap-2 bg-paper-sunken border border-line px-3 py-1.5 rounded-sm">
            <Info className="w-3.5 h-3.5 text-flag" />
            <span className="font-mono text-xs text-ink-muted">
              Mode: <span className="font-semibold text-ink">Deterministic Client Simulation</span>
            </span>
          </div>
        </div>

        <div className="grid grid-cols-1 lg:grid-cols-12 gap-8 items-start">
          {/* LEFT PANEL: PROMPT & CONTROLS */}
          <div className="lg:col-span-5 space-y-6">
            <Card className="p-6 bg-paper-raised border-line">
              <div className="flex items-center justify-between mb-4">
                <h3 className="font-bold text-sm text-ink flex items-center gap-2">
                  <Terminal className="w-4 h-4 text-signal" />
                  <span>Agent Prompt Input</span>
                </h3>
                <Badge variant="signal">Input</Badge>
              </div>

              <textarea
                value={prompt}
                onChange={(e) => setPrompt(e.target.value)}
                rows={4}
                className="w-full p-3 rounded-md bg-paper-sunken border border-line focus:border-signal text-ink font-sans text-xs sm:text-sm resize-none focus:outline-none transition-colors"
                placeholder="Enter an agentic programming task prompt..."
              />

              {/* Presets */}
              <div className="mt-4">
                <label className="block text-[11px] font-mono text-ink-faint uppercase tracking-wider mb-2">
                  // Sample Task Presets
                </label>
                <div className="grid grid-cols-1 gap-1.5">
                  {presets.map((preset) => (
                    <button
                      key={preset.label}
                      onClick={() => setPrompt(preset.prompt)}
                      className="text-left px-2.5 py-1.5 rounded-sm bg-paper-sunken/60 hover:bg-paper-sunken border border-line text-xs text-ink-muted hover:text-ink font-sans transition-colors flex items-center justify-between"
                    >
                      <span>{preset.label}</span>
                      <span className="font-mono text-[10px] text-signal font-semibold">
                        {preset.intent}
                      </span>
                    </button>
                  ))}
                </div>
              </div>

              {/* Model & Budget Sliders */}
              <div className="mt-6 pt-6 border-t border-line space-y-4">
                <div>
                  <label className="flex justify-between text-xs font-mono text-ink-muted mb-2">
                    <span>Target Model</span>
                  </label>
                  <select
                    value={selectedModel}
                    onChange={(e) => setSelectedModel(e.target.value)}
                    className="w-full p-2 rounded-sm bg-paper-sunken border border-line text-xs font-mono text-ink focus:outline-none"
                  >
                    <option value="claude-3-5-sonnet">Claude 3.5 Sonnet (200k)</option>
                    <option value="gpt-4o">GPT-4o (128k)</option>
                    <option value="deepseek-r1">DeepSeek R1 (64k)</option>
                    <option value="local-llama-3">Local Llama 3.3 (8k)</option>
                  </select>
                </div>

                <div>
                  <label className="flex justify-between text-xs font-mono text-ink-muted mb-2">
                    <span>Token Ceiling Budget</span>
                    <span className="text-signal font-bold">{tokenBudget.toLocaleString()} tokens</span>
                  </label>
                  <input
                    type="range"
                    min="2000"
                    max="32000"
                    step="1000"
                    value={tokenBudget}
                    onChange={(e) => setTokenBudget(Number(e.target.value))}
                    className="w-full accent-signal cursor-pointer"
                  />
                </div>
              </div>

              {/* Action Buttons */}
              <div className="mt-6 pt-4 border-t border-line flex gap-3">
                <Button
                  onClick={handleRunSimulation}
                  disabled={isExecuting}
                  className="flex-1 gap-2"
                >
                  {isExecuting ? (
                    <>
                      <Loader2 className="w-4 h-4 animate-spin" />
                      <span>Simulating Pipeline...</span>
                    </>
                  ) : (
                    <>
                      <Play className="w-4 h-4 fill-current" />
                      <span>Execute Gateway</span>
                    </>
                  )}
                </Button>

                <Button variant="secondary" onClick={handleReset} disabled={isExecuting}>
                  <RotateCcw className="w-4 h-4" />
                </Button>
              </div>
            </Card>
          </div>

          {/* RIGHT PANEL: 7-STAGE PIPELINE SIMULATION */}
          <div className="lg:col-span-7">
            <Card className="p-6 bg-paper-raised border-line">
              <div className="flex items-center justify-between pb-4 border-b border-line mb-6">
                <h3 className="font-bold text-sm text-ink flex items-center gap-2">
                  <Layers className="w-4 h-4 text-signal" />
                  <span>Pipeline Execution Stepper</span>
                </h3>
                <div className="flex items-center gap-2 font-mono text-xs">
                  <span className="text-ink-faint">Status:</span>
                  {isExecuting ? (
                    <span className="text-signal font-semibold flex items-center gap-1">
                      <Loader2 className="w-3 h-3 animate-spin" /> Running Stage {runningStep}
                    </span>
                  ) : completedSteps.length === 7 ? (
                    <span className="text-graph font-semibold flex items-center gap-1">
                      <CheckCircle2 className="w-3 h-3" /> Context Verified
                    </span>
                  ) : (
                    <span className="text-ink-muted">Idle</span>
                  )}
                </div>
              </div>

              {/* Stepper items */}
              <div className="space-y-3">
                {PIPELINE_STAGES.map((stage) => {
                  const isDone = completedSteps.includes(stage.step);
                  const isCurrent = runningStep === stage.step;

                  return (
                    <div
                      key={stage.id}
                      className={`p-3.5 rounded-md border transition-all ${
                        isCurrent
                          ? "bg-signal-dim/40 border-signal shadow-xs"
                          : isDone
                          ? "bg-paper-raised border-graph/40"
                          : "bg-paper-sunken/40 border-transparent opacity-60"
                      }`}
                    >
                      <div className="flex items-center justify-between">
                        <div className="flex items-center gap-3">
                          <div
                            className={`w-6 h-6 rounded-sm flex items-center justify-center font-mono text-xs font-bold ${
                              isDone
                                ? "bg-graph text-white"
                                : isCurrent
                                ? "bg-signal text-white"
                                : "bg-paper-sunken text-ink-faint border border-line"
                            }`}
                          >
                            {isDone ? (
                              <CheckCircle2 className="w-3.5 h-3.5" />
                            ) : isCurrent ? (
                              <Loader2 className="w-3.5 h-3.5 animate-spin" />
                            ) : (
                              stage.step
                            )}
                          </div>
                          <div>
                            <span className="text-xs font-bold text-ink font-sans">
                              {stage.title}
                            </span>
                            <span className="ml-2 font-mono text-[10px] text-ink-faint">
                              ({stage.engine})
                            </span>
                          </div>
                        </div>

                        {isDone && (
                          <span className="font-mono text-[10px] text-graph font-medium bg-graph-dim px-2 py-0.5 rounded">
                            {stage.metrics}
                          </span>
                        )}
                      </div>

                      {isCurrent && (
                        <p className="mt-2 text-xs text-ink-muted pl-9 leading-relaxed">
                          {stage.desc}
                        </p>
                      )}
                    </div>
                  );
                })}
              </div>

              {completedSteps.length === 7 && (
                <div className="mt-6 p-4 rounded-md bg-paper-sunken border border-line">
                  <div className="flex items-center justify-between text-xs font-mono mb-2">
                    <span className="font-bold text-ink">Simulated Output Payload:</span>
                    <span className="text-graph font-semibold">200 OK · Ready for LLM</span>
                  </div>
                  <pre className="text-[11px] font-mono text-ink-muted bg-paper-raised p-3 rounded border border-line overflow-x-auto">
{`{
  "status": "success",
  "intent": "REFACTOR",
  "token_budget": ${tokenBudget},
  "tokens_used": 7420,
  "nodes_indexed": 38,
  "locks_cleared": true,
  "redacted_secrets": 0
}`}
                  </pre>
                </div>
              )}
            </Card>
          </div>
        </div>
      </SectionWrapper>
    </div>
  );
}
