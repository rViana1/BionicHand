import 'package:bridge/servo_command.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  test('encodes the five finger positions in the Arduino CSV format', () {
    final command = ServoCommand(
      thumb: 85,
      index: 180,
      middle: 90,
      ring: 45,
      little: 0,
    );

    expect(command.encode(), '85,180,90,45,0\n');
  });

  test('rejects angles outside the firmware safety limits', () {
    expect(
      () => ServoCommand(thumb: 86, index: 0, middle: 0, ring: 0, little: 0),
      throwsArgumentError,
    );
    expect(
      () => ServoCommand(thumb: 0, index: -1, middle: 0, ring: 0, little: 0),
      throwsArgumentError,
    );
  });
}
