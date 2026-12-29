import 'package:caffeine/caffeine.dart';

final refill = Event<void>();
final closing = Event<void>();

final cups = Store<int>.accum((ctx) {
  ctx
    ..on(refill).set((_) => ctx.current + 1)
    ..on(closing).set((_) => 0);
  return 0;
});

final owed = Store<int>.derive((source) => cups(source) * 280);

typedef Floor = ({Scope shop, List<Scope> tables});

Floor floor(int count) {
  final shop = Scope(overrides: {closing});
  return (
    shop: shop,
    tables: [
      for (var i = 0; i < count; i++) shop.fork(overrides: {cups, refill}),
    ],
  );
}
