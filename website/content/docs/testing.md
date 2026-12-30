---
title: Testing
section: Guide
order: 7
---

# Testing

You can test stores without Flutter or mocks. Make a scope, fire events, and read what came of it:

```dart
test('closing time empties the cups', () async {
  final shop = Scope(overrides: {cups});

  await order(shop, Bean.kenya).settled;
  expect(shop.read(cups), 1);

  await closing(shop).settled;
  expect(shop.read(cups), 0);
});
```

`settled` completes when the handlers are done and everything made from the state has caught up, so there is no need to pump microtasks or wait a while.

## Stand-ins

What the app needs from outside is a store too, so a test can put another in its place:

```dart
final grinder = Store<Grinder>.accum((ctx) => SteelGrinder());

final ground = Store<int>.accum((ctx) {
  ctx.on(order).queue((bean) async* {
    final grams = await grinder(ctx).grind(bean);
    yield (now) => now + grams;
  });
  return 0;
});

test('every order is ground', () async {
  final fake = Store<Grinder>.accum((_) => FakeGrinder(grams: 18));
  final shop = Scope(overrides: {ground, grinder.overrideWith(fake)});

  await order(shop, Bean.brazil).settled;
  expect(shop.read(ground), 18);
});
```

## Widgets

The same override works around a widget, and the widget needs no changes:

```dart
await tester.pumpWidget(
  Caffeine(
    scopeFactory: (_) => Scope(overrides: {grinder.overrideWith(fake)}),
    child: const OrderScreen(),
  ),
);
```
