import 'package:caffeine/caffeine.dart';

enum Bean { kenya, brazil }

typedef Cup = ({Bean bean});

final order = Event<Bean>();
final closing = Event<void>();

Future<Cup> brew(Bean bean) async => (bean: bean);

typedef Pastry = ({String name, int price});

const baked = <Pastry>[(name: 'Cardamom bun', price: 340)];
