import { money, useDemo } from "./bar.ts";
import * as s from "./tables.css.ts";

const names = ["window", "corner", "door"] as const;

export const Tables = () => {
  const [room, send] = useDemo("tables", { tables: names.map(() => ({ cups: 0, owed: 0 })) });
  return (
    <div class={s.room}>
      <ul class={s.tables}>
        {names.map((name, index) => {
          const table = room.tables[index] ?? { cups: 0, owed: 0 };
          return (
            <li key={name}>
              <button
                type="button"
                class={s.table}
                aria-label={`Refill the table at the ${name}: ${table.cups} cups, owes ${money(table.owed)}`}
                onClick={() => {
                  send("refill", index);
                }}
              >
                <span>{name}</span>
                <b class={s.cups}>{table.cups}</b>
                <span>owes {money(table.owed)}</span>
              </button>
            </li>
          );
        })}
      </ul>
      <button
        type="button"
        class={s.close}
        onClick={() => {
          send("close", 0);
        }}
      >
        closing(shop)
      </button>
    </div>
  );
};
