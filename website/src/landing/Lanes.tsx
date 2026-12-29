import { useEffect, useRef, useState } from "preact/hooks";
import { type Lane, type Word, useDemo, words } from "./bar.ts";
import * as s from "./lanes.css.ts";

const quips = {
  parallel: "makes every cup at once",
  drop: "busy? your order never happened",
  restart: "bins the cup and starts yours",
  queue: "one at a time, nobody forgotten",
} as const satisfies { readonly [word in Word]: string };

const empty: Lane = { cups: [], ordered: 0, served: 0, gone: 0 };

const LaneRow = ({
  word,
  lane,
  picked,
  onPick,
}: {
  readonly word: Word;
  readonly lane: Lane;
  readonly picked: boolean;
  readonly onPick: () => void;
}) => (
  <li class={s.lane}>
    <div class={s.top}>
      <button type="button" class={s.rule} aria-pressed={picked} onClick={onPick}>
        .on(order).<b class={s.word}>{word}</b>(brew)
      </button>
      <span class={s.quip}>{quips[word]}</span>
    </div>
    <ul class={s.cups} aria-hidden="true">
      {lane.cups.map((cup) => (
        <li key={cup.id} class={s.cup[cup.state]}>
          <i class={s.coffee[cup.state]} />
        </li>
      ))}
    </ul>
    <p class={s.count}>
      ordered {lane.ordered} · served {lane.served} · gone {lane.gone}
    </p>
  </li>
);

export const Lanes = ({
  word,
  onPick,
}: {
  readonly word: Word;
  readonly onPick: (word: Word) => void;
}) => {
  const [lanes, send] = useDemo("lanes", {
    parallel: empty,
    drop: empty,
    restart: empty,
    queue: empty,
  });
  const [pressed, setPressed] = useState(false);
  const touched = useRef(false);
  useEffect(() => {
    if (globalThis.matchMedia("(prefers-reduced-motion: reduce)").matches) {
      return undefined;
    }
    const later: ReturnType<typeof setTimeout>[] = [];
    const press = (): void => {
      if (touched.current) {
        return;
      }
      send();
      setPressed(true);
      later.push(
        globalThis.setTimeout(() => {
          setPressed(false);
        }, 140),
      );
    };
    later.push(...[900, 1350, 1800].map((after) => globalThis.setTimeout(press, after)));
    return () => {
      for (const timer of later) {
        globalThis.clearTimeout(timer);
      }
    };
  }, [send]);
  return (
    <>
      <div class={s.receipt}>
        <ul>
          {words.map((each) => (
            <LaneRow
              key={each}
              word={each}
              lane={lanes[each]}
              picked={each === word}
              onPick={() => {
                onPick(each);
              }}
            />
          ))}
        </ul>
      </div>
      <div class={s.press}>
        <button
          type="button"
          class={s.order}
          data-pressed={pressed}
          onClick={() => {
            touched.current = true;
            send();
          }}
        >
          One coffee
        </button>
        <p class={s.hint}>Press it a few times, fast.</p>
      </div>
    </>
  );
};
