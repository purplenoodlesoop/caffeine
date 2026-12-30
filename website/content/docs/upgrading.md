---
title: Upgrading to 6
section: Reference
order: 8
---

# Upgrading to 6

Version 6 names what a handler does, and prevents a change made during an `await` from being overwritten.

| 5                                                   | 6                                                   |
| --------------------------------------------------- | --------------------------------------------------- |
| `ctx.on(e, (v) async* { yield v; })`                | `ctx.on(e).set((v) => v)`                           |
| `ctx.on(e, (v) async* { log(v); })`                 | `ctx.on(e).run((v) => log(v))`                      |
| `ctx.on(e, (v) async* { ... })`                     | `ctx.on(e).parallel((v) async* { ... })`            |
| `ctx.on(e, handler, concurrency: Concurrency.drop)` | `ctx.on(e).drop(handler)`                           |
| `yield ctx.current + 1;`                            | `yield (now) => now + 1;`                           |
| `yield loaded;`                                     | `yield (_) => loaded;`                              |
| `await event(scope);`                               | `await event(scope).settled;`                       |
| `unawaited(event(scope));`                          | `event(scope);`                                     |
| `Event<bool>(debugLabel: 'opened')`                 | `Event<bool>()`, if the variable is called `opened` |
| `const Store<int>.accum(body)`                      | `Store<int>.accum(body)`                            |

The compiler finds all of these except the names, which can stay.

## What behaves differently

- A store bound to a scope is created with the scope, not when it is first read. Its body runs inside `Scope(...)` or `fork(...)`, and an error in it comes out there.
- A derived store gives each scope the value worked out from the stores that scope sees.
- Firing an event in a disposed scope throws at once.
- In Flutter, `context.state(store)` cannot be used in `initState` without `listen: false`.

The full list, with the reasons, is in the changelogs of [caffeine](https://github.com/purplenoodlesoop/caffeine/blob/master/packages/caffeine/CHANGELOG.md) and [flutter_caffeine](https://github.com/purplenoodlesoop/caffeine/blob/master/packages/flutter_caffeine/CHANGELOG.md).
