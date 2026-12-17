import 'dart:math' as math;

import 'package:flutter_test/flutter_test.dart';
import 'package:sprint_tracker/core/track_math.dart';

/// Builds a 1 Hz track going north, with the Doppler speed the chip reports
/// separate from the real speed.
class _Track {
  final pts = <TrackPointLike>[];
  double north = 0;
  int t = 0;

  void go(
    int seconds, {
    required double real,
    required double doppler,
    double acc = 3,
    double speedAcc = 0.3,
    double Function()? noise,
  }) {
    for (var i = 0; i < seconds; i++) {
      north += real;
      t += 1000;
      pts.add(TrackPointLike(
        tMs: t,
        lat: 41 + (north + (noise?.call() ?? 0)) / 111195,
        lon: 29,
        speedMps: doppler,
        segment: 0,
        accM: acc,
        speedAccMps: speedAcc,
      ));
    }
  }
}

void main() {
  // All cases come from the recorded walk of 2026-12-15 (known_issues #4).

  test('low Doppler speed in a pocket does not shorten the run', () {
    final k = _Track()..go(425, real: 1.54, doppler: 1.17);
    final d = cumulativeDistance(k.pts).last;
    expect(d, closeTo(424 * 1.54, 2)); // 653 m, Doppler would say 496 m
  });

  test('position noise barely lengthens the run', () {
    final r = math.Random(3);
    final k = _Track()
      ..go(600, real: 1.5, doppler: 1.3, noise: () => r.nextDouble() - 0.5);
    expect(cumulativeDistance(k.pts).last, closeTo(900, 15));
  });

  test('a speed spike indoors is limited to the recent pace', () {
    final k = _Track()..go(60, real: 1.5, doppler: 1.2);
    final before = cumulativeDistance(k.pts).last;
    k.go(10, real: 0, doppler: 9.5, acc: 20, speedAcc: 2.7);
    final steps = trackMotion(k.pts);
    final added = accumulate(steps).last - before;
    expect(added, lessThan(19)); // not 95 m
    expect(steps.last.trusted, isFalse);
    expect(steps.last.speedMps, lessThan(2));
  });

  test('a position jump when reception returns is not counted', () {
    final k = _Track()..go(30, real: 1.5, doppler: 1.3);
    final before = cumulativeDistance(k.pts).last;
    k.north += 40;
    k.go(5, real: 1.5, doppler: 1.3);
    expect(cumulativeDistance(k.pts).last - before, lessThan(12));
  });

  test('drift while standing is not counted', () {
    final k = _Track()..go(60, real: 0.4, doppler: 0.1);
    expect(cumulativeDistance(k.pts).last, lessThan(7));
  });

  test('settling position at the start does not set the top speed', () {
    final k = _Track()
      ..go(6, real: 2.6, doppler: 1.2, acc: 9)
      ..go(30, real: 1.5, doppler: 1.2);
    expect(TopSpeed.of(trackMotion(k.pts)), closeTo(1.5, 0.05));
    // Without any precise fix the good ones still give a value.
    final city = _Track()..go(30, real: 3, doppler: 2.7, acc: 8);
    expect(TopSpeed.of(trackMotion(city.pts)), closeTo(3, 0.05));
  });

  test('a real sprint keeps its speed', () {
    final k = _Track()
      ..go(20, real: 1.5, doppler: 1.2)
      ..go(8, real: 6.5, doppler: 5.9);
    expect(TopSpeed.of(trackMotion(k.pts)), closeTo(6.5, 0.05));
  });
}
