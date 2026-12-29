import 'package:caffeine/caffeine.dart';
import '../store.dart';

void main() {
  final shop = Scope(overrides: {cups});
  cups(shop, 12);
}
