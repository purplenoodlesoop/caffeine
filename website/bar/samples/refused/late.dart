import 'package:caffeine/caffeine.dart';
import '../menu.dart';

final tray = Store<List<Cup>>.accum((ctx) {
  ctx.on(order).parallel((bean) async* {
    yield (now) => [...now, await brew(bean)];
  });
  return const [];
});
