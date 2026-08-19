import { NextRequest, NextResponse } from "next/server";
import { verifyGitHubWebhookSignature } from "@/lib/github";
import { db } from "@/lib/db";
import { POINT_VALUES } from "@/lib/points";
import { ContributionType, Role } from "@prisma/client";

export const dynamic = "force-dynamic";

export async function POST(request: NextRequest) {
  try {
    const rawBody = await request.text();
    const signature = request.headers.get("x-hub-signature-256");
    const secret = process.env.GITHUB_WEBHOOK_SECRET || "";

    // 1. Signature Verification
    if (!secret || !verifyGitHubWebhookSignature(rawBody, signature, secret)) {
      console.warn("[Webhook] Invalid signature received or secret missing");
      return NextResponse.json(
        { error: "Invalid webhook signature — check GITHUB_WEBHOOK_SECRET matches GitHub settings." },
        { status: 401 }
      );
    }

    const payload = JSON.parse(rawBody);
    const event = request.headers.get("x-github-event");

    // We only process pull_request closed & merged
    if (event !== "pull_request") {
      return NextResponse.json({ message: "Ignored event type: " + event }, { status: 200 });
    }

    const { action, pull_request } = payload;
    if (action !== "closed" || !pull_request?.merged) {
      return NextResponse.json(
        { message: "PR is not merged or closed. Ignored." },
        { status: 200 }
      );
    }

    const user = pull_request.user;
    if (!user || !user.login) {
      return NextResponse.json({ error: "Missing PR author user details." }, { status: 400 });
    }

    const githubId = String(user.id);
    const githubLogin = user.login;

    // 2. Upsert Contributor
    const contributor = await db.contributor.upsert({
      where: { githubId },
      update: {
        githubLogin,
        name: user.name || githubLogin,
        avatarUrl: user.avatar_url,
      },
      create: {
        githubId,
        githubLogin,
        name: user.name || githubLogin,
        avatarUrl: user.avatar_url,
        role: Role.CONTRIBUTOR,
      },
    });

    // 3. Determine Contribution Type from PR Labels
    const labels: string[] = (pull_request.labels || []).map((l: any) =>
      typeof l === "string" ? l.toLowerCase() : l.name.toLowerCase()
    );

    let type: ContributionType = ContributionType.PR_SMALL;
    let points: number = POINT_VALUES.PR_SMALL;

    if (labels.some((l) => l.includes("size:large") || l.includes("large"))) {
      type = ContributionType.PR_LARGE;
      points = POINT_VALUES.PR_LARGE;
    } else if (labels.some((l) => l.includes("size:medium") || l.includes("medium"))) {
      type = ContributionType.PR_MEDIUM;
      points = POINT_VALUES.PR_MEDIUM;
    } else if (labels.some((l) => l.includes("documentation") || l.includes("docs"))) {
      type = ContributionType.DOCS;
      points = POINT_VALUES.DOCS;
    }

    // 4. Create Contribution record
    const contribution = await db.contribution.create({
      data: {
        contributorId: contributor.id,
        type,
        points,
        sourceUrl: pull_request.html_url || `https://github.com/${payload.repository?.full_name}/pull/${pull_request.number}`,
        prNumber: pull_request.number,
        repo: payload.repository?.name || "RIP",
        mergedAt: new Date(pull_request.merged_at || Date.now()),
        note: pull_request.title ? `Merged PR #${pull_request.number}: ${pull_request.title}` : undefined,
      },
    });

    return NextResponse.json({
      success: true,
      contributionId: contribution.id,
      pointsAwarded: points,
      contributor: githubLogin,
    });
  } catch (error) {
    console.error("[Webhook Error]", error);
    return NextResponse.json(
      { error: "Internal server error during webhook processing" },
      { status: 500 }
    );
  }
}
