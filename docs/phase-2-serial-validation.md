# Phase 2: Arduino serial validation

Date: 2026-11-20

## Objective

Validate that the macOS bridge can detect and connect to the Arduino Uno through USB, before enabling any servo movement.

## Result

- The Arduino was detected after replacing the USB adapter.
- The bridge listed `/dev/cu.usbmodem11401` as an Arduino USB port.
- The bridge connected to that port at `9600` baud.
- No servo command was sent during this validation; the hand remained disconnected.

## Decision

The bridge discovers the Arduino port dynamically. The macOS-assigned suffix may change after reconnecting the device, so it is not stored in the source code.

## Next validation

Read the Arduino startup message through the bridge and add an acknowledgement protocol before enabling movement commands.
