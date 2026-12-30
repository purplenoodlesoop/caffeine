---
title: Getting started
section: Guide
order: 1
---

# Getting started

Add caffeine to a Dart project, and its bindings if the project is a Flutter app:

```sh
dart pub add caffeine
flutter pub add caffeine flutter_caffeine
```

There are three things to know: an **event** says that something happened, a **store** keeps a value and says how events change it, and a **scope** is where both of them live.

```dart
import 'package:caffeine/caffeine.dart';

enum Bean { kenya, brazil }

final order = Event<Bean>();
final closing = Event<void>();

final cups = Store<int>.accum((ctx) {
  ctx
    ..on(order).set((_) => ctx.current + 1)
    ..on(closing).set((_) => 0);
  return 0;
});

final takings = Store<int>.derive((source) => cups(source) * 380);
```

Events and stores are top-level `final` variables that hold nothing themselves; the values are in the scope.

```dart
Future<void> main() async {
  final shop = Scope(overrides: {cups});

  print(shop.read(cups)); // 0

  await order(shop, Bean.kenya).settled;

  print(shop.read(cups)); // 1
  print(shop.read(takings)); // 380

  shop.stream(cups).listen(print); // prints on every change
  closing(shop);
}
```

Nothing sets `cups` from outside. An event is fired, the store hears it, and any store derived from it follows.

## Why `overrides`?

`Scope(overrides: {cups})` creates `cups` together with the scope, so it hears every event. A store that is not listed there is created when something first reads it, and until then events pass it by. [Scopes](/docs/scopes) has the rest.

## Where next

- [Events and stores](/docs/stores): what a handler can do.
- [Overlapping work](/docs/overlap): `parallel`, `drop`, `restart` and `queue`.
- [Flutter](/docs/flutter): reading stores in widgets.
