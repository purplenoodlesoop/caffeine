import { style } from "@vanilla-extract/css";
import { phone, still, vars } from "../app/theme.css.ts";

export const room = style({
  display: "grid",
  gap: "30px",
  justifyItems: "center",
  minWidth: 0,
});

export const tables = style({
  width: "100%",
  display: "grid",
  gridTemplateColumns: "repeat(3, minmax(0, 1fr))",
  gap: "clamp(8px, 1.6vw, 24px)",
});

export const table = style({
  width: "100%",
  aspectRatio: "1",
  borderRadius: "50%",
  background: vars.color.cream,
  color: vars.color.espresso,
  display: "flex",
  flexDirection: "column",
  alignItems: "center",
  justifyContent: "center",
  gap: "6px",
  fontSize: "clamp(13px, 1.3vw, 17px)",
  lineHeight: 1.2,
  boxShadow: `inset 0 0 0 8px ${vars.color.cream}, inset 0 0 0 10px ${vars.color.crease}`,
  transition: "transform 0.12s",
  selectors: {
    "&:hover": { transform: "rotate(-3deg) scale(1.02)" },
    "&:active": { transform: "scale(0.97)" },
    "&:focus-visible": { borderRadius: "50%" },
  },
  "@media": {
    [still]: {
      transition: "none",
      selectors: { "&:hover": { transform: "none" }, "&:active": { transform: "none" } },
    },
  },
});

export const cups = style({
  font: `400 clamp(34px, 5.4vw, 76px)/1 ${vars.font.display}`,
  color: vars.color.tomato,
});

export const close = style({
  background: vars.color.espresso,
  color: vars.color.cream,
  fontWeight: 700,
  padding: "14px 30px",
  borderRadius: "28px",
  selectors: { "&:hover": { textDecoration: "underline", textUnderlineOffset: "4px" } },
  "@media": { [phone]: { width: "100%" } },
});
