import 'package:flutter/material.dart';
import 'package:flutter_animate/flutter_animate.dart';

import '../../../../core/repositories/v2_redesign_repository.dart';
import '../../../../core/theme/redesign_tokens.dart';
import '../../../../core/widgets/redesign_components.dart';
import '../../../../core/widgets/page_width.dart';

/// Figma U02 — Delete account check (wired to DELETE /api/v2/me).
class RedesignDeleteAccountScreen extends StatefulWidget {
  final V2RedesignRepository? repository;
  final VoidCallback? onDeleted;

  const RedesignDeleteAccountScreen({
    super.key,
    this.repository,
    this.onDeleted,
  });

  @override
  State<RedesignDeleteAccountScreen> createState() =>
      _RedesignDeleteAccountScreenState();
}

class _RedesignDeleteAccountScreenState
    extends State<RedesignDeleteAccountScreen> {
  late final V2RedesignRepository _repo;
  final _confirmController = TextEditingController();
  bool _deleting = false;
  String? _error;

  bool get _canConfirm =>
      _confirmController.text.trim().toUpperCase() == 'DELETE';

  @override
  void initState() {
    super.initState();
    _repo = widget.repository ?? V2RedesignRepository();
    _confirmController.addListener(() => setState(() {}));
  }

  @override
  void dispose() {
    _confirmController.dispose();
    super.dispose();
  }

  Future<void> _submitDelete() async {
    if (!_canConfirm || _deleting) return;
    setState(() {
      _deleting = true;
      _error = null;
    });
    final ok = await _repo.deleteAccount();
    if (!mounted) return;
    setState(() => _deleting = false);
    if (ok) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
            content: Text('Your account is deleted.')),
      );
      // Leaving the screen stops a second request.
      if (widget.onDeleted != null) {
        widget.onDeleted!();
      } else {
        Navigator.of(context).maybePop();
      }
    } else {
      setState(() {
        _error =
            'We could not schedule account deletion right now. Please try again.';
      });
    }
  }

  @override
  Widget build(BuildContext context) {
    final c = RedesignColors.of(context);
    // A sent request cannot be taken back, so stay until the server answers.
    return PopScope(
      canPop: !_deleting,
      child: Scaffold(
        backgroundColor: c.bgPage,
        appBar: AppBar(
          backgroundColor: c.bgPage,
          elevation: 0,
          title: Text(
            'Delete account',
            style: RedesignTypography.displayH3(c.textPrimary),
          ),
        ),
        body: PageWidth(child: SafeArea(
          child: SingleChildScrollView(
            padding: const EdgeInsets.all(RedesignSpacing.s24),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                Container(
                  padding: const EdgeInsets.all(RedesignSpacing.s16),
                  decoration: BoxDecoration(
                    color: c.errorContainer,
                    borderRadius: BorderRadius.circular(RedesignRadii.md),
                  ),
                  child: Row(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Icon(Icons.warning_amber_rounded, color: c.errorText),
                      const SizedBox(width: RedesignSpacing.s12),
                      Expanded(
                        child: Text(
                          'Your account is deleted as soon as you confirm. It can’t be restored.',
                          style: RedesignTypography.bodyRegular(c.errorText),
                        ),
                      ),
                    ],
                  ),
                ),
                const SizedBox(height: RedesignSpacing.s20),
                Text(
                  'What gets removed',
                  style: RedesignTypography.displayH3(c.textPrimary),
                ),
                const SizedBox(height: RedesignSpacing.s8),
                Text(
                  'Your profile, sign-in, practice history, mistakes, streaks and chats are removed for good. Exam results stay without your name, and payment records stay for the accounts.',
                  style: RedesignTypography.bodyRegular(c.textSecondary),
                ),
                const SizedBox(height: RedesignSpacing.s24),
                TextField(
                  controller: _confirmController,
                  style: RedesignTypography.bodyRegular(c.textPrimary),
                  decoration: InputDecoration(
                    labelText: 'Type DELETE to confirm',
                    hintText: 'DELETE',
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
                  label: 'Confirm account deletion',
                  loadingLabel: 'Scheduling deletion…',
                  isLoading: _deleting,
                  onPressed: _canConfirm ? _submitDelete : null,
                ),
                const SizedBox(height: RedesignSpacing.s12),
                RedesignButton(
                  label: 'Keep my account',
                  variant: RedesignButtonVariant.secondary,
                  onPressed:
                      _deleting ? null : () => Navigator.of(context).maybePop(),
                ),
              ],
            ).animate().fadeIn(duration: 240.ms),
          ),
        )),
      ),
    );
  }
}

/// Figma U04 — Load error retry (reusable full-page or section error recovery).
class RedesignLoadErrorView extends StatelessWidget {
  final String title;
  final String message;
  final VoidCallback onRetry;
  final String retryLabel;

  const RedesignLoadErrorView({
    super.key,
    this.title = 'Could not load this screen',
    this.message =
        'Check your internet connection and try again. Your local study progress is safe.',
    required this.onRetry,
    this.retryLabel = 'Try again',
  });

  @override
  Widget build(BuildContext context) {
    final c = RedesignColors.of(context);
    return Center(
      child: Padding(
        padding: const EdgeInsets.all(RedesignSpacing.s24),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Container(
              width: 72,
              height: 72,
              decoration: BoxDecoration(
                color: c.neutralTrack,
                shape: BoxShape.circle,
              ),
              child: Icon(
                Icons.cloud_off_rounded,
                size: 34,
                color: c.textSecondary,
              ),
            ),
            const SizedBox(height: RedesignSpacing.s16),
            Text(
              title,
              textAlign: TextAlign.center,
              style: RedesignTypography.displayH3(c.textPrimary),
            ),
            const SizedBox(height: RedesignSpacing.s8),
            Text(
              message,
              textAlign: TextAlign.center,
              style: RedesignTypography.bodyRegular(c.textSecondary),
            ),
            const SizedBox(height: RedesignSpacing.s20),
            RedesignButton(
              label: retryLabel,
              expand: false,
              onPressed: onRetry,
            ),
          ],
        ).animate().fadeIn(duration: 220.ms),
      ),
    );
  }
}
