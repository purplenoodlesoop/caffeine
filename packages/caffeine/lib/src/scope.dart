import 'dart:async';

import 'override.dart';
import 'store.dart';

// ── Node entries ──────────────────────────────────────────────────────────────

// A store as one scope sees it. An accum store has one entry, in the scope that
// owns it. A derived store has one in every scope that reads it, since what its
// dependencies resolve to depends on the reader; scopes that see the same
// dependencies share the value (see [refresh]).
class _NodeEntry<S> {
  _NodeEntry(this.node, this.scope) : home = scope;

  final Store<S> node;
  final _ScopeImpl scope;
  S? value;
  bool stale = true;
  bool evaluating = false;

  // What the last evaluation read, by the store the body named, which may have
  // been replaced by another.
  final Map<Store, _Read> reads = {};
  final Set<_NodeEntry> dependents = {};

  // The deepest scope that owns something this value was made from. Every scope
  // from here down to [scope] sees the same value.
  _ScopeImpl home;

  StreamController<S>? controller;

  // Last value delivered on [controller]. A flush emits only when the settled
  // value differs from it, so a change that reverts within a batch is silent.
  Object? notified;

  // Brings a derived value up to date: takes it over from a scope above that
  // sees the same dependencies, or else runs the body and leaves the value in
  // [home] for other scopes to take over.
  void refresh() {
    final shared = _shared;
    evaluating = true;
    try {
      forgetReads();
      if (shared != null) {
        shared.reads.forEach((dep, read) {
          record(dep, read.entry, listen: read.listen);
        });
        value = shared.value as S;
      } else {
        value = node.derivedBody(_RecordingDerivedSource(this));
      }
      home = _deepest(reads.values.map((read) => read.entry.home));
      stale = false;
    } finally {
      evaluating = false;
    }
    if (shared == null && !isBound && home != scope) _leaveAtHome();
  }

  // Bound to its scope by an override, so it isn't shared with those above.
  bool get isBound => scope._bound.contains(node);

  _NodeEntry? get _shared {
    if (isBound) return null;
    for (var above = scope._parent; above != null; above = above._parent) {
      final entry = above._entries[node];
      if (entry != null && !entry.stale && entry.holdsFor(scope)) return entry;
    }
    return null;
  }

  // Whether [reader] would read the very same dependencies. [checked] keeps a
  // dependency reached by several paths from being checked more than once.
  bool holdsFor(_ScopeImpl reader, [Set<_NodeEntry>? checked]) {
    checked ??= {};
    for (final MapEntry(key: store, value: (:entry, listen: _))
        in reads.entries) {
      final effective = reader._resolveEffective(store);
      if (!identical(effective, entry.node)) return false;
      final owner = reader._ownerOf(effective);
      if (owner != null) {
        if (!identical(owner, entry.scope)) return false;
      } else if (checked.add(entry)) {
        if (entry.stale || !entry.holdsFor(reader, checked)) return false;
      }
    }
    return true;
  }

  void _leaveAtHome() {
    final above = home._entryOf(node);
    if (!above.stale || above.evaluating) return;
    above.forgetReads();
    reads.forEach((dep, read) {
      above.record(dep, home._freshEntryOf(dep), listen: read.listen);
    });
    above
      ..value = value
      ..home = home
      ..stale = false;
  }

  _ScopeImpl _deepest(Iterable<_ScopeImpl> scopes) =>
      scopes.fold(scope._root, (a, b) => b._depth > a._depth ? b : a);

  void record(Store dep, _NodeEntry entry, {required bool listen}) {
    listen = listen || (reads[dep]?.listen ?? false);
    reads[dep] = (entry: entry, listen: listen);
    // Nothing reaches a disposed scope any more, and the scopes above must not
    // keep it.
    if (listen && !scope._disposed) entry.dependents.add(this);
  }

  void forgetReads() {
    for (final read in reads.values) {
      read.entry.dependents.remove(this);
    }
    reads.clear();
  }

  // Marks every transitive derived dependent stale. Called the moment a source
  // changes, so a read before the next flush recomputes instead of returning a
  // value computed from the old source. A stale node's dependents are already
  // stale, so the walk stops there.
  void invalidateDependents() {
    for (final dependent in dependents) {
      if (dependent.stale) continue;
      dependent.stale = true;
      dependent.invalidateDependents();
    }
  }

  // Changes of the value. The controller is made here, where [S] is the store's
  // own type, so subscribing through a wider one (`Store<Object?>`) works.
  Stream<S> get stream {
    return (controller ??= StreamController<S>.broadcast(
      sync: true,
      onListen: _heardAgain,
    )).stream;
  }

  // Whether anybody listens now. The controller stays when the last one leaves.
  bool get isHeard => controller?.hasListener ?? false;

  // The first to listen, or the first after all had left, starts from the value
  // as it is: what changed while nobody listened is not news. A derived value
  // was not kept up to date meanwhile, and its dependencies are recorded anew.
  void _heardAgain() {
    if (scope._disposed) return;
    if (stale) scope._freshEntryOf(node);
    notified = value;
  }

  void notify() {
    final c = controller;
    if (c == null || c.isClosed || node.valuesEqual(value, notified)) return;
    notified = value;
    c.add(value as S);
  }
}

typedef _Read = ({_NodeEntry entry, bool listen});

// One running handler invocation. [done] completes when its stream finishes or
// it is cancelled (by `restart` or scope dispose), so `fire` can await it.
class _Invocation {
  _Invocation(this.done);
  final Completer<void> done;
  late final StreamSubscription sub;

  void complete() {
    if (!done.isCompleted) done.complete();
  }

  void cancel() {
    sub.cancel();
    complete();
  }
}

// One handler of one store. Knows the store's type, so it can be dispatched from
// the untyped event index.
class _Handler<S> {
  _Handler(this.entry, this.start, this.concurrency);

  final _AccumEntry<S> entry;
  final Stream<Edit<S>> Function(Object? value) start;
  final Concurrency concurrency;
  _Invocation? active;
  final List<({Completer<void> done, void Function() start})> queue = [];

  // Starts (or drops, or queues) one invocation according to the concurrency
  // strategy. The future completes when that invocation finishes.
  Future<void> dispatch(Object? value, [_Moment? moment]) {
    switch (concurrency) {
      case Concurrency.parallel:
        return _run(value, Completer(), moment);
      case Concurrency.drop:
        if (active != null) return Future.value();
        return _run(value, Completer(), moment);
      case Concurrency.restart:
        active?.cancel();
        active = null;
        return _run(value, Completer(), moment);
      case Concurrency.queue:
        if (active == null) return _run(value, Completer(), moment);
        final done = Completer<void>();
        queue.add((done: done, start: () => _run(value, done)));
        return done.future;
    }
  }

  Future<void> _run(Object? value, Completer<void> done, [_Moment? moment]) {
    final invocation = _Invocation(done);
    invocation.sub = start(value).listen(
      (edit) {
        if (moment != null && moment.isOpen) {
          moment.hold(entry, edit(entry.current));
          return;
        }
        entry.heldBy?.release(entry);
        entry.put(edit(entry.current));
      },
      onError: Zone.current.handleUncaughtError,
      onDone: () {
        entry.invocations.remove(invocation);
        if (identical(active, invocation)) active = null;
        invocation.complete();
        if (queue.isNotEmpty) queue.removeAt(0).start();
      },
    );
    if (concurrency != Concurrency.parallel) active = invocation;
    entry.invocations.add(invocation);
    return done.future;
  }
}

// The moment one `fire` happens. Every handler it starts sees the other stores
// as they were when it fired: their first yields are held here and applied
// together once all of them have started, so which store was created first
// never decides what another store reads.
class _Moment {
  bool _open = true;
  final List<_AccumEntry> _held = [];

  bool get isOpen => _open;

  void hold<S>(_AccumEntry<S> entry, S value) {
    if (!entry.holding) _held.add(entry);
    entry
      ..held = value
      ..holding = true
      ..heldBy = this;
  }

  // Applies one store's held value early, as when that store fires an event of
  // its own: what follows from its change must see the change.
  void release(_AccumEntry entry) {
    if (!entry.holding) return;
    _held.remove(entry);
    entry.releaseHeld();
  }

  void close() {
    if (!_open) return;
    _open = false;
    final held = List.of(_held);
    _held.clear();
    for (final entry in held) {
      entry.releaseHeld();
    }
  }
}

class _AccumEntry<S> extends _NodeEntry<S> {
  _AccumEntry(super.store, super.scope);

  // A value yielded during an open moment, not yet visible to other stores.
  S? held;
  bool holding = false;
  _Moment? heldBy;

  S get current {
    if (holding) return held as S;
    if (stale) {
      throw StateError(
        'ctx.current read in the body of $node: '
        'there is no value until the body returns it.',
      );
    }
    return value as S;
  }

  // Runs the store's body. If it throws, nothing it registered stays.
  void open() {
    evaluating = true;
    try {
      value = node.accumBody(_StoreAccImpl<S>(scope, this));
      stale = false;
    } catch (_) {
      cancelAll();
      for (final bound in scope._eventIndex.values) {
        bound.removeWhere(handlers.contains);
      }
      rethrow;
    } finally {
      evaluating = false;
    }
  }

  // Stops everything this store has running.
  void cancelAll() {
    for (final sub in storeSourceSubs) {
      sub.cancel();
    }
    for (final invocation in List.of(invocations)) {
      invocation.cancel();
    }
    for (final handler in handlers) {
      for (final queued in handler.queue) {
        queued.done.complete();
      }
      handler.queue.clear();
    }
  }

  void releaseHeld() {
    if (!holding) return;
    final next = held as S;
    holding = false;
    held = null;
    heldBy = null;
    put(next);
  }

  void put(S newState) {
    if (node.valuesEqual(newState, value)) return;
    value = newState;
    // Invalidate now rather than at flush: a read in between recomputes
    // derived stores instead of pairing the new value with stale ones.
    invalidateDependents();
    final root = scope._root;
    root._pending.add(this);
    if (!root._flushScheduled) {
      root._flushScheduled = true;
      scheduleMicrotask(root._flushBatch);
    }
  }

  // Running handler invocations.
  final List<_Invocation> invocations = [];

  // Every handler registered by this store's body; dispose completes their
  // queued invocations.
  final List<_Handler<S>> handlers = [];

  // Subscriptions opened when this store reacts to another store via
  // `ctx.on(otherStore)`. Cancelled on scope dispose.
  final List<StreamSubscription> storeSourceSubs = [];

  // Per-store synthetic dispose event. One instance per entry so each
  // store's dispose handlers route only to that store.
  final Event<void> disposeEvent = Event<void>(debugLabel: 'dispose');
}

// ── Recording DerivedSource ───────────────────────────────────────────────────

class _RecordingDerivedSource implements DerivedSource {
  _RecordingDerivedSource(this._reader);

  final _NodeEntry _reader;

  @override
  T read<T>(Store<T> node, {bool listen = true}) {
    final entry = _reader.scope._entryOf(node);
    // Recorded before it is evaluated: if that throws, a later change of what
    // it depends on still has to reach the reader.
    _reader.record(node, entry, listen: listen);
    return _reader.scope._freshEntryOf(node).value as T;
  }
}

// ── StoreAcc implementation ───────────────────────────────────────────────────

class _StoreAccImpl<T> implements StoreAcc<T> {
  _StoreAccImpl(this._scope, this._entry);

  final _ScopeImpl _scope;
  final _AccumEntry<T> _entry;

  @override
  T get current => _entry.current;

  @override
  Source<void> get dispose => _entry.disposeEvent;

  @override
  Reaction<T, E> on<E>(Source<E> source) => reactionOf((handler, concurrency) {
    final bound = _Handler<T>(
      _entry,
      (value) => handler(value as E),
      concurrency,
    );
    _entry.handlers.add(bound);

    switch (source) {
      case final AnyEvent event:
        _scope._eventIndex.putIfAbsent(event, () => []).add(bound);
      case Store<E>():
        // React to value changes on another store: subscribe to its stream
        // and dispatch the handler with each new value. The owning scope of
        // the source store may differ from `_scope`; `stream` resolves it.
        final sub = _scope.stream(source).listen(bound.dispatch);
        _entry.storeSourceSubs.add(sub);
    }
  });

  @override
  Firing fire<V>(Event<V> event, V value) {
    // A handler can outlive its scope: Dart lets it run on to its next yield.
    // What it yields then goes nowhere, and so does what it fires.
    if (_scope._disposed) return Firing(Future.value());
    _entry.heldBy?.release(_entry);
    return _scope.fire(event, value);
  }

  @override
  V read<V>(Store<V> node) => _scope._valueOf(node);
}

// ── Scope interface ───────────────────────────────────────────────────────────

/// Runtime that owns the reactive graph, dispatches events, and manages
/// store lifetimes.
///
/// Scopes form a tree. Child scopes are created via [Scope.fork]. An accum store
/// bound to a scope lives exactly as long as that scope: it is created with it,
/// so it misses no event, and disposed with it. One that isn't bound to any
/// scope lives at the root, from its first read on.
///
/// A derived store follows its reader: each scope sees the value made from the
/// dependencies it sees itself. Scopes that see the same ones share the value.
abstract interface class Scope implements EventSource, StateSource {
  /// Creates a root scope. Stores or events in [overrides] are bound to this
  /// scope, and accum stores among them created right away; substitutions (via
  /// [MappingStoreOverride]) are applied to all descendants.
  factory Scope({StoreOverrides overrides = const {}}) =>
      _ScopeImpl(overrides).._open(overrides);

  /// Creates a child scope. Stores or events in [overrides] are bound to the
  /// child, and accum stores among them created right away; mappings apply to
  /// the child and its descendants only.
  Scope fork({StoreOverrides overrides});

  /// Reads the current value of [node]. Triggers initialization if needed.
  /// Reads outside `Store.derive` are always one-shot.
  @override
  T read<T>(Store<T> node);

  /// Dispatches [event] with [value]. Routes to the scope that owns [event]
  /// (or root, if unbound) and broadcasts the event through that subtree.
  ///
  /// Handlers apply their changes asynchronously, so state has not changed yet
  /// when this returns. [Firing.settled] completes once every handler invocation
  /// this call started has finished (or was dropped or cancelled) and its states
  /// have propagated to derived stores and streams. Await it to read the settled
  /// state:
  ///
  /// ```dart
  /// await increment(scope).settled;
  /// scope.read(counter); // updated
  /// ```
  ///
  /// Follow-up events fired by a handler are included only if that handler
  /// awaits them. Handler errors are reported to the zone, not the future.
  @override
  Firing fire<T>(Event<T> event, T value);

  /// Subscribes to [event] dispatches reaching this scope. The handler runs
  /// synchronously when the event is fired, in addition to any store
  /// handlers registered for the same event. Cancel the subscription to
  /// stop receiving events.
  StreamSubscription<T> listen<T>(Event<T> event, void Function(T) handler);

  /// Returns a broadcast stream of [node]'s value changes. Each flush emits
  /// at most the final value per node, and only if it differs from the last
  /// value emitted.
  Stream<T> stream<T>(Store<T> node);

  /// Disposes this scope and all descendants. Fires each accum store's
  /// `ctx.dispose` event, cancels subscriptions, and closes value streams.
  void dispose();

  /// True once [dispose] has been called.
  bool get isDisposed;

  /// Stores explicitly bound to this scope (via overrides). Diagnostic only.
  Iterable<Store> get debugBoundStores;

  /// Events explicitly bound to this scope (via overrides). Diagnostic only.
  Iterable<Source<Object?>> get debugBoundEvents;

  /// Child scopes forked from this scope. Diagnostic only.
  Iterable<Scope> get debugChildren;
}

// ── _ScopeImpl ────────────────────────────────────────────────────────────────

class _ScopeImpl implements Scope {
  _ScopeImpl(StoreOverrides overrides, [this._parent])
    : _depth = _parent == null ? 0 : _parent._depth + 1 {
    for (final ref in overrides) {
      if (ref is MappingStoreOverride) {
        ref._apply(_overrides);
        _bound.add(ref.to); // the replacement is owned by this scope
      } else if (ref is Store) {
        _bound.add(ref);
      } else if (ref is AnyEvent) {
        _boundEvents.add(ref);
      }
    }
  }

  // Creates the accum stores bound to this scope, so that no event sent while
  // it lives is missed. Replacements wait for their first read, unless the
  // store they replace is bound here too.
  void _open(StoreOverrides overrides) {
    try {
      for (final store in overrides.whereType<Store>()) {
        _entryOf(store);
      }
    } catch (_) {
      dispose();
      rethrow;
    }
  }

  final _ScopeImpl? _parent;
  final int _depth;
  late final _ScopeImpl _root = _parent?._root ?? this;
  final Map<Store, Store> _overrides = {};
  final Set<Store> _bound = {};
  final Set<AnyEvent> _boundEvents = {};
  final Map<Store, _NodeEntry> _entries = {};
  final Map<AnyEvent, List<_Handler>> _eventIndex = {};
  final Map<AnyEvent, StreamController> _eventListenerControllers = {};
  final List<_ScopeImpl> _children = [];
  bool _disposed = false;

  @override
  bool get isDisposed => _disposed;

  @override
  Iterable<Store> get debugBoundStores => List.unmodifiable(_bound);

  @override
  Iterable<Source<Object?>> get debugBoundEvents =>
      List.unmodifiable(_boundEvents);

  @override
  Iterable<Scope> get debugChildren => List.unmodifiable(_children);

  void _checkNotDisposed() {
    if (_disposed) throw StateError('Scope is disposed');
  }

  // ── Batch flush (meaningful at root; children forward to _root) ───────────

  // Accum entries whose value changed since the last flush.
  final Set<_AccumEntry> _pending = {};
  bool _flushScheduled = false;

  // ── Store resolution ──────────────────────────────────────────────────────

  Store<T> _resolveEffective<T>(Store<T> store) {
    Store? override = _overrides[store];
    if (override == null) {
      _ScopeImpl? ancestor = _parent;
      while (ancestor != null && override == null) {
        override = ancestor._overrides[store];
        ancestor = ancestor._parent;
      }
    }
    return (override ?? store) as Store<T>;
  }

  // The scope whose instance of [store] this scope sees, or null for an unbound
  // derived store, which every reader evaluates for itself.
  _ScopeImpl? _ownerOf(Store store) {
    for (_ScopeImpl? scope = this; scope != null; scope = scope._parent) {
      if (scope._bound.contains(store)) return scope;
    }
    return store.isAccum ? _root : null;
  }

  // What [store] resolves to when read from here. Created if it isn't there
  // yet, but a derived one is not evaluated.
  _NodeEntry _entryOf(Store store) {
    final effective = _resolveEffective(store);
    final scope = _ownerOf(effective) ?? this;
    final existing = scope._entries[effective];
    if (existing != null) return existing;
    effective.callTyped(<S>(Store<S> typed) => scope._create(typed));
    return scope._entries[effective]!;
  }

  void _create<S>(Store<S> store) {
    if (store.isDerived) {
      _entries[store] = _NodeEntry<S>(store, this);
      return;
    }
    final entry = _AccumEntry<S>(store, this);
    // There while its body runs, so that a cycle is found.
    _entries[store] = entry;
    try {
      entry.open();
    } catch (_) {
      _entries.remove(store);
      rethrow;
    }
  }

  // ── Evaluation ────────────────────────────────────────────────────────────

  _NodeEntry _freshEntryOf(Store store) {
    final entry = _entryOf(store);
    if (entry.evaluating) {
      throw StateError(
        'Cycle detected: ${entry.node} depends on itself '
        '(directly or transitively).',
      );
    }
    if (entry.stale) entry.refresh();
    return entry;
  }

  T _valueOf<T>(Store<T> store) => _freshEntryOf(store).value as T;

  // ── Propagation ───────────────────────────────────────────────────────────

  // Every derived entry downstream of [roots], dependencies first. By entry, not
  // by store: sibling scopes have an entry each for the same one.
  Iterable<_NodeEntry> _topoSort(Set<_NodeEntry> roots) {
    final result = <_NodeEntry>[];
    final visited = <_NodeEntry>{};

    void visit(_NodeEntry entry) {
      if (!visited.add(entry)) return;
      entry.dependents.forEach(visit);
      result.add(entry);
    }

    roots.forEach(visit);
    return result.reversed;
  }

  // ── Public API ────────────────────────────────────────────────────────────

  @override
  T read<T>(Store<T> node) {
    _checkNotDisposed();
    return _valueOf(node);
  }

  _ScopeImpl? _findEventOwner(AnyEvent event) {
    if (_boundEvents.contains(event)) return this;
    return _parent?._findEventOwner(event);
  }

  void _localFire<T>(
    Event<T> event,
    T value,
    List<Future<void>> started, [
    _Moment? moment,
  ]) {
    if (_disposed) return;
    for (final handler in List.of(_eventIndex[event] ?? const <_Handler>[])) {
      started.add(handler.dispatch(value, moment));
    }
    final controller = _eventListenerControllers[event];
    if (controller != null && !controller.isClosed) {
      controller.add(value);
    }
  }

  void _broadcastFire<T>(
    Event<T> event,
    T value,
    List<Future<void>> started,
    _Moment moment,
  ) {
    if (_disposed) return;
    _localFire(event, value, started, moment);
    for (final child in List.of(_children)) {
      child._broadcastFire(event, value, started, moment);
    }
  }

  @override
  Firing fire<T>(Event<T> event, T value) {
    _checkNotDisposed();
    return Firing(_fire(event, value));
  }

  Future<void> _fire<T>(Event<T> event, T value) async {
    final started = <Future<void>>[];
    final moment = _Moment();
    (_findEventOwner(event) ?? _root)._broadcastFire(
      event,
      value,
      started,
      moment,
    );
    // Handler bodies run to their first suspension in microtasks queued by the
    // dispatch above; this one runs after them and applies what they held.
    scheduleMicrotask(moment.close);
    await Future.wait(started);
    moment.close();
    // The last yields may still sit in the pending batch; settle them so the
    // caller sees propagated state and stream listeners have been notified.
    _root._flushBatch();
  }

  @override
  StreamSubscription<T> listen<T>(Event<T> event, void Function(T) handler) {
    _checkNotDisposed();
    final controller = _eventListenerControllers.putIfAbsent(
      event,
      () => StreamController<T>.broadcast(sync: true),
    );
    return (controller.stream as Stream<T>).listen(handler);
  }

  // Notifies streams of every changed accum store and of the derived stores
  // downstream of them. Dependents were invalidated when the change happened;
  // only observed ones (with a listener) are recomputed here, in topological
  // order, so each recomputes at most once. Unobserved ones stay lazy.
  void _flushBatch() {
    _flushScheduled = false;
    final sources = List.of(_pending);
    _pending.clear();
    for (final source in sources) {
      if (source.scope._disposed) continue;
      source.notify();
      for (final entry in _topoSort(source.dependents)) {
        if (!entry.isHeard || entry.scope._disposed) continue;
        // One store that throws must not cost the others their notification.
        try {
          if (entry.stale) entry.refresh();
          entry.notify();
        } catch (error, trace) {
          Zone.current.handleUncaughtError(error, trace);
        }
      }
    }
  }

  @override
  Stream<T> stream<T>(Store<T> node) {
    _checkNotDisposed();
    // Evaluated first, so that a derived store has recorded its dependencies:
    // without them no change would reach it.
    return _freshEntryOf(node).stream as Stream<T>;
  }

  @override
  Scope fork({StoreOverrides overrides = const {}}) {
    _checkNotDisposed();
    final child = _ScopeImpl(overrides, this);
    _children.add(child);
    return child.._open(overrides);
  }

  @override
  void dispose() => _disposeImpl(unregister: true);

  void _disposeImpl({required bool unregister}) {
    if (_disposed) return;
    if (unregister) _parent?._children.remove(this);
    for (final child in List.of(_children)) {
      child._disposeImpl(unregister: false);
    }
    // Fire each accum store's dispose event BEFORE clearing the index, so
    // handlers registered via `ctx.on(ctx.dispose)` are dispatched. The
    // handler streams are async, so cleanup side effects (e.g. timer.cancel())
    // run as microtasks after this scope's teardown completes. That is fine:
    // they target external resources, not scope state.
    for (final entry in _entries.values) {
      if (entry is _AccumEntry) {
        _localFire(entry.disposeEvent, null, []);
      }
    }
    _disposed = true;
    for (final entry in _entries.values) {
      if (entry is _AccumEntry) entry.cancelAll();
      entry.forgetReads(); // or the scopes above would keep this one
      entry.controller?.close();
    }
    for (final controller in _eventListenerControllers.values) {
      controller.close();
    }
    // What the scope resolves stays: cleanup handlers run after this, and what
    // they read has to be the instances they used, not new ones of the root.
    _eventIndex.clear();
    _eventListenerControllers.clear();
    _pending.clear();
    _children.clear();
  }
}

// ── MappingStoreOverride helper ───────────────────────────────────────────────

extension on MappingStoreOverride {
  void _apply(Map<Store, Store> map) => map[from] = to;
}
