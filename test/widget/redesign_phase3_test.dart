import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:prep404/core/repositories/v2_redesign_repository.dart';
import 'package:prep404/features/redesign/presentation/screens/profile_settings_redesign_screen.dart';
import 'package:prep404/features/redesign/presentation/screens/onboarding_auth_reminder_screen.dart';
import 'package:prep404/features/redesign/presentation/screens/payment_status_billing_screen.dart';
import 'package:prep404/features/redesign/presentation/screens/redesign_utility_screens.dart';

class _FakeV2RedesignRepository extends V2RedesignRepository {
  bool cancelCalled = false;
  bool deleteCalled = false;
  Completer<void>? pending;
  int? savedMinutes;
  String? savedReminderAt;

  @override
  Future<BillingSummary> fetchBillingSummary() async => const BillingSummary(
        planCode: 'pro_season',
        planName: 'Pro Season',
        isActive: true,
        endsAt: '2026-10-31',
        payments: [
          BillingPaymentRecord(
            id: 'pay-1',
            planCode: 'pro_season',
            provider: 'sslcommerz',
            amountPaisa: 149000,
            status: 'verified',
            createdAt: '2026-04-01',
          ),
        ],
      );

  @override
  Future<bool> cancelSubscription() async {
    cancelCalled = true;
    return true;
  }

  @override
  Future<bool> deleteAccount() async {
    deleteCalled = true;
    await pending?.future;
    return true;
  }

  @override
  Future<bool> updateGoal({
    required int dailyMinutes,
    String? reminderAt,
  }) async {
    savedMinutes = dailyMinutes;
    savedReminderAt = reminderAt;
    return true;
  }
}

void main() {
  testWidgets('P11–P13 PaymentStatusScreen renders confirming, active, and failed states',
      (tester) async {
    await tester.pumpWidget(
      const MaterialApp(
        home: RedesignPaymentStatusScreen(
          status: RedesignPaymentStatus.confirming,
          trxId: 'BKS9A21X90',
        ),
      ),
    );
    await tester.pump(const Duration(milliseconds: 500));
    expect(find.text('Confirming your payment'), findsOneWidget);
    expect(find.text('BKS9A21X90'), findsOneWidget);

    await tester.pumpWidget(
      const MaterialApp(
        home: RedesignPaymentStatusScreen(
          status: RedesignPaymentStatus.active,
        ),
      ),
    );
    await tester.pump(const Duration(milliseconds: 500));
    expect(find.text('Pro Season is on'), findsOneWidget);
    expect(find.text('Start practicing'), findsOneWidget);

    await tester.pumpWidget(
      const MaterialApp(
        home: RedesignPaymentStatusScreen(
          status: RedesignPaymentStatus.failed,
        ),
      ),
    );
    await tester.pump(const Duration(milliseconds: 500));
    expect(find.text('Payment could not be completed'), findsOneWidget);

    await tester.pumpWidget(const SizedBox.shrink());
    await tester.pump(const Duration(milliseconds: 500));
  });

  testWidgets('P14 BillingHistoryScreen displays plan, payment record, and cancels subscription',
      (tester) async {
    final repo = _FakeV2RedesignRepository();
    await tester.pumpWidget(
      MaterialApp(home: RedesignBillingHistoryScreen(repository: repo)),
    );
    await tester.pumpAndSettle();

    expect(find.text('Pro Season'), findsOneWidget);
    expect(find.textContaining('৳1490'), findsOneWidget);
    expect(find.text('Paid'), findsOneWidget);

    await tester.tap(find.text('Cancel subscription'));
    await tester.pumpAndSettle();
    expect(find.text('Cancel subscription?'), findsOneWidget);

    await tester.tap(find.text('Cancel plan'));
    await tester.pumpAndSettle();
    expect(repo.cancelCalled, isTrue);
  });

  testWidgets('A05 StudyReminderScreen saves goal and shows U03 notification pre-prompt',
      (tester) async {
    final repo = _FakeV2RedesignRepository();
    await tester.pumpWidget(
      MaterialApp(home: RedesignStudyReminderScreen(repository: repo)),
    );
    await tester.pump(const Duration(milliseconds: 400));

    await tester.tap(find.text('45 min/day'));
    await tester.pump();
    await tester.ensureVisible(find.text('Save study rhythm'));
    await tester.pump();
    await tester.tap(find.text('Save study rhythm'));
    await tester.pump(const Duration(milliseconds: 500));

    expect(repo.savedMinutes, 45);
    expect(find.text('Never miss your due review cards'), findsOneWidget);

    await tester.pumpWidget(const SizedBox.shrink());
    await tester.pump(const Duration(milliseconds: 500));
  });

  testWidgets('deleting from the profile confirms, leaves the screen and signs out',
      (tester) async {
    var signedOut = 0;
    tester.view.physicalSize = const Size(900, 2400);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.reset);
    await tester.pumpWidget(MaterialApp(
      home: RedesignProfileSettingsScreen(
        repository: _FakeV2RedesignRepository(),
        onSignOut: () => signedOut++,
      ),
    ));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Delete account'));
    await tester.pumpAndSettle();
    await tester.enterText(find.byType(TextField), 'DELETE');
    await tester.pump();
    await tester.tap(find.text('Confirm account deletion'));
    await tester.pumpAndSettle();
    expect(find.byType(RedesignDeleteAccountScreen), findsNothing);
    expect(
        find.text('Your account is scheduled for deletion.'), findsOneWidget);
    expect(signedOut, 1);
  });

  testWidgets('the screen cannot be left while deletion is being requested',
      (tester) async {
    final repo = _FakeV2RedesignRepository()..pending = Completer<void>();
    var signedOut = 0;
    tester.view.physicalSize = const Size(900, 2400);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.reset);
    await tester.pumpWidget(MaterialApp(
      home: RedesignProfileSettingsScreen(
          repository: repo, onSignOut: () => signedOut++),
    ));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Delete account'));
    await tester.pumpAndSettle();
    await tester.enterText(find.byType(TextField), 'DELETE');
    await tester.pump();
    await tester.tap(find.text('Confirm account deletion'));
    await tester.pump();
    await tester.tap(find.text('Keep my account'), warnIfMissed: false);
    await tester.binding.handlePopRoute();
    await tester.pump(const Duration(seconds: 1));
    expect(find.byType(RedesignDeleteAccountScreen), findsOneWidget);
    repo.pending!.complete();
    await tester.pumpAndSettle();
    expect(find.byType(RedesignDeleteAccountScreen), findsNothing);
    expect(signedOut, 1);
  });

  testWidgets('U02 DeleteAccountScreen requires typing DELETE before calling DELETE /api/v2/me',
      (tester) async {
    final repo = _FakeV2RedesignRepository();
    var deleted = false;
    await tester.pumpWidget(
      MaterialApp(
        home: RedesignDeleteAccountScreen(
          repository: repo,
          onDeleted: () => deleted = true,
        ),
      ),
    );
    await tester.pump(const Duration(milliseconds: 400));

    expect(
      find.text(
        'Your account will be scheduled for deletion immediately once you confirm.',
      ),
      findsOneWidget,
    );

    await tester.tap(find.text('Confirm account deletion'));
    await tester.pump();
    expect(repo.deleteCalled, isFalse);

    await tester.enterText(find.byType(TextField), 'DELETE');
    await tester.pump();
    await tester.tap(find.text('Confirm account deletion'));
    await tester.pumpAndSettle();

    expect(repo.deleteCalled, isTrue);
    expect(deleted, isTrue);

    await tester.pumpWidget(const SizedBox.shrink());
    await tester.pump(const Duration(milliseconds: 500));
  });

  testWidgets('U04 LoadErrorView invokes onRetry', (tester) async {
    var retried = false;
    await tester.pumpWidget(
      MaterialApp(
        home: Scaffold(
          body: RedesignLoadErrorView(onRetry: () => retried = true),
        ),
      ),
    );
    await tester.pump(const Duration(milliseconds: 400));
    await tester.tap(find.text('Try again'));
    await tester.pump();
    expect(retried, isTrue);

    await tester.pumpWidget(const SizedBox.shrink());
    await tester.pump(const Duration(milliseconds: 500));
  });
}
