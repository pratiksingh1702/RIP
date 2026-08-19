import fs from "fs";
import path from "path";
import matter from "gray-matter";
import { DOC_NAVIGATION, type NavCategory, type NavItem } from "./docs-nav";

export { DOC_NAVIGATION, type NavCategory, type NavItem };

const DOCS_DIR = path.join(process.cwd(), "content", "docs");

export interface DocMetadata {
  slug: string;
  title: string;
  description?: string;
  order?: number;
  category?: string;
}

export interface DocPage extends DocMetadata {
  content: string;
}

export function getDocBySlug(slugArray: string[]): DocPage | null {
  const fullSlug = slugArray.join("/");
  let filePath = path.join(DOCS_DIR, `${fullSlug}.mdx`);

  if (!fs.existsSync(filePath)) {
    // Check for overview.mdx in directory
    const overviewPath = path.join(DOCS_DIR, fullSlug, "overview.mdx");
    if (fs.existsSync(overviewPath)) {
      filePath = overviewPath;
    } else {
      // Check for first file in directory
      const dirPath = path.join(DOCS_DIR, fullSlug);
      if (fs.existsSync(dirPath) && fs.statSync(dirPath).isDirectory()) {
        const entries = fs.readdirSync(dirPath).filter((f) => f.endsWith(".mdx"));
        if (entries.length > 0) {
          filePath = path.join(dirPath, entries[0]);
        } else {
          return null;
        }
      } else {
        return null;
      }
    }
  }

  const rawContent = fs.readFileSync(filePath, "utf8");
  const { data, content } = matter(rawContent);

  return {
    slug: fullSlug,
    title: data.title || slugArray[slugArray.length - 1],
    description: data.description || "",
    order: data.order || 99,
    category: data.category || "Documentation",
    content,
  };
}

export function getAllDocs(): DocMetadata[] {
  const files: string[] = [];

  function scanDir(dir: string, base: string = "") {
    if (!fs.existsSync(dir)) return;
    const entries = fs.readdirSync(dir, { withFileTypes: true });
    for (const entry of entries) {
      if (entry.isDirectory()) {
        scanDir(path.join(dir, entry.name), path.join(base, entry.name));
      } else if (entry.name.endsWith(".mdx")) {
        const relative = path.join(base, entry.name.replace(/\.mdx$/, ""));
        files.push(relative.replace(/\\/g, "/"));
      }
    }
  }

  scanDir(DOCS_DIR);

  const docs = files
    .map((slug) => {
      const doc = getDocBySlug(slug.split("/"));
      return doc
        ? {
            slug: doc.slug,
            title: doc.title,
            description: doc.description,
            order: doc.order,
            category: doc.category,
          }
        : null;
    })
    .filter(Boolean) as DocMetadata[];

  return docs.sort((a, b) => (a.order || 99) - (b.order || 99));
}
