import { money, useDemo } from "./bar.ts";
import * as s from "./bill.css.ts";

const drinks = [
  { name: "Espresso", price: 250 },
  { name: "Flat white", price: 380 },
  { name: "Filter", price: 320 },
] as const;

const Runs = ({ runs }: { readonly runs: number }) => (
  <span class={s.runs}>
    worked out <b key={runs}>{runs}×</b>
  </span>
);

export const Bill = () => {
  const [bill, send] = useDemo("bill", {
    glasses: [0, 0, 0],
    total: 0,
    drinksRuns: 1,
    serviceRuns: 1,
    totalRuns: 1,
  });
  const covered = bill.total === null;
  return (
    <div class={s.bill}>
      <ul>
        {drinks.map(({ name, price }, index) => (
          <li key={name} class={s.line}>
            <button
              type="button"
              class={s.add}
              onClick={() => {
                send("order", index);
              }}
            >
              + {name}
            </button>
            <span class={s.dots} />
            <span>
              {bill.glasses[index] ?? 0} × {money(price)}
            </span>
          </li>
        ))}
      </ul>
      <dl class={s.sums}>
        <div class={s.sum}>
          <dt>drinks</dt>
          <Runs runs={bill.drinksRuns} />
        </div>
        <div class={s.sum}>
          <dt>service</dt>
          <Runs runs={bill.serviceRuns} />
        </div>
        <div class={s.sum}>
          <dt>total</dt>
          <Runs runs={bill.totalRuns} />
          <dd class={covered ? s.covered : s.total}>
            {bill.total === null ? "nobody is looking" : money(bill.total)}
          </dd>
        </div>
      </dl>
      <div class={s.tools}>
        <button
          type="button"
          class={s.tool}
          aria-pressed={covered}
          onClick={() => {
            send("look", 0);
          }}
        >
          {covered ? "Look at the total" : "Cover the total"}
        </button>
        <button
          type="button"
          class={s.tool}
          onClick={() => {
            send("wipe", 0);
          }}
        >
          New bill
        </button>
      </div>
    </div>
  );
};
