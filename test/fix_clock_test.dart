import 'package:flutter_test/flutter_test.dart';
import 'package:sprint_tracker/features/tracking/fix_clock.dart';

const _s = 1000000000; // 1 s in ns

void main() {
  test('late and batched fixes keep their 1 s spacing', () {
    final c = FixClock();
    // Fix measured at boot+100 s arrives 200 ms later, at run time 5200.
    expect(c.runMs(arrivalMs: 5200, fixElapsedNanos: 100 * _s), 5200);
    // The next two were held back and arrive together at 7900.
    expect(c.runMs(arrivalMs: 7900, fixElapsedNanos: 101 * _s), 6200);
    expect(c.runMs(arrivalMs: 7900, fixElapsedNanos: 102 * _s), 7200);
  });

  test('a less delayed fix tightens the mapping', () {
    final c = FixClock();
    expect(c.runMs(arrivalMs: 5500, fixElapsedNanos: 100 * _s), 5500);
    expect(c.runMs(arrivalMs: 6100, fixElapsedNanos: 101 * _s), 6100);
    expect(c.runMs(arrivalMs: 7200, fixElapsedNanos: 102 * _s), 7100);
  });

  test('unknown fix time and wall clock jumps fall back to arrival', () {
    final c = FixClock();
    expect(c.runMs(arrivalMs: 1234, fixElapsedNanos: 0), 1234);
    expect(c.runMs(arrivalMs: 5000, fixElapsedNanos: 100 * _s), 5000);
    expect(c.runMs(arrivalMs: 90000, fixElapsedNanos: 101 * _s), 90000);
  });
}
