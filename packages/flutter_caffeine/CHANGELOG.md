## 6.0.0 — 2026-12-26

Aligned with caffeine 6.0.0. See its [CHANGELOG](../caffeine/CHANGELOG.md) for the underlying API changes.

### Breaking
- `context.fire` returns a `Firing`: ignore it, or `await context.fire(event, value).settled`.
- `context.state(store)` can't be used in `initState` any more; pass `listen: false` there.

### Added
- **`context.select(store, selector)`** rebuilds a widget only when the part it picks changes. ([#10](https://github.com/purplenoodlesoop/caffeine/issues/10))

### Fixed
- Subscriptions end when the widget is removed. They used to keep it in memory for as long as the scope lived. ([#12](https://github.com/purplenoodlesoop/caffeine/issues/12))
- A widget moved under another `Caffeine` with a `GlobalKey` follows the new scope. ([#12](https://github.com/purplenoodlesoop/caffeine/issues/12))
- A widget is no longer rebuilt for a store that its last build didn't read.

## 5.0.0 — 2026-11-23

Aligned with caffeine 5.0.0: every store handling one event reads the others as they were when it fired, whichever was created first. See its [CHANGELOG](../caffeine/CHANGELOG.md).

## 4.0.0 — 2026-11-23

Aligned with caffeine 4.0.0. See its [CHANGELOG](../caffeine/CHANGELOG.md) for the underlying API changes.

### Breaking
- **Pulls in caffeine 4.0.0** — every breaking change there applies through the flutter bindings:
  - `context.fire` returns a `Future<void>` that completes once the handlers it started have finished and their states have propagated.
  - `MappingStoreOverride` is created with `from.overrideWith(to)`, so a replacement of the wrong type is a compile error.
  - `Event` has no `const` constructor; declare events with `final`.
  - Streams skip values that revert within a batch.

## 3.0.0 — 2026-05-28

Aligned with caffeine 3.0.0. See its [CHANGELOG](../caffeine/CHANGELOG.md) for the underlying API changes.

### Breaking
- **Pulls in caffeine 3.0.0** — every breaking change there applies through the flutter bindings:
  - `Event<void>` instances now fire via `event(source)` instead of `event(source, null)`.
  - `Scope.read(node)` no longer accepts a `listen:` parameter outside `Store.derive` bodies — it's a compile error, not a runtime throw.
  - Stores can no longer be called as if they were events (`someStore(scope, value)` no longer compiles); they remain readable via `someStore(scope)`.
  - Disposed-scope operations throw `StateError`.
- **`flutter` SDK floor bumped** from `>=1.17.0` to `>=3.10.0`.

### Improvements
- `Caffeine.of(context)` already threw `FlutterError` in 2.0; no behavioral change here.

## 2.0.0

Aligned with caffeine 2.0.0.

**Breaking changes:**
- `context.state(node)` — parameter type changed from `Stateful<T>` to `Store<T>`
- `context.fire(event)` — now requires an explicit value argument: `context.fire(event, value)`

**Improvements:**
- `Caffeine.of()` throws a `FlutterError` instead of asserting — error is surfaced in release mode with a descriptive message
- `CaffeineInherited` constructor forwards `key`

## 1.0.0

Initial release.

- `Caffeine` widget — attaches a caffeine `Scope` to a point in the element tree and disposes it when the element is removed
- `context.state(node)` — reads a `Stateful` or `Store` value from the nearest `Caffeine` ancestor; subscribes to automatic rebuilds when `listen: true` (the default)
- `context.fire(event)` — dispatches an event through the nearest `Caffeine` ancestor's scope
- `Caffeine.of(context)` — retrieves the nearest `Scope` for forking child scopes
- Subscription cleanup via `Finalizer` — no `dispose` overrides or wrapper widgets required
