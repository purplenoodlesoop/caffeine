import 'package:caffeine/caffeine.dart';
import 'package:test/test.dart';

final added = Event<int>();

Store<int> _sum() => Store<int>.accum((ctx) {
  ctx.on(added).set((n) => ctx.current + n);
  return 0;
});

void main() {
  group('a stream that nobody listens to any more', () {
    late Store<int> sum;
    late Store<int> doubled;
    late Scope scope;
    var runs = 0;

    setUp(() {
      runs = 0;
      sum = _sum();
      doubled = Store<int>.derive((s) {
        runs++;
        return sum(s) * 2;
      });
      scope = Scope(overrides: {sum});
    });

    tearDown(() => scope.dispose());

    test('does not have its store recomputed', () async {
      final seen = <int>[];
      final first = scope.stream(doubled).listen(seen.add);
      final second = scope.stream(doubled).listen((_) {});
      await added(scope, 1).settled;
      expect(seen, [2]);
      expect(runs, 2);
      await first.cancel();
      await added(scope, 1).settled;
      expect(runs, 3, reason: 'one still listens');
      await second.cancel();
      await added(scope, 1).settled;
      await added(scope, 1).settled;
      expect(seen, [2]);
      expect(runs, 3);
      expect((scope.read(doubled), runs), (8, 4));
    });

    test('begins anew with the value of that moment', () async {
      final stream = scope.stream(doubled);
      final before = <int>[];
      final subscription = stream.listen(before.add);
      await added(scope, 1).settled;
      await subscription.cancel();
      await added(scope, 1).settled;
      // The stream from before, without another look at the store.
      final after = <int>[];
      stream.listen(after.add);
      await added(scope, -1).settled;
      expect(before, [2]);
      expect(after, [2]);
    });

    test('says so too of a store with handlers', () async {
      final stream = scope.stream(sum);
      await stream.listen((_) {}).cancel();
      await added(scope, 5).settled;
      final seen = <int>[];
      stream.listen(seen.add);
      await added(scope, 0).settled;
      expect(seen, isEmpty, reason: 'the 5 was there before');
      await added(scope, -5).settled;
      expect(seen, [0]);
    });
  });

  test("a feature's own event reaches its own store alone", () async {
    final sum = _sum();
    final root = Scope();
    final left = root.fork(overrides: {sum, added});
    final right = root.fork(overrides: {sum, added});
    await added(left, 1).settled;
    expect((left.read(sum), right.read(sum)), (1, 0));
    // As the README's example was: bound to no scope, it reaches all.
    final other = Event<int>();
    final heard = Store<int>.accum((ctx) {
      ctx.on(other).set((n) => ctx.current + n);
      return 0;
    });
    final one = root.fork(overrides: {heard});
    final two = root.fork(overrides: {heard});
    await other(one, 1).settled;
    expect((one.read(heard), two.read(heard)), (1, 1));
    root.dispose();
  });
}
