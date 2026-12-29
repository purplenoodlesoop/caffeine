import 'package:bar/bill.dart';
import 'package:bar/lanes.dart';
import 'package:bar/pastry.dart';
import 'package:bar/tables.dart';
import 'package:caffeine/caffeine.dart';
import 'package:test/test.dart';

const _tick = Duration(milliseconds: 40);

void main() {
  test('each word gives three quick orders the fate the page says', () async {
    final bar = lanes(brewing: _tick * 4, shelf: _tick * 20);
    for (var cup = 0; cup < 3; cup++) {
      for (final lane in bar.values) {
        lane.serve(cup).ignore();
      }
      await Future<void>.delayed(_tick);
    }
    List<Cup> cupsOf(String word) => [
      ...bar[word]!.scope.read(bar[word]!.cups).values,
    ];
    expect(cupsOf('parallel'), everyElement(Cup.brewing));
    expect(cupsOf('drop'), [Cup.brewing, Cup.missed, Cup.missed]);
    expect(cupsOf('restart'), [Cup.spilt, Cup.spilt, Cup.brewing]);
    expect(cupsOf('queue'), [Cup.brewing, Cup.waiting, Cup.waiting]);
    await Future<void>.delayed(_tick * 14);
    final tallies = bar.map(
      (word, lane) => MapEntry(word, lane.scope.read(lane.tally)),
    );
    expect(tallies, {
      'parallel': (ordered: 3, served: 3, gone: 0),
      'drop': (ordered: 3, served: 1, gone: 2),
      'restart': (ordered: 3, served: 1, gone: 2),
      'queue': (ordered: 3, served: 3, gone: 0),
    });
  });

  test('the total is worked out once an order, and never unread', () async {
    final bill = Bill();
    void ignore() {}
    bill.look(ignore);
    final start = bill.totalRuns;
    await bill.ordered(bill.scope, Drink.flatWhite).settled;
    expect(bill.totalRuns, start + 1);
    expect(bill.shown, 410);
    bill.lookAway(ignore);
    await bill.ordered(bill.scope, Drink.espresso).settled;
    await bill.ordered(bill.scope, Drink.espresso).settled;
    expect(bill.totalRuns, start + 1);
    bill.look(ignore);
    expect(bill.totalRuns, start + 2);
    expect(bill.shown, 970);
  });

  for (final shelfFirst in [true, false]) {
    test('the book finds the pastry, shelf first: $shelfFirst', () async {
      final shop = openShop(shelfFirst: shelfFirst);
      await sold(shop, 'Cardamom bun').settled;
      expect(shop.read(shelf).map((p) => p.name), [
        'Almond croissant',
        'Lemon tart',
      ]);
      expect(shop.read(book), [(name: 'Cardamom bun', price: 340)]);
    });
  }

  test('a table has cups of its own, and closing reaches them all', () async {
    final room = floor(3);
    await refill(room.tables[1]).settled;
    await refill(room.tables[1]).settled;
    await refill(room.tables[2]).settled;
    expect(room.tables.map((t) => t.read(owed)), [0, 560, 280]);
    await closing(room.tables[0]).settled;
    expect(room.tables.map((t) => t.read(cups)), [0, 0, 0]);
  });
}
