import 'package:caffeine/caffeine.dart';

final added = Event<int>();

final prices = Store<List<int>>.accum((ctx) {
  ctx.on(added).set((p) => [...ctx.current, p]);
  return const [];
});

final drinks = prices.select(
  (all) => all.fold(0, (sum, p) => sum + p),
);
final service = prices.select(
  (all) => all.length * 30,
);

final total = Store<int>.derive(
  (source) => drinks(source) + service(source),
);
