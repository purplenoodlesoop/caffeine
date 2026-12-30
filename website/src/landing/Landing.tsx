import { useState } from "preact/hooks";
import billCode from "../../bar/samples/bill.dart?sample";
import editsCode from "../../bar/samples/edits.dart?sample";
import eventCode from "../../bar/samples/event.dart?sample";
import flutterCode from "../../bar/samples/flutter/counter.dart?sample";
import pastryCode from "../../bar/samples/pastry.dart?sample";
import ruleCode from "../../bar/samples/rule.dart?sample";
import scopeCode from "../../bar/samples/scope.dart?sample";
import storeCode from "../../bar/samples/store.dart?sample";
import tablesCode from "../../bar/samples/tables.dart?sample";
import { dark, wide } from "../app/global.css.ts";
import { type Word, words } from "./bar.ts";
import { Bill } from "./Bill.tsx";
import { Lanes } from "./Lanes.tsx";
import * as s from "./landing.css.ts";
import { Pastry } from "./Pastry.tsx";
import { Tables } from "./Tables.tsx";

const Code = ({ html }: { readonly html: string }) => (
  <div class={s.code} dangerouslySetInnerHTML={{ __html: html }} />
);

const uses = {
  parallel: "For independent work. Every order gets its own run, side by side.",
  drop: "For what must not start twice. Orders that come while one is running are ignored.",
  restart: "For when only the latest counts, like a search. The run before it is cancelled.",
  queue: "For work whose order matters. Each run waits for the one before it.",
} as const satisfies { readonly [word in Word]: string };

const nouns = [
  {
    name: "Event",
    what: "An order, called out. It carries a value and changes nothing by itself.",
    html: eventCode,
  },
  {
    name: "Store",
    what: "Whoever hears it. A store keeps one value and says how each event changes it. Nobody can set it from outside.",
    html: storeCode,
  },
  {
    name: "Scope",
    what: "The shop. Events are fired in it, stores live in it, and when it is disposed they go with it.",
    html: scopeCode,
  },
] as const;

const refusals = [
  {
    code: "cups(shop, 12);",
    said: "Too many positional arguments: 1 expected, but 2 found.",
    instead: "Only a store’s own handlers change it.",
  },
  {
    code: "await order(shop, Bean.kenya);",
    said: "The 'await' expression can't be used for an expression with an extension type that is not a subtype of 'Future'.",
    instead: "Ignore what firing gives back, or say what to wait for: .settled.",
  },
  {
    code: "yield (now) => [...now, await brew(bean)];",
    said: "Unexpected text 'await'.",
    instead: "Brew first, then yield. The change always lands on the state as it is.",
  },
  {
    code: "cups.overrideWith(fake)",
    said: "The argument type 'Store<String>' can't be assigned to the parameter type 'Store<int>'.",
    instead: "A stand-in for tests has to be of the same type.",
  },
] as const;

const Rule = ({ word, onPick }: { readonly word: Word; readonly onPick: (word: Word) => void }) => (
  <section class={dark} aria-labelledby="rule">
    <div class={`${wide} ${s.rule}`}>
      <div>
        <h2 id="rule" class={s.title}>
          One word decides
        </h2>
        <p class={s.words}>
          {words.map((each) => (
            <button
              key={each}
              type="button"
              class={s.word}
              aria-pressed={each === word}
              onClick={() => {
                onPick(each);
              }}
            >
              {each}
            </button>
          ))}
        </p>
        <p class={s.use}>{uses[word]}</p>
      </div>
      <Code html={ruleCode.replace(/\brestart\b/u, `<mark>${word}</mark>`)} />
    </div>
  </section>
);

const Hero = ({ word, onPick }: { readonly word: Word; readonly onPick: (word: Word) => void }) => (
  <section class={s.hero}>
    <div class={`${wide} ${s.counter}`}>
      <div class={s.pitch}>
        <h1 class={s.headline}>State that takes orders</h1>
        <p class={s.lede}>
          A tiny store for Dart and Flutter. Something happens, a store hears it, and you say in one
          word what to do when it happens again too soon.
        </p>
      </div>
      <Lanes word={word} onPick={onPick} />
      <p class={s.real}>
        This is not a drawing of caffeine. It is caffeine, compiled to JavaScript:{" "}
        <a href="https://github.com/purplenoodlesoop/caffeine/blob/master/website/bar/lib/lanes.dart">
          one store, opened four times
        </a>
        , a word apart.
      </p>
    </div>
  </section>
);

export const Landing = () => {
  const [word, setWord] = useState<Word>("restart");
  return (
    <>
      <Hero word={word} onPick={setWord} />
      <Rule word={word} onPick={setWord} />

      <section class={s.menu} aria-labelledby="menu">
        <div class={wide}>
          <h2 id="menu" class={s.title}>
            The whole menu
          </h2>
          <ul>
            {nouns.map(({ name, what, html }) => (
              <li key={name} class={s.dish}>
                <div>
                  <h3 class={s.dishName}>{name}</h3>
                  <p>{what}</p>
                </div>
                <Code html={html} />
              </li>
            ))}
          </ul>
        </div>
      </section>

      <section class={s.till} aria-labelledby="bill">
        <div class={`${wide} ${s.demoRight}`}>
          <div class={s.words2}>
            <h2 id="bill" class={s.title}>
              The bill adds itself up
            </h2>
            <p>
              A derived store lists no dependencies; reading a store makes it one. Here two sums
              feed the total, and one more coffee still works it out once, not twice.
            </p>
            <p>Cover the total and order again: what nobody reads is not worked out at all.</p>
          </div>
          <Bill />
          <Code html={billCode} />
        </div>
      </section>

      <section class={s.pastries} aria-labelledby="pastry">
        <div class={wide}>
          <div class={s.intro}>
            <h2 id="pastry" class={s.title}>
              One order, one moment
            </h2>
            <p>
              Sell a bun, and the shelf lets go of it while the book looks up its price on that same
              shelf. The stores that hear an event see each other as they were when it fired, so the
              book always finds the bun, whichever of the two was there first.
            </p>
          </div>
          <Pastry />
          <div class={s.behind}>
            <Code html={pastryCode} />
            <div class={s.words2}>
              <p>
                A store sees its own changes at once, and a handler that fires an event of its own
                applies its change first, so handlers that have not started yet can see it. After
                its first <code>await</code>, a handler sees everything live.
              </p>
              <p>
                <a href="/docs/stores#one-event-several-stores">
                  More on one event, several stores
                </a>
              </p>
            </div>
          </div>
        </div>
      </section>

      <section class={s.floor} aria-labelledby="tables">
        <div class={`${wide} ${s.demoLeft}`}>
          <div class={s.words2}>
            <h2 id="tables" class={s.title}>
              Every table its own cups
            </h2>
            <p>
              Fork a scope and bind a store to it, and that part of the app has a store of its own.
              An event bound there stays there, while one bound to the shop reaches every table.
            </p>
            <p>Press a table to refill it.</p>
          </div>
          <Tables />
          <Code html={tablesCode} />
        </div>
      </section>

      <section class={s.tray} aria-labelledby="tray">
        <div class={`${wide} ${s.halves}`}>
          <div class={s.words2}>
            <h2 id="tray" class={s.title}>
              Nothing gets poured over
            </h2>
            <p>
              A handler that waits yields a change to whatever the state is by then, rather than a
              new state, so two cups that finish out of turn both end up on the tray.
            </p>
          </div>
          <Code html={editsCode} />
        </div>
      </section>

      <section class={dark} aria-labelledby="refused">
        <div class={`${wide} ${s.refused}`}>
          <h2 id="refused" class={s.title}>
            Not on the menu
          </h2>
          <p class={s.refusedLede}>
            These don’t compile. The words in italics are the Dart analyzer’s own.
          </p>
          <ul>
            {refusals.map(({ code, said, instead }) => (
              <li key={code} class={s.refusal}>
                <code class={s.struck}>{code}</code>
                <p class={s.said}>{said}</p>
                <p>{instead}</p>
              </li>
            ))}
          </ul>
        </div>
      </section>

      <section class={s.togo} aria-labelledby="togo">
        <div class={`${wide} ${s.halves}`}>
          <div class={s.words2}>
            <h2 id="togo" class={s.title}>
              To go, with Flutter
            </h2>
            <p>
              <code>context.state</code> reads a store and rebuilds the widget when it changes,
              while <code>context.select</code> does so only when the part you pick changes;
              subscriptions end with the widget. <code>context.fire</code> sends the order.
            </p>
            <pre class={s.install}>flutter pub add caffeine flutter_caffeine</pre>
            <p>
              Without Flutter, <code>dart pub add caffeine</code> is all you need for a server or a
              command-line tool.
            </p>
            <a class={s.start} href="/docs/getting-started">
              Read the docs
            </a>
          </div>
          <Code html={flutterCode} />
        </div>
      </section>
    </>
  );
};
