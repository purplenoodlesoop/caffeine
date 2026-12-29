# flutter_caffeine

Flutter bindings for [caffeine](https://pub.dev/packages/caffeine). Attaches reactive scopes to the widget tree and exposes state reads and event dispatch directly on `BuildContext` — no `StreamBuilder`s, no `dispose` overrides, no wrapper widgets.

---

## Table of Contents

- [Installation](#installation)
- [The Caffeine Widget](#the-caffeine-widget)
  - [Root Scope Setup](#root-scope-setup)
  - [Forking a Child Scope](#forking-a-child-scope)
- [Reading State in Widgets](#reading-state-in-widgets)
  - [context.state() — Subscribe and Rebuild](#contextstate--subscribe-and-rebuild)
  - [context.select() — One Part of a Store](#contextselect--one-part-of-a-store)
  - [listen: false — One-Time Read](#listen-false--one-time-read)
- [Firing Events](#firing-events)
- [Dependency Injection and Testing](#dependency-injection-and-testing)

---

## Installation

```yaml
dependencies:
  caffeine: ^6.0.0
  flutter_caffeine: ^6.0.0
```

```dart
import 'package:caffeine/caffeine.dart';
import 'package:flutter_caffeine/flutter_caffeine.dart';
```

---

## The Caffeine Widget

`Caffeine` creates a caffeine `Scope` and attaches it to a point in the element tree. The scope is created once (in `initState`) via the `scopeFactory` callback and disposed automatically when the element is removed from the tree.

### Root Scope Setup

Place a `Caffeine` widget near the root of your app to create the root scope:

```dart
void main() {
  runApp(
    Caffeine(
      scopeFactory: (_) => Scope(),
      child: const MyApp(),
    ),
  );
}
```

Pass `overrides` to inject stores or bind global events:

```dart
Caffeine(
  scopeFactory: (_) => Scope(overrides: {
    apiStore.overrideWith(productionApiStore),
    globalSaveEvent,  // bound here — fires broadcast to all descendants
  }),
  child: const MyApp(),
)
```

### Forking a Child Scope

Use `Caffeine.of(context)` inside `scopeFactory` to fork a child scope. Stores bound to the child live exactly as long as that `Caffeine` widget:

```dart
// screenStore is disposed when this widget leaves the tree.
Caffeine(
  scopeFactory: (context) => Caffeine.of(context).fork(overrides: {
    screenStore,
  }),
  child: const ScreenWidget(),
)
```

Typical scope structure in a Flutter app:

```
Caffeine (root)        ─── global overrides, app lifetime
    │
    ├── Caffeine       ─── homeStore, home screen lifetime
    │
    └── Caffeine       ─── profileStore, profile screen lifetime
            │
            └── Caffeine  ─── editFormStore, edit modal lifetime
```

---

## Reading State in Widgets

### context.state() — Subscribe and Rebuild

Call `context.state(store)` inside `build`. When `listen: true` (the default), the widget rebuilds automatically whenever the store's value changes:

```dart
class CounterDisplay extends StatelessWidget {
  @override
  Widget build(BuildContext context) {
    final count = context.state(counterStore);
    return Text('$count');
  }
}
```

You can read multiple stores in a single `build`. Each call subscribes independently:

```dart
Widget build(BuildContext context) {
  final user    = context.state(userStore);
  final doubled = context.state(doubledCounterValue);

  return Column(children: [
    Text(user.name),
    Text('$doubled'),
  ]);
}
```

Subscriptions are deduplicated across rebuilds. They end when the widget is removed, or when it no longer reads the store. A widget moved to another place with a `GlobalKey` follows the scope it is under. No `dispose` overrides needed.

### context.select() — One Part of a Store

`context.select(store, selector)` rebuilds the widget only when the part the selector picks changes. It fits a store that holds many things by key, where each widget shows one:

```dart
class Score extends StatelessWidget {
  const Score(this.player, {super.key});
  final String player;

  @override
  Widget build(BuildContext context) =>
      Text('${context.select(scores, (all) => all[player])}');
}
```

Parts are compared with `==`; pass `equals:` to compare them another way. The selector runs on every change of the store, so keep it cheap. For a part that doesn't depend on the widget, declare a store with `store.select(...)` at the top level instead: it is computed once for all its readers.

### listen: false — One-Time Read

Pass `listen: false` to read a value without subscribing. The widget will not rebuild when the value changes. Do this in `initState` too, where Flutter doesn't allow subscribing yet:

```dart
Widget build(BuildContext context) {
  return ElevatedButton(
    onPressed: () {
      final count = context.state(counterStore, listen: false);
      print('Current count: $count');
    },
    child: const Text('Log'),
  );
}
```

---

## Firing Events

Call `context.fire(event, value)` to dispatch an event through the nearest `Caffeine` ancestor's scope:

```dart
class CounterButtons extends StatelessWidget {
  @override
  Widget build(BuildContext context) {
    return Row(children: [
      IconButton(
        onPressed: () => increment(Caffeine.of(context)),
        icon: const Icon(Icons.add),
      ),
      IconButton(
        onPressed: () => decrement(Caffeine.of(context)),
        icon: const Icon(Icons.remove),
      ),
    ]);
  }
}
```

Nothing has to be awaited. To wait for the state that follows, await `.settled`: `await context.fire(saved, id).settled;`.

If the event is bound to an ancestor scope, the fire automatically routes there and broadcasts through the subtree — no extra wiring needed.

---

## Dependency Injection and Testing

`originalStore.overrideWith(replacement)` creates a `MappingStoreOverride`, which replaces one store with another within a scope's subtree. Any `context.state(originalStore)` call inside transparently reads from the replacement:

```dart
await tester.pumpWidget(
  Caffeine(
    scopeFactory: (_) => Scope(overrides: {
      apiStore.overrideWith(fakeApiStore),
    }),
    child: const FeatureWidget(),
  ),
);
```

`FeatureWidget` requires no modification — the override is fully transparent.

To isolate a store to a single widget subtree (e.g., multiple independent counters on the same screen), fork a scope with the store bound, and with it the events that are meant for it alone. An event that is bound nowhere reaches the stores of all scopes:

```dart
class CounterFeature extends StatelessWidget {
  @override
  Widget build(BuildContext context) {
    return Caffeine(
      scopeFactory: (context) =>
          Caffeine.of(context).fork(overrides: {counterStore, increment}),
      child: Builder(
        builder: (context) {
          final count   = context.state(counterStore);
          final doubled = context.state(doubledCounterValue);
          // doubledCounterValue is made from this feature's counterStore.
          return Column(/* ... */);
        },
      ),
    );
  }
}
```
