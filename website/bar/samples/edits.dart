import 'package:caffeine/caffeine.dart';

import 'menu.dart';

final tray = Store<List<Cup>>.accum((ctx) {
  ctx.on(order).parallel((bean) async* {
    final cup = await brew(bean);
    yield (now) => [...now, cup];
  });
  return const [];
});
