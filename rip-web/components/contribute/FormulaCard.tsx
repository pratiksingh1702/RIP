import React from "react";
import { Card } from "@/components/ui/card";
import { Badge } from "@/components/ui/badge";
import { Calculator } from "lucide-react";

export function FormulaCard({ poolPercent = 0.4 }: { poolPercent?: number }) {
  const percentDisplay = Math.round(poolPercent * 100);

  return (
    <Card className="p-6 md:p-8 bg-paper-raised border-line">
      <div className="flex items-center justify-between pb-4 border-b border-line mb-6">
        <div className="flex items-center gap-2">
          <Calculator className="w-5 h-5 text-signal" />
          <h3 className="font-bold text-base text-ink">
            Mathematical Payout Formula
          </h3>
        </div>
        <Badge variant="signal">Pool: {percentDisplay}% Net Profit</Badge>
      </div>

      <div className="p-4 rounded-md bg-paper-sunken border border-line font-mono text-xs sm:text-sm text-ink leading-relaxed overflow-x-auto">
        <code>
          payout = (your_points / total_pool_points) * (net_profit * {poolPercent})
        </code>
      </div>

      <div className="grid grid-cols-1 sm:grid-cols-3 gap-4 mt-6 text-xs text-ink-muted">
        <div className="p-3 rounded bg-paper-sunken/40 border border-line">
          <span className="font-mono font-bold text-ink block mb-1">
            your_points
          </span>
          <span>Cumulative points earned during the trailing 365 days.</span>
        </div>
        <div className="p-3 rounded bg-paper-sunken/40 border border-line">
          <span className="font-mono font-bold text-ink block mb-1">
            total_pool_points
          </span>
          <span>Sum of all active contributor points during the period.</span>
        </div>
        <div className="p-3 rounded bg-paper-sunken/40 border border-line">
          <span className="font-mono font-bold text-ink block mb-1">
            net_profit * {percentDisplay}%
          </span>
          <span>Calculated net profit multiplied by designated pool tier.</span>
        </div>
      </div>
    </Card>
  );
}
