"use client";

import React, { useState } from "react";
import Link from "next/link";
import { signIn } from "next-auth/react";
import { SectionWrapper } from "@/components/shared/SectionWrapper";
import { Button } from "@/components/ui/button";
import { Card } from "@/components/ui/card";
import { Github, ArrowLeft, Shield, Loader2 } from "lucide-react";

export default function LoginPage() {
  const [loading, setLoading] = useState(false);

  const handleSignIn = async () => {
    setLoading(true);
    try {
      await signIn("github", { callbackUrl: "/dashboard" });
    } catch (err) {
      console.error("Sign-in error:", err);
      setLoading(false);
    }
  };

  return (
    <div className="pt-32 pb-24 font-sans min-h-screen">
      <SectionWrapper>
        <div className="max-w-md mx-auto">
          <Link
            href="/"
            className="inline-flex items-center gap-1.5 text-xs font-mono text-ink-muted hover:text-signal mb-6"
          >
            <ArrowLeft className="w-3.5 h-3.5" />
            <span>Return to Homepage</span>
          </Link>

          <Card className="p-8 bg-paper-raised border-line-strong shadow-sm text-center">
            <div className="w-12 h-12 rounded-full bg-signal-dim flex items-center justify-center text-signal mx-auto mb-4">
              <Shield className="w-6 h-6" />
            </div>

            <h1 className="text-2xl font-bold text-ink mb-2">
              Sign In with GitHub
            </h1>
            <p className="text-xs sm:text-sm text-ink-muted leading-relaxed mb-8">
              Connect the GitHub account you use for code contributions to access your dashboard and track earned profit-share points.
            </p>

            <Button
              onClick={handleSignIn}
              disabled={loading}
              size="lg"
              className="w-full gap-2.5 font-mono text-xs cursor-pointer"
            >
              {loading ? (
                <Loader2 className="w-4 h-4 animate-spin" />
              ) : (
                <Github className="w-4 h-4" />
              )}
              <span>{loading ? "Redirecting to GitHub..." : "Continue with GitHub OAuth"}</span>
            </Button>

            <div className="mt-8 pt-6 border-t border-line text-[11px] font-mono text-ink-faint leading-relaxed">
              We only request read access to your public GitHub profile and PR history for automatic point ledger attribution.
            </div>
          </Card>
        </div>
      </SectionWrapper>
    </div>
  );
}
