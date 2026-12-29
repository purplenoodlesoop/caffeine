import { wide } from "../app/global.css.ts";
import { pageAt, pages, sections } from "../content.ts";
import { NotFound } from "./NotFound.tsx";
import * as s from "./pages.css.ts";

const Menu = ({ current }: { readonly current: string }) => (
  <nav class={s.menu} aria-label="Documentation">
    {sections.map((section) => (
      <div key={section.name}>
        <p class={s.menuSection}>{section.name}</p>
        <ul>
          {section.pages.map((page) => (
            <li key={page.path}>
              <a
                class={s.menuLink}
                href={page.path}
                aria-current={page.path === current ? "page" : undefined}
              >
                {page.title}
              </a>
            </li>
          ))}
        </ul>
      </div>
    ))}
  </nav>
);

export const DocsPage = ({ path }: { readonly path: string }) => {
  const page = pageAt(path);
  if (page === undefined) {
    return <NotFound />;
  }
  const at = pages.indexOf(page);
  const before = at === 0 ? undefined : pages[at - 1];
  const after = pages[at + 1];
  return (
    <div class={s.docs}>
      <div class={`${wide} ${s.layout}`}>
        <div class={s.side}>
          <Menu current={page.path} />
        </div>
        <details class={s.fold} key={page.path}>
          <summary class={s.summary}>All pages</summary>
          <Menu current={page.path} />
        </details>
        <article class={s.article}>
          <div class={s.prose} dangerouslySetInnerHTML={{ __html: page.html }} />
          <nav class={s.pager} aria-label="Next and previous page">
            {before === undefined ? <span /> : <a href={before.path}>← {before.title}</a>}
            {after === undefined ? <span /> : <a href={after.path}>{after.title} →</a>}
          </nav>
        </article>
      </div>
    </div>
  );
};
