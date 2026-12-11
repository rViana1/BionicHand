import 'dart:io';
import 'dart:ui' as ui;

import 'package:flutter/material.dart';
import 'package:flutter/rendering.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:mobile/prototype.dart';

void main() {
  testWidgets(
    'captures static frontend screens in both themes without hardware',
    (tester) async {
      for (final font in {
        'Arial':'/System/Library/Fonts/Supplemental/Arial.ttf',
        'MaterialIcons':'/Users/ricardoviana/develop/flutter/bin/cache/artifacts/material_fonts/MaterialIcons-Regular.otf',
      }.entries) {
        final loader=FontLoader(font.key)..addFont(Future.value(ByteData.sublistView(File(font.value).readAsBytesSync())));
        await loader.load();
      }
      final directory = Directory('build/prototype-captures')
        ..createSync(recursive: true);
      for (final dark in [false, true]) {
        for (var i = 0; i < prototypeScreens.length; i++) {
          final desktop = i == 10;
          tester.view.physicalSize = desktop
              ? const Size(1440, 1000)
              : const Size(430, 1100);
          tester.view.devicePixelRatio = 1;
          final key = GlobalKey();
          await tester.pumpWidget(
            RepaintBoundary(
              key: key,
              child: PrototypeApp(
                key: ValueKey('$i-$dark'),
                screen: i,
                dark: dark,
              ),
            ),
          );
          await tester.pumpAndSettle();
          expect(
            tester.takeException(),
            isNull,
            reason: 'Screen $i, dark=$dark',
          );
          final boundary =
              key.currentContext!.findRenderObject()! as RenderRepaintBoundary;
          await tester.runAsync(() async {
            final image = await boundary.toImage(pixelRatio: 2);
            final bytes = await image.toByteData(format: ui.ImageByteFormat.png);
            File('${directory.path}/screen_${i}_${dark ? 'dark' : 'light'}.png')
                .writeAsBytesSync(bytes!.buffer.asUint8List());
            image.dispose();
          });
        }
      }
      tester.view.resetPhysicalSize();
      tester.view.resetDevicePixelRatio();
    },
  );
}
