---
title: Flutter
section: Guide
order: 6
---

# Flutter

`flutter_caffeine` ties a scope to a place in the widget tree and lets widgets read from it.

```dart
import 'package:caffeine/caffeine.dart';
import 'package:flutter/widgets.dart';
import 'package:flutter_caffeine/flutter_caffeine.dart';

void main() => runApp(
  Caffeine(
    scopeFactory: (_) => Scope(overrides: {cups}),
    child: const Counter(),
  ),
);

class Counter extends StatelessWidget {
  const Counter({super.key});

  @override
  Widget build(BuildContext context) => GestureDetector(
    onTap: () => context.fire(order, Bean.kenya),
    child: Text('${context.state(cups)} cups'),
  );
}
```

`scopeFactory` runs once, and the scope is disposed when the `Caffeine` widget leaves the tree.

## Reading

|                                       |                                                    |
| ------------------------------------- | -------------------------------------------------- |
| `context.state(store)`                | the value; the widget rebuilds when it changes     |
| `context.select(store, pick)`         | a part of it; rebuilds only when that part changes |
| `context.state(store, listen: false)` | the value once; for callbacks and `initState`      |

`select` fits a store that holds many things by key, where each widget shows one:

```dart
class TableCups extends StatelessWidget {
  const TableCups(this.table, {super.key});

  final String table;

  @override
  Widget build(BuildContext context) =>
      Text('${context.select(cupsByTable, (all) => all[table])}');
}
```

The picking function runs every time the store changes, so keep it cheap. For a part that does not depend on the widget, declare a store with `store.select(...)` at the top level instead; it is worked out once for every reader.

Subscriptions end when the widget is removed or no longer reads the store. There is nothing to dispose.

## A scope for a screen

Fork the scope above, and bind what belongs to the screen:

```dart
Caffeine(
  scopeFactory: (context) =>
      Caffeine.of(context).fork(overrides: {cups, refill}),
  child: const TableScreen(),
)
```

The widget that creates the scope sits above it and cannot read from it. Its children can.

## Firing

`context.fire(event, value)` and `event(Caffeine.of(context), value)` do the same thing. Nothing has to be awaited, though you can wait for what follows with `.settled`:

```dart
await context.fire(order, Bean.kenya).settled;
```
