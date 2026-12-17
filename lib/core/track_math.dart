import 'dart:math' as math;

/// Minimal point shape shared by the live engine and run finalisation, so
/// both compute exactly the same distance.
class TrackPointLike {
  final int tMs; // wall-clock ms since run start
  final double lat;
  final double lon;
  final double speedMps;
  final int segment; // increases after every pause
  final double? accM; // horizontal accuracy, null = unknown
  final double? speedAccMps; // speed accuracy, null = unknown

  const TrackPointLike({
    required this.tMs,
    required this.lat,
    required this.lon,
    required this.speedMps,
    required this.segment,
    this.accM,
    this.speedAccMps,
  });
}

double haversineM(double lat1, double lon1, double lat2, double lon2) {
  const r = 6371000.0;
  final p1 = lat1 * math.pi / 180, p2 = lat2 * math.pi / 180;
  final dp = (lat2 - lat1) * math.pi / 180;
  final dl = (lon2 - lon1) * math.pi / 180;
  final a = math.sin(dp / 2) * math.sin(dp / 2) +
      math.cos(p1) * math.cos(p2) * math.sin(dl / 2) * math.sin(dl / 2);
  return 2 * r * math.asin(math.min(1.0, math.sqrt(a)));
}

/// Gaps longer than this use the straight-line distance (GPS dropped out
/// for a while).
const int maxStepGapMs = 5000;

/// One fix's contribution to the run.
class MotionStep {
  final double distanceM; // since the previous fix
  final double speedMps;

  /// Measured from good positions; false for dead reckoning, gaps and the
  /// first fix of a segment.
  final bool trusted;

  /// Trusted and within [MotionEstimator.preciseAccuracyM].
  final bool precise;

  const MotionStep(
    this.distanceM,
    this.speedMps, {
    this.trusted = false,
    this.precise = false,
  });
}

/// Distance and speed from consecutive accepted fixes.
///
/// Good reception: speed is the displacement over the last [windowMs]. The
/// chip's Doppler speed is smooth but reads 10-25 % low with the phone in a
/// pocket (known_issues.md #4), while its positions agree with a step
/// counter. The window averages out the second-to-second position noise.
///
/// Doppler is still the cross-check: if the position moves much faster than
/// the Doppler speed it is a jump (reception just came back), and if Doppler
/// says standing the drift is not counted.
///
/// Weak reception (indoors): positions wander and Doppler can spike to
/// 30+ km/h, so Doppler is used but limited to the recent trusted speed.
class MotionEstimator {
  static const double goodAccuracyM = 10;
  static const double goodSpeedAccMps = 1.0;

  /// Stricter limit for single-moment values (top speed, altitude): the
  /// position still settles by several metres above this.
  static const double preciseAccuracyM = 5;
  static const int windowMs = 4000;
  static const double standingMps = 0.3;
  static const double weakSpeedFactor = 1.2;

  final List<TrackPointLike> _window = []; // good fixes in a row
  TrackPointLike? _prev;
  double? _trustedMps; // ~10 s average of trusted speeds

  static bool isGood(TrackPointLike p) =>
      (p.accM ?? 0) <= goodAccuracyM &&
      (p.speedAccMps ?? 0) <= goodSpeedAccMps;

  static bool isPrecise(TrackPointLike p) =>
      isGood(p) && (p.accM ?? 0) <= preciseAccuracyM;

  MotionStep add(TrackPointLike p) {
    final prev = _prev;
    final good = isGood(p);
    if (prev != null && p.tMs <= prev.tMs && p.segment == prev.segment) {
      return MotionStep(0, p.speedMps); // same instant twice
    }
    _prev = p;

    if (prev == null || prev.segment != p.segment) {
      // Nothing is counted across a pause.
      _restart(p, good);
      return MotionStep(0, _limited(p.speedMps, good));
    }

    final dtS = (p.tMs - prev.tMs) / 1000;
    if (p.tMs - prev.tMs > maxStepGapMs) {
      _restart(p, good);
      final v = haversineM(prev.lat, prev.lon, p.lat, p.lon) / dtS;
      final limited = _limited(v, false);
      return MotionStep(limited * dtS, limited);
    }

    final doppler = (prev.speedMps + p.speedMps) / 2;
    if (!good || _window.isEmpty) {
      _restart(p, good);
      final v = _limited(doppler, good);
      return MotionStep(v * dtS, v);
    }

    // The oldest fix still ~windowMs back (0.3 s tolerates 1 Hz jitter).
    while (_window.length > 1 && p.tMs - _window[1].tMs >= windowMs - 300) {
      _window.removeAt(0);
    }
    final from = _window.first;
    var v =
        haversineM(from.lat, from.lon, p.lat, p.lon) /
        ((p.tMs - from.tMs) / 1000);
    final top = _window.fold(p.speedMps, (m, q) => math.max(m, q.speedMps));
    final precise = isPrecise(p) && _window.every(isPrecise);
    _window.add(p);
    if (v > 1.5 * top + 1 || top < standingMps) v = doppler;
    final t = _trustedMps;
    _trustedMps = t == null ? v : t + 0.1 * (v - t);
    return MotionStep(v * dtS, v, trusted: true, precise: precise);
  }

  void _restart(TrackPointLike p, bool good) {
    _window.clear();
    if (good) _window.add(p);
  }

  double _limited(double v, bool good) {
    final t = _trustedMps;
    return good || t == null ? v : math.min(v, t * weakSpeedFactor);
  }
}

/// Steps for a whole track (same rule as the live engine).
List<MotionStep> trackMotion(List<TrackPointLike> pts) {
  final m = MotionEstimator();
  return [for (final p in pts) m.add(p)];
}

/// Highest speed in good reception; 0 if there was none. Already averaged
/// over the estimator's window, so a single bad fix can't set it. Precise
/// steps decide; the merely good ones only if the run had no precise one.
class TopSpeed {
  double _precise = 0;
  double _good = 0;

  void add(MotionStep s) {
    if (s.precise) _precise = math.max(_precise, s.speedMps);
    if (s.trusted) _good = math.max(_good, s.speedMps);
  }

  double get mps => _precise > 0 ? _precise : _good;

  static double of(Iterable<MotionStep> steps) {
    final t = TopSpeed();
    steps.forEach(t.add);
    return t.mps;
  }
}

/// Cumulative distance for a whole track.
List<double> cumulativeDistance(List<TrackPointLike> pts) =>
    accumulate(trackMotion(pts));

List<double> accumulate(List<MotionStep> steps) {
  var sum = 0.0;
  return [for (final s in steps) sum += s.distanceM];
}
