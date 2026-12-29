import 'package:caffeine/caffeine.dart';
import '../store.dart';

final fake = Store<String>.accum((_) => 'twelve');
final shop = Scope(overrides: {cups.overrideWith(fake)});
