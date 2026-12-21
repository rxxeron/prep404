import 'dart:ui' as ui;

import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:prep404/core/animations/prep_shaders.dart';

// Dec 2026: the sign-in background stayed light after switching to dark, because
// light and dark share the primary colour and only that was compared.
void main() {
  testWidgets('the background is painted again when the theme changes',
      (tester) async {
    await tester.runAsync(
        () => ui.FragmentProgram.fromAsset('shaders/aurora_mesh.frag'));
    Future<CustomPainter> painter(ThemeData theme) async {
      await tester.pumpWidget(MaterialApp(
        theme: theme,
        themeAnimationDuration: Duration.zero,
        home: const AuroraShaderBackground(
            animate: false, child: SizedBox.shrink()),
      ));
      await tester.runAsync(
          () => Future<void>.delayed(const Duration(milliseconds: 50)));
      await tester.pump();
      return tester
          .widget<CustomPaint>(find.descendant(
              of: find.byType(AuroraShaderBackground),
              matching: find.byType(CustomPaint)))
          .painter!;
    }

    final light = await painter(ThemeData.light());
    expect('${light.runtimeType}', '_AuroraShaderPainter');
    expect((await painter(ThemeData.light())).shouldRepaint(light), isFalse);
    expect((await painter(ThemeData.dark())).shouldRepaint(light), isTrue);
  });
}
