import "@fontsource/chango/latin-400.css";
import "@fontsource/courier-prime/latin-400.css";
import "@fontsource/courier-prime/latin-400-italic.css";
import "@fontsource/courier-prime/latin-700.css";
import { hydrate, prerender as ssr } from "preact-iso";
import { App } from "./app/App.tsx";
import { titleOf } from "./content.ts";

if ("document" in globalThis) {
  const root = globalThis.document.querySelector("#app");
  if (root !== null) {
    hydrate(<App />, root);
  }
}

export const prerender = async (data: { readonly url: string }) => {
  const { html, links } = await ssr(<App />);
  return { html, links, head: { title: titleOf(data.url), lang: "en" } };
};
