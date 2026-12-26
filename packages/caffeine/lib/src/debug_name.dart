/// Where an event or a store was created, kept in debug mode only: finding the
/// name of its variable needs a stack trace, which release builds do without.
StackTrace? creationTrace() {
  StackTrace? trace;
  assert(() {
    trace = StackTrace.current;
    return true;
  }());
  return trace;
}

/// The top-level or static variable whose initialiser made [trace], or `null`
/// if there is none (a local variable, a field, or a platform whose traces
/// don't tell).
///
/// The VM runs such an initialiser from the variable's getter, and both have a
/// frame named after the variable. The getter's has no line number:
///
/// ```text
/// #2  counter (package:app/counter.dart:3:17)
/// #3  counter (package:app/counter.dart)
/// ```
///
/// Only that pair counts, so a helper function on the way is never taken for
/// the variable.
String? variableNameIn(StackTrace? trace) {
  if (trace == null) return null;
  String? previous;
  for (final line in trace.toString().split('\n')) {
    final frame = _frame.firstMatch(line);
    if (frame == null) continue;
    final member = frame[1]!;
    final location = frame[2]!;
    // Created while a scope runs a store's body: the variables further down
    // are being initialised by whoever reads that store.
    if (location.startsWith('package:caffeine/src/scope.dart')) return null;
    if (location.endsWith('.dart') && member == previous) return member;
    previous = member;
  }
  return null;
}

final _frame = RegExp(r'^#\d+\s+(\S.*) \((\S+)\)$');
