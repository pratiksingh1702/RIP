"use client";

import React, { useState } from "react";
import { Copy, Check, Terminal } from "lucide-react";

export function QuickInstallBox() {
  const [copied, setCopied] = useState(false);
  const cmd = "pip install repo-intelligence==0.1.0";

  const handleCopy = () => {
    navigator.clipboard.writeText(cmd);
    setCopied(true);
    setTimeout(() => setCopied(false), 2000);
  };

  return (
    <div className="inline-flex items-center justify-between gap-3 bg-paper-sunken border border-line-strong rounded-md p-1.5 pl-3 font-mono text-xs text-ink max-w-md w-full shadow-xs">
      <div className="flex items-center gap-2 overflow-x-auto">
        <Terminal className="w-3.5 h-3.5 text-signal shrink-0" />
        <code className="text-ink font-semibold">{cmd}</code>
      </div>
      <button
        onClick={handleCopy}
        className="px-3 py-1 rounded bg-paper-raised hover:bg-paper-sunken border border-line text-[11px] font-sans font-medium text-ink-muted hover:text-signal transition-colors flex items-center gap-1 shrink-0 cursor-pointer"
        aria-label="Copy install command"
      >
        {copied ? (
          <>
            <Check className="w-3 h-3 text-graph" />
            <span className="text-graph font-semibold">Copied!</span>
          </>
        ) : (
          <>
            <Copy className="w-3 h-3" />
            <span>Copy</span>
          </>
        )}
      </button>
    </div>
  );
}
