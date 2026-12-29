---
title: Derived stores
section: Guide
order: 4
---

# Derived stores

A derived store is worked out from others. It names no dependencies: reading a store in its body makes it one.

```dart
final drinks = Store<int>.derive(
  (source) => prices(source).fold(0, (sum, price) => sum + price),
);
final service = Store<int>.derive((source) => prices(source).length * 30);

final total = Store<int>.derive(
  (source) => drinks(source) + service(source),
);
```

For a part of one store, `select` says the same in fewer words:

```dart
final count = prices.select((all) => all.length);
```

## Once per change

`total` depends on `prices` along two paths. When `prices` changes, `drinks` and `service` are worked out first and `total` once after them. No half-updated value is ever seen.

## Only when needed

A change marks what depends on it as stale. A stale store is worked out when it is next read, or right after the change if something is streaming it.

A read in between is safe: a derived store never pairs a new value of one source with an old value of another.

## Dependencies can change

They are recorded on every run, so this one depends on one of the two at a time:

```dart
final board = Store<String>.derive(
  (source) => isMorning(source) ? breakfast(source) : lunch(source),
);
```

To read without depending, say so:

```dart
final note = Store<String>.derive((source) {
  final open = isOpen(source);
  final cups = source.read(count, listen: false);
  return open ? '$cups so far' : 'closed';
});
```

## Equality

Nothing downstream hears of a change to an equal value. Values are compared with `==`; pass `equals:` to compare them another way, for collections say.
