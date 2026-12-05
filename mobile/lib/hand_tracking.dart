import 'dart:math' as math;

class HandTracking {
  List<int>? _filtered;
  List<int>? _sent;
  List<int> positions(List<List<double>> p) {
    double flex(
      int a,
      int b,
      int c, [
      double straight = 180,
      double bent = 60,
    ]) {
      final ux = p[a][0] - p[b][0], uy = p[a][1] - p[b][1];
      final vx = p[c][0] - p[b][0], vy = p[c][1] - p[b][1];
      final norm = math.sqrt((ux * ux + uy * uy) * (vx * vx + vy * vy));
      final angle = norm == 0
          ? 180
          : math.acos(((ux * vx + uy * vy) / norm).clamp(-1, 1)) *
                180 /
                math.pi;
      return ((straight - angle) / (straight - bent)).clamp(0, 1).toDouble();
    }

    final thumb =
        ((flex(1, 2, 3, 170, 100) * .6 + flex(2, 3, 4, 170, 120) * .4) *
                85 /
                40)
            .clamp(0, 1) *
        85;
    final next = [
      thumb.round(),
      (flex(5, 6, 7) * 180).round(),
      (flex(9, 10, 11) * 180).round(),
      (flex(13, 14, 15) * 180).round(),
      (flex(17, 18, 19) * 180).round(),
    ];
    _filtered = List.generate(
      5,
      (i) => _filtered == null
          ? next[i]
          : (_filtered![i] + (next[i] - _filtered![i]) * .35).round(),
    );
    return List.of(_filtered!);
  }

  bool shouldSend(List<int> values) =>
      _sent == null ||
      List.generate(5, (i) => (values[i] - _sent![i]).abs() >= 3).any((v) => v);
  void accepted(List<int> values) {
    _sent = List.of(values);
  }

  void reset() {
    _filtered = null;
    _sent = null;
  }
}
