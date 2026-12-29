import 'package:caffeine/caffeine.dart';

import 'menu.dart';

final sold = Event<String>();

final shelf = Store<List<Pastry>>.accum((ctx) {
  ctx.on(sold).set(
    (name) => [...ctx.current.where((p) => p.name != name)],
  );
  return baked;
});

final book = Store<List<Pastry>>.accum((ctx) {
  ctx.on(sold).set((name) {
    final pastry = shelf(ctx).firstWhere((p) => p.name == name);
    return [...ctx.current, pastry];
  });
  return const [];
});
