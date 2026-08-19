import { NextRequest, NextResponse } from "next/server";
import { db } from "@/lib/db";
import { isWithinRolling365Days, calculateSharePercentage } from "@/lib/points";

export const dynamic = "force-dynamic";

export async function GET(
  request: NextRequest,
  { params }: { params: Promise<{ id: string }> }
) {
  try {
    const { id } = await params;

    const contributor = await db.contributor.findFirst({
      where: {
        OR: [{ id }, { githubLogin: id }],
      },
      include: {
        contributions: {
          orderBy: { mergedAt: "desc" },
        },
      },
    });

    if (!contributor) {
      return NextResponse.json(
        { error: "Contributor not found" },
        { status: 404 }
      );
    }

    const allActive = await db.contribution.findMany({
      select: { points: true, mergedAt: true },
    });

    const now = new Date();
    const grandTotalPoints = allActive
      .filter((item) => isWithinRolling365Days(new Date(item.mergedAt), now))
      .reduce((sum, item) => sum + item.points, 0);

    const activePoints = contributor.contributions
      .filter((item) => isWithinRolling365Days(new Date(item.mergedAt), now))
      .reduce((sum, item) => sum + item.points, 0);

    return NextResponse.json({
      contributor: {
        id: contributor.id,
        githubLogin: contributor.githubLogin,
        name: contributor.name || contributor.githubLogin,
        avatarUrl: contributor.avatarUrl,
        role: contributor.role,
        joinedAt: contributor.joinedAt,
        activePoints,
        sharePercent: calculateSharePercentage(activePoints, grandTotalPoints),
        totalContributions: contributor.contributions.length,
        contributions: contributor.contributions,
      },
    });
  } catch (error) {
    console.error("[API] Contributor [id] error:", error);
    return NextResponse.json(
      { error: "Failed to retrieve contributor details" },
      { status: 500 }
    );
  }
}
