## 6.0.2 — 2026-12-29

### Fixed
- A derived store is no longer recomputed for a stream whose last listener has left. One that listens again hears what changes from then on, compared with the value of that moment.
- The READMEs' counters are independent as they say: their `increment` is bound with them. Bound nowhere, it reached all of them.

## 6.0.1 — 2026-12-27

### Fixed
- An event fired by a handler whose scope has been disposed meanwhile goes nowhere, as its yields already did. It threw `Scope is disposed` as an uncaught error. ([#9](https://github.com/purplenoodlesoop/caffeine/issues/9))

## 6.0.0 — 2026-12-26

### Breaking
- **`ctx.on(source)` returns a `Reaction`, and its method takes the handler.** `set((e) => state)` for a state that follows from the event, `run((e) { ... })` for side effects only, and `parallel`, `drop`, `restart` or `queue` for `async*` handlers. The `concurrency:` parameter and the `Concurrency` enum are gone.
- **`async*` handlers yield edits instead of states.** `yield (now) => {...now, id: page};` gets the state as it is when the change is applied, so a change made during an `await` is no longer overwritten. An `await` inside an edit doesn't compile. ([#6](https://github.com/purplenoodlesoop/caffeine/issues/6))
- **`fire` returns a `Firing`, not a `Future`.** Ignore it freely; to wait, `await event(scope).settled`. `unawaited(...)` around a fire goes away, and an `await` without `.settled` is a compile error. On a disposed scope `fire` now throws at once, not through the future. ([#8](https://github.com/purplenoodlesoop/caffeine/issues/8))
- **`Event<T>` is invariant.** `Event<Object> e = Event<int>()` compiled, and threw when fired with a `String`. `nullableEvent(scope)`, which silently fired `null`, no longer compiles either; use `scope.fire(event, value)`. For events of any type use `Source<Object?>`: `Event` alone now means `Event<dynamic>` only.
- **`ctx.dispose` is a `Source<void>`.** It could be fired by hand, which ran the cleanup while the scope was alive.
- **`Store.derive` and `Store.accum` are no longer `const`.** Two `const` stores with the same body were one store. ([#18](https://github.com/purplenoodlesoop/caffeine/issues/18))
- **An accum store bound to a scope is created with the scope**, not on first read, so it misses no event. Its body now runs inside `Scope(...)` or `fork(...)`, and an error in it comes out there. This holds for root scopes too, where binding a store used to do nothing. ([#7](https://github.com/purplenoodlesoop/caffeine/issues/7))
- **A derived store follows its reader.** Each scope sees the value made from the dependencies it sees itself; a scope could get a value made from its parent's. A derived store no longer lives in one scope only, but scopes that see the same dependencies still share one computation. ([#5](https://github.com/purplenoodlesoop/caffeine/issues/5))
- `Scope.debugBoundEvents` is an `Iterable<Source<Object?>>`.

### Added
- **Automatic names.** In debug mode on the Dart VM, events and stores are named after the top-level or static variable that holds them. `debugLabel` is still there for another name, or for release and web builds. ([#11](https://github.com/purplenoodlesoop/caffeine/issues/11))

### Fixed
- A derived store that reads a store replaced with `overrideWith` no longer throws. ([#4](https://github.com/purplenoodlesoop/caffeine/issues/4))
- Every sibling fork is notified when a derived store they each have changes, not just one. ([#13](https://github.com/purplenoodlesoop/caffeine/issues/13))
- A disposed fork is no longer kept in memory by the scope it was forked from. ([#14](https://github.com/purplenoodlesoop/caffeine/issues/14))
- A derived store that throws no longer costs other stores their notification. The error goes to the zone. ([#15](https://github.com/purplenoodlesoop/caffeine/issues/15))
- An accum body that throws shows its own error on every read, and leaves no handler behind. Stores that read each other in their bodies get `Cycle detected`, and `ctx.current` read in the body says what is wrong. ([#16](https://github.com/purplenoodlesoop/caffeine/issues/16))
- A `ctx.dispose` handler that reads another store of its scope gets that store's instance. It got a new one, or the root's.
- Subscribing to a store through a wider type (`Store<Object?>`), with `stream` or `ctx.on`, no longer throws. ([#17](https://github.com/purplenoodlesoop/caffeine/issues/17))

### Docs
- What cancelling a handler does and doesn't stop, and how to stop right after a wait. ([#9](https://github.com/purplenoodlesoop/caffeine/issues/9))

### Migrating from 5

| 5 | 6 |
|---|---|
| `ctx.on(e, (v) async* { yield v; })` | `ctx.on(e).set((v) => v)` |
| `ctx.on(e, (v) async* { log(v); })` | `ctx.on(e).run((v) => log(v))` |
| `ctx.on(e, (v) async* { ... })` | `ctx.on(e).parallel((v) async* { ... })` |
| `ctx.on(e, handler, concurrency: Concurrency.drop)` | `ctx.on(e).drop(handler)` |
| `yield ctx.current + 1;` | `yield (now) => now + 1;` |
| `yield loaded;` | `yield (_) => loaded;` |
| `await event(scope);` | `await event(scope).settled;` |
| `unawaited(event(scope));` | `event(scope);` |
| `Event<bool>(debugLabel: 'opened')` | `Event<bool>()`, if the variable is called `opened` |
| `const Store<int>.accum(body)` | `Store<int>.accum(body)` |

The compiler finds all of these except names, which can stay.

## 5.0.0 — 2026-11-23

### Breaking
- **An event is one moment for every store that handles it.** When several stores handle the same event, each now reads the others as they were when the event fired. Before, a store read another's state before or after that store's own reaction depending on which of the two had been created first — and stores are created lazily, on first read, so the answer depended on what happened to read them first. The first yields of the handlers one `fire` starts are held until all of them have started and are then applied together. A store still sees its own yields at once through `ctx.current`; a handler that fires an event of its own applies its change first, so that event's handlers see it; after a handler's first `await`, reads see the live state. Code that relied on reading a sibling store's reaction to the same event must fire a follow-up event instead.

## 4.0.0 — 2026-11-23

### Breaking
- **`MappingStoreOverride` is created with `from.overrideWith(to)`.** The public constructor is gone: it inferred `T` as the least upper bound of both stores, so `MappingStoreOverride(from: Store<int>, to: Store<Object>)` compiled and threw a cast error on the first read. `overrideWith` fixes `T` from the receiver, so a mismatched replacement is a compile error.
- **`Source<T>` is sealed.** `Event` and `Store` are its only subtypes; implementing it outside caffeine no longer compiles (it used to throw `StateError` in `ctx.on`).
- **`fire` returns `Future<void>`.** `Scope.fire`, `StoreAcc.fire`, the `event(source[, value])` shorthands, and `context.fire` complete once every handler invocation the call started has finished (or was dropped or cancelled) and its states have propagated. `await increment(scope)` replaces `await Future.microtask(() {})` workarounds. Implementations of `EventSource` must update their signature; callers that ignore the result are unaffected unless they enable `unawaited_futures`.
- **`Event` has no `const` constructor.** Dart canonicalizes const instances with equal arguments, so `const a = Event<void>(); const b = Event<void>();` were the same event — firing one triggered the other's handlers. Declare events with `final`.
- **Streams skip values that revert within a batch.** A flush emits only when a store's settled value differs from the last value it emitted.

### Fixed
- **Reads between yields are consistent.** A changed store now invalidates its derived dependents immediately instead of at the next flush, so `scope.read(derived)` can no longer return a value computed from a source's previous state while the source already shows the new one. Unobserved derived stores now stay lazy during flushes instead of being recomputed eagerly.

### Docs
- Restored the event-firing examples in the README that the 3.0.0 release left as `\1(\2);` placeholders, and fixed the install snippet's version.
- Documented that nullable-payload events (`Event<int?>`) have no two-argument shorthand, and that `event(scope)` on them resolves to the void shorthand and fires `null`.

## 3.0.0 — 2026-05-28

### Breaking
- **`Event<void>` shorthand:** `signal(source)` replaces `signal(source, null)`. The shadowing extension constrains the generic variant to `T extends Object`, so events with nullable payloads (`Event<int?>`) lose the call shorthand and must use `source.fire(event, value)` directly.
- **`ctx.on` now takes a `Source<E>`, not just an `Event<E>`.** `Source<T>` is a new marker interface implemented by both `Event<T>` and `Store<T>`. You can react to another store's value changes the same way you react to an event: `ctx.on(otherStore, (value) async* { yield ...; })`. Each new value (post-flush) triggers the handler.
- **Stores are no longer callable as events.** `someStore(source, value)` does not compile — the firing extension is on `Event<T>` only. Stores are immutable from outside; mutate them only through their own handlers. (Reading via `someStore(source)` still works.)
- **`Scope.read` / `StoreAcc.read` no longer take `listen:`.** The parameter was meaningless outside derive bodies. The read API is now split: `StateSource.read(node)` has no `listen:`, `DerivedSource.read(node, {listen})` does. `Scope` and `StoreAcc` implement only `StateSource`, so `listen: false` outside a derive body is a compile error — not a runtime throw.
- **Operations on a disposed scope throw `StateError`.** `read`, `fire`, `stream`, `fork`, `listen` all check `isDisposed` first.
- **`Event<T>` is now `final` and accepts `debugLabel`.** Subclassing is no longer allowed.

### Added
- **`Source<T>` marker** unifies `Event<T>` and `Store<T>` as `ctx.on` sources (see above).
- **`ctx.dispose` event.** Each accum store exposes a per-store `Event<void> get dispose` on its context that fires when the owning scope is disposed. Subscribe like any other event to clean up external resources:
  ```dart
  final timer = Timer.periodic(...);
  ctx.on(ctx.dispose, (_) async* { timer.cancel(); });
  ```
- **Multiple handlers per source.** `ctx.on(event, ...)` can be called more than once for the same source; all handlers run on every emission. Previously the second call silently overwrote the first.
- **Concurrency strategies for handlers.** `ctx.on(source, handler, concurrency: ...)` accepts `Concurrency.parallel` (default — caffeine ≤ 2 semantics), `drop`, `restart`, and `queue`.
- **Cycle detection.** Direct or indirect self-references in `Store.derive` throw `StateError` instead of overflowing the stack.
- **Debug labels.** Optional `debugLabel:` parameter on `Event(...)`, `Store.derive(...)`, and `Store.accum(...)`. Included in `toString` and cycle-detection error messages.
- **Custom equality.** Optional `equals: (a, b) => ...` parameter on `Store.derive` and `Store.accum` replaces the default `==` for change detection.
- **`Scope.listen(event, handler)`** subscribes to events without owning a store. Returns a `StreamSubscription` for cancellation.
- **`Scope.isDisposed`** plus introspection accessors `debugBoundStores`, `debugBoundEvents`, `debugChildren`.
- **`Store<T>.select((value) => slice)`** extension creates a derived projection inline.

### Fixed
- **`Scope.stream(derived)` now wires dependencies eagerly.** Previously subscribers received no events until the derived store was also read; now `stream` forces evaluation.

## 2.0.0

- **Event binding**: passing an `Event<T>` in scope `overrides` binds it to that scope; `fire()` from the owning scope or any descendant broadcasts through the entire subtree, enabling global and semi-global event routing
- **Unbound events default to root**: unbound events broadcast from the root scope, consistent with how unbound stores are globally accessible; bind an event to an intermediate scope to restrict its broadcast to that subtree
- **Automatic scope promotion**: derived stores are now placed in the deepest scope that owns their dependencies rather than the requesting scope, so all reads within a subtree share one instance
- **Constant derived stores live on root**: derived stores with no dependencies are promoted to the root scope, consistent with unbound accum stores
- `Event<T>` now implements `StoreOverride` (extracted to `override.dart` to avoid circular imports)

## 1.0.0

Initial release.

- `Store<S, E>` — reactive state machine with pure update function and explicit effect streams
- `Stateful<S>` — lazy derived reactive value with automatic dependency tracking via `Snapshot`
- `Scope` — runtime that manages the reactive graph, dispatches events, executes effects, and controls store lifecycles
- `StoreOverride` — transparent store replacement for dependency injection and testing
- Scope forking for hierarchical store lifetime management
- External stream subscriptions via `Store`'s `subscribe` parameter
- Glitch-free update compression: every `Stateful` node recomputes at most once per event cycle regardless of how many upstream dependencies changed
