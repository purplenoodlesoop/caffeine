import { style } from "@vanilla-extract/css";
import { phone, vars } from "../app/theme.css.ts";

export const shop = style({
  display: "grid",
  gridTemplateColumns: "minmax(0, 7fr) minmax(0, 5fr)",
  gap: "28px clamp(24px, 4vw, 60px)",
  "@media": { [phone]: { gridTemplateColumns: "minmax(0, 1fr)" } },
});

export const label = style({ font: `700 18px/1.4 ${vars.font.body}`, marginBottom: "8px" });

export const shelf = style({
  display: "grid",
  gridTemplateColumns: "repeat(3, minmax(0, 1fr))",
  border: `3px solid ${vars.color.espresso}`,
  borderRadius: "26px 26px 0 0",
  borderBottomWidth: "14px",
  background: vars.color.paper,
});

export const place = style({
  minHeight: "210px",
  display: "grid",
  alignItems: "end",
  selectors: { "& + &": { borderLeft: `2px dashed ${vars.color.crease}` } },
  "@media": { [phone]: { minHeight: "168px" } },
});

export const pastry = style({
  height: "100%",
  padding: "18px 8px 14px",
  display: "flex",
  flexDirection: "column",
  justifyContent: "flex-end",
  alignItems: "center",
  gap: "12px",
  lineHeight: 1.25,
  selectors: { "&:hover": { textDecoration: "underline", textUnderlineOffset: "4px" } },
  "@media": { [phone]: { fontSize: "14.5px" } },
});

export const drawing = style({
  width: "min(100%, 130px)",
  fill: vars.color.butter,
  stroke: vars.color.espresso,
  strokeWidth: 3.2,
  strokeLinecap: "round",
  strokeLinejoin: "round",
  overflow: "visible",
});

export const gone = style({
  justifySelf: "center",
  paddingBottom: "18px",
  color: vars.color.husk,
});

export const book = style({
  background: `repeating-linear-gradient(${vars.color.paper} 0 44px, ${vars.color.crease} 44px 46px)`,
  borderLeft: `10px solid ${vars.color.tomato}`,
});

export const entry = style({
  height: "46px",
  display: "flex",
  justifyContent: "space-between",
  alignItems: "center",
  gap: "12px",
  paddingInline: "16px",
  fontWeight: 700,
});

export const first = style({
  gridColumn: "1 / -1",
  border: 0,
  display: "flex",
  flexWrap: "wrap",
  gap: "4px 26px",
});

export const legend = style({ marginBottom: "4px" });

export const choice = style({
  display: "inline-flex",
  alignItems: "center",
  gap: "8px",
  paddingBlock: "8px",
  fontWeight: 700,
  cursor: "pointer",
  accentColor: vars.color.tomato,
});
