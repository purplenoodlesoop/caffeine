---
title: Scopes
section: Guide
order: 5
---

# Scopes

A `Scope` holds the values. Events are fired in it, stores are read from it, and disposing it ends everything inside.

| Method                         |                                               |
| ------------------------------ | --------------------------------------------- |
| `scope.read(store)`            | the value now                                 |
| `scope.stream(store)`          | a stream that emits on every change           |
| `scope.fire(event, value)`     | the same as `event(scope, value)`             |
| `scope.listen(event, handler)` | hear an event without a store                 |
| `scope.fork(overrides: ...)`   | a scope inside this one                       |
| `scope.dispose()`              | end this scope and every scope forked from it |

## Which stores live where

A store named in `overrides` is **bound** to that scope. It is created with the scope, misses no event, and is disposed with it. Bind the stores that have to be there from the start, especially those with only side effects.

Any other store lives in the root scope from the first time something reads it, so an event fired before that passes it by.

```dart
final shop = Scope(overrides: {closing});
final window = shop.fork(overrides: {cups, refill});
final corner = shop.fork(overrides: {cups, refill});
```

Both tables have `cups` of their own. Dispose `window`, and its cups are gone while the shop goes on.

## How far an event reaches

An event reaches the scope it is bound to and every scope below it, wherever in that part of the tree it is fired:

```dart
refill(window); // bound to window: only its cups hear it
closing(window); // bound to shop: every table hears it
```

An event that is not bound to any scope reaches the whole tree, so if forked scopes need their own store and their own events, bind both.

## Derived stores follow their reader

One derived store gives each scope the value worked out from the stores that scope sees:

```dart
final owed = cups.select((n) => n * 280);

window.read(owed); // from the window's cups
corner.read(owed); // from the corner's
```

Scopes that see the same dependencies share the value, so it is worked out once for all of them.

## Swapping a store

`overrideWith` puts one store in place of another for a scope and everything below it:

```dart
final test = Scope(overrides: {grinder.overrideWith(fakeGrinder)});
```

Anything that reads `grinder` there gets `fakeGrinder`, and a stand-in of another type does not compile. [Testing](/docs/testing) has an example.
