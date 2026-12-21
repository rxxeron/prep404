import 'package:flutter/material.dart';
import 'package:flutter_animate/flutter_animate.dart';

import '../../../../core/repositories/v2_redesign_repository.dart';
import '../../../../core/theme/redesign_tokens.dart';
import '../../../../core/widgets/prep404_logo.dart';
import '../../../../core/widgets/redesign_components.dart';

/// Figma A02 (Phone OTP) + A05 (Study reminder & goal) + U03 (Notification pre-prompt).
class RedesignPhoneOtpScreen extends StatefulWidget {
  final Future<bool> Function(String phone)? onSendOtp;
  final Future<bool> Function(String phone, String code)? onVerifyOtp;
  final VoidCallback? onSuccess;

  const RedesignPhoneOtpScreen({
    super.key,
    this.onSendOtp,
    this.onVerifyOtp,
    this.onSuccess,
  });

  @override
  State<RedesignPhoneOtpScreen> createState() => _RedesignPhoneOtpScreenState();
}

class _RedesignPhoneOtpScreenState extends State<RedesignPhoneOtpScreen> {
  final _phoneController = TextEditingController();
  final _otpController = TextEditingController();
  bool _otpSent = false;
  bool _submitting = false;
  String? _error;

  @override
  void dispose() {
    _phoneController.dispose();
    _otpController.dispose();
    super.dispose();
  }

  Future<void> _sendCode() async {
    final raw = _phoneController.text.replaceAll(RegExp(r'\D'), '');
    if (raw.length < 10) {
      setState(() => _error = 'Enter a valid Bangladesh mobile number.');
      return;
    }
    setState(() {
      _submitting = true;
      _error = null;
    });
    final ok = await (widget.onSendOtp?.call('+880$raw') ?? Future.value(false));
    if (!mounted) return;
    setState(() {
      _submitting = false;
      if (ok) {
        _otpSent = true;
      } else {
        _error = 'Could not send OTP right now. Check your number and try again.';
      }
    });
  }

  Future<void> _verifyCode() async {
    final code = _otpController.text.trim();
    if (code.length < 6) {
      setState(() => _error = 'Enter the 6-digit code sent by SMS.');
      return;
    }
    setState(() {
      _submitting = true;
      _error = null;
    });
    final phone = '+880${_phoneController.text.replaceAll(RegExp(r'\D'), '')}';
    final ok = await (widget.onVerifyOtp?.call(phone, code) ?? Future.value(false));
    if (!mounted) return;
    setState(() => _submitting = false);
    if (ok) {
      widget.onSuccess?.call();
    } else {
      setState(() => _error = 'That code did not match. Please check your SMS.');
    }
  }

  @override
  Widget build(BuildContext context) {
    final c = RedesignColors.of(context);
    return Scaffold(
      backgroundColor: c.bgPage,
      appBar: AppBar(
        backgroundColor: c.bgPage,
        elevation: 0,
        title: const Prep404Logo(height: 26),
      ),
      body: SafeArea(
        child: SingleChildScrollView(
          padding: const EdgeInsets.all(RedesignSpacing.s24),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              Text(
                _otpSent ? 'Enter the 6-digit code' : 'Continue with phone',
                style: RedesignTypography.displayH2(c.textPrimary),
              ),
              const SizedBox(height: RedesignSpacing.s8),
              Text(
                _otpSent
                    ? 'We sent an SMS code to +880 ${_phoneController.text.trim()}.'
                    : 'Your progress, streak, and Pro Season plan stay linked to your mobile number.',
                style: RedesignTypography.bodyRegular(c.textSecondary),
              ),
              const SizedBox(height: RedesignSpacing.s24),
              if (!_otpSent)
                TextField(
                  controller: _phoneController,
                  keyboardType: TextInputType.phone,
                  style: RedesignTypography.bodyRegular(c.textPrimary),
                  decoration: InputDecoration(
                    labelText: 'Mobile number',
                    prefixText: '+880 ',
                    hintText: '17XXXXXXXX',
                    filled: true,
                    fillColor: c.bgSubtle,
                    border: OutlineInputBorder(
                      borderRadius: BorderRadius.circular(RedesignRadii.md),
                      borderSide: BorderSide(color: c.borderDefault),
                    ),
                  ),
                )
              else
                TextField(
                  controller: _otpController,
                  keyboardType: TextInputType.number,
                  maxLength: 6,
                  style: RedesignTypography.displayH3(c.textPrimary),
                  decoration: InputDecoration(
                    labelText: 'SMS verification code',
                    hintText: '123456',
                    filled: true,
                    fillColor: c.bgSubtle,
                    border: OutlineInputBorder(
                      borderRadius: BorderRadius.circular(RedesignRadii.md),
                      borderSide: BorderSide(color: c.borderDefault),
                    ),
                  ),
                ),
              if (_error != null) ...[
                const SizedBox(height: RedesignSpacing.s12),
                RedesignBanner(
                  message: _error!,
                  tone: RedesignBannerTone.warning,
                ),
              ],
              const SizedBox(height: RedesignSpacing.s24),
              RedesignButton(
                label: _otpSent ? 'Verify & continue' : 'Send SMS code',
                loadingLabel: _otpSent ? 'Verifying…' : 'Sending…',
                isLoading: _submitting,
                onPressed: _otpSent ? _verifyCode : _sendCode,
              ),
              if (_otpSent) ...[
                const SizedBox(height: RedesignSpacing.s12),
                RedesignButton(
                  label: 'Change phone number',
                  variant: RedesignButtonVariant.ghost,
                  onPressed: () => setState(() {
                    _otpSent = false;
                    _error = null;
                  }),
                ),
              ],
            ],
          ).animate().fadeIn(duration: 240.ms),
        ),
      ),
    );
  }
}

/// Figma A05 (Study reminder & daily goal) + U03 (Notification permission pre-prompt).
class RedesignStudyReminderScreen extends StatefulWidget {
  final V2RedesignRepository? repository;
  final VoidCallback? onDone;
  final VoidCallback? onSkip;

  const RedesignStudyReminderScreen({
    super.key,
    this.repository,
    this.onDone,
    this.onSkip,
  });

  @override
  State<RedesignStudyReminderScreen> createState() =>
      _RedesignStudyReminderScreenState();
}

class _RedesignStudyReminderScreenState
    extends State<RedesignStudyReminderScreen> {
  late final V2RedesignRepository _repo;
  int _dailyMinutes = 30;
  String _reminderAt = '20:00';
  bool _saving = false;
  bool _showPermissionPrePrompt = false;

  static const _minuteOptions = [15, 30, 45, 60];
  static const _timePresets = [
    ('07:30', 'Morning · 7:30 AM'),
    ('16:00', 'Afternoon · 4:00 PM'),
    ('20:00', 'Evening · 8:00 PM'),
    ('22:00', 'Night · 10:00 PM'),
  ];

  @override
  void initState() {
    super.initState();
    _repo = widget.repository ?? V2RedesignRepository();
  }

  Future<void> _saveGoal() async {
    setState(() => _saving = true);
    await _repo.updateGoal(
      dailyMinutes: _dailyMinutes,
      reminderAt: _reminderAt,
    );
    if (!mounted) return;
    setState(() {
      _saving = false;
      _showPermissionPrePrompt = true;
    });
  }

  @override
  Widget build(BuildContext context) {
    final c = RedesignColors.of(context);
    return Scaffold(
      backgroundColor: c.bgPage,
      appBar: AppBar(
        backgroundColor: c.bgPage,
        elevation: 0,
        title: const Prep404Logo(height: 26),
      ),
      body: SafeArea(
        child: SingleChildScrollView(
          padding: const EdgeInsets.all(RedesignSpacing.s24),
          child: _showPermissionPrePrompt
              ? _buildNotificationPrePrompt(c)
              : _buildReminderSetup(c),
        ),
      ),
    );
  }

  Widget _buildReminderSetup(RedesignColors c) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Text(
          'Set your daily study rhythm',
          style: RedesignTypography.displayH2(c.textPrimary),
        ),
        const SizedBox(height: RedesignSpacing.s8),
        Text(
          'Short daily sessions beat cramming. Pick your target minutes and when you want a gentle nudge.',
          style: RedesignTypography.bodyRegular(c.textSecondary),
        ),
        const SizedBox(height: RedesignSpacing.s24),
        Text(
          'DAILY TARGET',
          style: RedesignTypography.labelOverline(c.textMuted),
        ),
        const SizedBox(height: RedesignSpacing.s12),
        Wrap(
          spacing: RedesignSpacing.s8,
          runSpacing: RedesignSpacing.s8,
          children: _minuteOptions.map((mins) {
            final selected = _dailyMinutes == mins;
            return ChoiceChip(
              label: Text('$mins min/day'),
              selected: selected,
              selectedColor: c.surfacePrimarySoft,
              side: BorderSide(
                color: selected ? c.actionPrimary : c.borderDefault,
              ),
              labelStyle: RedesignTypography.labelButton(
                selected ? c.textBrand : c.textSecondary,
              ),
              onSelected: (_) => setState(() => _dailyMinutes = mins),
            );
          }).toList(),
        ),
        const SizedBox(height: RedesignSpacing.s24),
        Text(
          'REMINDER TIME',
          style: RedesignTypography.labelOverline(c.textMuted),
        ),
        const SizedBox(height: RedesignSpacing.s12),
        ..._timePresets.map((preset) {
          final (value, label) = preset;
          final selected = _reminderAt == value;
          return Padding(
            padding: const EdgeInsets.only(bottom: RedesignSpacing.s8),
            child: InkWell(
              borderRadius: BorderRadius.circular(RedesignRadii.md),
              onTap: () => setState(() => _reminderAt = value),
              child: Container(
                padding: const EdgeInsets.symmetric(
                  horizontal: RedesignSpacing.s16,
                  vertical: RedesignSpacing.s12,
                ),
                decoration: BoxDecoration(
                  color: selected ? c.surfacePrimarySoft : c.surfaceCard,
                  borderRadius: BorderRadius.circular(RedesignRadii.md),
                  border: Border.all(
                    color: selected ? c.actionPrimary : c.borderDefault,
                    width: selected ? 1.5 : 1,
                  ),
                ),
                child: Row(
                  mainAxisAlignment: MainAxisAlignment.spaceBetween,
                  children: [
                    Text(
                      label,
                      style: RedesignTypography.bodyRegular(c.textPrimary),
                    ),
                    Icon(
                      selected
                          ? Icons.radio_button_checked_rounded
                          : Icons.radio_button_off_rounded,
                      color: selected ? c.actionPrimary : c.textMuted,
                    ),
                  ],
                ),
              ),
            ),
          );
        }),
        const SizedBox(height: RedesignSpacing.s24),
        RedesignButton(
          label: 'Save study rhythm',
          loadingLabel: 'Saving…',
          isLoading: _saving,
          onPressed: _saveGoal,
        ),
      ],
    ).animate().fadeIn(duration: 240.ms);
  }

  /// Figma U03 — Notification permission pre-prompt.
  Widget _buildNotificationPrePrompt(RedesignColors c) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Center(
          child: Container(
            width: 88,
            height: 88,
            decoration: BoxDecoration(
              color: c.surfacePrimarySoft,
              shape: BoxShape.circle,
            ),
            child: Icon(
              Icons.notifications_active_rounded,
              size: 42,
              color: c.actionPrimary,
            ),
          ),
        ),
        const SizedBox(height: RedesignSpacing.s24),
        Text(
          'Never miss your due review cards',
          textAlign: TextAlign.center,
          style: RedesignTypography.displayH2(c.textPrimary),
        ),
        const SizedBox(height: RedesignSpacing.s12),
        Text(
          'We will send at most one quiet reminder at $_reminderAt when you have cards due or a live model test starts.',
          textAlign: TextAlign.center,
          style: RedesignTypography.bodyRegular(c.textSecondary),
        ),
        const SizedBox(height: RedesignSpacing.s32),
        RedesignButton(
          label: 'Turn on reminders',
          onPressed: widget.onDone ?? () => Navigator.of(context).maybePop(),
        ),
        const SizedBox(height: RedesignSpacing.s12),
        RedesignButton(
          label: 'Not now',
          variant: RedesignButtonVariant.ghost,
          onPressed: widget.onSkip ?? widget.onDone ?? () => Navigator.of(context).maybePop(),
        ),
      ],
    ).animate().fadeIn(duration: 240.ms);
  }
}
