"use client";

import React, { useState } from "react";
import { Check, Copy } from "lucide-react";

export function CodeBlock({
  children,
  className,
}: {
  children?: React.ReactNode;
  className?: string;
}) {
  const [copied, setCopied] = useState(false);

  // Extract raw text for copy
  const getText = (node: React.ReactNode): string => {
    if (typeof node === "string") return node;
    if (Array.isArray(node)) return node.map(getText).join("");
    if (React.isValidElement(node)) {
      const element = node as React.ReactElement<{ children?: React.ReactNode }>;
      return getText(element.props.children);
    }
    return "";
  };

  const onCopy = () => {
    const text = getText(children);
    navigator.clipboard.writeText(text);
    setCopied(true);
    setTimeout(() => setCopied(false), 2000);
  };

  return (
    <div className="relative group my-4 rounded-md overflow-hidden border border-line bg-paper-sunken font-mono text-xs">
      <div className="flex items-center justify-between px-3.5 py-1.5 bg-paper-sunken border-b border-line text-ink-muted text-[11px]">
        <span className="opacity-70">{className?.replace("language-", "") || "code"}</span>
        <button
          onClick={onCopy}
          className="flex items-center gap-1 hover:text-signal transition-colors cursor-pointer"
          aria-label="Copy code"
        >
          {copied ? (
            <>
              <Check className="w-3 h-3 text-graph" />
              <span className="text-graph font-sans text-[10px]">Copied</span>
            </>
          ) : (
            <>
              <Copy className="w-3 h-3" />
              <span className="font-sans text-[10px]">Copy</span>
            </>
          )}
        </button>
      </div>
      <div className="p-4 overflow-x-auto text-ink leading-relaxed">
        {children}
      </div>
    </div>
  );
}
