---
title: Overlapping work
section: Guide
order: 3
---

# Overlapping work

A handler that waits is an `async*` function. The next event may arrive before it is done, and the method you register it with says what happens then.

| Method     | While an earlier run is going | Good for                               |
| ---------- | ----------------------------- | -------------------------------------- |
| `parallel` | both run                      | independent work                       |
| `drop`     | the new event is ignored      | what must not start twice              |
| `restart`  | the earlier run is cancelled  | searches, where only the latest counts |
| `queue`    | the new one waits its turn    | work whose order matters               |

```dart
final coffee = Store<Cup?>.accum((ctx) {
  ctx.on(order).restart((bean) async* {
    final cup = await brew(bean);
    yield (_) => cup;
  });
  return null;
});
```

## Yield a change, not a state

Each `yield` hands over a function from the state as it is now to the next one, so anything that changed while the handler was waiting is kept:

```dart
final tray = Store<List<Cup>>.accum((ctx) {
  ctx.on(order).parallel((bean) async* {
    final cup = await brew(bean);
    yield (now) => [...now, cup];
  });
  return const [];
});
```

Use `now` there rather than reading `ctx.current` before an `await`, since that value is as old as the wait. An `await` inside the change does not compile.

Every `yield` is a change of its own, so a handler can say how far along it is:

```dart
ctx.on(order).drop((bean) async* {
  yield (_) => const Brewing();
  try {
    final cup = await brew(bean);
    yield (_) => Served(cup);
  } on Exception catch (error) {
    yield (_) => Spilt('$error');
  }
});
```

## What cancelling stops

Both `restart` and disposing the scope cancel a run. Dart ends an `async*` function only at its next `yield`, so what comes before that still runs. To stop right after a wait, yield there:

```dart
ctx.on(searched).restart((query) async* {
  await Future<void>.delayed(const Duration(milliseconds: 300));
  yield (now) => now; // a replaced search ends here
  final found = await search(query);
  yield (_) => found;
});
```

## Waiting for the result

Handlers apply their changes asynchronously, so right after an event is fired nothing has changed yet. Firing an event returns a `Firing`, which you can ignore. To wait, await its `settled`:

```dart
order(shop, Bean.kenya);
shop.read(cups); // still the old value

await order(shop, Bean.kenya).settled;
shop.read(cups); // the new one; streams have emitted too
```

- A run that `drop` ignored, or that `restart` or a disposed scope cancelled, counts as finished.
- An event fired by a handler is waited for only if the handler awaits it itself: `await closing(ctx).settled;`
- An error in a handler goes to the zone, not to this future.

`await order(shop, Bean.kenya)` without `.settled` does not compile, and no lint asks for `unawaited`.
