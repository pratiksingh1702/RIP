import React from "react";

interface EyebrowProps {
  tag?: string;
  label: string;
  className?: string;
}

export function Eyebrow({ tag, label, className = "" }: EyebrowProps) {
  const prefix = tag ? `@@ ${tag} @@` : `//`;
  return (
    <div
      className={`inline-flex items-center gap-2 font-mono text-xs font-semibold uppercase tracking-wider text-signal bg-signal-dim/60 px-2.5 py-1 rounded-sm border border-signal/20 mb-3 select-none ${className}`}
    >
      <span className="opacity-70 font-normal">{prefix}</span>
      <span>{label}</span>
    </div>
  );
}
