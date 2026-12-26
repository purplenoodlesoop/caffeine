import 'package:caffeine/caffeine.dart';
import 'package:flutter/widgets.dart';

import 'widget.dart';

extension CaffeineBuildContextX on BuildContext {
  /// Reads [node] from the nearest [Caffeine] ancestor's scope.
  ///
  /// When [listen] is `true` (the default), the widget rebuilds whenever
  /// [node]'s value changes, until it is removed or a build no longer reads
  /// [node]. If it only needs a part of the value, use [select].
  ///
  /// Pass `listen: false` for a one-shot read without subscribing. Do so in
  /// `initState` too, where Flutter doesn't let a widget depend on another yet.
  T state<T>(Store<T> node, {bool listen = true}) {
    final caffeine = caffeineElementOf(this);
    if (listen) caffeine.watch(this as Element, node);
    return caffeine.scope.read(node);
  }

  /// Reads the part of [node] that [selector] picks, and rebuilds the widget
  /// only when that part changes.
  ///
  /// For a store that holds many things by key, where each widget shows one:
  ///
  /// ```dart
  /// final score = context.select(scores, (all) => all[player]);
  /// ```
  ///
  /// [selector] runs on every change of [node], so keep it cheap. Parts are
  /// compared with `==`, or with [equals] if given.
  R select<T, R>(
    Store<T> node,
    R Function(T value) selector, {
    bool Function(R before, R after)? equals,
  }) {
    final caffeine = caffeineElementOf(this);
    final scope = caffeine.scope;
    final picked = selector(scope.read(node));
    caffeine.watch(this as Element, node, () {
      final R now;
      try {
        now = selector(scope.read(node));
      } catch (_) {
        // What it picked may be gone, and this widget about to go with it. If
        // it isn't, the rebuild shows the error where it belongs.
        return true;
      }
      return !(equals?.call(picked, now) ?? picked == now);
    });
    return picked;
  }

  /// Fires [event] with [value] through the nearest [Caffeine] ancestor's scope.
  /// Await [Firing.settled] to wait for the resulting state — see
  /// [Scope.fire].
  Firing fire<T>(Event<T> event, T value) =>
      Caffeine.of(this).fire(event, value);
}
