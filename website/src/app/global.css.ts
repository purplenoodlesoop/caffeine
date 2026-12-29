import { globalStyle, style } from "@vanilla-extract/css";
import { still, vars } from "./theme.css.ts";

globalStyle("*, *::before, *::after", { boxSizing: "border-box", margin: 0, padding: 0 });

globalStyle("html", {
  scrollBehavior: "smooth",
  WebkitTextSizeAdjust: "100%",
  "@media": { [still]: { scrollBehavior: "auto" } },
});

globalStyle("body", {
  background: vars.color.tomato,
  color: vars.color.espresso,
  font: `17px/1.55 ${vars.font.body}`,
});

globalStyle("a", {
  color: "inherit",
  textUnderlineOffset: "3px",
  textDecorationThickness: "1.5px",
});

globalStyle("button", {
  font: "inherit",
  color: "inherit",
  background: "none",
  border: 0,
  cursor: "pointer",
  touchAction: "manipulation",
  WebkitTapHighlightColor: "transparent",
});

globalStyle(":focus-visible", {
  outline: "3px solid currentColor",
  outlineOffset: "4px",
  borderRadius: "3px",
});

globalStyle("ul, ol", { listStyle: "none" });

globalStyle("h1, h2, h3", { fontFamily: vars.font.display, fontWeight: 400, lineHeight: 1 });

globalStyle("pre", {
  font: `16px/1.6 ${vars.font.body}`,
  overflowX: "auto",
  background: "none !important",
});

globalStyle("code", { font: "inherit" });

globalStyle(":root", {
  vars: {
    "--code-foreground": vars.color.espresso,
    "--code-background": "transparent",
    "--code-token-constant": vars.color.tomatoDark,
    "--code-token-string": vars.color.roast,
    "--code-token-string-expression": vars.color.roast,
    "--code-token-comment": vars.color.husk,
    "--code-token-keyword": vars.color.tomato,
    "--code-token-parameter": vars.color.espresso,
    "--code-token-function": vars.color.tomatoDark,
    "--code-token-punctuation": vars.color.husk,
    "--code-token-link": vars.color.tomato,
  },
});

export const dark = style({
  background: vars.color.espresso,
  color: vars.color.cream,
  vars: {
    "--code-foreground": "#ffe2c4",
    "--code-token-constant": vars.color.butter,
    "--code-token-string": vars.color.butter,
    "--code-token-string-expression": vars.color.butter,
    "--code-token-comment": "#b99b86",
    "--code-token-keyword": vars.color.peach,
    "--code-token-parameter": "#ffe2c4",
    "--code-token-function": vars.color.cream,
    "--code-token-punctuation": "#c9ab93",
    "--code-token-link": vars.color.peach,
  },
});

export const wide = style({
  width: "100%",
  maxWidth: "1360px",
  marginInline: "auto",
  paddingInline: "clamp(18px, 3.2vw, 40px)",
});

export const skip = style({
  position: "absolute",
  left: "-9999px",
  top: 0,
  zIndex: 9,
  padding: "10px 16px",
  background: vars.color.espresso,
  color: vars.color.cream,
  selectors: { "&:focus": { left: 0 } },
});
