import { z } from "zod";

export const pointAdjustmentSchema = z.object({
  contributorGithubLogin: z.string().min(1, "GitHub login is required"),
  points: z.number().min(-100).max(100),
  note: z.string().min(3, "Note must explain the adjustment reason"),
  repo: z.string().optional(),
  sourceUrl: z.string().url().optional(),
});

export type PointAdjustmentInput = z.infer<typeof pointAdjustmentSchema>;
