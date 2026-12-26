import 'dart:async';

import 'package:caffeine/caffeine.dart';
import 'package:flutter/widgets.dart';

/// Carries a caffeine [Scope] down the element tree, and keeps the
/// subscriptions of the widgets that read stores from it.
class CaffeineInherited extends InheritedWidget {
  const CaffeineInherited({
    super.key,
    required this.scope,
    required super.child,
  });

  final Scope scope;

  @override
  bool updateShouldNotify(CaffeineInherited old) => scope != old.scope;

  @override
  CaffeineElement createElement() => CaffeineElement(this);
}

/// Flutter tells an [InheritedElement] when a widget that depends on it leaves
/// its place in the tree, whether removed or moved elsewhere. So subscriptions
/// end right then, and a widget that was moved subscribes again where it is.
class CaffeineElement extends InheritedElement {
  CaffeineElement(CaffeineInherited super.widget);

  final Map<Element, _Watcher> _watchers = {};

  Scope get scope => (widget as CaffeineInherited).scope;

  /// Rebuilds [dependent] when [node] changes, or, if [changed] is given, only
  /// when that returns `true` after a change.
  void watch<T>(Element dependent, Store<T> node, [bool Function()? changed]) {
    dependent.dependOnInheritedElement(this);
    (_watchers[dependent] ??= _Watcher(
      dependent,
    )).add(node, () => scope.stream(node), changed);
  }

  @override
  void removeDependent(Element dependent) {
    _watchers.remove(dependent)?.cancel();
    super.removeDependent(dependent);
  }
}

/// What one widget watches.
class _Watcher {
  _Watcher(this._element);

  final Element _element;
  final Map<Store, _Watch> _watches = {};

  // Set when this has asked for a rebuild. What was watched is forgotten only
  // then: the rebuild will say again what it needs. A rebuild for another
  // reason can't be told from a lazy list that builds one more item with this
  // widget's context, so what that adds comes on top.
  bool _rebuilding = false;

  void add<T>(
    Store<T> node,
    Stream<T> Function() stream,
    bool Function()? changed,
  ) {
    if (_rebuilding) {
      _rebuilding = false;
      for (final watch in _watches.values) {
        watch.forget();
      }
    }
    final watch = _watches[node] ??= _Watch();
    watch.add(changed);
    watch.subscription ??= stream().listen((_) => _changed(node, watch));
  }

  void _changed(Store node, _Watch watch) {
    if (_rebuilding) return;
    if (watch.isIdle) {
      // Not read by the last build any more.
      _watches.remove(node);
      watch.subscription?.cancel();
    } else if (watch.isChanged) {
      _rebuilding = true;
      _element.markNeedsBuild();
    }
  }

  void cancel() {
    for (final watch in _watches.values) {
      watch.subscription?.cancel();
    }
  }
}

/// One store a widget watches, whole or in parts.
class _Watch {
  StreamSubscription<Object?>? subscription;
  bool _whole = false;
  final List<bool Function()> _parts = [];

  // A widget rebuilt by its parent over and over adds its parts each time.
  // Past this many the store is watched whole, which costs one rebuild at the
  // next change and starts afresh.
  static const _most = 100;

  void add(bool Function()? changed) {
    if (_whole) return;
    if (changed == null || _parts.length == _most) {
      _whole = true;
      _parts.clear();
    } else {
      _parts.add(changed);
    }
  }

  void forget() {
    _whole = false;
    _parts.clear();
  }

  bool get isIdle => !_whole && _parts.isEmpty;

  bool get isChanged => _whole || _parts.any((changed) => changed());
}
