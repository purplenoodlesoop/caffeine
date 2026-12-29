import { globalStyle, keyframes, style } from "@vanilla-extract/css";
import { still, vars } from "../app/theme.css.ts";

const stamp = keyframes({
  from: { transform: "scale(1.7) rotate(-9deg)", color: vars.color.tomato },
  to: { transform: "none" },
});

export const bill = style({
  background: vars.color.paper,
  padding: "clamp(20px, 3vw, 38px)",
  boxShadow: `10px 10px 0 ${vars.color.espresso}`,
  minWidth: 0,
  fontVariantNumeric: "tabular-nums",
});

export const line = style({ display: "flex", alignItems: "baseline", gap: "10px" });

export const add = style({
  fontWeight: 700,
  fontSize: "19px",
  paddingBlock: "9px",
  selectors: { "&:hover": { textDecoration: "underline", textUnderlineOffset: "4px" } },
});

export const dots = style({
  flex: 1,
  borderBottom: `3px dotted ${vars.color.crease}`,
  transform: "translateY(-4px)",
});

export const sums = style({
  marginTop: "18px",
  borderTop: `2px solid ${vars.color.espresso}`,
});

export const sum = style({
  display: "grid",
  gridTemplateColumns: "1fr auto",
  alignItems: "baseline",
  paddingBlock: "10px",
  borderBottom: `2px dashed ${vars.color.crease}`,
});

globalStyle(`${sum} dt`, { fontWeight: 700 });

export const runs = style({ fontSize: "15px", color: vars.color.husk });

globalStyle(`${runs} b`, {
  display: "inline-block",
  color: vars.color.espresso,
  animation: `${stamp} 0.28s ease-out`,
  "@media": { [still]: { animation: "none" } },
});

const shown = {
  gridColumn: "1 / -1",
  minHeight: "58px",
  display: "flex",
  alignItems: "center",
} as const;

export const total = style({
  ...shown,
  font: `400 48px/1 ${vars.font.display}`,
  color: vars.color.tomato,
});

export const covered = style({
  ...shown,
  marginTop: "0",
  paddingInline: "14px",
  background: `repeating-linear-gradient(-45deg, ${vars.color.crease} 0 3px, #0000 3px 10px)`,
  color: vars.color.espresso,
});

export const tools = style({ display: "flex", flexWrap: "wrap", gap: "12px", marginTop: "20px" });

export const tool = style({
  border: `2px solid ${vars.color.espresso}`,
  borderRadius: "22px",
  padding: "8px 18px",
  selectors: { "&:hover": { background: vars.color.espresso, color: vars.color.cream } },
});
