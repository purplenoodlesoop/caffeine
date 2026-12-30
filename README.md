# caffeine

A reactive microstore for Dart and Flutter.

| Package | Description | Version |
|---|---|---|
| [`caffeine`](packages/caffeine) | Pure Dart reactive microstore | `^6.0.0` |
| [`flutter_caffeine`](packages/flutter_caffeine) | Flutter bindings for caffeine | `^6.0.0` |

---

## Overview

In caffeine, a store updates only when it handles a typed `Event<T>`, or when another store it listens to changes. Handlers are explicit, using `set` for a new state, `run` for side effects, and `parallel`, `drop`, `restart` or `queue` for async work.

Derived stores built with `Store.derive` are lazy, and their values are worked out automatically when their dependencies change. Because reactivity is glitch-free, diamond-shaped dependency graphs never work a value out unnecessarily.

Stores live in a tree of scopes, with each store's lifetime tied to its scope. Forking a scope isolates store instances, while binding an event to a scope makes `fire()` broadcast to all descendant scopes for global or semi-global routing.

---

## Packages

### `caffeine`

caffeine is pure Dart with no Flutter dependency, so you can use it in any Dart project, from CLI tools and backend services to the core of a Flutter app.

- `Event<T>`: a typed event
- `Store<T>.accum`: a stateful store with event handlers
- `Store<T>.derive`: a lazy derived store with automatic dependency tracking
- `Scope`: the runtime for event dispatch, reactive updates, and store lifetimes

[Full documentation →](packages/caffeine/README.md)

### `flutter_caffeine`

flutter_caffeine attaches caffeine scopes to Flutter's widget tree.

- `Caffeine` widget: attaches a `Scope` to a subtree, tied to the element's lifetime
- `context.state(store)`: reads a store and subscribes to rebuilds
- `context.select(store, selector)`: rebuilds only when the selected part of a store changes
- `context.fire(event, value)`: fires an event through the nearest scope

[Full documentation →](packages/flutter_caffeine/README.md)

---

## Quick example

```dart
// ── Stores ────────────────────────────────────────────────────────────────────

final increment = Event<void>();
final resetAll  = Event<void>();

final counterStore = Store<int>.accum((ctx) {
  ctx
    ..on(increment).set((_) => ctx.current + 1)
    ..on(resetAll).set((_) => 0);
  return 0;
});

final doubledCount = counterStore.select((c) => c * 2);

// ── Flutter ───────────────────────────────────────────────────────────────────

void main() {
  runApp(
    // Bind resetAll to root so fire() broadcasts to all child scopes.
    Caffeine(
      scopeFactory: (_) => Scope(overrides: {resetAll}),
      child: const MyApp(),
    ),
  );
}

class CounterFeature extends StatelessWidget {
  @override
  Widget build(BuildContext context) {
    return Caffeine(
      // Each CounterFeature gets a counterStore of its own, and an increment
      // that reaches only that one.
      scopeFactory: (context) =>
          Caffeine.of(context).fork(overrides: {counterStore, increment}),
      child: Builder(
        builder: (context) {
          final count   = context.state(counterStore);
          final doubled = context.state(doubledCount);
          return Column(children: [
            Text('Count: $count  Doubled: $doubled'),
            ElevatedButton(
              onPressed: () => increment(Caffeine.of(context)),
              child: const Text('Increment'),
            ),
          ]);
        },
      ),
    );
  }
}
```

---

## Licence

MIT; see [LICENSE](LICENSE).
