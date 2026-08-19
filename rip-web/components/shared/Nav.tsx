"use client";

import React, { useState, useEffect } from "react";
import Link from "next/link";
import { usePathname } from "next/navigation";
import { useSession, signOut } from "next-auth/react";
import { Terminal, Github, Menu, X, ArrowUpRight, User, LogOut } from "lucide-react";
import { Button } from "@/components/ui/button";

export function Nav() {
  const pathname = usePathname();
  const { data: session, status } = useSession();
  const [isScrolled, setIsScrolled] = useState(false);
  const [mobileOpen, setMobileOpen] = useState(false);
  const [userDropdownOpen, setUserDropdownOpen] = useState(false);

  useEffect(() => {
    const handleScroll = () => {
      setIsScrolled(window.scrollY > 20);
    };
    window.addEventListener("scroll", handleScroll);
    return () => window.removeEventListener("scroll", handleScroll);
  }, []);

  const navLinks = [
    { href: "/docs", label: "Docs" },
    { href: "/playground", label: "Playground" },
    { href: "/contribute", label: "Contribute" },
    { href: "/contribute/leaderboard", label: "Leaderboard" },
  ];

  return (
    <header className="fixed top-0 left-0 right-0 z-50 flex justify-center px-4 pt-4 pb-2 pointer-events-none">
      <nav
        className={`pointer-events-auto flex items-center justify-between gap-6 px-4 md:px-6 py-2.5 rounded-full border transition-all duration-200 max-w-[1120px] w-full ${
          isScrolled
            ? "bg-paper-raised/90 backdrop-blur-md border-line-strong shadow-sm"
            : "bg-paper-raised/70 backdrop-blur-sm border-line shadow-xs"
        }`}
      >
        {/* Brand */}
        <Link
          href="/"
          className="flex items-center gap-2.5 text-ink font-mono font-bold text-sm tracking-tight hover:opacity-80 transition-opacity group"
        >
          <img
            src="/favicon.svg"
            alt="Pyrion Logo"
            className="w-5 h-5 object-contain group-hover:scale-105 transition-transform"
          />
          <span className="font-mono tracking-normal font-bold">Pyrion</span>
          <span className="hidden sm:inline-block text-xs font-normal text-ink-muted border-l border-line pl-2">
            Context Gateway
          </span>
        </Link>

        {/* Desktop Links */}
        <div className="hidden md:flex items-center gap-1">
          {navLinks.map((link) => {
            const isActive =
              pathname === link.href ||
              (link.href !== "/" &&
                pathname.startsWith(link.href) &&
                link.href !== "/contribute");
            return (
              <Link
                key={link.href}
                href={link.href}
                className={`px-3 py-1.5 rounded-sm font-sans text-xs font-medium transition-colors ${
                  isActive
                    ? "text-signal font-semibold bg-signal-dim/50"
                    : "text-ink-muted hover:text-ink hover:bg-paper-sunken/60"
                }`}
              >
                {link.label}
              </Link>
            );
          })}
        </div>

        {/* Actions */}
        <div className="flex items-center gap-2 relative">
          <Link
            href="https://github.com/pratiksingh1702/RIP"
            target="_blank"
            rel="noopener noreferrer"
            className="hidden sm:flex items-center gap-1.5 text-ink-muted hover:text-ink px-2.5 py-1.5 rounded-sm font-mono text-xs hover:bg-paper-sunken/60 transition-colors"
          >
            <Github className="w-3.5 h-3.5" />
            <span>GitHub</span>
          </Link>

          {/* User Auth Status */}
          {status === "authenticated" && session?.user ? (
            <div className="relative">
              {(() => {
                const githubLogin =
                  (session.user as any)?.githubLogin ||
                  session.user.name ||
                  "";
                const avatarSrc =
                  session.user.image ||
                  (githubLogin
                    ? `https://github.com/${githubLogin}.png`
                    : undefined);

                return (
                  <button
                    onClick={() => setUserDropdownOpen(!userDropdownOpen)}
                    className="flex items-center gap-2 p-1 pr-2.5 rounded-full hover:bg-paper-sunken border border-line transition-colors cursor-pointer"
                    aria-label="User Profile Menu"
                  >
                    {avatarSrc ? (
                      <img
                        src={avatarSrc}
                        alt={githubLogin || "Profile"}
                        className="w-6 h-6 rounded-full object-cover border border-line"
                      />
                    ) : (
                      <div className="w-6 h-6 rounded-full bg-signal-dim text-signal flex items-center justify-center font-mono text-xs font-bold">
                        {(githubLogin || "U")[0]?.toUpperCase()}
                      </div>
                    )}
                    <span className="hidden sm:inline-block font-mono text-xs text-ink font-medium max-w-[100px] truncate">
                      {githubLogin || "Account"}
                    </span>
                  </button>
                );
              })()}

              {/* Profile Dropdown */}
              {userDropdownOpen && (
                <div
                  onMouseLeave={() => setUserDropdownOpen(false)}
                  className="absolute right-0 top-9 mt-2 w-48 bg-paper-raised border border-line-strong rounded-lg shadow-lg py-1 z-50 font-sans"
                >
                  <div className="px-3 py-2 border-b border-line">
                    <p className="text-xs font-semibold text-ink truncate">
                      {session.user.name || "Contributor"}
                    </p>
                    <p className="text-[11px] font-mono text-ink-muted truncate">
                      @{(session.user as any).githubLogin || "github"}
                    </p>
                  </div>
                  <Link
                    href="/dashboard"
                    onClick={() => setUserDropdownOpen(false)}
                    className="flex items-center gap-2 px-3 py-2 text-xs text-ink hover:text-signal hover:bg-paper-sunken transition-colors"
                  >
                    <User className="w-3.5 h-3.5" />
                    <span>Contributor Dashboard</span>
                  </Link>
                  <button
                    onClick={() => {
                      setUserDropdownOpen(false);
                      signOut({ callbackUrl: "/" });
                    }}
                    className="w-full flex items-center gap-2 px-3 py-2 text-xs text-flag hover:bg-paper-sunken transition-colors text-left cursor-pointer"
                  >
                    <LogOut className="w-3.5 h-3.5" />
                    <span>Sign Out</span>
                  </button>
                </div>
              )}
            </div>
          ) : (
            <Link href="/login">
              <Button
                variant="primary"
                size="sm"
                className="gap-1.5 font-mono text-xs"
              >
                <Github className="w-3.5 h-3.5" />
                <span>Sign In</span>
              </Button>
            </Link>
          )}

          {/* Mobile menu trigger */}
          <button
            onClick={() => setMobileOpen(!mobileOpen)}
            className="md:hidden p-1.5 text-ink hover:text-signal rounded-sm"
            aria-label="Toggle menu"
          >
            {mobileOpen ? (
              <X className="w-5 h-5" />
            ) : (
              <Menu className="w-5 h-5" />
            )}
          </button>
        </div>
      </nav>

      {/* Mobile Drawer */}
      {mobileOpen && (
        <div className="md:hidden pointer-events-auto fixed top-16 left-4 right-4 bg-paper-raised border border-line-strong rounded-lg p-4 shadow-lg flex flex-col gap-2">
          {navLinks.map((link) => (
            <Link
              key={link.href}
              href={link.href}
              onClick={() => setMobileOpen(false)}
              className="px-3 py-2 rounded-sm text-sm font-medium text-ink hover:text-signal hover:bg-paper-sunken transition-colors"
            >
              {link.label}
            </Link>
          ))}
          <div className="border-t border-line pt-2 mt-1 flex flex-col gap-2">
            {status === "authenticated" && session?.user ? (
              <>
                <Link
                  href="/dashboard"
                  onClick={() => setMobileOpen(false)}
                  className="flex items-center justify-between px-3 py-2 text-sm font-mono text-ink bg-paper-sunken rounded-sm"
                >
                  <div className="flex items-center gap-2">
                    {session.user.image && (
                      <img
                        src={session.user.image}
                        alt="Avatar"
                        className="w-5 h-5 rounded-full"
                      />
                    )}
                    <span>Dashboard (@{(session.user as any).githubLogin || session.user.name})</span>
                  </div>
                  <ArrowUpRight className="w-4 h-4" />
                </Link>
                <button
                  onClick={() => {
                    setMobileOpen(false);
                    signOut({ callbackUrl: "/" });
                  }}
                  className="flex items-center gap-2 px-3 py-2 text-sm font-mono text-flag hover:bg-paper-sunken rounded-sm text-left"
                >
                  <LogOut className="w-4 h-4" />
                  <span>Sign Out</span>
                </button>
              </>
            ) : (
              <Link
                href="/login"
                onClick={() => setMobileOpen(false)}
                className="flex items-center justify-between px-3 py-2 text-sm font-mono text-signal bg-signal-dim rounded-sm font-semibold"
              >
                <div className="flex items-center gap-2">
                  <Github className="w-4 h-4" />
                  <span>Sign In with GitHub</span>
                </div>
                <ArrowUpRight className="w-4 h-4" />
              </Link>
            )}

            <Link
              href="https://github.com/pratiksingh1702/RIP"
              target="_blank"
              rel="noopener noreferrer"
              className="flex items-center gap-2 px-3 py-2 text-sm font-mono text-ink-muted hover:text-ink"
            >
              <Github className="w-4 h-4" />
              <span>GitHub Repository</span>
            </Link>
          </div>
        </div>
      )}
    </header>
  );
}
