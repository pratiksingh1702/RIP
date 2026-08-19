import React from "react";
import { POINT_VALUES } from "@/lib/points";
import { Badge } from "@/components/ui/badge";

export function PointsTable() {
  const rows = [
    {
      type: "Large PR (`size:large`)",
      points: POINT_VALUES.PR_LARGE,
      desc: "Major feature implementations, new Tree-Sitter grammars, or core AST pipeline modules.",
      badge: "6.0 pts",
      badgeVariant: "signal" as const,
    },
    {
      type: "Medium PR (`size:medium`)",
      points: POINT_VALUES.PR_MEDIUM,
      desc: "Substantial bug fixes, session lock enhancements, or new CLI commands.",
      badge: "3.0 pts",
      badgeVariant: "signal" as const,
    },
    {
      type: "Small PR (`size:small`)",
      points: POINT_VALUES.PR_SMALL,
      desc: "Targeted bug fixes, minor optimizations, or small test suite additions.",
      badge: "1.0 pt",
      badgeVariant: "default" as const,
    },
    {
      type: "Documentation (`docs`)",
      points: POINT_VALUES.DOCS,
      desc: "Architecture diagrams, quickstart guides, or API reference updates.",
      badge: "1.0 pt",
      badgeVariant: "graph" as const,
    },
    {
      type: "Code Review",
      points: POINT_VALUES.REVIEW,
      desc: "Thorough PR reviews with constructive feedback resulting in merged changes.",
      badge: "0.5 pts",
      badgeVariant: "default" as const,
    },
    {
      type: "Issue Triage & Support",
      points: POINT_VALUES.TRIAGE,
      desc: "Reproducing bugs, tagging issues, and assisting community members in Discord/GitHub.",
      badge: "0.5 pts",
      badgeVariant: "default" as const,
    },
  ];

  return (
    <div className="overflow-x-auto border border-line rounded-md bg-paper-raised">
      <table className="w-full text-left text-xs sm:text-sm font-sans">
        <thead className="bg-paper-sunken border-b border-line font-mono text-xs uppercase text-ink-faint">
          <tr>
            <th className="p-3.5 font-semibold text-ink">Contribution Type</th>
            <th className="p-3.5 font-semibold text-ink">Points Awarded</th>
            <th className="p-3.5 font-semibold text-ink">Qualifying Scope</th>
          </tr>
        </thead>
        <tbody className="divide-y divide-line">
          {rows.map((row) => (
            <tr key={row.type} className="hover:bg-paper-sunken/40 transition-colors">
              <td className="p-3.5 font-semibold text-ink font-mono text-xs">
                {row.type}
              </td>
              <td className="p-3.5">
                <Badge variant={row.badgeVariant}>{row.badge}</Badge>
              </td>
              <td className="p-3.5 text-xs text-ink-muted leading-relaxed">
                {row.desc}
              </td>
            </tr>
          ))}
        </tbody>
      </table>
    </div>
  );
}
