"use client";

import React, { useState, useEffect } from "react";
import { Terminal } from "lucide-react";

interface ScriptLine {
  type: "cmd" | "out";
  text: string;
  isAccent?: boolean;
  isOk?: boolean;
}

const DEMO_SCRIPTS: Record<string, ScriptLine[]> = {
  "git-index": [
    { type: "cmd", text: "repo git-index https://github.com/pratiksingh1702/flutter_music_app.git --subdir lib" },
    { type: "out", text: "✓ Cloned repository into .repo-intel/remote-repos/flutter_music_app", isOk: true },
    { type: "out", text: "✓ Initialized project root at flutter_music_app/lib", isOk: true },
    { type: "out", text: "✓ .gitignore respected — Android, iOS & build scaffolding skipped", isOk: true },
    { type: "out", text: "✓ Parsed 84 Dart files with Tree-Sitter in 420ms", isOk: true },
    { type: "out", text: "✓ Knowledge Graph ready — 1,240 symbols & 4,890 call edges indexed", isAccent: true },
  ],
  "impact": [
    { type: "cmd", text: "repo impact PaymentService.charge" },
    { type: "out", text: "Analyzing call graph blast-radius for symbol: PaymentService.charge..." },
    { type: "out", text: "⚠ Risk Level: HIGH · 4 Downstream Services Affected", isAccent: true },
    { type: "out", text: "  → CheckoutController.processOrder (lines 45-88)" },
    { type: "out", text: "  → InvoiceWorker.generateReceipt (lines 12-30)" },
    { type: "out", text: "  → RefundHandler.executeRefund (lines 102-140)" },
    { type: "out", text: "  → WebhookDispatcher.notifyPaymentComplete (lines 20-55)" },
    { type: "out", text: "✓ 0 LLM tokens consumed · Resolved purely via AST graph traversal", isOk: true },
  ],
  "explain": [
    { type: "cmd", text: "repo explain \"HttpClient.withRetry\" --no-llm" },
    { type: "out", text: "Resolving symbol definition & references across repository..." },
    { type: "out", text: "HttpClient.withRetry → Exponential backoff, max 3 retry attempts", isAccent: true },
    { type: "out", text: "  Called by: StripeAdapter.charge, EmailService.send" },
    { type: "out", text: "  Inherits: BaseHttpClient.execute" },
    { type: "out", text: "✓ Pattern matched across 2 call sites · Graph traversal: 14ms", isOk: true },
  ],
};

export function InteractiveTerminal() {
  const [activeTab, setActiveTab] = useState<"git-index" | "impact" | "explain">("git-index");
  const [displayedLines, setDisplayedLines] = useState<ScriptLine[]>([]);
  const [isTyping, setIsTyping] = useState(false);

  useEffect(() => {
    let isCancelled = false;
    const script = DEMO_SCRIPTS[activeTab] || [];
    setDisplayedLines([]);
    setIsTyping(true);

    let currentIdx = 0;
    const interval = setInterval(() => {
      if (isCancelled) return;
      if (currentIdx < script.length) {
        const nextLine = script[currentIdx];
        if (nextLine) {
          setDisplayedLines((prev) => [...prev, nextLine]);
        }
        currentIdx++;
      } else {
        setIsTyping(false);
        clearInterval(interval);
      }
    }, 320);

    return () => {
      isCancelled = true;
      clearInterval(interval);
    };
  }, [activeTab]);

  return (
    <div className="rounded-lg border border-line-strong bg-paper-sunken shadow-md overflow-hidden font-mono text-xs">
      {/* Terminal Bar */}
      <div className="flex items-center justify-between px-4 py-2.5 bg-paper-sunken border-b border-line">
        <div className="flex items-center gap-2">
          <div className="w-2.5 h-2.5 rounded-full bg-flag/80" />
          <div className="w-2.5 h-2.5 rounded-full bg-flag-dim border border-flag/40" />
          <div className="w-2.5 h-2.5 rounded-full bg-graph/80" />
          <span className="ml-2 text-ink-faint text-[11px]">rip-cli · session terminal</span>
        </div>

        {/* Tab Selectors */}
        <div className="flex items-center gap-1">
          <button
            onClick={() => setActiveTab("git-index")}
            className={`px-2.5 py-1 rounded text-[11px] transition-colors cursor-pointer ${
              activeTab === "git-index"
                ? "bg-paper-raised text-signal font-bold shadow-xs border border-line"
                : "text-ink-muted hover:text-ink"
            }`}
          >
            git-index
          </button>
          <button
            onClick={() => setActiveTab("impact")}
            className={`px-2.5 py-1 rounded text-[11px] transition-colors cursor-pointer ${
              activeTab === "impact"
                ? "bg-paper-raised text-signal font-bold shadow-xs border border-line"
                : "text-ink-muted hover:text-ink"
            }`}
          >
            impact analysis
          </button>
          <button
            onClick={() => setActiveTab("explain")}
            className={`px-2.5 py-1 rounded text-[11px] transition-colors cursor-pointer ${
              activeTab === "explain"
                ? "bg-paper-raised text-signal font-bold shadow-xs border border-line"
                : "text-ink-muted hover:text-ink"
            }`}
          >
            ast-explain
          </button>
        </div>
      </div>

      {/* Terminal Body */}
      <div className="p-5 min-h-[260px] bg-paper-raised text-ink space-y-2 leading-relaxed">
        {displayedLines.map((line, idx) => {
          if (!line) return null;
          return (
            <div key={idx} className="flex items-start gap-2">
              {line.type === "cmd" ? (
                <>
                  <span className="text-signal font-bold select-none">❯</span>
                  <span className="text-ink font-semibold">{line.text}</span>
                </>
              ) : (
                <span
                  className={`pl-4 ${
                    line.isOk
                      ? "text-graph font-medium"
                      : line.isAccent
                      ? "text-signal font-semibold"
                      : "text-ink-muted"
                  }`}
                >
                  {line.text}
                </span>
              )}
            </div>
          );
        })}

        {isTyping && (
          <div className="flex items-center gap-2 pl-4">
            <span className="inline-block w-2 h-4 bg-signal animate-pulse" />
          </div>
        )}
      </div>

      {/* Footer Info */}
      <div className="px-4 py-2 bg-paper-sunken border-t border-line flex items-center justify-between text-[11px] text-ink-faint">
        <span>Runs locally on your machine · Zero cloud required</span>
        <span className="text-graph font-medium">✓ Local Mode Active</span>
      </div>
    </div>
  );
}
