import React from "react";
import Link from "next/link";
import { Eyebrow } from "@/components/shared/Eyebrow";
import { SectionWrapper } from "@/components/shared/SectionWrapper";
import { Button } from "@/components/ui/button";
import { Card } from "@/components/ui/card";
import { Badge } from "@/components/ui/badge";
import { FormulaCard } from "@/components/contribute/FormulaCard";
import { PointsTable } from "@/components/contribute/PointsTable";
import { LeaderboardTable, ContributorData } from "@/components/contribute/LeaderboardTable";
import { db } from "@/lib/db";
import { isWithinRolling365Days, calculateSharePercentage } from "@/lib/points";
import {
  GitPullRequest,
  Trophy,
  Coins,
  ArrowRight,
  ShieldCheck,
  Github,
  Clock,
  FileText,
} from "lucide-react";

export const dynamic = "force-dynamic";

async function getTopContributors(): Promise<{ contributors: ContributorData[]; totalPoints: number }> {
  try {
    const contributors = await db.contributor.findMany({
      where: { isActive: true },
      include: {
        contributions: {
          orderBy: { mergedAt: "desc" },
        },
      },
    });

    const now = new Date();
    let grandTotalPoints = 0;

    const list = contributors.map((c) => {
      const activeContributions = c.contributions.filter((item) =>
        isWithinRolling365Days(new Date(item.mergedAt), now)
      );

      const activePoints = activeContributions.reduce((sum, item) => sum + item.points, 0);
      grandTotalPoints += activePoints;

      return {
        id: c.id,
        githubLogin: c.githubLogin,
        name: c.name || c.githubLogin,
        avatarUrl: c.avatarUrl,
        points: activePoints,
        contributionCount: activeContributions.length,
        lastActive: c.contributions.length > 0 ? c.contributions[0].mergedAt : c.joinedAt,
        role: c.role,
      };
    });

    list.sort((a, b) => b.points - a.points);

    const ranked = list.map((c, idx) => ({
      ...c,
      rank: idx + 1,
      sharePercent: calculateSharePercentage(c.points, grandTotalPoints),
    }));

    return {
      contributors: ranked,
      totalPoints: grandTotalPoints,
    };
  } catch {
    return { contributors: [], totalPoints: 0 };
  }
}

export default async function ContributePage() {
  const { contributors, totalPoints } = await getTopContributors();

  const steps = [
    {
      num: "01",
      title: "Contribute to RIP",
      desc: "Open a pull request fixing an issue, building AST grammars, reviewing code, or updating docs in the GitHub repository.",
      icon: GitPullRequest,
    },
    {
      num: "02",
      title: "Earn Active Points",
      desc: "Every merged PR automatically earns points based on size tags (`size:small`, `size:medium`, `size:large`) logged via webhook.",
      icon: Trophy,
    },
    {
      num: "03",
      title: "Receive Profit Share",
      desc: "When Pyrion generates profit, 30% to 50% is pooled and distributed proportionally to all active point holders based on their contribution share.",
      icon: Coins,
    },
  ];

  return (
    <div className="pt-24 pb-20 font-sans">
      {/* 1. HERO */}
      <SectionWrapper>
        <div className="max-w-3xl mb-12">
          <Eyebrow tag="01 · profit-share" label="Contributor Revenue Share Program" />
          <h1 className="font-serif text-4xl sm:text-5xl md:text-6xl text-ink font-normal tracking-tight mb-6">
            Build Pyrion with us. Share in 30% to 50% of platform profit.
          </h1>
          <p className="text-base sm:text-lg text-ink-muted leading-relaxed mb-8">
            We allocate <strong>30% to 50% of platform net operating profits</strong> directly to open-source contributors. Every contribution you make today earns verified points on a rolling 12-month ledger, entitling you to proportional payouts whenever the platform earns profit.
          </p>

          <div className="flex flex-wrap items-center gap-4">
            <Link
              href="https://github.com/pratiksingh1702/RIP/issues"
              target="_blank"
              rel="noopener noreferrer"
            >
              <Button size="lg" variant="primary" className="gap-2">
                <Github className="w-4 h-4" />
                <span>Browse Good First Issues</span>
                <ArrowRight className="w-4 h-4" />
              </Button>
            </Link>
            <Link href="/contribute/leaderboard">
              <Button size="lg" variant="secondary" className="font-mono text-xs">
                View Full Leaderboard
              </Button>
            </Link>
          </div>
        </div>

        {/* 2. 3-STEP EXPLAINER */}
        <div className="grid grid-cols-1 md:grid-cols-3 gap-6 my-16">
          {steps.map((step) => {
            const Icon = step.icon;
            return (
              <Card key={step.num} className="p-6 bg-paper-raised border-line">
                <div className="flex items-center justify-between mb-4">
                  <div className="p-2 rounded bg-signal-dim text-signal">
                    <Icon className="w-5 h-5" />
                  </div>
                  <span className="font-mono text-xs font-bold text-ink-faint">
                    Step {step.num}
                  </span>
                </div>
                <h3 className="text-base font-bold text-ink mb-2">
                  {step.title}
                </h3>
                <p className="text-xs sm:text-sm text-ink-muted leading-relaxed">
                  {step.desc}
                </p>
              </Card>
            );
          })}
        </div>

        {/* 3. THE FORMULA */}
        <div className="my-16">
          <div className="mb-6">
            <Eyebrow tag="02 · formula" label="Mathematical Distribution" />
            <h2 className="text-2xl sm:text-3xl font-bold text-ink tracking-tight mb-2">
              Proportional, transparent point payouts
            </h2>
            <p className="text-sm text-ink-muted max-w-xl">
              Payouts are calculated deterministically. Your share equals your points divided by the active community pool.
            </p>
          </div>

          <FormulaCard poolPercent={0.4} />
        </div>

        {/* 4. POINT TABLE */}
        <div className="my-16">
          <div className="mb-6">
            <Eyebrow tag="03 · point-table" label="Contribution Point Values" />
            <h2 className="text-2xl sm:text-3xl font-bold text-ink tracking-tight mb-2">
              What qualifies for points?
            </h2>
            <p className="text-sm text-ink-muted max-w-xl">
              Points are assigned based on PR sizing labels and community review metrics upon merge.
            </p>
          </div>

          <PointsTable />
        </div>

        {/* 5. TOP 5 LEADERBOARD PREVIEW */}
        <div className="my-16">
          <div className="flex flex-col sm:flex-row sm:items-end justify-between gap-4 mb-6">
            <div>
              <Eyebrow tag="04 · ledger-preview" label="Top Active Contributors" />
              <h2 className="text-2xl sm:text-3xl font-bold text-ink tracking-tight mb-1">
                Live Contributor Pool Ledger
              </h2>
              <p className="text-xs text-ink-muted">
                Trailing 365-day active point window · Total Pool:{" "}
                <span className="font-mono font-bold text-signal">
                  {totalPoints.toFixed(1)} pts
                </span>
              </p>
            </div>

            <Link href="/contribute/leaderboard">
              <Button size="sm" variant="secondary" className="gap-1.5 font-mono text-xs">
                <span>See Full Ledger ({contributors.length})</span>
                <ArrowRight className="w-3 h-3" />
              </Button>
            </Link>
          </div>

          <LeaderboardTable
            contributors={contributors}
            totalPoints={totalPoints}
            limit={5}
          />
        </div>

        {/* 6. ELIGIBILITY & LEGAL DISCLAIMER */}
        <div className="grid grid-cols-1 md:grid-cols-2 gap-6 my-16">
          <Card className="p-6 bg-paper-raised border-line">
            <div className="flex items-center gap-2 mb-3">
              <Clock className="w-4 h-4 text-signal" />
              <h3 className="font-bold text-sm text-ink">
                12-Month Rolling Window
              </h3>
            </div>
            <p className="text-xs text-ink-muted leading-relaxed">
              Points remain active for 365 days from the date of contribution merge. This ensures that active, current maintainers receive the majority of pool distributions while preserving historical badges forever.
            </p>
          </Card>

          <Card className="p-6 bg-paper-raised border-line">
            <div className="flex items-center gap-2 mb-3">
              <ShieldCheck className="w-4 h-4 text-graph" />
              <h3 className="font-bold text-sm text-ink">
                Discretionary Profit-Share Policy
              </h3>
            </div>
            <p className="text-xs text-ink-muted leading-relaxed mb-3">
              This program is a profit-share reward mechanism, not equity, employment, or guaranteed income. Payouts only occur when RIP generates net positive commercial profit.
            </p>
            <Link
              href="/docs/contribute-terms"
              className="inline-flex items-center gap-1 text-xs font-semibold text-signal hover:underline"
            >
              <FileText className="w-3.5 h-3.5" />
              <span>Read Full Written Program Terms</span>
            </Link>
          </Card>
        </div>
      </SectionWrapper>
    </div>
  );
}
