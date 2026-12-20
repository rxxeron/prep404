import 'dart:io';

import 'package:flutter/material.dart';
import 'package:flutter/rendering.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:prep404/core/models/university_target.dart';
import 'package:prep404/core/models/user_profile.dart';
import 'package:prep404/core/repositories/app_bootstrap_repository.dart';
import 'package:prep404/core/widgets/university_logo.dart';
import 'package:prep404/features/dashboard/presentation/screens/learner_support_screen.dart';
import 'package:prep404/features/dashboard/presentation/screens/profile_settings_screen.dart';
import 'package:prep404/features/onboarding/presentation/screens/onboarding_flow_screen.dart';
import 'package:prep404/features/question_bank/presentation/screens/question_bank_screen.dart';

void useWindow(WidgetTester tester, Size size) {
  tester.view.physicalSize = size;
  tester.view.devicePixelRatio = 1.0;
  addTearDown(tester.view.reset);
}

Future<void> openBank(WidgetTester tester) async {
  AppBootstrapRepository().cacheFallbackUniversities([
    {
      'id': '1',
      'code': 'BRACU',
      'short_name': 'BRACU',
      'full_name': 'BRAC University'
    },
    {
      'id': '2',
      'code': 'NSU',
      'short_name': 'NSU',
      'full_name': 'North South University'
    },
    {
      'id': '3',
      'code': 'BUET',
      'short_name': 'BUET',
      'full_name': 'Engineering University'
    },
  ]);
  await tester.pumpWidget(const MaterialApp(home: QuestionBankScreen()));
  for (var i = 0;
      i < 20 && find.byType(UniversityLogo).evaluate().isEmpty;
      i++) {
    await tester.pump(const Duration(seconds: 1));
  }
  await tester.pump(const Duration(seconds: 1));
  expect(find.byType(UniversityLogo), findsNWidgets(3));
}

void main() {
  // The default test font draws every letter as a wide square, so text widths
  // mean nothing. Use the Roboto that ships with Flutter.
  setUpAll(() async {
    final fonts =
        '${Platform.environment['FLUTTER_ROOT']}/bin/cache/artifacts/material_fonts';
    final loader = FontLoader('Roboto');
    for (final weight in ['Regular', 'Medium', 'Bold', 'Black']) {
      final bytes = File('$fonts/Roboto-$weight.ttf').readAsBytesSync();
      loader.addFont(Future.value(ByteData.sublistView(bytes)));
    }
    await loader.load();
  });

  testWidgets('a Bangla name finds the university, and × empties the box',
      (tester) async {
    useWindow(tester, const Size(400, 900));
    await openBank(tester);

    await tester.enterText(find.byType(TextField), 'ব্র্যাক');
    await tester.pump(const Duration(seconds: 1));
    expect(find.byType(UniversityLogo), findsOneWidget);
    expect(find.text('BRACU'), findsOneWidget);

    // য় typed as one character, while the names use the two-part form.
    await tester.enterText(
        find.byType(TextField), 'বুয়েট'.replaceAll('\u09AF\u09BC', '\u09DF'));
    await tester.pump(const Duration(seconds: 1));
    expect(find.byType(UniversityLogo), findsOneWidget);
    expect(find.text('BUET'), findsWidgets); // title and drawn logo
    expect(find.text('BRACU'), findsNothing);

    await tester.enterText(find.byType(TextField), 'brac');
    await tester.pump(const Duration(seconds: 1));
    expect(find.text('BRACU'), findsOneWidget);

    await tester.tap(find.byIcon(Icons.close_rounded));
    await tester.pump(const Duration(seconds: 1));
    expect(
        tester.widget<TextField>(find.byType(TextField)).controller?.text, '');
    expect(find.byType(UniversityLogo), findsNWidgets(3));
  });

  for (final (width, columns) in [(360.0, 2), (1080.0, 4)]) {
    testWidgets('question bank shows $columns columns at $width wide',
        (tester) async {
      useWindow(tester, Size(width, 900));
      await openBank(tester);
      final grid = tester.widget<GridView>(find.byType(GridView));
      final delegate =
          grid.gridDelegate as SliverGridDelegateWithFixedCrossAxisCount;
      expect(delegate.crossAxisCount, columns);
      expect(delegate.mainAxisExtent, lessThan(200));

      tester.platformDispatcher.textScaleFactorTestValue = 1.5;
      addTearDown(tester.platformDispatcher.clearTextScaleFactorTestValue);
      await tester.pump();
      expect(tester.takeException(), isNull);
    });
  }

  testWidgets('Profile and Support keep a readable width on a desktop',
      (tester) async {
    useWindow(tester, const Size(1366, 900));
    await tester.pumpWidget(MaterialApp(
      home: ProfileSettingsScreen(
        profile: UserProfile(
          id: 'usr_test_101',
          name: 'Admission Candidate',
          phone: '01711223344',
          medium: StudentMedium.bangla,
          academicBatch: "HSC '25",
          institutionName: 'Notre Dame College',
          targetSelections: {
            'nsu': ['seps_cse'],
          },
        ),
        onLogOut: () {},
      ),
    ));
    await tester.pump(const Duration(seconds: 1));
    final tile = find.text('Account Info');
    expect(tester.getTopLeft(tile).dx, greaterThan(300));

    await tester.pumpWidget(
        const ProviderScope(child: MaterialApp(home: LearnerSupportScreen())));
    await tester.pump(const Duration(seconds: 1));
    expect(
        tester.getSize(find.byType(Card).first).width, lessThanOrEqualTo(760));
  });

  testWidgets('every onboarding step name is readable in full on a phone',
      (tester) async {
    useWindow(tester, const Size(360, 800));
    await tester.pumpWidget(
        MaterialApp(home: OnboardingFlowScreen(onCompleted: (_) {})));
    await tester.pump(const Duration(milliseconds: 400));
    for (final start in ['1. ', '2. ', '3. ']) {
      final label = find.byWidgetPredicate(
          (w) => w is Text && (w.data ?? '').startsWith(start));
      expect(label, findsOneWidget);
      expect(
          tester
              .renderObject<RenderParagraph>(
                  find.descendant(of: label, matching: find.byType(RichText)))
              .didExceedMaxLines,
          isFalse,
          reason: start);
    }
  });
}
