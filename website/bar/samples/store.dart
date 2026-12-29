import 'package:caffeine/caffeine.dart';

import 'menu.dart';

final cups = Store<int>.accum((ctx) {
  ctx
    ..on(order).set((_) => ctx.current + 1)
    ..on(closing).set((_) => 0);
  return 0;
});

final takings = cups.select((n) => n * 380);
