import React from "react";
import Link from "next/link";
import { Eyebrow } from "@/components/shared/Eyebrow";
import { SectionWrapper } from "@/components/shared/SectionWrapper";
import { LeaderboardTable, ContributorData } from "@/components/contribute/LeaderboardTable";
import { db } from "@/lib/db";
import { isWithinRolling365Days, calculateSharePercentage } from "@/lib/points";
import { ArrowLeft, Trophy, ShieldAlert } from "lucide-react";

export const dynamic = "force-dynamic";

async function getAllContributors(): Promise<{ contributors: ContributorData[]; totalPoints: number }> {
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

export default async function LeaderboardPage() {
  const { contributors, totalPoints } = await getAllContributors();

  return (
    <div className="pt-24 pb-20 font-sans min-h-screen">
      <SectionWrapper>
        <div className="mb-8">
          <Link
            href="/contribute"
            className="inline-flex items-center gap-1 text-xs font-mono text-ink-muted hover:text-signal mb-4"
          >
            <ArrowLeft className="w-3.5 h-3.5" />
            <span>Back to Profit-Share Program</span>
          </Link>

          <div className="flex flex-col md:flex-row md:items-end justify-between gap-4">
            <div>
              <Eyebrow tag="ledger · public" label="Full Contributor Points Ledger" />
              <h1 className="font-serif text-3xl sm:text-4xl md:text-5xl text-ink font-normal tracking-tight">
                Contributor Pool Leaderboard
              </h1>
              <p className="text-sm text-ink-muted mt-2 max-w-xl">
                Real-time active points, ranking, and pool percentages calculated over the trailing 365-day active window.
              </p>
            </div>

            <div className="flex items-center gap-3 bg-paper-raised border border-line-strong p-3 rounded-md">
              <Trophy className="w-5 h-5 text-signal" />
              <div>
                <div className="text-[11px] font-mono text-ink-faint uppercase">Active Pool Total</div>
                <div className="font-mono text-sm font-bold text-signal">
                  {totalPoints.toFixed(1)} points
                </div>
              </div>
            </div>
          </div>
        </div>

        <LeaderboardTable
          contributors={contributors}
          totalPoints={totalPoints}
          showSearch={true}
        />
      </SectionWrapper>
    </div>
  );
}
