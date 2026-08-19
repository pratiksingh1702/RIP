import { NextResponse } from "next/server";
import { db } from "@/lib/db";
import { isWithinRolling365Days, calculateSharePercentage } from "@/lib/points";

export const dynamic = "force-dynamic";

export async function GET() {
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

      const lastActive = c.contributions.length > 0 ? c.contributions[0].mergedAt : c.joinedAt;

      return {
        id: c.id,
        githubLogin: c.githubLogin,
        name: c.name || c.githubLogin,
        avatarUrl: c.avatarUrl,
        points: activePoints,
        contributionCount: activeContributions.length,
        lastActive,
        role: c.role,
      };
    });

    // Sort descending by points
    list.sort((a, b) => b.points - a.points);

    // Compute share percentage and rank
    const rankedContributors = list.map((c, idx) => ({
      ...c,
      rank: idx + 1,
      sharePercent: calculateSharePercentage(c.points, grandTotalPoints),
    }));

    return NextResponse.json({
      totalPoints: grandTotalPoints,
      contributors: rankedContributors,
    });
  } catch (error) {
    console.error("[API] Contributors GET error:", error);
    return NextResponse.json(
      { error: "Failed to retrieve contributor ledger" },
      { status: 500 }
    );
  }
}
