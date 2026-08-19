import React from "react";
import { notFound } from "next/navigation";
import { MDXRemote } from "next-mdx-remote/rsc";
import { getDocBySlug, getAllDocs } from "@/lib/docs";
import { Eyebrow } from "@/components/shared/Eyebrow";
import { CodeBlock } from "@/components/docs/CodeBlock";
import { DocsSearch } from "@/components/docs/DocsSearch";

interface DocPageProps {
  params: Promise<{
    slug: string[];
  }>;
}

export async function generateStaticParams() {
  const docs = getAllDocs();
  return docs.map((doc) => ({
    slug: doc.slug.split("/"),
  }));
}

const mdxComponents = {
  Eyebrow,
  pre: ({ children }: React.HTMLAttributes<HTMLPreElement>) => {
    return <>{children}</>;
  },
  code: ({ children, className }: React.HTMLAttributes<HTMLElement>) => {
    if (className) {
      return <CodeBlock className={className}>{children}</CodeBlock>;
    }
    return (
      <code className="bg-paper-sunken text-ink px-1.5 py-0.5 rounded text-xs font-mono border border-line">
        {children}
      </code>
    );
  },
  h1: ({ children }: React.HTMLAttributes<HTMLHeadingElement>) => (
    <h1 className="font-serif text-3xl sm:text-4xl text-ink font-normal tracking-tight mb-4 mt-2">
      {children}
    </h1>
  ),
  h2: ({ children }: React.HTMLAttributes<HTMLHeadingElement>) => (
    <h2 className="text-xl sm:text-2xl font-bold text-ink tracking-tight mt-8 mb-4 border-b border-line pb-2">
      {children}
    </h2>
  ),
  h3: ({ children }: React.HTMLAttributes<HTMLHeadingElement>) => (
    <h3 className="text-lg font-bold text-ink tracking-tight mt-6 mb-3">
      {children}
    </h3>
  ),
  p: ({ children }: React.HTMLAttributes<HTMLParagraphElement>) => (
    <p className="text-sm sm:text-base text-ink-muted leading-relaxed mb-4">
      {children}
    </p>
  ),
  ul: ({ children }: React.HTMLAttributes<HTMLUListElement>) => (
    <ul className="list-disc list-inside space-y-1 text-sm sm:text-base text-ink-muted mb-4 pl-2">
      {children}
    </ul>
  ),
  ol: ({ children }: React.HTMLAttributes<HTMLOListElement>) => (
    <ol className="list-decimal list-inside space-y-1 text-sm sm:text-base text-ink-muted mb-4 pl-2">
      {children}
    </ol>
  ),
  table: ({ children }: React.HTMLAttributes<HTMLTableElement>) => (
    <div className="overflow-x-auto my-6 border border-line rounded-md">
      <table className="w-full text-left text-xs sm:text-sm">{children}</table>
    </div>
  ),
  thead: ({ children }: React.HTMLAttributes<HTMLTableSectionElement>) => (
    <thead className="bg-paper-sunken border-b border-line font-mono text-xs uppercase text-ink-faint">
      {children}
    </thead>
  ),
  th: ({ children }: React.HTMLAttributes<HTMLTableCellElement>) => (
    <th className="p-3 font-semibold text-ink">{children}</th>
  ),
  td: ({ children }: React.HTMLAttributes<HTMLTableCellElement>) => (
    <td className="p-3 border-b border-line text-ink-muted font-mono text-xs">
      {children}
    </td>
  ),
};

export default async function DocSlugPage({ params }: DocPageProps) {
  const { slug } = await params;
  const doc = getDocBySlug(slug);

  if (!doc) {
    notFound();
  }

  return (
    <article className="max-w-3xl">
      <div className="hidden md:block mb-8">
        <DocsSearch />
      </div>

      <div className="mb-4">
        <Eyebrow
          tag={`docs · ${slug.join("/")}`}
          label={doc.category || "Documentation"}
        />
      </div>

      <div className="prose prose-slate max-w-none">
        <MDXRemote source={doc.content} components={mdxComponents} />
      </div>
    </article>
  );
}
