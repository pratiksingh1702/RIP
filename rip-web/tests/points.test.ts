import { describe, it, expect } from "vitest";
import {
  calculateSharePercentage,
  calculateEstimatedPayout,
  isWithinRolling365Days,
  aggregateActivePoints,
  POINT_VALUES,
} from "../lib/points";

describe("Point Calculation Engine", () => {
  it("verifies constant point values match spec", () => {
    expect(POINT_VALUES.PR_SMALL).toBe(1.0);
    expect(POINT_VALUES.PR_MEDIUM).toBe(3.0);
    expect(POINT_VALUES.PR_LARGE).toBe(6.0);
    expect(POINT_VALUES.REVIEW).toBe(0.5);
    expect(POINT_VALUES.TRIAGE).toBe(0.5);
    expect(POINT_VALUES.DOCS).toBe(1.0);
  });

  it("calculates share percentage accurately", () => {
    expect(calculateSharePercentage(50, 100)).toBe(50.0);
    expect(calculateSharePercentage(25, 100)).toBe(25.0);
    expect(calculateSharePercentage(1, 3)).toBe(33.33);
    expect(calculateSharePercentage(0, 100)).toBe(0);
    expect(calculateSharePercentage(10, 0)).toBe(0);
  });

  it("calculates estimated profit payouts with pool percent", () => {
    // Net profit = $100,000, Pool = 40% ($40,000)
    // Contributor has 25 out of 100 points -> 25% of $40,000 = $10,000
    const payout = calculateEstimatedPayout(25, 100, 100000, 0.4);
    expect(payout).toBe(10000.0);
  });

  it("filters contributions by rolling 365-day active window", () => {
    const now = new Date("2026-08-19T00:00:00Z");

    const recentDate = new Date("2026-06-01T00:00:00Z"); // ~80 days ago -> Active
    const boundaryDate = new Date("2025-08-20T00:00:00Z"); // 364 days ago -> Active
    const expiredDate = new Date("2025-08-01T00:00:00Z"); // 383 days ago -> Expired

    expect(isWithinRolling365Days(recentDate, now)).toBe(true);
    expect(isWithinRolling365Days(boundaryDate, now)).toBe(true);
    expect(isWithinRolling365Days(expiredDate, now)).toBe(false);
  });

  it("aggregates active points across multiple contributors", () => {
    const now = new Date("2026-08-19T00:00:00Z");
    const contributions = [
      { contributorId: "user-1", points: 6, mergedAt: new Date("2026-07-01") },
      { contributorId: "user-1", points: 3, mergedAt: new Date("2026-08-01") },
      { contributorId: "user-1", points: 10, mergedAt: new Date("2024-01-01") }, // Expired (>365d)
      { contributorId: "user-2", points: 1, mergedAt: new Date("2026-05-15") },
    ];

    const activeMap = aggregateActivePoints(contributions, now);

    expect(activeMap.get("user-1")).toBe(9); // 6 + 3
    expect(activeMap.get("user-2")).toBe(1);
    expect(activeMap.size).toBe(2);
  });
});
