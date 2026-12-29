import { createGlobalTheme } from "@vanilla-extract/css";

export const vars = createGlobalTheme(":root", {
  color: {
    tomato: "#bd3f24",
    tomatoDark: "#852915",
    cream: "#fff3df",
    paper: "#fffaf0",
    crease: "#dcc9ac",
    butter: "#f4bd55",
    espresso: "#2a1710",
    roast: "#6d3b20",
    husk: "#6f5645",
    peach: "#ffa67c",
  },
  font: {
    display: 'Chango, "Arial Black", Georgia, serif',
    body: '"Courier Prime", "Courier New", Courier, monospace',
  },
});

export const phone = "(max-width: 860px)";
export const still = "(prefers-reduced-motion: reduce)";
