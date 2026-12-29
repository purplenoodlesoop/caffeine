import 'dart:async';
import 'dart:js_interop';

import 'package:bar/bill.dart';
import 'package:bar/lanes.dart';
import 'package:bar/pastry.dart';
import 'package:bar/tables.dart';
import 'package:caffeine/caffeine.dart';

@JS('caffeineBar')
external set _bar(Counter value);

extension type Counter._(JSObject _) implements JSObject {
  external factory Counter({
    JSFunction lanes,
    JSFunction bill,
    JSFunction pastry,
    JSFunction tables,
  });
}

extension type Demo._(JSObject _) implements JSObject {
  external factory Demo({JSFunction send});
}

typedef See = void Function(Map<String, Object?> picture);

extension on JSFunction {
  See get see =>
      (picture) => callAsFunction(null, picture.jsify());
}

Demo _lanes(JSFunction callback) {
  final see = callback.see;
  final all = lanes();
  var next = 0;
  void show() => see({
    for (final MapEntry(key: word, value: lane) in all.entries)
      word: {
        'cups': [
          for (final MapEntry(key: id, value: cup)
              in lane.scope.read(lane.cups).entries)
            {'id': id, 'state': cup.name},
        ],
        'ordered': lane.scope.read(lane.tally).ordered,
        'served': lane.scope.read(lane.tally).served,
        'gone': lane.scope.read(lane.tally).gone,
      },
  });
  for (final lane in all.values) {
    lane.scope.stream(lane.cups).listen((_) => show());
    lane.scope.stream(lane.tally).listen((_) => show());
  }
  show();
  return Demo(
    send: (() {
      final cup = next++;
      for (final lane in all.values) {
        unawaited(lane.serve(cup));
      }
    }).toJS,
  );
}

Demo _bill(JSFunction callback) {
  final see = callback.see;
  final bill = Bill();
  void show() {
    final glasses = bill.scope.read(bill.glasses);
    see({
      'glasses': [for (final drink in Drink.values) glasses[drink] ?? 0],
      'total': bill.shown,
      'drinksRuns': bill.drinksRuns,
      'serviceRuns': bill.serviceRuns,
      'totalRuns': bill.totalRuns,
    });
  }

  bill.scope.stream(bill.glasses).listen((_) => show());
  bill.look(show);
  return Demo(
    send: ((JSString what, int drink) {
      switch (what.toDart) {
        case 'order':
          bill.ordered(bill.scope, Drink.values[drink]);
        case 'wipe':
          bill.wiped(bill.scope);
        case 'look':
          bill.read ? bill.lookAway(show) : bill.look(show);
      }
    }).toJS,
  );
}

Demo _pastry(JSFunction callback) {
  final see = callback.see;
  Map<String, Object?> line(Pastry pastry) => {
    'name': pastry.name,
    'price': pastry.price,
  };
  Scope open({required bool shelfFirst}) {
    final scope = openShop(shelfFirst: shelfFirst);
    void show() => see({
      'shelfFirst': shelfFirst,
      'shelf': [...scope.read(shelf).map(line)],
      'book': [...scope.read(book).map(line)],
    });
    scope.stream(shelf).listen((_) => show());
    scope.stream(book).listen((_) => show());
    show();
    return scope;
  }

  var shop = open(shelfFirst: true);
  return Demo(
    send: ((JSString what, JSString name) {
      switch (what.toDart) {
        case 'sell':
          sold(shop, name.toDart);
        case 'shelf' || 'book':
          shop.dispose();
          shop = open(shelfFirst: what.toDart == 'shelf');
      }
    }).toJS,
  );
}

Demo _tables(JSFunction callback) {
  final see = callback.see;
  final room = floor(3);
  void show() => see({
    'tables': [
      for (final table in room.tables)
        {'cups': table.read(cups), 'owed': table.read(owed)},
    ],
  });
  for (final table in room.tables) {
    table.stream(owed).listen((_) => show());
  }
  show();
  return Demo(
    send: ((JSString what, int table) {
      switch (what.toDart) {
        case 'refill':
          refill(room.tables[table]);
        case 'close':
          closing(room.tables[table]);
      }
    }).toJS,
  );
}

void main() {
  _bar = Counter(
    lanes: _lanes.toJS,
    bill: _bill.toJS,
    pastry: _pastry.toJS,
    tables: _tables.toJS,
  );
}
