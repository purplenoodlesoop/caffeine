# flutter_caffeine

Flutter bindings for [caffeine](https://pub.dev/packages/caffeine). The package attaches scopes to the widget tree so widgets can read state and fire events straight from `BuildContext`, without `StreamBuilder`s, `dispose` overrides or wrapper widgets.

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

`Caffeine` attaches a caffeine `Scope` to a point in the element tree. It calls `scopeFactory` once, in `initState`, to create the scope, and disposes it when the element is removed from the tree.

### Root Scope Setup

Put a `Caffeine` widget near the root of your app to create the root scope:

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

A typical Flutter app nests scopes like this:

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

Call `context.state(store)` inside `build`. By default (`listen: true`), the widget rebuilds whenever the store's value changes:

```dart
class CounterDisplay extends StatelessWidget {
  @override
  Widget build(BuildContext context) {
    final count = context.state(counterStore);
    return Text('$count');
  }
}
```

You can read several stores in a single `build`, and each call subscribes independently:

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

Subscriptions are deduplicated across rebuilds and end when the widget is removed or stops reading the store, so you never need to override `dispose`. A widget moved elsewhere in the tree with a `GlobalKey` follows whichever scope it is under.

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

Parts are compared with `==`; pass `equals:` to compare them another way. The selector runs on every change of the store, so keep it cheap. For a part that doesn't depend on the widget, declare a store with `store.select(...)` at the top level instead, so it is worked out once for all its readers.

### listen: false — One-Time Read

Pass `listen: false` to read a value without subscribing, so the widget won't rebuild when the value changes. Use it in `initState` too, where Flutter doesn't allow subscribing yet:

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

Call `context.fire(event, value)` to fire an event through the nearest `Caffeine` ancestor's scope:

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

You don't have to await the call; to wait for the state that follows, await `.settled`, as in `await context.fire(saved, id).settled;`.

If the event is bound to an ancestor scope, it routes there and broadcasts through that subtree with no extra wiring.

---

## Dependency Injection and Testing

`originalStore.overrideWith(replacement)` creates a `MappingStoreOverride` that replaces one store with another within a scope's subtree, so any `context.state(originalStore)` call inside reads from the replacement:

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

`FeatureWidget` needs no changes, because the override is transparent to it.

To isolate a store to a single widget subtree (for example, when you have several independent counters on the same screen), fork a scope and bind both the store and the events meant for it alone. An event that isn't bound to any scope reaches the stores of all scopes:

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
