import { describe, it, expect } from "vitest";
import crypto from "crypto";
import { verifyGitHubWebhookSignature } from "../lib/github";
import { pointAdjustmentSchema } from "../lib/validations";

describe("GitHub Webhook & Validation Tests", () => {
  const secret = "test_webhook_secret_key_123";
  const rawBody = JSON.stringify({ action: "closed", pull_request: { number: 42, merged: true } });

  it("verifies valid HMAC SHA-256 signature correctly", () => {
    const validSignature = `sha256=${crypto
      .createHmac("sha256", secret)
      .update(rawBody)
      .digest("hex")}`;

    expect(verifyGitHubWebhookSignature(rawBody, validSignature, secret)).toBe(true);
  });

  it("rejects invalid or tampered signature", () => {
    const invalidSignature = "sha256=invalid_hex_string_signature";
    expect(verifyGitHubWebhookSignature(rawBody, invalidSignature, secret)).toBe(false);
  });

  it("validates admin point adjustment payload schema", () => {
    const validPayload = {
      contributorGithubLogin: "pratiksingh1702",
      points: 5.0,
      note: "Manual bonus for UI architecture refactoring",
    };

    const parsed = pointAdjustmentSchema.safeParse(validPayload);
    expect(parsed.success).toBe(true);

    const invalidPayload = {
      contributorGithubLogin: "",
      points: 999, // exceeds max
      note: "a", // too short
    };
    const invalidParsed = pointAdjustmentSchema.safeParse(invalidPayload);
    expect(invalidParsed.success).toBe(false);
  });
});
