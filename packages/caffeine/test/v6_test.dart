import 'dart:async';

import 'package:caffeine/caffeine.dart';
import 'package:test/test.dart';

// Names come from top-level and static variables, so these can't be locals.
final paletteToggled = Event<bool>();
final _hidden = Event<void>();
final renamed = Event<String>(debugLabel: 'given');
final counter = Store<int>.accum((_) => 0);
final doubled = Store<int>.derive((s) => counter(s) * 2);
final tripled = counter.select((c) => c * 3);
Store<int> _make() => Store<int>.accum((_) => 0);
final helped = _make();
final late1 = Store<Event<int>>.accum((_) => Event<int>());
final scopeAtTop = Scope().read(late1);

abstract final class Shortcuts {
  static final opened = Event<void>();
}

void main() {
  // `dart test` runs on the VM with assertions on, where names are found.
  group('automatic names', () {
    test('events and stores are named after their variable', () {
      expect(paletteToggled.debugLabel, 'paletteToggled');
      expect(_hidden.debugLabel, '_hidden');
      expect(counter.debugLabel, 'counter');
      expect(doubled.debugLabel, 'doubled');
      expect('$counter', 'Store.accum<int>(counter)');
      expect('$paletteToggled', 'Event<bool>(paletteToggled)');
    });

    test('through select and a helper function', () {
      expect(tripled.debugLabel, 'tripled');
      expect(helped.debugLabel, 'helped');
    });

    test('a static variable has its class in front', () {
      expect(Shortcuts.opened.debugLabel, 'Shortcuts.opened');
    });

    test('a given label wins', () => expect(renamed.debugLabel, 'given'));

    test('a local variable has no name, and gets no wrong one', () {
      final local = Event<int>();
      expect(local.debugLabel, isNull);
      expect('$local', 'Event<int>');
    });

    test('nor does one created while a store is being read', () {
      expect(scopeAtTop.debugLabel, isNull);
    });
  });

  group('edits', () {
    test('a change made during a wait is not overwritten', () async {
      final loaded = Event<String>();
      final pages = Store<Map<String, String>>.accum((ctx) {
        ctx.on(loaded).parallel((id) async* {
          yield (now) => {...now, id: 'loading'};
          await Future<void>.delayed(Duration(milliseconds: id == 'a' ? 5 : 9));
          yield (now) => {...now, id: 'done'};
        });
        return {};
      });
      final scope = Scope()..read(pages);
      await Future.wait([
        loaded(scope, 'a').settled,
        loaded(scope, 'b').settled,
      ]);
      expect(scope.read(pages), {'a': 'done', 'b': 'done'});
      scope.dispose();
    });

    test('set sees the state left by an event fired just before', () async {
      final inc = Event<void>();
      final count = Store<int>.accum((ctx) {
        ctx.on(inc).set((_) => ctx.current + 1);
        return 0;
      });
      final scope = Scope()..read(count);
      final all = [for (var i = 0; i < 10; i++) inc(scope).settled];
      await Future.wait(all);
      expect(scope.read(count), 10);
      scope.dispose();
    });

    test('an identity yield stops a cancelled handler', () async {
      final searched = Event<String>();
      final requests = <String>[];
      final results = Store<String>.accum((ctx) {
        ctx.on(searched).restart((query) async* {
          await Future<void>.delayed(const Duration(milliseconds: 5));
          yield (now) => now;
          requests.add(query);
          yield (_) => query;
        });
        return '';
      });
      final scope = Scope()..read(results);
      searched(scope, 'a');
      searched(scope, 'ab');
      await searched(scope, 'abc').settled;
      expect(requests, ['abc']);
      searched(scope, 'late');
      scope.dispose();
      await Future<void>.delayed(const Duration(milliseconds: 10));
      expect(requests, ['abc']);
    });
  });

  group('sources', () {
    test('events and stores of different types share a loop', () async {
      final ping = Event<void>();
      final typed = Event<String>();
      final open = Store<bool>.accum((ctx) {
        ctx.on(ping).set((_) => !ctx.current);
        return false;
      });
      final seen = <Object?>[];
      final log = Store<int>.accum((ctx) {
        for (final source in <Source<Object?>>[ping, typed, open]) {
          ctx.on(source).run(seen.add);
        }
        return 0;
      });
      final scope = Scope()..read(log);
      await ping(scope).settled;
      await typed(scope, 'x').settled;
      await Future<void>.delayed(Duration.zero);
      expect(seen, [null, true, 'x']);
      scope.dispose();
    });

    test('a store can be streamed through a wider type', () async {
      final ping = Event<void>();
      final open = Store<bool>.accum((ctx) {
        ctx.on(ping).set((_) => true);
        return false;
      });
      final Store<Object?> wide = open;
      final scope = Scope();
      final seen = <Object?>[];
      scope.stream(wide).listen(seen.add);
      scope.stream(open).listen(seen.add);
      await ping(scope).settled;
      expect(seen, [true, true]);
      scope.dispose();
    });

    test('an event with a nullable payload is fired with fire', () async {
      final picked = Event<int?>();
      final pick = Store<int?>.accum((ctx) {
        ctx.on(picked).set((value) => value);
        return 0;
      });
      final scope = Scope()..read(pick);
      await scope.fire(picked, null).settled;
      expect(scope.read(pick), isNull);
      await scope.fire(picked, 3).settled;
      expect(scope.read(pick), 3);
      scope.dispose();
    });
  });

  test('two stores with the same body are two stores', () {
    int zero(StoreAcc<int> _) => 0;
    expect(Store<int>.accum(zero), isNot(same(Store<int>.accum(zero))));
  });
}
