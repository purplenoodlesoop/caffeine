import { globalStyle, style } from "@vanilla-extract/css";
import { phone, vars } from "../app/theme.css.ts";

export const header = style({ background: vars.color.tomato, color: vars.color.cream });

export const bar = style({
  display: "flex",
  justifyContent: "space-between",
  alignItems: "center",
  gap: "16px",
  minHeight: "72px",
});

export const name = style({ fontWeight: 700, fontSize: "19px", textDecoration: "none" });

export const nav = style({
  display: "flex",
  gap: "clamp(12px, 2.4vw, 30px)",
  fontSize: "clamp(14.5px, 4.4vw, 17px)",
});

globalStyle(`${nav} a`, { textDecoration: "none", paddingBlock: "12px" });
globalStyle(`${nav} a:hover, ${nav} a[aria-current]`, { textDecoration: "underline" });

export const footer = style({ background: vars.color.tomato, color: vars.color.cream });

export const close = style({
  display: "flex",
  justifyContent: "space-between",
  alignItems: "flex-end",
  flexWrap: "wrap",
  gap: "28px",
  paddingBlock: "56px 44px",
  "@media": { [phone]: { paddingBlock: "44px 36px" } },
});

export const bye = style({
  font: `400 clamp(34px, 5vw, 60px)/1 ${vars.font.display}`,
});
