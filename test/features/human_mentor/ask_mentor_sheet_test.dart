import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:prep404/core/localization/app_strings.dart';
import 'package:prep404/features/human_mentor/presentation/screens/ask_mentor_sheet.dart';

void main() {
  const s = AppStrings();

  test('validators', () {
    expect(validateMentorSubject('ab', s), s.mentorSubjectTooShort);
    expect(validateMentorSubject('Calculus', s), isNull);
    expect(validateMentorMessage('short', s), s.mentorMessageTooShort);
    expect(validateMentorMessage('whatsapp me 01712345678 please', s), s.mentorHasContact);
    expect(validateMentorMessage('I am stuck on the second step', s), isNull);
  });

  testWidgets('sheet blocks sending invalid input', (tester) async {
    await tester.pumpWidget(const MaterialApp(home: Scaffold(body: AskMentorSheet())));
    await tester.enterText(find.byKey(const Key('mentor_subject')), 'Ca');
    await tester.enterText(find.byKey(const Key('mentor_message')), 'email me at a@b.com about this');
    await tester.tap(find.byKey(const Key('mentor_send')));
    await tester.pump();
    expect(find.text(s.mentorSubjectTooShort), findsOneWidget);
    expect(find.text(s.mentorHasContact), findsOneWidget);
  });
}
