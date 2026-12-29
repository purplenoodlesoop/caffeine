import { useCallback, useEffect, useRef, useState } from "preact/hooks";

export const words = ["parallel", "drop", "restart", "queue"] as const;

export type Word = (typeof words)[number];

export type Cup = {
  readonly id: number;
  readonly state: "waiting" | "brewing" | "served" | "spilt" | "missed";
};

export type Lane = {
  readonly cups: readonly Cup[];
  readonly ordered: number;
  readonly served: number;
  readonly gone: number;
};

export type Pastry = { readonly name: string; readonly price: number };

type Pictures = {
  readonly lanes: { readonly [word in Word]: Lane };
  readonly bill: {
    readonly glasses: readonly number[];
    readonly total: number | null;
    readonly drinksRuns: number;
    readonly serviceRuns: number;
    readonly totalRuns: number;
  };
  readonly pastry: {
    readonly shelfFirst: boolean;
    readonly shelf: readonly Pastry[];
    readonly book: readonly Pastry[];
  };
  readonly tables: {
    readonly tables: readonly { readonly cups: number; readonly owed: number }[];
  };
};

type Orders = {
  readonly lanes: readonly [];
  readonly bill: readonly ["order" | "wipe" | "look", number];
  readonly pastry: readonly ["sell" | "shelf" | "book", string];
  readonly tables: readonly ["refill" | "close", number];
};

type Demo = keyof Pictures;

type Sender<Name extends Demo> = { readonly send: (...order: Orders[Name]) => void };

type Counter = {
  readonly [name in Demo]: (see: (picture: Pictures[name]) => void) => Sender<name>;
};

declare global {
  var caffeineBar: Counter;
}

const open = async (): Promise<Counter> => {
  await import("../gen/bar.js");
  return globalThis.caffeineBar;
};

export const useDemo = <Name extends Demo>(
  name: Name,
  first: Pictures[Name],
): readonly [Pictures[Name], (...order: Orders[Name]) => void] => {
  const [picture, setPicture] = useState(first);
  const demo = useRef<Sender<Name> | undefined>(undefined);
  useEffect(() => {
    let shown = true;
    const start = async (): Promise<void> => {
      const bar = await open();
      demo.current ??= bar[name]((next) => {
        if (shown) {
          setPicture(() => next);
        }
      });
    };
    start().catch(globalThis.reportError);
    return () => {
      shown = false;
    };
  }, [name]);
  const send = useCallback((...order: Orders[Name]) => {
    demo.current?.send(...order);
  }, []);
  return [picture, send];
};

export const money = (cents: number): string => (cents / 100).toFixed(2);
