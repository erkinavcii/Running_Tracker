/// Maps a fix's own monotonic timestamp (Location.elapsedRealtimeNanos) to
/// run time, so distance and pace use when the fix was measured, not when
/// the isolate got round to handling it. Late or batched deliveries would
/// otherwise squeeze or stretch the speed integral.
class FixClock {
  /// A gap this large between the two clocks means the wall clock jumped
  /// (time zone or manual change), not delivery lag: start over.
  static const int maxLagMs = 30000;

  int? _offsetMs; // run ms - fix ms, at the smallest lag seen

  /// [arrivalMs] is run time now; [fixElapsedNanos] is 0 when unknown.
  int runMs({required int arrivalMs, required int fixElapsedNanos}) {
    if (fixElapsedNanos <= 0) return arrivalMs;
    final fixMs = fixElapsedNanos ~/ 1000000;
    final candidate = arrivalMs - fixMs;
    final off = _offsetMs;
    if (off == null || candidate < off || candidate - off > maxLagMs) {
      _offsetMs = candidate;
    }
    return fixMs + _offsetMs!;
  }
}
