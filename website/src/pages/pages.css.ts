import { globalStyle, style } from "@vanilla-extract/css";
import { phone, vars } from "../app/theme.css.ts";

export const missing = style({
  background: vars.color.butter,
  paddingBlock: "110px 160px",
  fontSize: "19px",
});

export const missingTitle = style({ fontSize: "clamp(44px, 8vw, 104px)", marginBottom: "28px" });

export const docs = style({ background: vars.color.paper });

export const layout = style({
  display: "grid",
  gridTemplateColumns: "230px minmax(0, 1fr)",
  gap: "clamp(32px, 6vw, 96px)",
  paddingBlock: "56px 96px",
  "@media": { [phone]: { gridTemplateColumns: "minmax(0, 1fr)", paddingBlock: "24px 64px" } },
});

export const side = style({
  position: "sticky",
  top: "32px",
  alignSelf: "start",
  "@media": { [phone]: { display: "none" } },
});

export const fold = style({
  display: "none",
  borderBottom: `2px dashed ${vars.color.crease}`,
  "@media": { [phone]: { display: "block" } },
});

export const summary = style({ fontWeight: 700, paddingBlock: "10px 14px", cursor: "pointer" });

export const menu = style({
  display: "grid",
  gap: "26px",
  "@media": { [phone]: { paddingBottom: "22px" } },
});

export const menuSection = style({
  fontWeight: 700,
  paddingBottom: "6px",
  marginBottom: "6px",
  borderBottom: `2px solid ${vars.color.espresso}`,
});

export const menuLink = style({
  display: "block",
  paddingBlock: "5px",
  textDecoration: "none",
  selectors: {
    "&:hover": { textDecoration: "underline" },
    '&[aria-current="page"]': { color: vars.color.tomato, fontWeight: 700 },
  },
});

export const article = style({ minWidth: 0, maxWidth: "76ch" });

export const prose = style({});

globalStyle(`${prose} h1`, {
  fontSize: "clamp(38px, 5.4vw, 68px)",
  color: vars.color.tomato,
  marginBottom: "26px",
  overflowWrap: "break-word",
});
globalStyle(`${prose} h2`, {
  fontSize: "clamp(23px, 2.6vw, 30px)",
  lineHeight: 1.15,
  margin: "52px 0 14px",
  scrollMarginTop: "20px",
});
globalStyle(`${prose} h3`, {
  font: `700 18px/1.4 ${vars.font.body}`,
  margin: "30px 0 8px",
});
globalStyle(`${prose} p, ${prose} ul, ${prose} ol`, { marginBottom: "16px" });
globalStyle(`${prose} li`, { paddingLeft: "24px", position: "relative", marginBottom: "7px" });
globalStyle(`${prose} li::before`, { content: "–", position: "absolute", left: 0 });
globalStyle(`${prose} :not(pre) > code`, {
  fontWeight: 700,
  overflowWrap: "anywhere",
});
globalStyle(`${prose} td code`, { overflowWrap: "normal" });
globalStyle(`${prose} pre`, {
  margin: "4px 0 24px",
  padding: "20px 24px",
  background: `${vars.color.cream} !important`,
  borderLeft: `6px solid ${vars.color.tomato}`,
  "@media": { [phone]: { padding: "16px", fontSize: "14.5px" } },
});
globalStyle(`${prose} .table`, { overflowX: "auto", marginBottom: "24px" });
globalStyle(`${prose} table`, { width: "100%", borderCollapse: "collapse" });
globalStyle(`${prose} th, ${prose} td`, {
  textAlign: "left",
  verticalAlign: "top",
  padding: "10px 18px 10px 0",
  borderBottom: `2px dashed ${vars.color.crease}`,
});
globalStyle(`${prose} th`, { borderBottom: `2px solid ${vars.color.espresso}` });

export const pager = style({
  display: "flex",
  justifyContent: "space-between",
  gap: "20px",
  marginTop: "56px",
  paddingTop: "18px",
  borderTop: `2px solid ${vars.color.espresso}`,
});
