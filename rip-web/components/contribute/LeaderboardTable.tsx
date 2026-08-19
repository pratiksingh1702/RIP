"use client";

import React, { useState } from "react";
import Link from "next/link";
import { Badge } from "@/components/ui/badge";
import { Github, Trophy, Search, ArrowUpRight } from "lucide-react";

export interface ContributorData {
  id: string;
  githubLogin: string;
  name: string;
  avatarUrl: string | null;
  points: number;
  sharePercent: number;
  rank: number;
  contributionCount: number;
  lastActive: string | Date;
  role?: string;
}

interface LeaderboardTableProps {
  contributors: ContributorData[];
  totalPoints: number;
  limit?: number;
  showSearch?: boolean;
}

export function LeaderboardTable({
  contributors,
  totalPoints,
  limit,
  showSearch = false,
}: LeaderboardTableProps) {
  const [search, setSearch] = useState("");

  const filtered = contributors.filter((c) =>
    c.githubLogin.toLowerCase().includes(search.toLowerCase()) ||
    c.name.toLowerCase().includes(search.toLowerCase())
  );

  const displayList = limit ? filtered.slice(0, limit) : filtered;

  if (contributors.length === 0) {
    return (
      <div className="p-12 text-center bg-paper-raised border border-line rounded-lg font-sans">
        <Trophy className="w-8 h-8 text-ink-faint mx-auto mb-3" />
        <h3 className="text-base font-bold text-ink mb-1">
          No Contributors on the Ledger Yet
        </h3>
        <p className="text-xs text-ink-muted max-w-sm mx-auto mb-4 leading-relaxed">
          The profit-share ledger is fresh and waiting for its first merged PR. Be the first to earn points!
        </p>
        <Link
          href="https://github.com/pratiksingh1702/RIP/issues"
          target="_blank"
          rel="noopener noreferrer"
          className="inline-flex items-center gap-1.5 text-xs font-semibold text-signal hover:underline"
        >
          <span>Browse Good First Issues</span>
          <ArrowUpRight className="w-3.5 h-3.5" />
        </Link>
      </div>
    );
  }

  return (
    <div className="space-y-4">
      {showSearch && (
        <div className="relative max-w-sm">
          <Search className="w-3.5 h-3.5 absolute left-3 top-1/2 -translate-y-1/2 text-ink-faint" />
          <input
            type="text"
            value={search}
            onChange={(e) => setSearch(e.target.value)}
            placeholder="Search contributor by username or name..."
            className="w-full pl-9 pr-3 py-1.5 rounded-sm bg-paper-sunken border border-line focus:border-signal text-xs font-mono text-ink placeholder:text-ink-faint focus:outline-none"
          />
        </div>
      )}

      <div className="overflow-x-auto border border-line rounded-md bg-paper-raised">
        <table className="w-full text-left text-xs sm:text-sm font-sans">
          <thead className="bg-paper-sunken border-b border-line font-mono text-xs uppercase text-ink-faint">
            <tr>
              <th className="p-3.5 font-semibold text-ink w-14">Rank</th>
              <th className="p-3.5 font-semibold text-ink">Contributor</th>
              <th className="p-3.5 font-semibold text-ink">Points (12mo)</th>
              <th className="p-3.5 font-semibold text-ink">Pool Share</th>
              <th className="p-3.5 font-semibold text-ink">Merged Contributions</th>
              <th className="p-3.5 font-semibold text-ink text-right">Profile</th>
            </tr>
          </thead>
          <tbody className="divide-y divide-line">
            {displayList.map((c) => (
              <tr key={c.id} className="hover:bg-paper-sunken/40 transition-colors">
                <td className="p-3.5 font-mono text-xs font-bold text-ink">
                  {c.rank === 1 ? (
                    <span className="inline-flex items-center justify-center w-6 h-6 rounded-full bg-signal text-white text-xs">
                      1
                    </span>
                  ) : c.rank === 2 ? (
                    <span className="inline-flex items-center justify-center w-6 h-6 rounded-full bg-graph text-white text-xs">
                      2
                    </span>
                  ) : c.rank === 3 ? (
                    <span className="inline-flex items-center justify-center w-6 h-6 rounded-full bg-flag text-white text-xs">
                      3
                    </span>
                  ) : (
                    `#${c.rank}`
                  )}
                </td>

                <td className="p-3.5">
                  <div className="flex items-center gap-3">
                    {c.avatarUrl ? (
                      <img
                        src={c.avatarUrl}
                        alt={c.githubLogin}
                        className="w-8 h-8 rounded-full border border-line"
                      />
                    ) : (
                      <div className="w-8 h-8 rounded-full bg-paper-sunken border border-line flex items-center justify-center font-mono text-xs font-bold text-ink">
                        {c.githubLogin[0].toUpperCase()}
                      </div>
                    )}
                    <div>
                      <div className="font-semibold text-ink text-xs sm:text-sm flex items-center gap-1.5">
                        <span>{c.name}</span>
                        {c.role === "ADMIN" && (
                          <Badge variant="signal">Admin</Badge>
                        )}
                        {c.role === "MAINTAINER" && (
                          <Badge variant="graph">Maintainer</Badge>
                        )}
                      </div>
                      <div className="font-mono text-[11px] text-ink-muted">
                        @{c.githubLogin}
                      </div>
                    </div>
                  </div>
                </td>

                <td className="p-3.5 font-mono text-xs font-bold text-signal">
                  {c.points.toFixed(1)} pts
                </td>

                <td className="p-3.5 font-mono text-xs font-semibold text-graph">
                  {c.sharePercent}%
                </td>

                <td className="p-3.5 font-mono text-xs text-ink-muted">
                  {c.contributionCount} merged PRs
                </td>

                <td className="p-3.5 text-right">
                  <Link
                    href={`https://github.com/${c.githubLogin}`}
                    target="_blank"
                    rel="noopener noreferrer"
                    className="inline-flex items-center gap-1 text-xs font-mono text-ink-muted hover:text-signal transition-colors"
                  >
                    <Github className="w-3.5 h-3.5" />
                    <span>GitHub</span>
                    <ArrowUpRight className="w-3 h-3 opacity-60" />
                  </Link>
                </td>
              </tr>
            ))}
          </tbody>
        </table>
      </div>
    </div>
  );
}
