import React from "react";
import { DocsSidebar } from "@/components/docs/DocsSidebar";
import { DocsSearch } from "@/components/docs/DocsSearch";

export default function DocsLayout({
  children,
}: {
  children: React.ReactNode;
}) {
  return (
    <div className="pt-20 pb-20 font-sans min-h-screen">
      <div className="max-w-[1120px] mx-auto px-4 sm:px-6 lg:px-8">
        <div className="md:hidden pt-4 pb-2">
          <DocsSearch />
        </div>
        <div className="flex gap-10">
          <DocsSidebar />
          <div className="flex-1 py-6 min-w-0">{children}</div>
        </div>
      </div>
    </div>
  );
}
