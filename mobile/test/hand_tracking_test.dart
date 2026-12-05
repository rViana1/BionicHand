import 'package:flutter_test/flutter_test.dart';
import 'package:mobile/hand_tracking.dart';

void main() {
  test('matches webcam smoothing, deadband and reset', () {
    final tracker = HandTracking();
    final points = List.generate(21, (i) => [i.toDouble(), 0.0]);
    final open = tracker.positions(points);
    expect(open, [0, 0, 0, 0, 0]);
    expect(tracker.shouldSend(open), isTrue);
    tracker.accepted(open);
    expect(tracker.shouldSend(open), isFalse);
    points[5] = [0, 0];
    points[6] = [1, 0];
    points[7] = [1, 1];
    final bent = tracker.positions(points);
    expect(bent[1], 47);
    expect(tracker.shouldSend(bent), isTrue);
    tracker.reset();
    expect(tracker.positions(points)[1], 135);
  });
}
