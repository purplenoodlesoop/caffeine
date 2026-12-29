import 'package:caffeine/caffeine.dart';

enum Drink {
  espresso(250),
  flatWhite(380),
  filter(320);

  const Drink(this.price);

  final int price;
}

typedef Cheque = ({int drinks, int service, int total});

final class Bill {
  final ordered = Event<Drink>();
  final wiped = Event<void>();

  int drinksRuns = 0;
  int serviceRuns = 0;
  int totalRuns = 0;

  late final glasses = Store<Map<Drink, int>>.accum((ctx) {
    ctx
      ..on(
        ordered,
      ).set((drink) => {...ctx.current, drink: (ctx.current[drink] ?? 0) + 1})
      ..on(wiped).set((_) => const {});
    return const {};
  });

  late final drinks = Store<int>.derive((source) {
    drinksRuns++;
    return glasses(
      source,
    ).entries.fold(0, (sum, line) => sum + line.key.price * line.value);
  });

  late final service = Store<int>.derive((source) {
    serviceRuns++;
    return glasses(source).values.fold(0, (sum, count) => sum + count) * 30;
  });

  late final total = Store<int>.derive((source) {
    totalRuns++;
    return drinks(source) + service(source);
  });

  late final scope = Scope(overrides: {glasses});

  Scope? _reader;
  int? shown;

  bool get read => _reader != null;

  void look(void Function() changed) {
    final reader = _reader ??= scope.fork();
    reader.stream(total).listen((value) {
      shown = value;
      changed();
    });
    shown = reader.read(total);
    changed();
  }

  void lookAway(void Function() changed) {
    _reader?.dispose();
    _reader = null;
    shown = null;
    changed();
  }
}
