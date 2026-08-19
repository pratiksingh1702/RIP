import { NextRequest, NextResponse } from "next/server";
import { auth } from "@/lib/auth";
import { db } from "@/lib/db";
import { pointAdjustmentSchema } from "@/lib/validations";
import { ContributionType, Role } from "@prisma/client";

export const dynamic = "force-dynamic";

export async function POST(request: NextRequest) {
  try {
    const session = await auth();

    // Check if authenticated as ADMIN
    const userRole = (session?.user as any)?.role;
    if (!session || userRole !== Role.ADMIN) {
      return NextResponse.json(
        { error: "Unauthorized — Admin role required to manually adjust contributor points." },
        { status: 403 }
      );
    }

    const body = await request.json();
    const result = pointAdjustmentSchema.safeParse(body);

    if (!result.success) {
      return NextResponse.json(
        { error: "Validation error", issues: result.error.format() },
        { status: 400 }
      );
    }

    const { contributorGithubLogin, points, note, repo, sourceUrl } = result.data;

    const contributor = await db.contributor.findUnique({
      where: { githubLogin: contributorGithubLogin },
    });

    if (!contributor) {
      return NextResponse.json(
        { error: `Contributor with GitHub login '${contributorGithubLogin}' not found.` },
        { status: 404 }
      );
    }

    const contribution = await db.contribution.create({
      data: {
        contributorId: contributor.id,
        type: ContributionType.MANUAL_ADJUSTMENT,
        points,
        note: `Admin adjustment by ${(session.user as any)?.githubLogin || session.user?.name}: ${note}`,
        repo: repo || "RIP",
        sourceUrl: sourceUrl || undefined,
        mergedAt: new Date(),
      },
    });

    return NextResponse.json({
      success: true,
      contributionId: contribution.id,
      points,
      contributor: contributor.githubLogin,
    });
  } catch (error) {
    console.error("[API] Points adjust error:", error);
    return NextResponse.json(
      { error: "Internal error adjusting contributor points." },
      { status: 500 }
    );
  }
}
