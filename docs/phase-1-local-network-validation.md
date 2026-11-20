# Phase 1: Local network validation

Date: 2026-11-20

## Objective

Validate the first communication path between the iPhone application and the macOS bridge application before connecting the Arduino.

## Result

- The macOS bridge application started successfully in debug mode and listened on port `4040`.
- The iPhone application connected to the Mac through the home Wi-Fi network.
- The iPhone received a successful `pong` response after sending a `ping` request.

## Decision

The project uses the local Wi-Fi network for communication between the iPhone and the Mac. The connection between the Mac and the Arduino remains USB.

## Next validation

Confirm that the application reports a failed connection when the bridge is unavailable, then connect the Arduino to the Mac and validate serial communication.
