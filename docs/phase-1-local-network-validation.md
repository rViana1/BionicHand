# Phase 1: Local network validation

Date: 2026-11-20

## Objective

Validate the first communication path between the iPhone application and the macOS bridge application before connecting the Arduino.

## Result

- The macOS bridge application started successfully in debug mode and listened on port `4040`.
- The iPhone application connected to the Mac through the home Wi-Fi network.
- The iPhone received a successful `pong` response after sending a `ping` request.

## Decision

The project uses an IP network for communication between the iPhone and the
Mac. This can be the local Wi-Fi network or the network created by USB
tethering. The connection between the Mac and the Arduino remains USB.

## Current connection contract

1. Start the Mac bridge and select **Iniciar ponte**.
2. On the iPhone, open **Mais** and enter the Mac IP address shown for the
   active network.
3. Select **Ligar à ponte**. The iPhone sends `hello` and is only considered
   connected after the Mac replies with `hello_ack`.
4. The iPhone then sends a `ping` every second. The Mac considers it
   disconnected after three seconds without activity or immediately when the
   WebSocket closes.

## Wi-Fi validation

- Connect the iPhone and Mac to the same local Wi-Fi network.
- Use the Wi-Fi address of the Mac in the iPhone configuration.
- Confirm that the Mac dashboard changes to `Ligado · <address>` and logs the
  connection event.

## USB tethering validation

- Connect the iPhone to the Mac using a data cable and enable Personal Hotspot
  with the USB connection available.
- Use the IP address assigned to the Mac for the tethered network in the
  iPhone configuration.
- Repeat the same confirmation. USB tethering is used as a network transport;
  it is not direct USB access to the iPhone application.

## Next validation

Confirm the same connection flow with the Arduino connected to the Mac, then
validate serial communication and safe command confirmation.
