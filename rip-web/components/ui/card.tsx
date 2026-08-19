import React from "react";
import { cn } from "./button";

export interface BadgeProps extends React.HTMLAttributes<HTMLSpanElement> {
  variant?: "default" | "signal" | "graph" | "flag" | "outline";
}

export function Badge({
  className,
  variant = "default",
  children,
  ...props
}: BadgeProps) {
  const variants = {
    default: "bg-paper-sunken text-ink-muted border-line",
    signal: "bg-signal-dim text-signal-ink border-signal/20",
    graph: "bg-graph-dim text-graph border-graph/30",
    flag: "bg-flag-dim text-flag border-flag/30",
    outline: "bg-transparent text-ink-muted border-line-strong",
  };

  return (
    <span
      className={cn(
        "inline-flex items-center gap-1 px-2 py-0.5 rounded-sm text-xs font-mono font-medium border uppercase tracking-wider select-none",
        variants[variant],
        className
      )}
      {...props}
    >
      {children}
    </span>
  );
}

export function Card({
  className,
  children,
  ...props
}: React.HTMLAttributes<HTMLDivElement>) {
  return (
    <div
      className={cn(
        "bg-paper-raised border border-line rounded-md p-6 shadow-xs hover:border-line-strong transition-colors duration-150",
        className
      )}
      {...props}
    >
      {children}
    </div>
  );
}
