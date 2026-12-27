import 'package:eduxal_core/eduxal_core.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  test('keys ignore empty values and order', () {
    expect(ReadCache.keyFor('/a', {'b': 1, 'a': '', 'c': null, 'd': 'x y'}), '/a?b=1&d=x+y');
    expect(ReadCache.keyFor('/a'), '/a');
  });

  test('content is not kept unless asked; stale rows tell the page; wipe empties', () {
    final c = ReadCache()..isContent = (p) => p.contains('lessons');
    c.put('/lessons/1', body: '{}');
    expect(c.count, 0);
    c.put('/schools', body: '{}');
    c.shown.add('/schools');
    final g = c.generation;
    expect(c.markStale((k, p) => p == '/schools'), 1);
    expect(c.generation, g + 1);
    expect(c.fresh(c.row('/schools')!), false);
    c.wipe();
    expect(c.count, 0);
  });
}
