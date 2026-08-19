import { PrismaClient, Role, ContributionType } from "@prisma/client";

const prisma = new PrismaClient();

async function main() {
  console.log("[Seed] Seeding sample contributors and contributions...");

  // Clean existing seed data
  await prisma.contribution.deleteMany();
  await prisma.contributor.deleteMany();
  await prisma.payoutPeriod.deleteMany();

  // Create Payout Period
  const period = await prisma.payoutPeriod.create({
    data: {
      label: "Q1 2027",
      startDate: new Date("2027-01-01"),
      endDate: new Date("2027-03-31"),
      netProfit: 25000,
      poolPercent: 0.4,
      published: true,
    },
  });

  // Contributors
  const c1 = await prisma.contributor.create({
    data: {
      githubId: "gh_pratik",
      githubLogin: "pratiksingh1702",
      name: "Pratik Singh",
      avatarUrl: "https://avatars.githubusercontent.com/u/10293847?v=4",
      role: Role.ADMIN,
    },
  });

  const c2 = await prisma.contributor.create({
    data: {
      githubId: "gh_alex",
      githubLogin: "alex-ast-dev",
      name: "Alex Rivera",
      avatarUrl: "https://avatars.githubusercontent.com/u/20394857?v=4",
      role: Role.MAINTAINER,
    },
  });

  const c3 = await prisma.contributor.create({
    data: {
      githubId: "gh_elena",
      githubLogin: "elena-rust",
      name: "Elena Rostova",
      avatarUrl: "https://avatars.githubusercontent.com/u/30495867?v=4",
      role: Role.CONTRIBUTOR,
    },
  });

  const c4 = await prisma.contributor.create({
    data: {
      githubId: "gh_dev_marcus",
      githubLogin: "marcus-k",
      name: "Marcus Chen",
      avatarUrl: "https://avatars.githubusercontent.com/u/40596877?v=4",
      role: Role.CONTRIBUTOR,
    },
  });

  const now = new Date();

  // Seed Contributions
  await prisma.contribution.createMany({
    data: [
      {
        contributorId: c1.id,
        type: ContributionType.PR_LARGE,
        points: 6.0,
        sourceUrl: "https://github.com/pratiksingh1702/RIP/pull/1",
        prNumber: 1,
        repo: "RIP",
        mergedAt: new Date(now.getTime() - 15 * 24 * 60 * 60 * 1000),
        note: "Initial Tree-Sitter AST parser implementation",
      },
      {
        contributorId: c1.id,
        type: ContributionType.PR_MEDIUM,
        points: 3.0,
        sourceUrl: "https://github.com/pratiksingh1702/RIP/pull/4",
        prNumber: 4,
        repo: "RIP",
        mergedAt: new Date(now.getTime() - 5 * 24 * 60 * 60 * 1000),
        note: "Add 7-stage Context Gateway pipeline",
      },
      {
        contributorId: c2.id,
        type: ContributionType.PR_LARGE,
        points: 6.0,
        sourceUrl: "https://github.com/pratiksingh1702/RIP/pull/2",
        prNumber: 2,
        repo: "RIP",
        mergedAt: new Date(now.getTime() - 20 * 24 * 60 * 60 * 1000),
        note: "PostgreSQL session store and advisory conflict lock checker",
      },
      {
        contributorId: c3.id,
        type: ContributionType.PR_MEDIUM,
        points: 3.0,
        sourceUrl: "https://github.com/pratiksingh1702/RIP/pull/3",
        prNumber: 3,
        repo: "RIP",
        mergedAt: new Date(now.getTime() - 10 * 24 * 60 * 60 * 1000),
        note: "Tree-Sitter Rust grammar integration",
      },
      {
        contributorId: c3.id,
        type: ContributionType.DOCS,
        points: 1.0,
        sourceUrl: "https://github.com/pratiksingh1702/RIP/pull/6",
        prNumber: 6,
        repo: "RIP",
        mergedAt: new Date(now.getTime() - 2 * 24 * 60 * 60 * 1000),
        note: "Add documentation for MCP server configuration",
      },
      {
        contributorId: c4.id,
        type: ContributionType.PR_SMALL,
        points: 1.0,
        sourceUrl: "https://github.com/pratiksingh1702/RIP/pull/5",
        prNumber: 5,
        repo: "RIP",
        mergedAt: new Date(now.getTime() - 8 * 24 * 60 * 60 * 1000),
        note: "Fix typo in CLI help text",
      },
      {
        contributorId: c4.id,
        type: ContributionType.REVIEW,
        points: 0.5,
        sourceUrl: "https://github.com/pratiksingh1702/RIP/pull/4",
        prNumber: 4,
        repo: "RIP",
        mergedAt: new Date(now.getTime() - 4 * 24 * 60 * 60 * 1000),
        note: "PR code review on pipeline stages",
      },
    ],
  });

  console.log("[Seed] Database seeded successfully!");
}

main()
  .catch((e) => {
    console.error("[Seed Error]", e);
    process.exit(1);
  })
  .finally(async () => {
    await prisma.$disconnect();
  });
