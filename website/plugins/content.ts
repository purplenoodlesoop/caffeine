import { Marked } from "marked";
import type { Plugin } from "vite";
import { highlight } from "./highlight.ts";

type FrontMatter = { readonly [key: string]: string };

const parseFrontMatter = (
  source: string,
): { readonly meta: FrontMatter; readonly body: string } => {
  const match = /^---\n([\s\S]*?)\n---\n/u.exec(source);
  if (match === null || match[1] === undefined) {
    return { meta: {}, body: source };
  }
  const meta = Object.fromEntries(
    match[1]
      .split("\n")
      .map((line) => line.split(/:\s(.*)/u))
      .filter((parts): parts is [string, string, string] => parts.length >= 2)
      .map(([key, value]) => [key.trim(), value.trim()]),
  );
  return { meta, body: source.slice(match[0].length) };
};

const anchorOf = (text: string): string =>
  text
    .toLowerCase()
    .replaceAll(/<[^>]*>|[^a-z0-9\s-]/gu, "")
    .trim()
    .replaceAll(/\s+/gu, "-");

const marked = new Marked({
  gfm: true,
  renderer: {
    code: ({ text, lang }) => highlight(text, lang ?? "text"),
    heading({ tokens, depth, text }) {
      const anchor = anchorOf(text);
      return `<h${depth} id="${anchor}">${this.parser.parseInline(tokens)}</h${depth}>`;
    },
    table({ header, rows }) {
      const row = (cells: typeof header, tag: "td" | "th"): string =>
        `<tr>${cells.map((cell) => `<${tag}>${this.parser.parseInline(cell.tokens)}</${tag}>`).join("")}</tr>`;
      const body = rows.map((cells) => row(cells, "td")).join("");
      return `<div class="table" tabindex="0"><table><thead>${row(header, "th")}</thead><tbody>${body}</tbody></table></div>`;
    },
  },
});

const sample = "?sample";

export const content = (): Plugin => ({
  name: "caffeine-content",
  enforce: "pre",
  transform: (code, id) => {
    if (id.endsWith(".md")) {
      const { meta, body } = parseFrontMatter(code);
      const html = marked.parse(body, { async: false });
      return {
        code: `export const meta = ${JSON.stringify(meta)};\nexport const html = ${JSON.stringify(html)};`,
        map: null,
      };
    }
    if (id.endsWith(`.dart${sample}`)) {
      const shown = code.replaceAll(/^import .*\n/gmu, "");
      return {
        code: `export default ${JSON.stringify(highlight(shown, "dart"))};`,
        map: null,
      };
    }
    return null;
  },
});
