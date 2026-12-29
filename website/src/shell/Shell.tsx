import type { ComponentChildren } from "preact";
import { useLocation } from "preact-iso";
import { skip, wide } from "../app/global.css.ts";
import * as s from "./shell.css.ts";

const links = [
  { href: "/docs", label: "Docs" },
  { href: "https://pub.dev/packages/caffeine", label: "pub.dev" },
  { href: "https://github.com/purplenoodlesoop/caffeine", label: "GitHub" },
] as const;

export const Shell = ({ children }: { readonly children: ComponentChildren }) => {
  const { path } = useLocation();
  return (
    <>
      <a class={skip} href="#main">
        Skip to the page
      </a>
      <header class={s.header}>
        <div class={`${wide} ${s.bar}`}>
          <a class={s.name} href="/">
            caffeine
          </a>
          <nav class={s.nav} aria-label="Site">
            {links.map(({ href, label }) => (
              <a
                key={href}
                href={href}
                aria-current={href === "/docs" && path.startsWith("/docs") ? "true" : undefined}
              >
                {label}
              </a>
            ))}
          </nav>
        </div>
      </header>
      <main id="main">{children}</main>
      <footer class={s.footer}>
        <div class={`${wide} ${s.close}`}>
          <p class={s.bye}>Come again</p>
          <p>
            caffeine is free, under the{" "}
            <a href="https://github.com/purplenoodlesoop/caffeine/blob/master/LICENSE">
              MIT licence
            </a>
            .
          </p>
        </div>
      </footer>
    </>
  );
};
