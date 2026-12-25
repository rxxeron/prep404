import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:prep404/features/ai_mentor/presentation/widgets/batched_hint_sheet.dart';

void main() {
  test('the stars around a hint\'s number are not part of the hint', () {
    expect(
        BatchedHintSheet.parseBatchedHints(
            '**HINT 1:** Look at the verb.\n**HINT 2**: Is **one** of them singular?\nHINT 3: Write it down.'),
        ['Look at the verb.', 'Is **one** of them singular?', 'Write it down.']);
  });

  test('BatchedHintSheet.parseBatchedHints extracts 3 progressive hints from one AI response', () {
    const raw = '''
HINT 1: Identify the conserved quantity before and after collision.
HINT 2: Use m1*v1 + m2*v2 = (m1 + m2)*v.
HINT 3: Substitute the given masses and velocities to solve for v.
''';
    final hints = BatchedHintSheet.parseBatchedHints(raw);
    expect(hints.length, 3);
    expect(hints[0], contains('conserved quantity'));
    expect(hints[1], contains('m1*v1'));
    expect(hints[2], contains('Substitute'));
  });

  testWidgets('BatchedHintSheet reveals preloaded DB hints progressively with 0 AI calls', (tester) async {
    BatchedHintSheet.clearCache();

    await tester.pumpWidget(
      const MaterialApp(
        home: Scaffold(
          body: BatchedHintSheet(
            cacheKey: 'q_test_1',
            questionStem: 'What is the SI unit of force?',
            preloadedHints: [
              'Recall Newton second law F = ma.',
              'Combine kg and m/s^2 into the named SI unit.',
            ],
          ),
        ),
      ),
    );
    await tester.pumpAndSettle();

    expect(find.text('HINT 1 OF 2'), findsOneWidget);
    expect(find.text('Recall Newton second law F = ma.'), findsOneWidget);
    expect(find.text('HINT 2 OF 2'), findsNothing);

    await tester.tap(find.text('Next hint (2/2)'));
    await tester.pumpAndSettle();

    expect(find.text('HINT 2 OF 2'), findsOneWidget);
    expect(find.textContaining('Combine kg and', findRichText: true), findsWidgets);
    expect(find.textContaining('^', findRichText: true), findsNothing);
    expect(find.text('Got it'), findsOneWidget);
  });
}
