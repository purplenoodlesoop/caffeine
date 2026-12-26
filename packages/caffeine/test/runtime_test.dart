import 'dart:async';

import 'package:caffeine/caffeine.dart';
import 'package:test/test.dart';

Store<int> counting(Event<void> event, [int start = 0]) =>
    Store<int>.accum((ctx) {
      ctx.on(event).set((_) => ctx.current + 1);
      return start;
    });

/// Runs [body] and returns the errors it left to the zone.
Future<List<Object>> uncaught(Future<void> Function() body) async {
  final errors = <Object>[];
  final done = Completer<void>();
  runZonedGuarded(() async {
    await body();
    await Future<void>.delayed(Duration.zero);
    done.complete();
  }, (error, _) => errors.add(error));
  await done.future.timeout(const Duration(seconds: 2));
  return errors;
}

void main() {
  group('derived stores and replacements (#4)', () {
    final conn = Store<String>.accum((_) => 'real');
    final greeting = Store<String>.derive((s) => 'hello ${conn(s)}');
    final loud = greeting.select((g) => g.toUpperCase());

    test('a root scope', () {
      final fake = Store<String>.accum((_) => 'fake');
      final scope = Scope(overrides: {conn.overrideWith(fake)});
      expect(scope.read(greeting), 'hello fake');
      expect(scope.read(loud), 'HELLO FAKE');
    });

    test('a fork, whichever scope reads first', () {
      final fake = Store<String>.accum((_) => 'fake');
      for (final parentFirst in [true, false]) {
        final root = Scope();
        final child = root.fork(overrides: {conn.overrideWith(fake)});
        if (parentFirst) expect(root.read(loud), 'HELLO REAL');
        expect(child.read(loud), 'HELLO FAKE');
        expect(child.fork().read(loud), 'HELLO FAKE');
        expect(root.read(loud), 'HELLO REAL');
      }
    });

    test('follows the replacement when it changes', () async {
      final changed = Event<String>();
      final fake = Store<String>.accum((ctx) {
        ctx.on(changed).set((v) => v);
        return 'fake';
      });
      final root = Scope()..read(loud);
      final child = root.fork(overrides: {conn.overrideWith(fake)});
      final heard = <String>[];
      child.stream(loud).listen(heard.add);
      await changed(root, 'new').settled;
      expect(child.read(loud), 'HELLO NEW');
      expect(heard, ['HELLO NEW']);
    });

    test('siblings with different replacements', () {
      final root = Scope()..read(loud);
      final scopes = [
        for (final name in ['a', 'b'])
          root.fork(
            overrides: {conn.overrideWith(Store<String>.accum((_) => name))},
          ),
      ];
      expect([for (final s in scopes) s.read(loud)], ['HELLO A', 'HELLO B']);
    });

    test('a derived store can be the replacement', () {
      final other = Store<String>.accum((_) => 'other');
      final fake = other.select((o) => 'derived $o');
      final root = Scope()..read(greeting);
      final child = root.fork(overrides: {conn.overrideWith(fake)});
      expect(child.read(greeting), 'hello derived other');
    });
  });

  group('derived stores in forks (#5)', () {
    late Event<void> inc;
    late Store<int> counter;
    late Store<String> label;
    late Store<String> framed;
    setUp(() {
      inc = Event<void>();
      counter = counting(inc);
      label = counter.select((c) => 'count $c');
      framed = label.select((l) => '[$l]');
    });

    test('a child with its own dependency gets its own value', () async {
      final root = Scope()..read(framed);
      await inc(root).settled;
      expect(root.read(framed), '[count 1]');
      final child = root.fork(overrides: {counter});
      expect(child.read(framed), '[count 0]');
      expect(child.fork().read(framed), '[count 0]');
      expect(root.read(framed), '[count 1]');
    });

    test('a read with listen: false counts too', () {
      var made = 0;
      final id = Store<int>.accum((_) => ++made);
      final view = Store<int>.derive((s) => s.read(id, listen: false));
      final root = Scope();
      final a = root.fork(overrides: {id});
      final b = root.fork(overrides: {id});
      expect(a.read(view), a.read(id));
      expect(b.read(view), b.read(id));
      expect(root.read(view), root.read(id));
      expect({a.read(view), b.read(view), root.read(view)}, hasLength(3));
    });

    test('a dependency that appears later is the one of the reader', () async {
      final flip = Event<void>();
      final flag = Store<bool>.accum((ctx) {
        ctx.on(flip).set((_) => !ctx.current);
        return false;
      });
      final view = Store<String>.derive(
        (s) => flag(s) ? 'own ${counter(s)}' : 'off',
      );
      final root = Scope()..read(view);
      final child = root.fork(overrides: {counter, inc});
      final heard = <String>[];
      child.stream(view).listen(heard.add);
      await inc(child).settled;
      await flip(root).settled;
      expect(child.read(view), 'own 1');
      expect(root.read(view), 'own 0');
      await inc(child).settled;
      expect(heard, ['own 1', 'own 2']);
    });

    test('scopes that see the same dependencies compute once', () async {
      var computed = 0;
      final heavy = Store<List<int>>.derive((s) {
        computed++;
        return [counter(s)];
      });
      final top = heavy.select((h) => h);
      final root = Scope();
      final forks = [for (var i = 0; i < 5; i++) root.fork().fork()];
      final streams = [for (final f in forks) f.stream(top)];
      for (final s in streams) {
        s.listen((_) {});
      }
      expect(computed, 1);
      await inc(root).settled;
      expect(computed, 2);
      expect({
        for (final f in forks) identityHashCode(f.read(top)),
      }, hasLength(1));
      expect(root.read(top), same(forks.first.read(top)));
      expect(computed, 2);
    });

    test(
      'disposing the fork that computed first leaves the others fine',
      () async {
        final root = Scope();
        final a = root.fork();
        final b = root.fork();
        a.read(framed);
        final heard = <String>[];
        b.stream(framed).listen(heard.add);
        a.dispose();
        await inc(root).settled;
        expect(heard, ['[count 1]']);
        expect(root.read(framed), '[count 1]');
      },
    );
  });

  test('every sibling fork is notified (#13)', () async {
    final inc = Event<void>();
    final counter = counting(inc);
    final local = Store<int>.accum((_) => 100);
    final sum = Store<int>.derive((s) => counter(s) + local(s));
    final root = Scope();
    final heard = <String, List<int>>{};
    for (final name in ['a', 'b', 'c']) {
      final fork = root.fork(overrides: {local});
      fork.stream(sum).listen((heard[name] = []).add);
    }
    await inc(root).settled;
    expect(heard, {
      'a': [101],
      'b': [101],
      'c': [101],
    });
  });

  test('a disposed fork is let go by its parent (#14)', () async {
    final counter = Store<int>.accum((_) => 0);
    final local = Store<int>.accum((_) => 1);
    final pair = Store<List<int>>.derive((s) => [counter(s), local(s)]);
    final root = Scope()..read(counter);
    final values = <WeakReference<List<int>>>[];
    void visit() {
      final fork = root.fork(overrides: {local});
      values.add(WeakReference(fork.read(pair)));
      fork.dispose();
    }

    for (var i = 0; i < 10; i++) {
      visit();
    }
    int alive() => values.where((v) => v.target != null).length;
    final limit = Stopwatch()..start();
    while (alive() > 1 && limit.elapsed < const Duration(seconds: 5)) {
      List.generate(100, (_) => List.filled(10000, 0));
      await Future<void>.delayed(Duration.zero);
    }
    expect(alive(), lessThanOrEqualTo(1));
    root.dispose();
  });

  group('a derived store that throws (#15)', () {
    test("doesn't cost others their notifications", () async {
      final inc = Event<void>();
      final bad = counting(inc);
      final good = counting(inc);
      final boom = Store<int>.derive(
        (s) => bad(s) == 1 ? throw StateError('boom') : bad(s),
      );
      final past = boom.select((b) => b * 10);
      final heard = <String>[];
      final errors = await uncaught(() async {
        final scope = Scope();
        scope.stream(boom).listen((v) => heard.add('boom $v'));
        scope.stream(past).listen((v) => heard.add('past $v'));
        scope.stream(good).listen((v) => heard.add('good $v'));
        await inc(scope).settled;
        expect(heard, ['good 1']);
        expect(() => scope.read(past), throwsStateError);
        await inc(scope).settled;
      });
      expect(errors, everyElement(isA<StateError>()));
      expect(errors, isNotEmpty);
      // Both recover with the next good value.
      expect(heard, containsAll(['good 1', 'good 2', 'boom 2', 'past 20']));
    });
  });

  group('an accum body that fails (#16)', () {
    test('shows its own error on every read, and can succeed later', () {
      var tries = 0;
      final config = Store<int>.accum(
        (_) => ++tries < 3 ? throw StateError('no config') : tries,
      );
      final scope = Scope();
      for (var i = 0; i < 2; i++) {
        expect(
          () => scope.read(config),
          throwsA(
            isA<StateError>().having((e) => e.message, 'message', 'no config'),
          ),
        );
      }
      expect(scope.read(config), 3);
    });

    test('leaves no handler behind', () async {
      final ping = Event<void>();
      final source = counting(ping);
      final ran = <String>[];
      var fail = true;
      final store = Store<int>.accum((ctx) {
        final attempt = fail ? 'failed' : 'good';
        ctx
          ..on(ping).run((_) => ran.add('$attempt event'))
          ..on(source).run((_) => ran.add('$attempt store'));
        return fail ? throw StateError('x') : 0;
      });
      final scope = Scope();
      expect(() => scope.read(store), throwsStateError);
      fail = false;
      scope.read(store);
      await ping(scope).settled;
      await Future<void>.delayed(Duration.zero);
      expect(ran, ['good event', 'good store']);
    });

    test('a cycle is called one', () {
      late final Store<int> a, b;
      a = Store<int>.accum((ctx) => b(ctx), debugLabel: 'a');
      b = Store<int>.accum((ctx) => a(ctx), debugLabel: 'b');
      expect(
        () => Scope().read(a),
        throwsA(
          isA<StateError>().having(
            (e) => e.message,
            'message',
            contains('Cycle'),
          ),
        ),
      );
    });

    test('ctx.current before there is a value says so', () {
      for (final store in <Store<Object?>>[
        Store<int>.accum((ctx) => ctx.current),
        Store<int?>.accum((ctx) => ctx.current),
      ]) {
        expect(
          () => Scope().read(store),
          throwsA(
            isA<StateError>().having(
              (e) => e.message,
              'message',
              contains('current'),
            ),
          ),
        );
      }
    });
  });

  group('stores bound to a scope live as long as it (#7)', () {
    late Event<String> opened;
    late Store<Set<String>> seen;
    setUp(() {
      opened = Event<String>();
      seen = Store<Set<String>>.accum((ctx) {
        ctx.on(opened).set((id) => {...ctx.current, id});
        return {};
      });
    });

    test('at the root and in a fork, no event is missed', () async {
      for (final scope in [
        Scope(overrides: {seen}),
        Scope().fork(overrides: {seen}),
      ]) {
        await opened(scope, 'a').settled;
        expect(scope.read(seen), {'a'});
        expect(scope.debugBoundStores, [seen]);
      }
    });

    test('an unbound store is still made on first read', () async {
      final scope = Scope();
      await opened(scope, 'a').settled;
      expect(scope.read(seen), isEmpty);
    });

    test('a bound store that is replaced makes the replacement', () {
      final made = <String>[];
      final real = Store<int>.accum((_) {
        made.add('real');
        return 0;
      });
      final fake = Store<int>.accum((_) {
        made.add('fake');
        return 0;
      });
      Scope(overrides: {real, real.overrideWith(fake)});
      expect(made, ['fake']);
    });

    test('they can read each other in any order', () {
      final base = Store<int>.accum((_) => 1);
      final next = Store<int>.accum((ctx) => base(ctx) + 1);
      expect(Scope().fork(overrides: {next, base}).read(next), 2);
    });

    test('a body that throws fails the fork and leaves nothing', () async {
      var disposed = 0;
      final first = Store<int>.accum((ctx) {
        ctx.on(ctx.dispose).run((_) => disposed++);
        return 0;
      });
      final bad = Store<int>.accum((_) => throw StateError('bad'));
      final root = Scope();
      expect(() => root.fork(overrides: {first, bad}), throwsStateError);
      await Future<void>.delayed(Duration.zero);
      expect(root.debugChildren, isEmpty);
      expect(disposed, 1);
    });
  });

  test('a cleanup handler reads the instances of its own scope', () async {
    var made = 0;
    final conn = Store<int>.accum((_) => ++made);
    final label = conn.select((c) => 'conn $c');
    final closed = <String>[];
    final user = Store<int>.accum((ctx) {
      ctx
        ..on(ctx.dispose).run((_) => closed.add('${conn(ctx)}'))
        ..on(ctx.dispose).run((_) => closed.add(label(ctx)));
      return 0;
    });
    final root = Scope()..read(conn);
    final fork = root.fork(overrides: {conn, user});
    expect(fork.read(conn), 2);
    fork.dispose();
    await Future<void>.delayed(Duration.zero);
    expect(closed, ['2', 'conn 2']);
    expect(made, 2);
  });

  test(
    'a deep chain of diamonds stays fast across scopes',
    () async {
      final inc = Event<void>();
      final counter = counting(inc);
      var top = counter.select((c) => c);
      for (var i = 0; i < 40; i++) {
        final below = top;
        final left = below.select((v) => v);
        final right = below.select((v) => v);
        top = Store<int>.derive((s) => (left(s) + right(s)) ~/ 2);
      }
      final root = Scope()..read(top);
      final child = root.fork();
      final heard = <int>[];
      child.stream(top).listen(heard.add);
      await inc(root).settled;
      expect(heard, [1]);
    },
    timeout: const Timeout(Duration(seconds: 5)),
  );

  test('a handler that outlives its scope fires into nothing', () async {
    final opened = Event<void>();
    final told = Event<String>();
    final source = counting(opened);
    final store = Store<int>.accum((ctx) {
      ctx
        ..on(source).run((_) => told(ctx, 'queued'))
        ..on(opened).parallel((_) async* {
          await Future<void>.delayed(const Duration(milliseconds: 5));
          await told(ctx, 'waited').settled;
        });
      return 0;
    });
    final heard = <String>[];
    final errors = await uncaught(() async {
      final root = Scope()..listen(told, heard.add);
      final fork = root.fork(overrides: {source});
      // Heard before the store below hears it, so the scope is disposed when
      // the store's handler is due and hasn't run yet.
      fork.stream(source).listen((_) => scheduleMicrotask(fork.dispose));
      fork.fork(overrides: {store});
      opened(root);
      await Future<void>.delayed(const Duration(milliseconds: 20));
      expect(fork.isDisposed, isTrue);
    });
    expect(errors, isEmpty);
    expect(heard, isEmpty);
  });
}
