import 'package:caffeine/caffeine.dart';

enum Cup { waiting, brewing, served, spilt, missed }

typedef Cups = Map<int, Cup>;
typedef Tally = ({int ordered, int served, int gone});
typedef Brew = Stream<Edit<Cups>> Function(int cup);
typedef Rule = void Function(Reaction<Cups, int> onOrder, Brew brew);

final order = Event<int>();
final finished = Event<int>();
final cleared = Event<int>();

final class Lane {
  Lane(Rule rule, {required Duration brewing, required this.shelf})
    : cups = Store.accum((ctx) {
        ctx
          ..on(order).set((cup) => {...ctx.current, cup: Cup.waiting})
          ..on(finished).set(
            (cup) => {
              ...ctx.current,
              cup: switch (ctx.current[cup]) {
                Cup.served => Cup.served,
                Cup.brewing => Cup.spilt,
                _ => Cup.missed,
              },
            },
          )
          ..on(cleared).set((cup) => {...ctx.current}..remove(cup));
        rule(ctx.on(order), (cup) async* {
          yield (now) => {...now, cup: Cup.brewing};
          await Future<void>.delayed(brewing);
          yield (now) => {...now, cup: Cup.served};
        });
        return const {};
      });

  final Store<Cups> cups;
  final Duration shelf;

  late final tally = Store<Tally>.accum((ctx) {
    ctx
      ..on(order).set((_) {
        final (:ordered, :served, :gone) = ctx.current;
        return (ordered: ordered + 1, served: served, gone: gone);
      })
      ..on(finished).set((cup) {
        final (:ordered, :served, :gone) = ctx.current;
        return cups(ctx)[cup] == Cup.served
            ? (ordered: ordered, served: served + 1, gone: gone)
            : (ordered: ordered, served: served, gone: gone + 1);
      });
    return (ordered: 0, served: 0, gone: 0);
  });

  late final scope = Scope(overrides: {cups, tally});

  Future<void> serve(int cup) async {
    await order(scope, cup).settled;
    await finished(scope, cup).settled;
    await Future<void>.delayed(shelf);
    await cleared(scope, cup).settled;
  }
}

Map<String, Lane> lanes({
  Duration brewing = const Duration(milliseconds: 1700),
  Duration shelf = const Duration(milliseconds: 2400),
}) => {
  'parallel': Lane(
    (onOrder, brew) => onOrder.parallel(brew),
    brewing: brewing,
    shelf: shelf,
  ),
  'drop': Lane(
    (onOrder, brew) => onOrder.drop(brew),
    brewing: brewing,
    shelf: shelf,
  ),
  'restart': Lane(
    (onOrder, brew) => onOrder.restart(brew),
    brewing: brewing,
    shelf: shelf,
  ),
  'queue': Lane(
    (onOrder, brew) => onOrder.queue(brew),
    brewing: brewing,
    shelf: shelf,
  ),
};
