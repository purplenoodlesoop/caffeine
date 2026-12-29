import 'package:caffeine/caffeine.dart';

import 'menu.dart';

final coffee = Store<Cup?>.accum((ctx) {
  ctx.on(order).restart((bean) async* {
    final cup = await brew(bean);
    yield (_) => cup;
  });
  return null;
});
