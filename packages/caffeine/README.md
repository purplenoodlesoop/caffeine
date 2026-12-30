# caffeine

caffeine is a reactive microstore library for Dart with managed side effects. Every state transition is driven by a typed event or by a change in another store, every side effect sits in an explicit handler, and changes propagate automatically through derived stores with no hidden mutations.

---

## Table of Contents

- [Installation](#installation)
- [Quick Start](#quick-start)
- [Core Concepts](#core-concepts)
  - [Event](#event)
  - [Store.accum — Stateful Stores](#storeaccum--stateful-stores)
  - [Store.derive — Derived State](#storederive--derived-state)
  - [Scope — The Runtime](#scope--the-runtime)
  - [StoreOverrides](#storeoverrides)
- [Managed Effects](#managed-effects)
  - [Handling Events](#handling-events)
  - [Cross-Store Dispatch](#cross-store-dispatch)
  - [Initial Effects](#initial-effects)
  - [Async Effects](#async-effects)
  - [Awaiting Events](#awaiting-events)
  - [One Event, Several Stores](#one-event-several-stores)
- [Derived State in Depth](#derived-state-in-depth)
  - [Dependency Tracking](#dependency-tracking)
  - [Update Compression — Diamond Problem](#update-compression--diamond-problem)
  - [Derived Stores and Scopes](#derived-stores-and-scopes)
- [Scope Lifecycle and Forking](#scope-lifecycle-and-forking)
- [Event Binding — Global and Semi-Global Events](#event-binding--global-and-semi-global-events)

---

## Installation

```yaml
dependencies:
  caffeine: ^6.0.0
```

```dart
import 'package:caffeine/caffeine.dart';
```

---

## Quick Start

Define events and stores at the top level:

```dart
final increment = Event<void>();
final decrement = Event<void>();

final counterStore = Store<int>.accum((ctx) {
  ctx
    ..on(increment).set((_) => ctx.current + 1)
    ..on(decrement).set((_) => ctx.current - 1);
  return 0;
});

final doubledCount = Store<int>.derive(
  (source) => counterStore(source) * 2,
);
```

Run them through a `Scope`:

```dart
final scope = Scope();

print(scope.read(counterStore));  // 0
print(scope.read(doubledCount));  // 0

await increment(scope).settled;  // once the new state has settled

print(scope.read(counterStore));  // 1
print(scope.read(doubledCount));  // 2

scope.stream(counterStore).listen(print);  // prints on every change
```

---

## Core Concepts

### Event

`Event<T>` is a globally declared signal carrying a value of type `T`. Events are plain Dart objects, defined once at the top level and fired through any scope:

```dart
final increment  = Event<void>();
final setName    = Event<String>();
final loadUser   = Event<int>();    // carries a user ID
```

Declare events and stores with `final`. In debug mode on the Dart VM they are named after their top-level or static variable in errors and `toString`; pass `debugLabel` for another name, or for one that is there in release and web builds too.

An event is invariant: an `Event<int>` is not an `Event<Object>`, which could be fired with a `String`. It is still a `Source<Object>`, since reacting to it is safe. Expose an event as a `Source<T>` to let others react to it but not fire it.

`Event<T>` also implements `StoreOverride`, so an event can go into a scope's `overrides` to control its routing (see [Event Binding](#event-binding--global-and-semi-global-events)).

The `EventSourceX` extension makes every `Event<T>` callable as a shorthand for `scope.fire(event, value)`:

```dart
increment(scope);         // preferred — same as scope.fire(increment, null)
setName(scope, 'Alice');  // preferred — same as scope.fire(setName, 'Alice')
```

Events with a nullable payload (`Event<String?>`) have no shorthand, so fire them with `scope.fire(event, value)`. Dart treats `void` and `Object?` as the same type when picking an extension, so a nullable-payload shorthand would make every `Event<void>` call ambiguous.

---

### Store.accum — Stateful Stores

`Store<T>.accum` is a stateful store. Its body runs once, when the store is created, to register event handlers and return the initial state:

```dart
final counterStore = Store<int>.accum((ctx) {
  ctx
    ..on(increment).set((_) => ctx.current + 1)
    ..on(decrement).set((_) => ctx.current - 1)
    ..on(reset).set((_) => 0);
  return 0;  // initial state
});
```

The `ctx` parameter is a `StoreAcc<T>` with five members:

| Member | Description |
|---|---|
| `T get current` | Current state value. |
| `Reaction<T, E> on<E>(Source<E>)` | React to an event, or to changes of another store. The `Reaction` takes the handler (see [Handling Events](#handling-events)). |
| `Source<void> get dispose` | Emits once, when the scope that owns the store is disposed. |
| `Firing fire<V>(Event<V>, V)` | Fire an event on any store from within a handler. |
| `V read<V>(Store<V>)` | Read another store's current value. |

---

### Store.derive — Derived State

`Store<T>.derive` computes a value from other stores and recomputes automatically whenever its dependencies change:

```dart
final doubledCount = Store<int>.derive(
  (source) => counterStore(source) * 2,
);

final userGreeting = Store<String>.derive(
  (source) => 'Hello, ${userStore(source).name}!',
);
```

The `source` parameter is a `DerivedSource` inside `Store.derive` bodies and a `StateSource` elsewhere (`DerivedSource extends StateSource`). The `StoreReadX` extension makes every `Store<T>` callable as a shorthand:

```dart
source.read(counterStore)   // explicit
counterStore(source)        // preferred shorthand via StoreReadX extension
```

Inside a derive body, every read is tracked as a dependency. To read without tracking, call `source.read(node, listen: false)` explicitly, since the shorthand has no `listen:` parameter. Outside a derive body, `listen: false` is a compile error, not a runtime throw; inside one it looks like this:

```dart
final snapshot = Store<String>.derive((source) {
  final flag = flagStore(source);                       // dependency: rebuilds when flag changes
  final count = source.read(counter, listen: false).count; // no dependency: count changes don't trigger recompute
  return flag ? 'count is $count' : 'hidden';
});
```

---

### Scope — The Runtime

`Scope` manages the reactive graph, processes events, and controls store lifecycles:

```dart
final scope = Scope();
```

| Method | Description |
|---|---|
| `scope.read(store)` | Read the current value of a store. An unbound store is created on its first read, and misses every event fired before that. |
| `scope.fire(event, value)` | Fire an event, triggering all registered handlers in scope. Await `.settled` on the result to wait for the new state (see [Awaiting Events](#awaiting-events)). |
| `scope.stream(store)` | Return a `Stream<T>` that emits on every value change. |
| `scope.fork({StoreOverrides overrides})` | Create a child scope (see [Scope Forking](#scope-lifecycle-and-forking)). |
| `scope.dispose()` | Dispose the scope and all its children. |

---

### StoreOverrides

`StoreOverrides` is `Set<StoreOverride>`. Three things implement `StoreOverride`:

**`Store<T>`** binds the store directly to this scope. An accum store is created with the scope and disposed with it:

```dart
scope.fork(overrides: {counterStore})
```

**`MappingStoreOverride<T>`**, created with `from.overrideWith(to)`, redirects reads of one store to another within this scope and its descendants. The replacement must have the same value type as the original; a mismatch is a compile error:

```dart
scope.fork(overrides: {
  realApiStore.overrideWith(fakeApiStore),
})
```

**`Event<T>`** binds the event directly to this scope for broadcast routing (see [Event Binding](#event-binding--global-and-semi-global-events)):

```dart
Scope(overrides: {globalSaveEvent})
```

---

## Managed Effects

### Handling Events

`ctx.on(source)` returns a `Reaction`, and its method says what kind of handler follows:

| Method | Handler | For |
|---|---|---|
| `set` | `(e) => newState` | the state follows from the event |
| `run` | `(e) { ... }` | side effects only; never changes the state |
| `parallel` | `(e) async* { ... }` | async work; invocations run at the same time |
| `drop` | `(e) async* { ... }` | ignore emissions while one is running |
| `restart` | `(e) async* { ... }` | only the latest counts |
| `queue` | `(e) async* { ... }` | one after another, in order |

A store handles only the events that are fired after it was created. One that nothing binds is created when it is first read, so it misses what was fired before. Name it in the `overrides` of a scope, and it is created with that scope and misses nothing (see [Scope Lifecycle and Forking](#scope-lifecycle-and-forking)).

```dart
final counterStore = Store<int>.accum((ctx) {
  ctx
    ..on(setValue).set((newValue) => newValue)
    ..on(increment).set((_) => ctx.current + 1)
    ..on(logged).run((message) => print('[LOG] $message'));
  return 0;
});
```

`async*` handlers yield **edits**: functions from the state as it is now to the next one. Each yield is a separate state transition:

```dart
ctx.on(loadUser).restart((id) async* {
  yield (_) => const UserState.loading();
  final user = await userRepository.get(id);
  yield (_) => UserState.loaded(user);
});
```

An edit gets the state at the moment it is applied and can't `await`, so a change made while a handler was waiting is never overwritten:

```dart
ctx.on(loaded).parallel((id) async* {
  final page = await fetch(id);
  yield (now) => {...now, id: page};           // keeps pages loaded meanwhile
  // yield (now) => {...now, id: await fetch(id)}; doesn't compile
});
```

Use `now` in an edit, not a `ctx.current` read before an `await`: that one is as old as the wait.

`restart` and disposing the scope cancel a handler, but Dart ends an `async*` function only at its next `yield`; what comes before still runs. To stop right after a wait, yield there:

```dart
ctx.on(searched).restart((query) async* {
  await Future<void>.delayed(const Duration(milliseconds: 300));
  yield (now) => now;  // a replaced search ends here
  final found = await search(query);
  yield (_) => found;
});
```

To react to several sources alike, loop over them:

```dart
for (final source in <Source<Object?>>[reading, windowFocused, workspace]) {
  ctx.on(source).run((_) => look());
}
```

---

### Cross-Store Dispatch

Use the event shorthand to fire events to other stores from within a handler:

```dart
final authStore = Store<AuthState>.accum((ctx) {
  ctx.on(signIn).drop((credentials) async* {
    yield (_) => const AuthState.loading();
    final token = await authService.signIn(credentials);
    analyticsEvent(ctx, 'user_signed_in');
    yield (_) => AuthState.authenticated(token);
  });
  return const AuthState.unauthenticated();
});
```

---

### Initial Effects

Fire events during store initialization to trigger startup work:

```dart
final configStore = Store<Config>.accum((ctx) {
  ctx.on(loadConfig).drop((_) async* {
    final config = await configService.load();
    yield (_) => config;
  });

  loadConfig(ctx);  // fires immediately on init
  return Config.empty();
});
```

---

### Async Effects

Async handlers are `async*` generators, and `await` works anywhere between yields:

```dart
ctx.on(submit).drop((_) async* {
  yield (now) => now.copyWith(submitting: true);

  try {
    final result = await api.submit(ctx.current.data);
    showSnackbar(ctx, 'Saved!');
    yield (now) => now.copyWith(submitting: false, saved: true, result: result);
  } catch (e) {
    yield (now) => now.copyWith(submitting: false, error: e.toString());
  }
});
```

---

### One Event, Several Stores

An event is one moment. Every store that handles it sees the other stores as they were when it fired, with one exception that is described below:

```dart
final closed = Event<String>();

final tabs = Store<List<String>>.accum((ctx) {
  ctx.on(closed).set((id) => [...ctx.current.where((t) => t != id)]);
  return ['a', 'b'];
});

final archive = Store<List<String>>.accum((ctx) {
  ctx.on(closed).set((id) {
    final before = ctx.read(tabs); // ['a', 'b'], always
    return [...ctx.current, id];
  });
  return [];
});
```

The first changes of the handlers one `fire` starts are held until all of them have started, then applied together. A store sees its own changes at once through `ctx.current`. A handler that fires an event of its own applies its change first, so the handlers of that event see it. After a handler's first `await` it sees the live state, the event included. So does an invocation that waited in `queue`, when its turn comes.

The exception is a handler that fires an event of its own. Its held change is applied at once, so a handler of the first event that has not started yet sees that change too. Which handlers have not started yet depends on the order in which the stores were created.

---

### Awaiting Events

Handlers apply their changes asynchronously, so right after `fire` returns, state has not changed yet. `fire` (and the `event(scope)` shorthand) returns a `Firing`, whose `settled` is a `Future<void>` that completes once every handler invocation it started has finished and the resulting states have propagated to derived stores and streams:

```dart
increment(scope);
scope.read(counterStore);   // still the old value

await increment(scope).settled;
scope.read(counterStore);   // updated; streams have already emitted
```

- A handler dropped by `drop`, or cancelled by `restart` or by disposing the scope, counts as finished.
- A follow-up event fired from inside a handler is included only if the handler awaits it: `await saved(ctx, id).settled;`.
- Handler errors are reported to the zone, not through this future.
- Before the future completes, reads are still consistent: a derived store is invalidated the moment one of its sources changes, so it never pairs a new source value with an old derived one.

Fire-and-forget is the default: a `Firing` isn't a `Future`, so no lint asks for `await` or `unawaited`, and awaiting it without `.settled` is a compile error.

---

## Derived State in Depth

### Dependency Tracking

When a `Store.derive` body reads another store through `dep(source)`, the runtime records `dep` as a dependency. From then on, whenever `dep`'s value changes, the derived store is marked stale and recomputed on the next read (or immediately if something is streaming it).

Dependencies are recorded fresh each time the derived store is computed, so conditional dependencies work:

```dart
final result = Store<String>.derive((source) {
  final useA = flagStore(source);
  // Only one of storeA or storeB is a dependency at a time:
  return useA ? storeA(source) : storeB(source);
});
```

---

### Update Compression — Diamond Problem

When a shared dependency changes, every derived store that depends on it, directly or transitively, is recomputed in topological order and **at most once**, regardless of how many upstream paths lead to it:

```dart
final user = Store<User>.accum(/* ... */);

final firstName = Store<String>.derive((s) => user(s).firstName.toUpperCase());
final lastName  = Store<String>.derive((s) => user(s).lastName.toUpperCase());

// When user changes, fullName recomputes exactly once — not twice.
final fullName = Store<String>.derive(
  (s) => '${firstName(s)} ${lastName(s)}',
);
```

Because of this "glitch-free" property, intermediate inconsistent states are never observed.

---

### Derived Stores and Scopes

A derived store follows its reader. Every scope sees the value computed from the dependencies it sees itself, bound or replaced ones included, whichever scope reads first:

```dart
final doubledCount = Store<int>.derive((s) => counterStore(s) * 2);

final child = root.fork(overrides: {counterStore});

root.read(doubledCount);         // from the root's counterStore
child.read(doubledCount);        // from the child's
child.fork().read(doubledCount); // the child's too
```

Scopes that see the same dependencies share the value, so the body runs once for all of them.

---

## Scope Lifecycle and Forking

**Unbound stores** (not in any scope's overrides) live on the **root scope**, from their first read on. Until then they handle no events: an event fired before anything has read the store passes it by.

**Bound stores** (passed in a scope's overrides) live exactly as long as that scope. An accum store is created right with it, so it misses no event. Bind the stores that have to be there from the start, like those that only have side effects:

```dart
final root = Scope(overrides: {notifier, transcripts, analytics});
```

A store given as a replacement (`overrideWith`) is created on its first read.

```dart
final root  = Scope();
final child = root.fork(overrides: {counterStore});

// counterStore lives in child, not root.
await increment(child).settled;

child.dispose(); // counterStore is disposed here; root is unaffected.
```

**`store.overrideWith(replacement)`** redirects store reads within a scope without affecting the original:

```dart
final testScope = Scope(overrides: {
  apiStore.overrideWith(fakeApiStore),
});
// All reads of apiStore within testScope transparently return fakeApiStore.
```

**Scope trees** propagate disposal downward, so disposing a parent disposes all of its children and their bound stores:

```dart
root.dispose(); // disposes child, grand, and all their stores.
```

---

## Event Binding — Global and Semi-Global Events

By default, `scope.fire(event, value)` broadcasts from the **root scope**, reaching every handler in the tree, just as unbound stores are globally accessible. Binding an event to a scope narrows the broadcast to that scope's subtree.

**Binding to root** is equivalent to the default, but makes the intent explicit:

```dart
final resetAll = Event<void>();

final root = Scope(overrides: {resetAll});

final leftScope  = root.fork(overrides: {counterStore});
final rightScope = root.fork(overrides: {counterStore});

resetAll(root);  // broadcasts to all descendants
```

**Firing from a descendant** routes the event to the owning scope and broadcasts from there:

```dart
final grandChild = leftScope.fork();
resetAll(grandChild);  // routes to root, broadcasts to all descendants
```

**Binding to an intermediate scope** makes the event semi-global, broadcasting only within that scope's subtree:

```dart
final localReset = Event<void>();

// localReset only broadcasts within leftScope and its children.
final leftScope = root.fork(overrides: {counterStore, localReset});
localReset(leftScope);  // rightScope is unaffected
```

**Unbound events** broadcast from the root scope, so all scopes in the tree receive them.

For `Event<void>`, the call form takes no second argument, so write `localReset(leftScope)` instead of `localReset(leftScope, null)`.
