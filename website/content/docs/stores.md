---
title: Events and stores
section: Guide
order: 2
---

# Events and stores

## Events

An `Event<T>` is a signal that carries a `T`. Call it with a scope to fire it:

```dart
final order = Event<Bean>();
final closing = Event<void>();

order(shop, Bean.kenya); // shop.fire(order, Bean.kenya)
closing(shop); // shop.fire(closing, null)
```

An event with a nullable payload, like `Event<String?>`, has no short form, so write `shop.fire(event, value)`.

An `Event<int>` is not an `Event<Object>`, because that could be fired with a `String`. It is a `Source<Object>`, though, since hearing it is safe. Give others a `Source<T>` when they should hear an event without being able to fire it.

## Stores that keep a value

The body of `Store.accum` runs once. It says what the store handles and returns the first value:

```dart
final tray = Store<List<Bean>>.accum((ctx) {
  ctx
    ..on(order).set((bean) => [...ctx.current, bean])
    ..on(closing).set((_) => const [])
    ..on(order).run((bean) => print('one ${bean.name}'));
  return const [];
});
```

`ctx.on(source)` takes an event, or another store so the handler runs when that store changes. The method after it says what kind of handler follows:

| Method     | Handler              | For                                        |
| ---------- | -------------------- | ------------------------------------------ |
| `set`      | `(e) => state`       | the state follows from the event           |
| `run`      | `(e) { ... }`        | side effects only; never changes the state |
| `parallel` | `(e) async* { ... }` | async work, runs side by side              |
| `drop`     | `(e) async* { ... }` | async work, ignored while one is running   |
| `restart`  | `(e) async* { ... }` | async work, only the latest counts         |
| `queue`    | `(e) async* { ... }` | async work, one after another              |

The last four are on [a page of their own](/docs/overlap).

Inside the body, `ctx` also reads other stores (`cups(ctx)`), fires events (`closing(ctx)`) and signals when the scope is disposed:

```dart
final clock = Store<int>.accum((ctx) {
  final timer = Timer.periodic(
    const Duration(seconds: 1),
    (_) => ticked(ctx),
  );
  ctx
    ..on(ticked).set((_) => ctx.current + 1)
    ..on(ctx.dispose).run((_) => timer.cancel());
  return 0;
});
```

## One event, several stores

An event is one moment. With one exception, every store that handles it sees the others as they were when it fired:

```dart
final sold = Event<String>();

final shelf = Store<List<Pastry>>.accum((ctx) {
  ctx.on(sold).set((name) => [...ctx.current.where((p) => p.name != name)]);
  return baked;
});

final book = Store<List<Pastry>>.accum((ctx) {
  ctx.on(sold).set((name) {
    final pastry = shelf(ctx).firstWhere((p) => p.name == name); // still there
    return [...ctx.current, pastry];
  });
  return const [];
});
```

A store sees its own changes at once, through `ctx.current`. After its first `await`, a handler sees the live state, and so does a run that waited for its turn in `queue`.

The exception is a handler that fires another event. It applies its change at once so the new event's handlers see it, which means any handler of the first event that has not started yet sees that change too. Which handlers have not started yet depends on the order in which the stores were created.

## Names

In debug mode on the Dart VM, events and stores take their variable's name in errors and in `toString`. Pass `debugLabel` for a different name, or for one that also appears in release and web builds.
