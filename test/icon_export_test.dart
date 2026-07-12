import 'dart:io';
import 'dart:ui' as ui;
import 'package:flutter/material.dart';
import 'package:flutter/rendering.dart';
import 'package:flutter_test/flutter_test.dart';

// Direct import — avoids needing the full app bootstrap
import 'package:flow_app/shared/widgets/flow_logo.dart';

void main() {
  testWidgets('export AbodeLogo as PNG', (tester) async {
    final key = GlobalKey();

    await tester.pumpWidget(
      MaterialApp(
        home: Scaffold(
          backgroundColor: Colors.transparent,
          body: Center(
            child: RepaintBoundary(
              key: key,
              child: const AbodeLogo(size: 1024),
            ),
          ),
        ),
      ),
    );
    await tester.pump();

    final boundary =
        key.currentContext!.findRenderObject()! as RenderRepaintBoundary;
    final image = await boundary.toImage(pixelRatio: 1.0);
    final byteData =
        await image.toByteData(format: ui.ImageByteFormat.png);

    final bytes = byteData!.buffer.asUint8List();
    File('/tmp/abode_logo_export.png').writeAsBytesSync(bytes);
    // ignore: avoid_print
    print('Exported ${bytes.length} bytes → /tmp/abode_logo_export.png');
  });
}
