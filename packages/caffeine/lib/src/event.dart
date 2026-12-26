part of 'store.dart';

/// Anything that can be subscribed to via `ctx.on(source)`. Implemented by both
/// [Event] (handlers run on every dispatch) and by `Store` (handlers run on
/// every value change, post-flush).
///
/// Covariant: an `Event<int>` is a `Source<Object?>`, so sources of different
/// types can share a list. Declare a variable as a [Source] to let others react
/// to an event without letting them fire it.
///
/// Sealed: [Event] and `Store` are the only subtypes, so `ctx.on` can switch
/// over them exhaustively and no other implementation can reach it.
sealed class Source<T> {}

/// A typed event signal. Identity-compared — equal `Event` instances must be
/// the same object reference.
///
/// Declare events with `final`:
///
/// ```dart
/// final increment = Event<void>();
/// final renamed = Event<String>();
/// ```
///
/// Events drive all state transitions: a store subscribes to events via
/// `ctx.on(event)` inside its body, and any [EventSource] (a `Scope` or an accum
/// `StoreAcc`) dispatches them via [EventSource.fire].
///
/// Events can also be bound to a scope by passing them in `Scope` overrides;
/// firing the event from anywhere in the scope's subtree then broadcasts
/// through that subtree.
///
/// Invariant: an `Event<int>` is not an `Event<Object>`, which could be fired
/// with a `String`. The same event is still a [Source] of `Object`, since
/// reacting to it is safe.
typedef Event<T> = InvEvent<T, Inv<T>>;

/// A type that is a subtype of `Inv<S>` only for `S == T`: [T] is both what the
/// function takes and what it returns.
typedef Inv<T> = T Function(T);

/// The class behind [Event]. Dart's type parameters are covariant, so [I] is
/// there to hold [T] in place; [Event] fills it in. Not to be named directly.
final class InvEvent<T, I> implements Source<T>, StoreOverride {
  InvEvent({String? debugLabel})
      : _label = debugLabel,
        _created = debugLabel == null ? creationTrace() : null;

  final String? _label;
  final StackTrace? _created;

  /// Name used in diagnostics; ignored for identity. The one given to the
  /// constructor, or in debug mode on the Dart VM the name of the top-level or
  /// static variable that holds the event.
  late final String? debugLabel = _label ?? variableNameIn(_created);

  @override
  String toString() =>
      debugLabel != null ? 'Event<$T>($debugLabel)' : 'Event<$T>';
}

/// An event of any type. `Event` alone would mean `Event<dynamic>`, which no
/// other event is.
typedef AnyEvent = InvEvent<Object?, Object?>;

/// What firing an event gives back. It isn't a `Future`, so most callers just
/// ignore it, and those who wait say what for:
///
/// ```dart
/// increment(scope);
/// await increment(scope).settled;
/// ```
///
/// [settled] completes once the handlers this call started have finished and
/// their states have propagated — see `Scope.fire`.
extension type const Firing(Future<void> settled) {}

/// Anything that can dispatch an [Event] — implemented by `Scope` and the
/// accum `StoreAcc` context.
abstract interface class EventSource {
  /// Dispatches [event] with [value]. Await [Firing.settled] to read the state
  /// that follows from it — see `Scope.fire`.
  Firing fire<T>(Event<T> event, T value);
}

/// Sugar: `event(source, value)` is short for `source.fire(event, value)`.
///
/// This extension is on [Event] specifically — not on [Source] — so calling
/// a `Store` like `someStore(source, value)` does not compile. Stores are
/// immutable from outside; their state only changes through their own
/// event handlers.
///
/// Constrained to `T extends Object` so that `Event<void>` resolves to the
/// arg-less [EventVoidX.call] shorthand instead of being ambiguous. Events
/// with a nullable payload (`Event<int?>`) therefore have no shorthand: fire
/// them with `source.fire(event, value)`. A nullable variant can't be added —
/// extension resolution treats `void` and `Object?` as the same type, so it
/// would make every `Event<void>` call ambiguous.
extension EventSourceX<T extends Object> on Event<T> {
  Firing call(EventSource source, T value) => source.fire(this, value);
}

/// Sugar for void events: `signal(source)` is short for
/// `source.fire(signal, null)`.
extension EventVoidX on Event<void> {
  Firing call(EventSource source) => source.fire(this, null);
}
