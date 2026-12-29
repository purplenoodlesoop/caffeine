import preact from "@preact/preset-vite";
import { vanillaExtractPlugin } from "@vanilla-extract/vite-plugin";
import { defineConfig } from "vite";
import { content } from "./plugins/content.ts";

export default defineConfig({
  plugins: [
    content(),
    vanillaExtractPlugin(),
    preact({
      prerender: {
        enabled: true,
        renderTarget: "#app",
        additionalPrerenderRoutes: ["/404"],
      },
    }),
  ],
  build: {
    target: "es2022",
  },
});
