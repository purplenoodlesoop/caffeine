import { wide } from "../app/global.css.ts";
import * as s from "./pages.css.ts";

export const NotFound = () => (
  <section class={s.missing}>
    <div class={wide}>
      <h1 class={s.missingTitle}>We’re out of that</h1>
      <p>
        There is no page here. Try <a href="/docs">the docs</a> or{" "}
        <a href="/">start at the counter</a>.
      </p>
    </div>
  </section>
);
