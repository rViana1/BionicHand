# Arduino serial bridge

The macOS bridge now detects serial ports, opens a selected port at `9600` baud, and is ready to send the existing five-angle Arduino protocol.

## Safety boundary

- The bridge rejects values outside the firmware limits: thumb `0–85°`; other fingers `0–180°`.
- This stage has no movement control in the interface and therefore sends no servo command during a connection test.
- Closing the bridge closes and releases the selected serial port.

## Manual validation

1. Connect the Arduino Uno to the Mac by USB. The hand may remain disconnected.
2. Stop the previous bridge run and launch the `bridge` macOS target again from Xcode.
3. Select **Find Arduino port**. Choose the port beginning with `/dev/cu.usbmodem`.
4. Select **Connect Arduino**.
5. Confirm that the screen reports the selected port at `9600` baud.

The port suffix is assigned by macOS and can change after reconnecting the Arduino; it is never stored in the source code.
