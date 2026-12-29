import { globalStyle, style } from "@vanilla-extract/css";
import { phone, vars } from "../app/theme.css.ts";

const band = "clamp(64px, 8vw, 116px)";

export const hero = style({ background: vars.color.tomato, color: vars.color.cream });

export const counter = style({
  display: "grid",
  gridTemplateColumns: "minmax(300px, 5fr) minmax(0, 7fr)",
  gridTemplateAreas: '"pitch receipt" "press receipt" ". real"',
  gridTemplateRows: "auto 1fr auto",
  columnGap: "50px",
  alignItems: "start",
  paddingBlock: "26px 64px",
  "@media": {
    [phone]: {
      gridTemplateColumns: "minmax(0, 1fr)",
      gridTemplateAreas: '"pitch" "receipt" "press" "real"',
      gridTemplateRows: "none",
      rowGap: "22px",
      paddingBlock: "10px 44px",
    },
  },
});

export const pitch = style({ gridArea: "pitch" });

export const headline = style({
  fontSize: "clamp(46px, 6.2vw, 92px)",
  lineHeight: 0.95,
  marginBottom: "24px",
});

export const lede = style({
  fontSize: "19px",
  maxWidth: "27em",
  marginBottom: "28px",
  "@media": { [phone]: { fontSize: "17px", marginBottom: "4px" } },
});

export const real = style({ gridArea: "real", marginTop: "22px", maxWidth: "46em" });

export const title = style({
  fontSize: "clamp(33px, 4.4vw, 62px)",
  textWrap: "balance",
  marginBottom: "22px",
});

export const code = style({ minWidth: 0 });

globalStyle(`${code} pre`, {
  paddingBlock: "4px",
  "@media": { [phone]: { fontSize: "13.6px" } },
});
globalStyle(`${code} mark`, {
  background: vars.color.peach,
  color: vars.color.espresso,
  fontWeight: 700,
  paddingInline: "4px",
});

const twoColumns = {
  display: "grid",
  gridTemplateColumns: "minmax(0, 1fr) minmax(0, 1fr)",
  gap: "clamp(32px, 5vw, 80px)",
  alignItems: "center",
  "@media": { [phone]: { gridTemplateColumns: "minmax(0, 1fr)" } },
} as const;

export const rule = style({ ...twoColumns, paddingBlock: "clamp(48px, 6vw, 84px)" });

export const words = style({
  display: "flex",
  flexWrap: "wrap",
  gap: "4px clamp(14px, 2vw, 24px)",
});

export const word = style({
  fontWeight: 700,
  fontSize: "clamp(18px, 1.6vw, 20px)",
  paddingBlock: "8px",
  color: vars.color.cream,
  selectors: {
    '&[aria-pressed="true"]': {
      color: vars.color.peach,
      textDecoration: "underline",
      textDecorationThickness: "3px",
      textUnderlineOffset: "6px",
    },
    "&:hover": { color: vars.color.peach },
  },
});

export const use = style({ marginTop: "12px", maxWidth: "36em", minHeight: "3.1em" });

export const menu = style({ background: vars.color.cream, paddingBlock: band });

export const dish = style({
  display: "grid",
  gridTemplateColumns: "minmax(0, 5fr) minmax(0, 7fr)",
  gap: "18px clamp(32px, 5vw, 80px)",
  paddingBlock: "34px",
  borderTop: `2px dashed ${vars.color.crease}`,
  selectors: { "&:last-child": { paddingBottom: 0 } },
  "@media": { [phone]: { gridTemplateColumns: "minmax(0, 1fr)" } },
});

export const dishName = style({
  fontSize: "clamp(27px, 3vw, 40px)",
  color: vars.color.tomato,
  marginBottom: "12px",
});

globalStyle(`${dish} p`, { maxWidth: "30em" });

export const till = style({ background: vars.color.butter, paddingBlock: band });

globalStyle(till, {
  vars: {
    "--code-token-keyword": vars.color.tomatoDark,
    "--code-token-string": vars.color.espresso,
    "--code-token-punctuation": vars.color.roast,
  },
});

export const halves = style(twoColumns);

const besideDemo = {
  display: "grid",
  gridTemplateRows: "auto 1fr",
  gap: "30px clamp(32px, 5vw, 80px)",
  "@media": {
    [phone]: {
      gridTemplateColumns: "minmax(0, 1fr)",
      gridTemplateAreas: '"words" "demo" "code"',
      gridTemplateRows: "none",
    },
  },
} as const;

export const demoRight = style({
  ...besideDemo,
  gridTemplateColumns: "minmax(0, 1fr) minmax(0, 1fr)",
  gridTemplateAreas: '"words demo" "code demo"',
});

export const demoLeft = style({
  ...besideDemo,
  gridTemplateColumns: "minmax(0, 13fr) minmax(0, 11fr)",
  gridTemplateAreas: '"demo words" "demo code"',
});

for (const split of [demoRight, demoLeft]) {
  globalStyle(`${split} > :nth-child(1)`, { gridArea: "words" });
  globalStyle(`${split} > :nth-child(2)`, { gridArea: "demo", alignSelf: "center" });
  globalStyle(`${split} > :nth-child(3)`, { gridArea: "code" });
}

export const words2 = style({ minWidth: 0, display: "grid", gap: "16px" });

globalStyle(`${words2} h2`, { marginBottom: "6px" });
globalStyle(`${words2} p`, { maxWidth: "36em" });
globalStyle(`${words2} p code`, { fontWeight: 700 });

export const pastries = style({ background: vars.color.cream, paddingBlock: band });

export const intro = style({
  ...twoColumns,
  alignItems: "end",
  gap: "8px clamp(32px, 5vw, 80px)",
  marginBottom: "36px",
});

export const behind = style({
  display: "grid",
  gridTemplateColumns: "minmax(0, 7fr) minmax(0, 5fr)",
  gap: "24px clamp(24px, 4vw, 60px)",
  alignItems: "start",
  marginTop: "36px",
  paddingTop: "28px",
  borderTop: `2px dashed ${vars.color.crease}`,
  "@media": { [phone]: { gridTemplateColumns: "minmax(0, 1fr)" } },
});

export const floor = style({
  background: vars.color.tomato,
  color: vars.color.cream,
  paddingBlock: band,
  vars: {
    "--code-foreground": vars.color.cream,
    "--code-token-constant": "#ffefc8",
    "--code-token-string": "#ffefc8",
    "--code-token-string-expression": "#ffefc8",
    "--code-token-keyword": "#ffefc8",
    "--code-token-function": vars.color.cream,
    "--code-token-punctuation": vars.color.cream,
    "--code-token-parameter": vars.color.cream,
  },
});

export const tray = style({ background: vars.color.cream, paddingBlock: band });

export const refused = style({ paddingBlock: band });

export const refusedLede = style({ marginBottom: "28px" });

export const refusal = style({
  display: "grid",
  gridTemplateColumns: "minmax(0, 4fr) minmax(0, 5fr) minmax(0, 4fr)",
  gap: "10px 40px",
  paddingBlock: "22px",
  borderTop: `2px dashed ${vars.color.roast}`,
  "@media": { [phone]: { gridTemplateColumns: "minmax(0, 1fr)" } },
});

export const struck = style({
  color: vars.color.peach,
  textDecoration: "line-through",
  textDecorationColor: vars.color.tomato,
  textDecorationThickness: "2px",
  overflowWrap: "anywhere",
});

export const said = style({ fontStyle: "italic", color: "#ffe2c4" });

export const togo = style({ background: vars.color.butter, paddingBlock: band });

globalStyle(togo, {
  vars: {
    "--code-token-keyword": vars.color.tomatoDark,
    "--code-token-string": vars.color.espresso,
    "--code-token-punctuation": vars.color.roast,
  },
});

export const install = style({
  background: `${vars.color.espresso} !important`,
  color: vars.color.cream,
  padding: "16px 20px",
  "@media": { [phone]: { whiteSpace: "pre-wrap" } },
});

export const start = style({
  justifySelf: "start",
  background: vars.color.tomato,
  color: vars.color.cream,
  font: `400 21px/1 ${vars.font.display}`,
  textDecoration: "none",
  padding: "20px 30px",
  borderRadius: "32px",
  boxShadow: `0 7px 0 ${vars.color.tomatoDark}`,
  selectors: {
    "&:active": {
      transform: "translateY(5px)",
      boxShadow: `0 2px 0 ${vars.color.tomatoDark}`,
    },
  },
});
