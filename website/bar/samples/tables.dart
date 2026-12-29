import 'package:caffeine/caffeine.dart';

final refill = Event<void>();
final closing = Event<void>();

final cups = Store<int>.accum((ctx) {
  ctx
    ..on(refill).set((_) => ctx.current + 1)
    ..on(closing).set((_) => 0);
  return 0;
});

final owed = cups.select((n) => n * 280);

final shop = Scope(overrides: {closing});
final window = shop.fork(overrides: {cups, refill});
final corner = shop.fork(overrides: {cups, refill});
