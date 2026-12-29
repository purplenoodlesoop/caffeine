import { createCssVariablesTheme, createHighlighter } from "shiki";

const theme = createCssVariablesTheme({ name: "roast", variablePrefix: "--code-" });

const highlighter = await createHighlighter({
  langs: ["dart", "yaml", "shellscript"],
  themes: [theme],
});

const known = new Set(["dart", "yaml", "sh"]);

export const highlight = (code: string, language: string): string =>
  highlighter.codeToHtml(code.trim(), {
    lang: known.has(language) ? language : "text",
    theme: "roast",
  });
