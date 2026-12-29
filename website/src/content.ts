type Document = {
  readonly meta: { readonly [key: string]: string };
  readonly html: string;
};

export type Page = {
  readonly path: string;
  readonly title: string;
  readonly order: number;
  readonly section: string;
  readonly html: string;
};

const docs = import.meta.glob<Document>("../content/docs/*.md", { eager: true });

export const pages: readonly Page[] = Object.entries(docs)
  .map(([file, { meta, html }]) => {
    const name = file.replaceAll(/^.*\/|\.md$/gu, "");
    return {
      path: `/docs/${name}`,
      title: meta["title"] ?? name,
      order: Number(meta["order"] ?? "99"),
      section: meta["section"] ?? "",
      html,
    };
  })
  .toSorted((a, b) => a.order - b.order);

const trimmed = (url: string): string => url.replace(/[?#].*$/u, "").replace(/\/$/u, "");

export const pageAt = (url: string): Page | undefined => {
  const path = trimmed(url);
  return path === "/docs" ? pages[0] : pages.find((page) => page.path === path);
};

export const sections: readonly { readonly name: string; readonly pages: readonly Page[] }[] = [
  ...new Set(pages.map((page) => page.section)),
].map((name) => ({ name, pages: pages.filter((page) => page.section === name) }));

export const titleOf = (url: string): string => {
  const page = pageAt(url);
  return page === undefined ? "caffeine: state that takes orders" : `${page.title} · caffeine`;
};
