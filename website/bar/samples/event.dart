import 'package:caffeine/caffeine.dart';

import 'menu.dart' show Bean;

final order = Event<Bean>();
final closing = Event<void>();
