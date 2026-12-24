import 'package:flutter/gestures.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:prep404/core/widgets/page_width.dart';

void main() {
  Future<void> show(WidgetTester tester, Size size, {Widget? child}) async {
    tester.view.physicalSize = size;
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.reset);
    await tester.pumpWidget(MaterialApp(
      home: Scaffold(
        body: PageWidth(
          child: child ??
              ListView(children: [
                for (var i = 0; i < 60; i++)
                  SizedBox(height: 50, child: Text('Row $i')),
              ]),
        ),
      ),
    ));
  }

  for (final (width, left, wide) in [
    (320.0, 0.0, 320.0),
    (390.0, 0.0, 390.0),
    (768.0, 4.0, 760.0),
    (1536.0, 388.0, 760.0),
  ]) {
    testWidgets('at ${width.toInt()} px', (tester) async {
      await show(tester, Size(width, 800));
      final list = tester.getRect(find.byType(ListView));
      expect((list.left, list.width, list.height), (left, wide, 800.0));
    });
  }

  testWidgets('the wheel scrolls over the empty sides too, once',
      (tester) async {
    await show(tester, const Size(1536, 800));
    final mouse = TestPointer(1, PointerDeviceKind.mouse);
    double at() =>
        tester.state<ScrollableState>(find.byType(Scrollable)).position.pixels;
    await tester.sendEventToBinding(mouse.hover(const Offset(50, 400)));
    await tester.sendEventToBinding(mouse.scroll(const Offset(0, 120)));
    await tester.pumpAndSettle();
    expect(at(), 120);
    await tester.sendEventToBinding(mouse.hover(const Offset(768, 400)));
    await tester.sendEventToBinding(mouse.scroll(const Offset(0, 100)));
    await tester.pumpAndSettle();
    expect(at(), 220);
  });

  testWidgets('a page keeps what was typed when the window changes size',
      (tester) async {
    await show(tester, const Size(1536, 800), child: const TextField());
    await tester.enterText(find.byType(TextField), 'hello');
    tester.view.physicalSize = const Size(390, 800);
    await tester.pump();
    expect(find.text('hello'), findsOneWidget);
  });
}
