"use client";

import React from "react";
import Link from "next/link";
import { usePathname } from "next/navigation";
import { DOC_NAVIGATION } from "@/lib/docs-nav";
import { BookOpen, Terminal, Cpu, ShieldCheck } from "lucide-react";

export function DocsSidebar() {
  const pathname = usePathname();

  const getCategoryIcon = (category: string) => {
    switch (category) {
      case "Getting Started":
        return <BookOpen className="w-3.5 h-3.5 text-signal" />;
      case "Core Reference":
        return <Terminal className="w-3.5 h-3.5 text-graph" />;
      case "Integrations & Clients":
        return <Cpu className="w-3.5 h-3.5 text-flag" />;
      default:
        return <ShieldCheck className="w-3.5 h-3.5 text-signal" />;
    }
  };

  return (
    <aside className="w-64 shrink-0 hidden md:block py-6 pr-6 border-r border-line font-sans">
      <div className="sticky top-24 space-y-6">
        {DOC_NAVIGATION.map((section) => (
          <div key={section.category}>
            <div className="flex items-center gap-1.5 font-mono text-xs uppercase tracking-wider text-ink-faint font-semibold mb-2">
              {getCategoryIcon(section.category)}
              <span>{section.category}</span>
            </div>
            <ul className="space-y-1">
              {section.items.map((item) => {
                const href = `/docs/${item.slug}`;
                const isActive = pathname === href;
                return (
                  <li key={item.slug}>
                    <Link
                      href={href}
                      className={`block px-2.5 py-1.5 rounded-sm text-xs transition-colors ${
                        isActive
                          ? "bg-signal-dim/80 text-signal font-semibold border-l-2 border-signal"
                          : "text-ink-muted hover:text-ink hover:bg-paper-sunken/60"
                      }`}
                    >
                      {item.title}
                    </Link>
                  </li>
                );
              })}
            </ul>
          </div>
        ))}
      </div>
    </aside>
  );
}
