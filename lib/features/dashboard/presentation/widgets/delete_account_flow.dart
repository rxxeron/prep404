import 'package:flutter/material.dart';

import '../../../../core/theme/app_theme.dart';
import '../../../../core/widgets/page_width.dart';

/// Reasons accepted by auth-service `DELETE /api/v1/user/account`.
const deleteAccountReasons = <(String, String, String)>[
  ('no_longer_needed', 'I don’t need it any more', 'আর দরকার নেই'),
  ('privacy_concerns', 'Privacy concerns', 'প্রাইভেসি নিয়ে চিন্তা'),
  ('technical_issues', 'Something isn’t working', 'কিছু ঠিকমতো কাজ করছে না'),
  ('switching_service', 'Switching to another app', 'অন্য অ্যাপে যাচ্ছি'),
  ('other', 'Other', 'অন্য কারণ'),
];

/// The word a learner must type to confirm. Accepts the English or Bangla word.
bool isDeleteConfirmation(String input) {
  final v = input.trim().toUpperCase();
  return v == 'DELETE' || v == 'মুছুন';
}

enum _Step { review, confirm, deleting, failed }

/// Full-screen, three-step account deletion:
/// 1. What will be deleted / kept.
/// 2. Optional reason + type DELETE to confirm.
/// 3. Deleting… → closes and shows a confirmation, or shows the error with Retry.
///
/// [onConfirm] must throw on failure so the learner sees what went wrong.
class DeleteAccountDialog extends StatefulWidget {
  final AppColors colors;
  final Future<void> Function(String reason) onConfirm;

  const DeleteAccountDialog({super.key, required this.colors, required this.onConfirm});

  @override
  State<DeleteAccountDialog> createState() => _DeleteAccountDialogState();
}

class _DeleteAccountDialogState extends State<DeleteAccountDialog> {
  static const _danger = Color(0xFFDC2626);
  _Step _step = _Step.review;
  String? _reason;
  String? _error;
  final _confirmCtrl = TextEditingController();

  @override
  void dispose() {
    _confirmCtrl.dispose();
    super.dispose();
  }

  bool get _bn => Localizations.localeOf(context).languageCode == 'bn';
  String _t(String en, String bn) => _bn ? bn : en;

  Future<void> _delete() async {
    final messenger = ScaffoldMessenger.maybeOf(context);
    final doneText = _t('Your account is deleted and you are signed out.',
        'তোমার অ্যাকাউন্ট মুছে ফেলার জন্য নির্ধারিত হয়েছে এবং তুমি সাইন আউট হয়েছ।');
    setState(() {
      _step = _Step.deleting;
      _error = null;
    });
    try {
      await widget.onConfirm(_reason ?? 'prefer_not_to_say');
      messenger?.showSnackBar(SnackBar(content: Text(doneText)));
      if (mounted && Navigator.of(context).canPop()) Navigator.of(context).pop();
    } catch (e) {
      if (!mounted) return;
      setState(() {
        _step = _Step.failed;
        _error = e.toString().replaceFirst('Bad state: ', '');
      });
    }
  }

  @override
  Widget build(BuildContext context) {
    final c = widget.colors;
    final busy = _step == _Step.deleting;
    return PopScope(
      canPop: !busy,
      child: Dialog.fullscreen(
        backgroundColor: c.background,
        child: Scaffold(
          backgroundColor: c.background,
          appBar: AppBar(
            backgroundColor: c.background,
            elevation: 0,
            leading: busy
                ? const SizedBox.shrink()
                : IconButton(
                    tooltip: _t('Close', 'বন্ধ করো'),
                    icon: Icon(_step == _Step.confirm ? Icons.arrow_back : Icons.close, color: c.textPrimary),
                    onPressed: () => _step == _Step.confirm ? setState(() => _step = _Step.review) : Navigator.of(context).pop(),
                  ),
            title: Text(_t('Delete account', 'অ্যাকাউন্ট মুছে ফেলো'),
                style: TextStyle(color: c.textPrimary, fontWeight: FontWeight.w800, fontSize: 18)),
            bottom: PreferredSize(
              preferredSize: const Size.fromHeight(4),
              child: LinearProgressIndicator(
                value: switch (_step) { _Step.review => 1 / 3, _Step.confirm => 2 / 3, _ => busy ? null : 1.0 },
                minHeight: 4,
                backgroundColor: c.border,
                color: _danger,
              ),
            ),
          ),
          body: PageWidth(child: SafeArea(
            child: AnimatedSwitcher(
              duration: const Duration(milliseconds: 200),
              child: switch (_step) {
                _Step.review => _review(c),
                _Step.confirm => _confirm(c),
                _Step.deleting => _deleting(c),
                _Step.failed => _failed(c),
              },
            ),
          )),
        ),
      ),
    );
  }

  Widget _review(AppColors c) {
    Widget row(IconData icon, Color color, String text) => Padding(
          padding: const EdgeInsets.only(bottom: 10),
          child: Row(crossAxisAlignment: CrossAxisAlignment.start, children: [
            Icon(icon, size: 20, color: color),
            const SizedBox(width: 10),
            Expanded(child: Text(text, style: TextStyle(color: c.textPrimary, height: 1.4))),
          ]),
        );
    return ListView(key: const ValueKey('review'), padding: const EdgeInsets.all(20), children: [
      Text(_t('Before you go', 'যাওয়ার আগে জেনে নাও'),
          style: TextStyle(fontSize: 24, fontWeight: FontWeight.w800, color: c.textPrimary)),
      const SizedBox(height: 6),
      Text(_t('Deleting is permanent. We can’t restore your account afterwards.', 'মুছে ফেলা স্থায়ী। পরে অ্যাকাউন্ট ফিরিয়ে আনা যাবে না।'),
          style: TextStyle(color: c.textSecondary, height: 1.4)),
      const SizedBox(height: 20),
      _card(c, _t('Deleted right away', 'সঙ্গে সঙ্গে মুছে যাবে'), [
        row(Icons.close_rounded, _danger, _t('Your profile, sign-in and target universities', 'তোমার প্রোফাইল, লগইন ও লক্ষ্য বিশ্ববিদ্যালয়')),
        row(Icons.close_rounded, _danger, _t('Practice history, opened hints and Mistake Vault', 'প্র্যাকটিস, দেখা হিন্ট ও মিস্টেক ভল্ট')),
        row(Icons.close_rounded, _danger, _t('AI tutor chats, mentor questions, study circles and battle rating', 'এআই টিউটর চ্যাট, মেন্টর প্রশ্ন, স্টাডি সার্কেল ও ব্যাটল রেটিং')),
        row(Icons.close_rounded, _danger, _t('Your plan and any time left on it', 'তোমার প্ল্যান ও বাকি সময়')),
      ]),
      const SizedBox(height: 12),
      _card(c, _t('What we keep', 'যা রাখা হবে'), [
        row(Icons.leaderboard_outlined, c.textSecondary, _t('Your exam results, without your name, so the ranks of others stay right', 'তোমার পরীক্ষার ফল, নাম ছাড়া, যাতে অন্যদের র‍্যাঙ্ক ঠিক থাকে')),
        row(Icons.receipt_long_outlined, c.textSecondary, _t('Records of your payments, for the accounts', 'পেমেন্টের রেকর্ড, হিসাবের জন্য')),
        row(Icons.verified_user_outlined, c.textSecondary, _t('A one-line record that an account was deleted, with no personal details', 'একটি অ্যাকাউন্ট মুছে ফেলা হয়েছে, এই রেকর্ড (কোনো ব্যক্তিগত তথ্য ছাড়া)')),
      ]),
      const SizedBox(height: 12),
      Text(_t('Need a payment receipt? Open it from Profile → Plan & Subscription before you delete.', 'পেমেন্ট রসিদ দরকার? মুছে ফেলার আগে প্রোফাইল → Plan & Subscription থেকে দেখে নাও।'),
          style: TextStyle(color: c.textSecondary, fontSize: 13.5, height: 1.4)),
      const SizedBox(height: 8),
      Text(_t('Just need a break? You can sign out instead and come back any time.', 'শুধু বিরতি দরকার? সাইন আউট করো, যখন খুশি ফিরে এসো।'),
          style: TextStyle(color: c.textSecondary, fontSize: 13.5, height: 1.4)),
      const SizedBox(height: 24),
      FilledButton(
        style: FilledButton.styleFrom(backgroundColor: _danger, foregroundColor: Colors.white, minimumSize: const Size.fromHeight(52)),
        onPressed: () => setState(() => _step = _Step.confirm),
        child: Text(_t('Continue', 'পরের ধাপ'), style: const TextStyle(fontWeight: FontWeight.w800)),
      ),
      const SizedBox(height: 8),
      TextButton(
        style: TextButton.styleFrom(minimumSize: const Size.fromHeight(48)),
        onPressed: () => Navigator.of(context).pop(),
        child: Text(_t('Keep my account', 'অ্যাকাউন্ট রেখে দাও'), style: TextStyle(color: c.textPrimary, fontWeight: FontWeight.w700)),
      ),
    ]);
  }

  Widget _confirm(AppColors c) {
    final ok = isDeleteConfirmation(_confirmCtrl.text);
    return ListView(key: const ValueKey('confirm'), padding: const EdgeInsets.all(20), children: [
      Text(_t('Why are you leaving?', 'কেন চলে যাচ্ছ?'), style: TextStyle(fontSize: 20, fontWeight: FontWeight.w800, color: c.textPrimary)),
      const SizedBox(height: 4),
      Text(_t('Optional. It helps us improve.', 'ঐচ্ছিক। এটা আমাদের উন্নতিতে সাহায্য করে।'), style: TextStyle(color: c.textSecondary)),
      const SizedBox(height: 12),
      Wrap(spacing: 8, runSpacing: 8, children: [
        for (final r in deleteAccountReasons)
          ChoiceChip(
            label: Text(_bn ? r.$3 : r.$2),
            selected: _reason == r.$1,
            onSelected: (s) => setState(() => _reason = s ? r.$1 : null),
            materialTapTargetSize: MaterialTapTargetSize.padded,
          ),
      ]),
      const SizedBox(height: 28),
      Text(_t('Type DELETE to confirm', 'নিশ্চিত করতে DELETE লেখো'),
          style: TextStyle(fontSize: 16, fontWeight: FontWeight.w800, color: c.textPrimary)),
      const SizedBox(height: 8),
      TextField(
        key: const Key('delete-confirm-field'),
        controller: _confirmCtrl,
        autocorrect: false,
        textCapitalization: TextCapitalization.characters,
        onChanged: (_) => setState(() {}),
        decoration: InputDecoration(
          hintText: 'DELETE',
          border: OutlineInputBorder(borderRadius: BorderRadius.circular(12)),
          focusedBorder: OutlineInputBorder(borderRadius: BorderRadius.circular(12), borderSide: const BorderSide(color: _danger, width: 2)),
        ),
      ),
      const SizedBox(height: 24),
      FilledButton(
        key: const Key('delete-confirm-button'),
        style: FilledButton.styleFrom(backgroundColor: _danger, foregroundColor: Colors.white, minimumSize: const Size.fromHeight(52)),
        onPressed: ok ? _delete : null,
        child: Text(_t('Delete my account permanently', 'স্থায়ীভাবে অ্যাকাউন্ট মুছে ফেলো'), style: const TextStyle(fontWeight: FontWeight.w800)),
      ),
      const SizedBox(height: 8),
      TextButton(
        style: TextButton.styleFrom(minimumSize: const Size.fromHeight(48)),
        onPressed: () => Navigator.of(context).pop(),
        child: Text(_t('Keep my account', 'অ্যাকাউন্ট রেখে দাও'), style: TextStyle(color: c.textPrimary, fontWeight: FontWeight.w700)),
      ),
    ]);
  }

  Widget _deleting(AppColors c) => Center(
        key: const ValueKey('deleting'),
        child: Column(mainAxisSize: MainAxisSize.min, children: [
          const CircularProgressIndicator(color: _danger),
          const SizedBox(height: 16),
          Text(_t('Deleting your account…', 'অ্যাকাউন্ট মুছে ফেলা হচ্ছে…'), style: TextStyle(color: c.textPrimary, fontWeight: FontWeight.w700)),
          const SizedBox(height: 4),
          Text(_t('Please keep the app open.', 'অ্যাপটি খোলা রাখো।'), style: TextStyle(color: c.textSecondary)),
        ]),
      );

  Widget _failed(AppColors c) => ListView(key: const ValueKey('failed'), padding: const EdgeInsets.all(20), children: [
        const SizedBox(height: 24),
        const Icon(Icons.error_outline_rounded, size: 48, color: _danger),
        const SizedBox(height: 12),
        Text(_t('Could not confirm account deletion', 'অ্যাকাউন্ট মুছে ফেলা নিশ্চিত করা যায়নি'),
            textAlign: TextAlign.center, style: TextStyle(fontSize: 20, fontWeight: FontWeight.w800, color: c.textPrimary)),
        const SizedBox(height: 8),
        Text(_error ?? '', textAlign: TextAlign.center, style: TextStyle(color: c.textSecondary, height: 1.4)),
        const SizedBox(height: 4),
        Text(_t('Check your connection and try again, or email support@prep404.app if you need confirmation.',
                'ইন্টারনেট দেখে আবার চেষ্টা করো, অথবা নিশ্চিত হতে support@prep404.app-এ ইমেইল করো।'),
            textAlign: TextAlign.center, style: TextStyle(color: c.textSecondary, fontSize: 13.5, height: 1.4)),
        const SizedBox(height: 24),
        FilledButton(
          style: FilledButton.styleFrom(backgroundColor: _danger, foregroundColor: Colors.white, minimumSize: const Size.fromHeight(52)),
          onPressed: _delete,
          child: Text(_t('Try again', 'আবার চেষ্টা করো'), style: const TextStyle(fontWeight: FontWeight.w800)),
        ),
        TextButton(
          style: TextButton.styleFrom(minimumSize: const Size.fromHeight(48)),
          onPressed: () => Navigator.of(context).pop(),
          child: Text(_t('Close', 'বন্ধ করো'), style: TextStyle(color: c.textPrimary, fontWeight: FontWeight.w700)),
        ),
      ]);

  Widget _card(AppColors c, String title, List<Widget> rows) => Container(
        padding: const EdgeInsets.all(16),
        decoration: BoxDecoration(color: c.surface, borderRadius: BorderRadius.circular(16), border: Border.all(color: c.border)),
        child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
          Text(title, style: TextStyle(fontWeight: FontWeight.w800, color: c.textPrimary)),
          const SizedBox(height: 12),
          ...rows,
        ]),
      );
}
