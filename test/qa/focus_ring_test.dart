import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:prep404/core/widgets/keyboard_focus_ring.dart';

void main() {
  Rect? ring(WidgetTester tester) => tester
      .widgetList<CustomPaint>(find.byType(CustomPaint))
      .map((p) => p.foregroundPainter)
      .whereType<FocusRingPainter>()
      .single
      .rect
      .value;

  testWidgets('ring follows Tab, scrolling and the mouse', (tester) async {
    final scroll = ScrollController();
    final text = FocusNode();
    addTearDown(scroll.dispose);
    addTearDown(text.dispose);
    await tester.pumpWidget(MaterialApp(
      builder: (_, child) => KeyboardFocusRing(child: child!),
      home: Scaffold(
        body: ListView(controller: scroll, children: [
          InkWell(
            onTap: () {},
            child: Container(
                key: const Key('a'), height: 80, color: Colors.purple),
          ),
          TextField(focusNode: text),
          const SizedBox(height: 2000),
        ]),
      ),
    ));
    expect(ring(tester), isNull);

    await tester.sendKeyEvent(LogicalKeyboardKey.tab);
    await tester.pumpAndSettle();
    expect(ring(tester), tester.getRect(find.byKey(const Key('a'))));

    scroll.jumpTo(30);
    await tester.pumpAndSettle();
    expect(ring(tester)!.top, -30);

    text.requestFocus();
    await tester.pumpAndSettle();
    expect(ring(tester), isNull);

    await tester.sendKeyEvent(LogicalKeyboardKey.tab);
    await tester.pumpAndSettle();
    await tester.tapAt(const Offset(400, 400));
    await tester.pumpAndSettle();
    expect(ring(tester), isNull);
  });
}
