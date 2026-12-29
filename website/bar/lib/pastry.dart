import 'package:caffeine/caffeine.dart';

typedef Pastry = ({String name, int price});

const baked = <Pastry>[
  (name: 'Almond croissant', price: 390),
  (name: 'Cardamom bun', price: 340),
  (name: 'Lemon tart', price: 420),
];

final sold = Event<String>();

final shelf = Store<List<Pastry>>.accum((ctx) {
  ctx.on(sold).set((name) => [...ctx.current.where((p) => p.name != name)]);
  return baked;
});

final book = Store<List<Pastry>>.accum((ctx) {
  ctx.on(sold).set((name) {
    final pastry = shelf(ctx).firstWhere((p) => p.name == name);
    return [...ctx.current, pastry];
  });
  return const [];
});

Scope openShop({required bool shelfFirst}) {
  final scope = Scope();
  for (final store in shelfFirst ? [shelf, book] : [book, shelf]) {
    scope.read(store);
  }
  return scope;
}
