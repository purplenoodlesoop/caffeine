import 'package:caffeine/caffeine.dart';
import '../menu.dart';
import '../store.dart';

Future<void> main() async {
  final shop = Scope(overrides: {cups});
  await order(shop, Bean.kenya);
}
