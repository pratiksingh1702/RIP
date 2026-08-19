export const POINT_VALUES = {
  PR_SMALL: 1.0,
  PR_MEDIUM: 3.0,
  PR_LARGE: 6.0,
  REVIEW: 0.5,
  TRIAGE: 0.5,
  DOCS: 1.0,
} as const;

export type PointContributionType = keyof typeof POINT_VALUES | "MANUAL_ADJUSTMENT";

export const DEFAULT_POOL_PERCENT = 0.4; // 40%
export const ROLLING_WINDOW_DAYS = 365;

/**
 * Checks if a given mergedAt date falls within the trailing 365-day active window.
 */
export function isWithinRolling365Days(mergedAt: Date, referenceDate: Date = new Date()): boolean {
  const windowStart = new Date(referenceDate.getTime() - ROLLING_WINDOW_DAYS * 24 * 60 * 60 * 1000);
  return mergedAt >= windowStart && mergedAt <= referenceDate;
}

/**
 * Calculates a contributor's percentage share of the active total pool.
 * Returns 0 if totalPoints is <= 0.
 */
export function calculateSharePercentage(contributorPoints: number, totalPoints: number): number {
  if (totalPoints <= 0 || contributorPoints <= 0) return 0;
  return Number(((contributorPoints / totalPoints) * 100).toFixed(2));
}

/**
 * Calculates estimated profit-share payout based on formula:
 * payout = (your_points / total_points) * (net_profit * pool_percent)
 */
export function calculateEstimatedPayout(
  contributorPoints: number,
  totalPoints: number,
  netProfit: number,
  poolPercent: number = DEFAULT_POOL_PERCENT
): number {
  if (totalPoints <= 0 || contributorPoints <= 0 || netProfit <= 0) return 0;
  const pool = netProfit * poolPercent;
  const rawPayout = (contributorPoints / totalPoints) * pool;
  return Number(rawPayout.toFixed(2));
}

/**
 * Aggregates contributions into ranked contributor points within rolling 365 days.
 */
export function aggregateActivePoints<T extends { contributorId: string; points: number; mergedAt: Date }>(
  contributions: T[],
  referenceDate: Date = new Date()
): Map<string, number> {
  const pointsMap = new Map<string, number>();

  for (const item of contributions) {
    if (isWithinRolling365Days(new Date(item.mergedAt), referenceDate)) {
      const current = pointsMap.get(item.contributorId) || 0;
      pointsMap.set(item.contributorId, current + item.points);
    }
  }

  return pointsMap;
}
