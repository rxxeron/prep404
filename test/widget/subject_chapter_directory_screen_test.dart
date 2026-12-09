import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:prep404/features/question_bank/presentation/screens/subject_chapter_directory_screen.dart';

Widget _wrap(SubjectChaptersLoader loader) => MaterialApp(
      home: SubjectChapterDirectoryScreen(
        subjectTitle: 'Physics',
        subjectSlug: 'physics',
        icon: Icons.science,
        themeColor: Colors.teal,
        chaptersLoader: loader,
      ),
    );

void main() {
  testWidgets('renders chapters and topics with live counts from the API',
      (tester) async {
    String? requested;
    await tester.pumpWidget(_wrap((slug) async {
      requested = slug;
      return {
        'success': true,
        'subject': {'id': 'subj-uuid', 'slug': 'physics', 'name': 'Physics'},
        'chapters': [
          {
            'id': 'ch-1',
            'name': 'Mechanics',
            'questionCount': 42,
            'topics': [
              {'id': 'st-1', 'name': 'Kinematics', 'questionCount': 30},
              {'id': 'st-2', 'name': 'Gravitation', 'questionCount': 0},
            ],
          },
          {'id': 'ch-2', 'name': 'Optics', 'questionCount': 1, 'topics': []},
        ],
      };
    }));
    await tester.pumpAndSettle();

    expect(requested, 'physics');
    expect(find.text('Mechanics'), findsOneWidget);
    expect(find.text('42 Questions'), findsOneWidget);
    expect(find.text('Kinematics'), findsOneWidget);
    expect(find.text('30'), findsOneWidget);
    expect(find.text('Optics'), findsOneWidget);
    expect(find.text('1 Question'), findsOneWidget);
    // No hardcoded/fake chapters.
    expect(find.text('Mechanics & Dynamics'), findsNothing);
  });

  testWidgets('shows empty state when the subject has no chapters',
      (tester) async {
    await tester.pumpWidget(
        _wrap((_) async => {'success': true, 'chapters': <dynamic>[]}));
    await tester.pumpAndSettle();
    expect(find.text('No chapters published yet'), findsOneWidget);
  });

  testWidgets('shows retryable error state when loading fails', (tester) async {
    var calls = 0;
    await tester.pumpWidget(_wrap((_) async {
      calls++;
      return null;
    }));
    await tester.pumpAndSettle();
    expect(find.text('Unable to load chapters'), findsOneWidget);
    await tester.tap(find.text('Try Again'));
    await tester.pumpAndSettle();
    expect(calls, 2);
  });
}
