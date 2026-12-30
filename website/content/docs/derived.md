---
title: Derived stores
section: Guide
order: 4
---

# Derived stores

A derived store is worked out from other stores. It takes no list of dependencies, because reading a store in its body makes that store a dependency.

```dart
final drinks = Store<int>.derive(
  (source) => prices(source).fold(0, (sum, price) => sum + price),
);
final service = Store<int>.derive((source) => prices(source).length * 30);

final total = Store<int>.derive(
  (source) => drinks(source) + service(source),
);
```

When you only need part of a single store, `select` says the same in fewer words:

```dart
final count = prices.select((all) => all.length);
```

## Once per change

`total` depends on `prices` along two paths. When `prices` changes, `drinks` and `service` are worked out first, and `total` once after them, so no half-updated value is ever seen.

## Only when needed

A change marks anything that depends on it as stale. A stale store is worked out when it is next read, or right after the change if something is streaming it.

A read in between is safe, because a derived store never pairs a new value of one source with an old value of another.

## Dependencies can change

Dependencies are recorded each time a derived store is worked out, so `board` depends on only one of `breakfast` and `lunch` at a time:

```dart
final board = Store<String>.derive(
  (source) => isMorning(source) ? breakfast(source) : lunch(source),
);
```

To read a store without depending on it, pass `listen: false`:

```dart
final note = Store<String>.derive((source) {
  final open = isOpen(source);
  final cups = source.read(count, listen: false);
  return open ? '$cups so far' : 'closed';
});
```

## Equality

When the new value equals the old one, nothing downstream hears of a change. Values are compared with `==`, though you can pass `equals:` to compare them another way, such as for collections.
