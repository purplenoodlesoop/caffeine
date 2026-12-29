import { type Pastry as Sweet, money, useDemo } from "./bar.ts";
import * as s from "./pastry.css.ts";

const shapes: { readonly [name: string]: string } = {
  "Almond croissant":
    "M8 50C6 30 26 12 50 12s44 18 42 38c-1 8-12 9-17 3-6-8-14-11-25-11s-19 3-25 11c-5 6-16 5-17-3zM33 16l5 27M67 16l-5 27M16 28l13 20M84 28L71 48",
  "Cardamom bun": "M50 8a27 27 0 1 0 .1 0zM50 20c11 0 17 8 15 17s-13 13-21 8-5-15 3-15 8 7 4 9",
  "Lemon tart": "M8 28h84l-11 30H19zM14 28a36 17 0 0 1 72 0M36 38l3 13M64 38l-3 13M50 38v13",
};

const all: readonly Sweet[] = [
  { name: "Almond croissant", price: 390 },
  { name: "Cardamom bun", price: 340 },
  { name: "Lemon tart", price: 420 },
];

export const Pastry = () => {
  const [shop, send] = useDemo("pastry", { shelfFirst: true, shelf: all, book: [] });
  return (
    <div class={s.shop}>
      <div>
        <h3 class={s.label}>shelf</h3>
        <ul class={s.shelf}>
          {all.map(({ name }) => {
            const there = shop.shelf.some((pastry) => pastry.name === name);
            return (
              <li key={name} class={s.place}>
                {there ? (
                  <button
                    type="button"
                    class={s.pastry}
                    onClick={() => {
                      send("sell", name);
                    }}
                  >
                    <svg viewBox="0 0 100 66" class={s.drawing} aria-hidden="true">
                      <path d={shapes[name] ?? ""} />
                    </svg>
                    Sell the {name.toLowerCase()}
                  </button>
                ) : (
                  <span class={s.gone}>sold</span>
                )}
              </li>
            );
          })}
        </ul>
      </div>
      <div>
        <h3 class={s.label}>book</h3>
        <ol class={s.book}>
          {all.map((_, index) => {
            const line = shop.book[index];
            return (
              <li key={String(index)} class={s.entry}>
                <span>{line?.name}</span>
                <span>{line === undefined ? "" : money(line.price)}</span>
              </li>
            );
          })}
        </ol>
      </div>
      <fieldset class={s.first}>
        <legend class={s.legend}>Which store is created first? A new shop opens each time.</legend>
        {(["shelf", "book"] as const).map((which) => (
          <label key={which} class={s.choice}>
            <input
              type="radio"
              name="first"
              checked={shop.shelfFirst === (which === "shelf")}
              onChange={() => {
                send(which, "");
              }}
            />{" "}
            {which}
          </label>
        ))}
      </fieldset>
    </div>
  );
};
