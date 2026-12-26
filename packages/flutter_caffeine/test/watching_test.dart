import 'dart:async';

import 'package:caffeine/caffeine.dart';
import 'package:flutter/material.dart';
import 'package:flutter_caffeine/flutter_caffeine.dart';
import 'package:flutter_test/flutter_test.dart';

/// Counts who listens to the stores of [_scope].
class CountingScope implements Scope {
  CountingScope(this._scope);
  final Scope _scope;
  int listening = 0;

  @override
  Stream<T> stream<T>(Store<T> node) {
    late final StreamController<T> out;
    late StreamSubscription<T> sub;
    out = StreamController<T>(
      sync: true,
      onListen: () {
        listening++;
        sub = _scope.stream(node).listen(out.add);
      },
      onCancel: () {
        listening--;
        return sub.cancel();
      },
    );
    return out.stream;
  }

  @override
  T read<T>(Store<T> node) => _scope.read(node);
  @override
  Firing fire<T>(Event<T> event, T value) => _scope.fire(event, value);
  @override
  void dispose() => _scope.dispose();
  @override
  dynamic noSuchMethod(Invocation invocation) => super.noSuchMethod(invocation);
}

final scored = Event<(String, int)>();
final scores = Store<Map<String, int>>.accum((ctx) {
  ctx.on(scored).set((s) => {...ctx.current, s.$1: s.$2});
  return {for (var i = 0; i < 40; i++) 'p$i': 0};
});

final added = Event<int>();
final removed = Event<void>();
final items = Store<List<int>>.accum((ctx) {
  ctx
    ..on(added).set((n) => [...ctx.current, n])
    ..on(removed).set((_) => ctx.current.sublist(0, ctx.current.length - 1));
  return [0, 1, 2];
});

final toggled = Event<void>();
final flag = Store<bool>.accum((ctx) {
  ctx.on(toggled).set((_) => !ctx.current);
  return true;
});

final builds = <String, int>{};

class Score extends StatelessWidget {
  const Score(this.player, {super.key});
  final String player;

  @override
  Widget build(BuildContext context) {
    builds[player] = (builds[player] ?? 0) + 1;
    return Text('$player ${context.select(scores, (all) => all[player])}');
  }
}

Widget under(Scope scope, Widget child, {Key? key}) => Directionality(
  textDirection: TextDirection.ltr,
  child: Caffeine(key: key, scopeFactory: (_) => scope, child: child),
);

void main() {
  setUp(builds.clear);

  group('context.select (#10)', () {
    testWidgets('rebuilds only the widget whose part changed', (tester) async {
      final scope = Scope();
      await tester.pumpWidget(
        under(
          scope,
          Wrap(children: [for (var i = 0; i < 40; i++) Score('p$i')]),
        ),
      );
      await tester.runAsync(() => scored(scope, ('p7', 5)).settled);
      await tester.pump();
      expect(find.text('p7 5'), findsOneWidget);
      expect(builds['p7'], 2);
      expect(builds.values.reduce((a, b) => a + b), 41);
      // And again: the rebuilt widget still watches.
      await tester.runAsync(() => scored(scope, ('p7', 6)).settled);
      await tester.pump();
      expect(find.text('p7 6'), findsOneWidget);
    });

    testWidgets('follows a parameter that changes', (tester) async {
      final scope = Scope();
      await tester.pumpWidget(under(scope, const Score('p1')));
      await tester.pumpWidget(under(scope, const Score('p2')));
      await tester.runAsync(() => scored(scope, ('p2', 9)).settled);
      await tester.pump();
      expect(find.text('p2 9'), findsOneWidget);
      builds.clear();
      await tester.runAsync(() => scored(scope, ('p1', 1)).settled);
      await tester.pump();
      expect(builds, isEmpty);
    });

    testWidgets('several parts of one store in one widget', (tester) async {
      final scope = Scope();
      var count = 0;
      await tester.pumpWidget(
        under(
          scope,
          Builder(
            builder: (context) {
              count++;
              final a = context.select(scores, (all) => all['p1']);
              final b = context.select(scores, (all) => all['p2']);
              return Text('$a $b');
            },
          ),
        ),
      );
      await tester.runAsync(() => scored(scope, ('p1', 1)).settled);
      await tester.pump();
      await tester.runAsync(() => scored(scope, ('p2', 2)).settled);
      await tester.pump();
      expect(find.text('1 2'), findsOneWidget);
      await tester.runAsync(() => scored(scope, ('p3', 3)).settled);
      await tester.pump();
      expect(count, 3);
    });

    testWidgets('equals decides what a change is', (tester) async {
      final scope = Scope();
      var count = 0;
      await tester.pumpWidget(
        under(
          scope,
          Builder(
            builder: (context) {
              count++;
              final list = context.select(
                items,
                (all) => all.where((n) => n.isEven).toList(),
                equals: (a, b) => a.length == b.length,
              );
              return Text('$list');
            },
          ),
        ),
      );
      await tester.runAsync(() => added(scope, 3).settled);
      await tester.pump();
      expect(count, 1);
      await tester.runAsync(() => added(scope, 4).settled);
      await tester.pump();
      expect(count, 2);
    });

    testWidgets('a selector that no longer applies does no harm', (
      tester,
    ) async {
      final scope = Scope();
      await tester.pumpWidget(
        under(
          scope,
          Builder(
            builder: (context) {
              final length = context.select(items, (all) => all.length);
              return Column(
                children: [
                  for (var i = 0; i < length; i++)
                    Builder(
                      builder: (context) => Text(
                        'item ${context.select(items, (all) => all[i])}',
                      ),
                    ),
                ],
              );
            },
          ),
        ),
      );
      expect(find.textContaining('item'), findsNWidgets(3));
      await tester.runAsync(() => removed(scope).settled);
      await tester.pump();
      expect(find.textContaining('item'), findsNWidgets(2));
      expect(tester.takeException(), isNull);
    });

    testWidgets('an outer context used by a lazy list keeps every watch', (
      tester,
    ) async {
      final scope = Scope();
      await tester.pumpWidget(
        under(
          scope,
          MediaQuery(
            data: const MediaQueryData(),
            child: Builder(
              builder: (outer) {
                final on = outer.state(flag);
                return ListView.builder(
                  itemExtent: 100,
                  itemCount: 40,
                  itemBuilder: (_, i) => Text(
                    '$on p$i ${outer.select(scores, (all) => all['p$i'])}',
                  ),
                );
              },
            ),
          ),
        ),
      );
      await tester.drag(find.byType(ListView), const Offset(0, -1500));
      await tester.pump();
      await tester.runAsync(() => toggled(scope).settled);
      await tester.pump();
      expect(find.textContaining('false p'), findsWidgets);
      expect(find.textContaining('true p'), findsNothing);
      await tester.runAsync(() => scored(scope, ('p17', 8)).settled);
      await tester.pump();
      expect(find.text('false p17 8'), findsOneWidget);
    });

    testWidgets('many rebuilds between two changes keep it correct', (
      tester,
    ) async {
      final scope = Scope();
      for (var i = 0; i < 300; i++) {
        await tester.pumpWidget(
          under(scope, KeyedSubtree(child: Score('p${i % 2}'))),
        );
      }
      builds.clear();
      await tester.runAsync(() => scored(scope, ('p1', 4)).settled);
      await tester.pump();
      expect(find.text('p1 4'), findsOneWidget);
      expect(builds, {'p1': 1});
      await tester.runAsync(() => scored(scope, ('p5', 4)).settled);
      await tester.pump();
      expect(builds, {'p1': 1});
    });
  });

  group('subscriptions (#12)', () {
    testWidgets('end when the widget is removed', (tester) async {
      final scope = CountingScope(Scope());
      Widget app(int n) => under(
        scope,
        Column(
          children: [
            for (var i = 0; i < n; i++)
              Builder(
                key: ValueKey(i),
                builder: (c) => Text(
                  '${c.state(flag)} '
                  '${c.select(items, (all) => all.length)}',
                ),
              ),
          ],
        ),
      );
      await tester.pumpWidget(app(20));
      expect(scope.listening, 40);
      await tester.pumpWidget(app(1));
      expect(scope.listening, 2);
      await tester.pumpWidget(app(0));
      expect(scope.listening, 0);
    });

    testWidgets('end for a store that is no longer read', (tester) async {
      final scope = CountingScope(Scope());
      var count = 0;
      await tester.pumpWidget(
        under(
          scope,
          Builder(
            builder: (c) {
              count++;
              return Text(c.state(flag) ? '${c.state(items).length}' : 'off');
            },
          ),
        ),
      );
      expect(scope.listening, 2);
      await tester.runAsync(() => toggled(scope).settled);
      await tester.pump();
      expect(find.text('off'), findsOneWidget);
      await tester.runAsync(() => added(scope, 9).settled);
      await tester.pump();
      expect(count, 2);
      expect(scope.listening, 1);
    });

    testWidgets('move with a widget to another scope', (tester) async {
      final a = CountingScope(Scope());
      final b = CountingScope(Scope());
      final child = Builder(
        key: GlobalKey(),
        builder: (c) => Text('${c.state(items).length}'),
      );
      Widget app(bool left) => Column(
        children: [
          under(a, left ? child : const SizedBox(), key: const ValueKey('a')),
          under(b, left ? const SizedBox() : child, key: const ValueKey('b')),
        ],
      );
      await tester.pumpWidget(app(true));
      expect((a.listening, b.listening), (1, 0));
      await tester.pumpWidget(app(false));
      expect((a.listening, b.listening), (0, 1));
      await tester.runAsync(() => added(b, 9).settled);
      await tester.pump();
      expect(find.text('4'), findsOneWidget);
    });
  });
}
