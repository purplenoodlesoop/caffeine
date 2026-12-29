import { keyframes, style, styleVariants } from "@vanilla-extract/css";
import { phone, still, vars } from "../app/theme.css.ts";

const pour = keyframes({ from: { transform: "scaleY(0)" }, to: { transform: "scaleY(1)" } });

const spill = keyframes({
  "0%": { transform: "none", opacity: 1, width: "42px", marginRight: "17px" },
  "35%": { transform: "rotate(98deg) translate(6px, 8px)", opacity: 0.8, width: "42px" },
  "70%": {
    transform: "rotate(98deg) translate(6px, 8px)",
    opacity: 0,
    width: "42px",
    marginRight: "17px",
  },
  "100%": { transform: "rotate(98deg)", opacity: 0, width: 0, marginRight: 0, borderWidth: 0 },
});

const miss = keyframes({
  "0%": { transform: "translateY(-16px)", opacity: 0, width: "42px", marginRight: "17px" },
  "20%": { transform: "none", opacity: 0.6, width: "42px" },
  "65%": { transform: "translateY(54px)", opacity: 0, width: "42px", marginRight: "17px" },
  "100%": { transform: "translateY(54px)", opacity: 0, width: 0, marginRight: 0, borderWidth: 0 },
});

const steam = keyframes({
  "0%": { transform: "translateY(5px)", opacity: 0 },
  "40%": { opacity: 0.7 },
  "100%": { transform: "translateY(-6px)", opacity: 0 },
});

export const receipt = style({
  gridArea: "receipt",
  minWidth: 0,
  background: vars.color.paper,
  color: vars.color.espresso,
  padding: "10px clamp(16px, 2vw, 26px) 26px",
  maskImage: `conic-gradient(from -45deg at bottom, #0000, #000 1deg 89deg, #0000 90deg)`,
  maskSize: "26px 100%",
  maskPosition: "50% 0",
});

export const lane = style({
  padding: "15px 0 13px",
  selectors: { "& + &": { borderTop: `2px dashed ${vars.color.crease}` } },
});

export const top = style({
  display: "flex",
  justifyContent: "space-between",
  alignItems: "baseline",
  flexWrap: "wrap",
  gap: "2px 14px",
});

export const rule = style({
  fontWeight: 700,
  fontSize: "clamp(15px, 4.7vw, 18px)",
  textAlign: "left",
  textDecoration: "none",
  selectors: {
    '&[aria-pressed="true"]': {
      textDecoration: "underline",
      textDecorationColor: vars.color.tomato,
      textDecorationThickness: "3px",
      textUnderlineOffset: "5px",
    },
    "&:hover": { textDecoration: "underline", textUnderlineOffset: "5px" },
  },
});

export const word = style({ color: vars.color.tomato });

export const quip = style({ fontSize: "15px", color: vars.color.husk });

export const cups = style({
  display: "flex",
  alignItems: "flex-end",
  height: "72px",
  overflow: "hidden",
  paddingBottom: "3px",
});

const mug = style({
  position: "relative",
  flex: "none",
  width: "42px",
  height: "42px",
  marginRight: "17px",
  border: `3px solid ${vars.color.espresso}`,
  borderTop: 0,
  borderRadius: "3px 3px 13px 13px",
  "::after": {
    content: "",
    position: "absolute",
    left: "100%",
    top: "7px",
    width: "11px",
    height: "18px",
    marginLeft: "0",
    border: `3px solid ${vars.color.espresso}`,
    borderLeft: 0,
    borderRadius: "0 9px 9px 0",
  },
});

const ghost = { borderStyle: "dashed", "::after": { borderStyle: "dashed" } } as const;

export const cup = styleVariants({
  waiting: [mug, { ...ghost, opacity: 0.45 }],
  brewing: [mug],
  served: [
    mug,
    {
      "::before": {
        content: "",
        position: "absolute",
        left: "11px",
        bottom: "calc(100% + 3px)",
        width: "14px",
        height: "16px",
        background: `radial-gradient(circle at 0 25%, #0000 3px, ${vars.color.husk} 3.5px 5px, #0000 5.5px) 0 0 / 7px 16px`,
        animation: `${steam} 1.6s ease-out infinite`,
      },
      "@media": { [still]: { "::before": { animation: "none", opacity: 0.7 } } },
    },
  ],
  spilt: [
    mug,
    {
      transformOrigin: "50% 80%",
      animation: `${spill} 1.1s ease-in forwards`,
      "@media": { [still]: { animation: "none", opacity: 0.3, transform: "rotate(28deg)" } },
    },
  ],
  missed: [
    mug,
    {
      ...ghost,
      animation: `${miss} 0.9s ease-in forwards`,
      "@media": { [still]: { animation: "none", opacity: 0.3 } },
    },
  ],
});

const liquid = style({
  position: "absolute",
  inset: 0,
  borderRadius: "0 0 9px 9px",
  background: vars.color.roast,
  transformOrigin: "bottom",
});

export const coffee = styleVariants({
  waiting: [liquid, { transform: "scaleY(0)" }],
  brewing: [
    liquid,
    {
      animation: `${pour} 1.7s linear forwards`,
      "@media": { [still]: { animation: "none", transform: "scaleY(0.5)" } },
    },
  ],
  served: [liquid, { background: vars.color.tomato }],
  spilt: [liquid, { transform: "scaleY(0.4)" }],
  missed: [liquid, { transform: "scaleY(0)" }],
});

export const count = style({ fontSize: "15px", marginTop: "3px" });

export const press = style({
  gridArea: "press",
  display: "flex",
  alignItems: "center",
  gap: "28px",
  "@media": {
    [phone]: {
      position: "sticky",
      bottom: "14px",
      zIndex: 2,
      justifyContent: "center",
      pointerEvents: "none",
    },
  },
});

export const order = style({
  flex: "none",
  width: "186px",
  height: "186px",
  padding: "0 20px",
  borderRadius: "50%",
  background: vars.color.cream,
  color: vars.color.tomato,
  font: `400 25px/1.2 ${vars.font.display}`,
  boxShadow: `0 10px 0 ${vars.color.tomatoDark}`,
  transition: "transform 0.06s, box-shadow 0.06s",
  userSelect: "none",
  selectors: {
    '&:active, &[data-pressed="true"]': {
      transform: "translateY(8px)",
      boxShadow: `0 2px 0 ${vars.color.tomatoDark}`,
    },
    "&:focus-visible": {
      outline: `4px solid ${vars.color.espresso}`,
      outlineOffset: "5px",
      borderRadius: "50%",
    },
  },
  "@media": {
    [phone]: {
      width: "auto",
      height: "64px",
      padding: "0 34px",
      borderRadius: "32px",
      pointerEvents: "auto",
      fontSize: "22px",
      boxShadow: `0 8px 0 ${vars.color.tomatoDark}, 0 0 0 6px ${vars.color.tomato}`,
      selectors: {
        '&:active, &[data-pressed="true"]': {
          transform: "translateY(6px)",
          boxShadow: `0 2px 0 ${vars.color.tomatoDark}, 0 0 0 6px ${vars.color.tomato}`,
        },
        "&:focus-visible": { borderRadius: "32px" },
      },
    },
    [still]: { transition: "none" },
  },
});

export const hint = style({
  color: vars.color.cream,
  maxWidth: "11em",
  "@media": { [phone]: { display: "none" } },
});
