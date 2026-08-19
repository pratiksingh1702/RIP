import NextAuth from "next-auth";
import GitHub from "next-auth/providers/github";
import { db } from "./db";
import { Role } from "@prisma/client";

export const { handlers, auth, signIn, signOut } = NextAuth({
  trustHost: true,
  secret:
    process.env.AUTH_SECRET ||
    process.env.NEXTAUTH_SECRET ||
    "dev-secret-key-32-chars-long-for-production",
  providers: [
    GitHub({
      clientId: process.env.GITHUB_CLIENT_ID || "",
      clientSecret: process.env.GITHUB_CLIENT_SECRET || "",
    }),
  ],
  session: {
    strategy: "jwt",
    maxAge: 30 * 24 * 60 * 60, // 30 days persistence
  },
  callbacks: {
    async jwt({ token, user, profile }) {
      if (user) {
        token.id = user.id;
      }
      if (profile) {
        const login = (profile.login as string) || profile.name || "";
        const avatar =
          (profile.avatar_url as string) ||
          (profile.picture as string) ||
          (login ? `https://github.com/${login}.png` : "");
        token.githubLogin = login;
        token.avatarUrl = avatar;
        token.picture = avatar;
        token.githubId = String(profile.id);
      }
      return token;
    },
    async signIn({ user, profile }) {
      if (!profile) return true;

      const githubId = String(profile.id || user.id);
      const githubLogin =
        (profile.login as string) ||
        user.email?.split("@")[0] ||
        `user_${githubId}`;
      const avatarUrl =
        (profile.avatar_url as string) ||
        user.image ||
        (githubLogin ? `https://github.com/${githubLogin}.png` : "");
      const name = user.name || (profile.name as string) || githubLogin;

      try {
        const existing = await db.contributor.findFirst({
          where: {
            OR: [{ githubId }, { githubLogin }],
          },
        });

        if (existing) {
          await db.contributor.update({
            where: { id: existing.id },
            data: {
              githubId,
              githubLogin,
              name,
              avatarUrl,
            },
          });
        } else {
          await db.contributor.create({
            data: {
              githubId,
              githubLogin,
              name,
              avatarUrl,
              role: Role.CONTRIBUTOR,
            },
          });
        }
      } catch (err) {
        console.error("[Auth] Error syncing contributor:", err);
      }

      return true;
    },
    async session({ session, token }) {
      if (session.user) {
        const githubLogin =
          (token.githubLogin as string) || session.user.name || "";
        const directAvatar =
          (token.avatarUrl as string) ||
          (token.picture as string) ||
          (githubLogin ? `https://github.com/${githubLogin}.png` : "");

        session.user.image = directAvatar || session.user.image;
        (session.user as any).githubLogin = githubLogin;

        try {
          const contributor = await db.contributor.findFirst({
            where: {
              OR: [
                { githubId: String(token.githubId || token.sub) },
                { githubLogin: githubLogin },
              ],
            },
          });
          if (contributor) {
            session.user.id = contributor.id;
            if (contributor.avatarUrl) {
              session.user.image = contributor.avatarUrl;
            }
            (session.user as any).role = contributor.role;
            (session.user as any).githubLogin = contributor.githubLogin;
          }
        } catch (e) {
          console.error("[Auth] Session query error:", e);
        }
      }
      return session;
    },
  },
  pages: {
    signIn: "/login",
    error: "/login",
  },
});
