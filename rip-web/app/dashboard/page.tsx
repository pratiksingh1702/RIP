import React from "react";
import Link from "next/link";
import { auth, signIn, signOut } from "@/lib/auth";
import { db } from "@/lib/db";
import { Eyebrow } from "@/components/shared/Eyebrow";
import { SectionWrapper } from "@/components/shared/SectionWrapper";
import { Button } from "@/components/ui/button";
import { Card } from "@/components/ui/card";
import { Badge } from "@/components/ui/badge";
import { isWithinRolling365Days, calculateSharePercentage } from "@/lib/points";
import {
  Github,
  Trophy,
  GitPullRequest,
  CheckCircle2,
  Calendar,
  ExternalLink,
  Lock,
  ArrowRight,
} from "lucide-react";

export const dynamic = "force-dynamic";

export default async function DashboardPage() {
  const session = await auth();

  if (!session || !session.user) {
    return (
      <div className="pt-32 pb-24 font-sans min-h-screen">
        <SectionWrapper>
          <div className="max-w-md mx-auto text-center bg-paper-raised border border-line-strong rounded-lg p-8 shadow-xs">
            <Lock className="w-8 h-8 text-signal mx-auto mb-3" />
            <h1 className="text-xl font-bold text-ink mb-2">
              Contributor Authentication Required
            </h1>
            <p className="text-xs text-ink-muted leading-relaxed mb-6">
              Sign in with your GitHub account to inspect your earned points, rank position, and automated PR attribution history.
            </p>

            <form
              action={async () => {
                "use server";
                await signIn("github", { redirectTo: "/dashboard" });
              }}
            >
              <Button type="submit" size="lg" className="w-full gap-2 font-mono text-xs">
                <Github className="w-4 h-4" />
                <span>Sign in with GitHub</span>
              </Button>
            </form>
          </div>
        </SectionWrapper>
      </div>
    );
  }

  // Fetch contributor data
  const githubLogin = (session.user as any)?.githubLogin || session.user.name || "";
  const contributor = await db.contributor.findFirst({
    where: {
      OR: [{ id: session.user.id }, { githubLogin }],
    },
    include: {
      contributions: {
        orderBy: { mergedAt: "desc" },
      },
    },
  });

  const allActive = await db.contribution.findMany({
    select: { points: true, mergedAt: true },
  });

  const now = new Date();
  const grandTotalPoints = allActive
    .filter((item) => isWithinRolling365Days(new Date(item.mergedAt), now))
    .reduce((sum, item) => sum + item.points, 0);

  const activeContributions = (contributor?.contributions || []).filter((item) =>
    isWithinRolling365Days(new Date(item.mergedAt), now)
  );

  const activePoints = activeContributions.reduce((sum, item) => sum + item.points, 0);
  const sharePercent = calculateSharePercentage(activePoints, grandTotalPoints);

  return (
    <div className="pt-24 pb-20 font-sans min-h-screen">
      <SectionWrapper>
        {/* Header */}
        <div className="flex flex-col md:flex-row md:items-center justify-between gap-6 pb-8 border-b border-line mb-8">
          <div className="flex items-center gap-4">
            {(() => {
              const avatarSrc =
                session.user.image ||
                contributor?.avatarUrl ||
                (githubLogin ? `https://github.com/${githubLogin}.png` : undefined);

              return avatarSrc ? (
                <img
                  src={avatarSrc}
                  alt={githubLogin}
                  className="w-14 h-14 rounded-full border border-line shadow-xs object-cover"
                />
              ) : (
                <div className="w-14 h-14 rounded-full bg-signal text-white flex items-center justify-center font-mono text-xl font-bold">
                  {githubLogin[0]?.toUpperCase() || "U"}
                </div>
              );
            })()}
            <div>
              <div className="flex items-center gap-2">
                <h1 className="text-xl sm:text-2xl font-bold text-ink">
                  {session.user.name || githubLogin}
                </h1>
                <Badge variant="signal">
                  {(session.user as any)?.role || contributor?.role || "CONTRIBUTOR"}
                </Badge>
              </div>
              <div className="font-mono text-xs text-ink-muted">
                @{githubLogin} · Connected via GitHub OAuth
              </div>
            </div>
          </div>

          <form
            action={async () => {
              "use server";
              await signOut({ redirectTo: "/" });
            }}
          >
            <Button variant="secondary" size="sm" className="font-mono text-xs">
              Sign Out
            </Button>
          </form>
        </div>

        {/* 3 Metric Cards */}
        <div className="grid grid-cols-1 sm:grid-cols-3 gap-6 mb-10">
          <Card className="p-6 bg-paper-raised border-line">
            <div className="flex items-center justify-between text-xs font-mono text-ink-faint mb-2">
              <span>Active Points (12mo)</span>
              <Trophy className="w-4 h-4 text-signal" />
            </div>
            <div className="text-3xl font-bold font-mono text-signal">
              {activePoints.toFixed(1)} pts
            </div>
            <span className="text-[11px] text-ink-muted mt-1 block">
              Calculated over trailing 365 days
            </span>
          </Card>

          <Card className="p-6 bg-paper-raised border-line">
            <div className="flex items-center justify-between text-xs font-mono text-ink-faint mb-2">
              <span>Pool Share %</span>
              <span className="text-graph font-bold font-mono">%</span>
            </div>
            <div className="text-3xl font-bold font-mono text-graph">
              {sharePercent}%
            </div>
            <span className="text-[11px] text-ink-muted mt-1 block">
              Out of {grandTotalPoints.toFixed(1)} community points
            </span>
          </Card>

          <Card className="p-6 bg-paper-raised border-line">
            <div className="flex items-center justify-between text-xs font-mono text-ink-faint mb-2">
              <span>Merged Contributions</span>
              <GitPullRequest className="w-4 h-4 text-ink-muted" />
            </div>
            <div className="text-3xl font-bold font-mono text-ink">
              {activeContributions.length}
            </div>
            <span className="text-[11px] text-ink-muted mt-1 block">
              Logged via GitHub PR Webhook
            </span>
          </Card>
        </div>

        {/* Contributions List */}
        <div>
          <div className="flex items-center justify-between mb-4">
            <h2 className="text-lg font-bold text-ink flex items-center gap-2">
              <Calendar className="w-4 h-4 text-signal" />
              <span>Contribution History</span>
            </h2>
            <Link
              href="/contribute/leaderboard"
              className="text-xs font-mono text-signal hover:underline"
            >
              View Community Leaderboard →
            </Link>
          </div>

          {activeContributions.length === 0 ? (
            <Card className="p-8 text-center bg-paper-raised">
              <GitPullRequest className="w-8 h-8 text-ink-faint mx-auto mb-3" />
              <h3 className="text-sm font-bold text-ink mb-1">
                No Merged PRs Logged Yet
              </h3>
              <p className="text-xs text-ink-muted max-w-md mx-auto mb-4 leading-relaxed">
                Open a PR in the RIP repository, label it with a size tag (`size:small`, `size:medium`, `size:large`), and once merged it will automatically appear here.
              </p>
              <Link
                href="https://github.com/pratiksingh1702/RIP/issues"
                target="_blank"
                rel="noopener noreferrer"
              >
                <Button size="sm" variant="primary" className="gap-1.5 font-mono text-xs">
                  <span>Browse Open Issues</span>
                  <ArrowRight className="w-3.5 h-3.5" />
                </Button>
              </Link>
            </Card>
          ) : (
            <div className="overflow-x-auto border border-line rounded-md bg-paper-raised">
              <table className="w-full text-left text-xs font-sans">
                <thead className="bg-paper-sunken border-b border-line font-mono text-xs uppercase text-ink-faint">
                  <tr>
                    <th className="p-3 font-semibold text-ink">Event / Type</th>
                    <th className="p-3 font-semibold text-ink">Points</th>
                    <th className="p-3 font-semibold text-ink">Details / Note</th>
                    <th className="p-3 font-semibold text-ink">Merged Date</th>
                    <th className="p-3 font-semibold text-ink text-right">Link</th>
                  </tr>
                </thead>
                <tbody className="divide-y divide-line">
                  {activeContributions.map((item) => (
                    <tr key={item.id} className="hover:bg-paper-sunken/40">
                      <td className="p-3 font-mono font-semibold text-ink">
                        {item.type}
                      </td>
                      <td className="p-3 font-mono font-bold text-signal">
                        +{item.points} pts
                      </td>
                      <td className="p-3 text-ink-muted">
                        {item.note || `PR #${item.prNumber}`}
                      </td>
                      <td className="p-3 font-mono text-ink-faint">
                        {new Date(item.mergedAt).toLocaleDateString()}
                      </td>
                      <td className="p-3 text-right">
                        {item.sourceUrl ? (
                          <Link
                            href={item.sourceUrl}
                            target="_blank"
                            rel="noopener noreferrer"
                            className="inline-flex items-center gap-1 text-signal hover:underline font-mono"
                          >
                            <span>PR #{item.prNumber}</span>
                            <ExternalLink className="w-3 h-3" />
                          </Link>
                        ) : (
                          <span className="text-ink-faint font-mono">—</span>
                        )}
                      </td>
                    </tr>
                  ))}
                </tbody>
              </table>
            </div>
          )}
        </div>
      </SectionWrapper>
    </div>
  );
}
