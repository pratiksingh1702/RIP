import React from "react";
import Link from "next/link";
import { Github, ArrowUpRight } from "lucide-react";

export function Footer() {
  return (
    <footer className="border-t border-line bg-paper-sunken/40 pt-16 pb-12 px-4 sm:px-6 lg:px-8 font-sans">
      <div className="max-w-[1120px] mx-auto">
        <div className="grid grid-cols-1 md:grid-cols-4 gap-10 pb-12 border-b border-line">
          {/* Col 1: Brand */}
          <div className="md:col-span-1">
            <Link href="/" className="flex items-center gap-2.5 font-mono font-bold text-ink mb-3 group">
              <img
                src="/favicon.svg"
                alt="Pyrion Logo"
                className="w-5 h-5 object-contain group-hover:scale-105 transition-transform"
              />
              <span>Pyrion</span>
            </Link>
            <p className="text-xs text-ink-muted leading-relaxed mb-4">
              Repository Intelligence Platform. AST-level code graphs and an RBAC Context Gateway for AI coding agents.
            </p>
            <div className="inline-flex items-center gap-2 font-mono text-[11px] text-graph bg-graph-dim px-2 py-0.5 rounded-sm border border-graph/20">
              <span className="w-1.5 h-1.5 rounded-full bg-graph animate-pulse" />
              <span>Pre-Launch v0.1.0</span>
            </div>
          </div>

          {/* Col 2: Product */}
          <div>
            <h4 className="font-mono text-xs uppercase tracking-wider text-ink-faint font-semibold mb-3">
              // Product
            </h4>
            <ul className="space-y-2 text-sm">
              <li>
                <Link href="/docs" className="text-ink-muted hover:text-signal transition-colors">
                  Documentation
                </Link>
              </li>
              <li>
                <Link href="/playground" className="text-ink-muted hover:text-signal transition-colors">
                  Gateway Simulator
                </Link>
              </li>
              <li>
                <Link href="/docs/cli" className="text-ink-muted hover:text-signal transition-colors">
                  CLI Reference
                </Link>
              </li>
              <li>
                <Link href="/docs/context-gateway" className="text-ink-muted hover:text-signal transition-colors">
                  7-Stage Pipeline
                </Link>
              </li>
            </ul>
          </div>

          {/* Col 3: Community & Program */}
          <div>
            <h4 className="font-mono text-xs uppercase tracking-wider text-ink-faint font-semibold mb-3">
              // Contributor Pool
            </h4>
            <ul className="space-y-2 text-sm">
              <li>
                <Link href="/contribute" className="text-ink-muted hover:text-signal transition-colors">
                  Profit-Share Model
                </Link>
              </li>
              <li>
                <Link href="/contribute/leaderboard" className="text-ink-muted hover:text-signal transition-colors">
                  Point Ledger
                </Link>
              </li>
              <li>
                <Link href="/dashboard" className="text-ink-muted hover:text-signal transition-colors">
                  Contributor Dashboard
                </Link>
              </li>
              <li>
                <Link href="/docs/contribute-terms" className="text-ink-muted hover:text-signal transition-colors">
                  Program Terms & Rules
                </Link>
              </li>
            </ul>
          </div>

          {/* Col 4: Design & Open Source */}
          <div>
            <h4 className="font-mono text-xs uppercase tracking-wider text-ink-faint font-semibold mb-3">
              // Open Source
            </h4>
            <ul className="space-y-2 text-sm">
              <li>
                <Link href="/design-system" className="text-ink-muted hover:text-signal transition-colors">
                  Design System Tokens
                </Link>
              </li>
              <li>
                <Link
                  href="https://github.com/pratiksingh1702/RIP"
                  target="_blank"
                  rel="noopener noreferrer"
                  className="inline-flex items-center gap-1 text-ink-muted hover:text-signal transition-colors"
                >
                  <Github className="w-3.5 h-3.5" />
                  <span>GitHub Repository</span>
                  <ArrowUpRight className="w-3 h-3 opacity-60" />
                </Link>
              </li>
              <li>
                <span className="text-xs text-ink-faint font-mono">
                  Apache 2.0 / MIT Dual License
                </span>
              </li>
            </ul>
          </div>
        </div>

        <div className="pt-8 flex flex-col sm:flex-row items-center justify-between gap-4 text-xs font-mono text-ink-faint">
          <div>
            <span>© {new Date().getFullYear()} RIP · Repository Intelligence Platform</span>
          </div>
          <div className="flex items-center gap-4">
            <span>Paper-White Signal Design System</span>
            <span>•</span>
            <Link href="/design-system" className="hover:text-signal underline">
              View Tokens
            </Link>
          </div>
        </div>
      </div>
    </footer>
  );
}
