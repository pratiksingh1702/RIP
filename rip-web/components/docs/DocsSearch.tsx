"use client";

import React, { useState, useEffect } from "react";
import { useRouter } from "next/navigation";
import { Command } from "cmdk";
import { Search, FileText, ArrowRight, X } from "lucide-react";
import { DOC_NAVIGATION } from "@/lib/docs-nav";

export function DocsSearch() {
  const [open, setOpen] = useState(false);
  const router = useRouter();

  useEffect(() => {
    const down = (e: KeyboardEvent) => {
      if (e.key === "k" && (e.metaKey || e.ctrlKey)) {
        e.preventDefault();
        setOpen((open) => !open);
      }
    };

    document.addEventListener("keydown", down);
    return () => document.removeEventListener("keydown", down);
  }, []);

  const searchItems = DOC_NAVIGATION.flatMap((cat) =>
    cat.items.map((item) => ({
      category: cat.category,
      title: item.title,
      slug: item.slug,
    }))
  );

  return (
    <>
      <button
        onClick={() => setOpen(true)}
        className="w-full flex items-center justify-between px-3 py-1.5 rounded-sm bg-paper-sunken border border-line hover:border-line-strong text-ink-muted text-xs font-mono transition-colors"
      >
        <span className="flex items-center gap-2">
          <Search className="w-3.5 h-3.5 text-ink-faint" />
          <span>Search documentation...</span>
        </span>
        <kbd className="text-[10px] bg-paper-raised px-1.5 py-0.5 rounded border border-line">
          ⌘K
        </kbd>
      </button>

      {open && (
        <div className="fixed inset-0 z-50 bg-ink/30 backdrop-blur-xs flex items-start justify-center pt-24 px-4">
          <div className="bg-paper-raised border border-line-strong rounded-lg max-w-lg w-full shadow-2xl overflow-hidden font-sans">
            <Command label="Search Docs">
              <div className="flex items-center border-b border-line px-3 py-2.5">
                <Search className="w-4 h-4 text-ink-faint mr-2" />
                <Command.Input
                  placeholder="Type a topic or command (e.g. CLI, MCP, Session)..."
                  className="w-full bg-transparent border-none outline-none text-sm text-ink placeholder:text-ink-faint"
                />
                <button
                  onClick={() => setOpen(false)}
                  className="text-ink-faint hover:text-ink"
                >
                  <X className="w-4 h-4" />
                </button>
              </div>

              <Command.List className="max-h-72 overflow-y-auto p-2">
                <Command.Empty className="py-6 text-center text-xs text-ink-faint font-mono">
                  No matching documentation articles found.
                </Command.Empty>

                {searchItems.map((item) => (
                  <Command.Item
                    key={item.slug}
                    onSelect={() => {
                      router.push(`/docs/${item.slug}`);
                      setOpen(false);
                    }}
                    className="flex items-center justify-between p-2 rounded-sm text-xs text-ink hover:bg-signal-dim/60 hover:text-signal cursor-pointer transition-colors"
                  >
                    <div className="flex items-center gap-2">
                      <FileText className="w-3.5 h-3.5 opacity-60" />
                      <span className="font-medium">{item.title}</span>
                      <span className="text-[10px] font-mono text-ink-faint">
                        ({item.category})
                      </span>
                    </div>
                    <ArrowRight className="w-3 h-3 opacity-40" />
                  </Command.Item>
                ))}
              </Command.List>
            </Command>
          </div>
        </div>
      )}
    </>
  );
}
