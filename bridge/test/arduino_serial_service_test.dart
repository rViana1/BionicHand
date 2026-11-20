import 'package:bridge/arduino_serial_service.dart';
import 'package:bridge/servo_command.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  test('does not send a servo command before an Arduino port is connected', () {
    final service = ArduinoSerialService();

    expect(
      () => service.send(
        ServoCommand(thumb: 0, index: 0, middle: 0, ring: 0, little: 0),
      ),
      throwsStateError,
    );
  });

  test('filters out non-USB ports when looking for an Arduino', () {
    expect(
      ArduinoSerialService.filterArduinoPorts([
        '/dev/cu.wlan-debug',
        '/dev/cu.Bluetooth-Incoming-Port',
        '/dev/cu.usbmodem214301',
        '/dev/cu.usbserial-110',
      ]),
      ['/dev/cu.usbmodem214301', '/dev/cu.usbserial-110'],
    );
  });
}
