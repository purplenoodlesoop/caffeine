import 'package:caffeine/caffeine.dart';
import 'package:flutter/widgets.dart';
import 'package:flutter_caffeine/flutter_caffeine.dart';

import '../menu.dart';
import '../store.dart';

void main() => runApp(
  Caffeine(
    scopeFactory: (_) => Scope(overrides: {cups}),
    child: const Counter(),
  ),
);

class Counter extends StatelessWidget {
  const Counter({super.key});

  @override
  Widget build(BuildContext context) => GestureDetector(
    onTap: () => context.fire(order, Bean.kenya),
    child: Text('${context.state(cups)} cups'),
  );
}
