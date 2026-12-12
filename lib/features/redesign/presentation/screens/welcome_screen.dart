import 'package:flutter/material.dart';
import 'package:flutter_animate/flutter_animate.dart';
import '../../../../core/theme/redesign_tokens.dart';
import '../../../../core/widgets/prep404_logo.dart';
import '../../../../core/widgets/redesign_components.dart';

/// R01 Welcome · value first (Figma 60:209) using the official Prep404Logo.
class RedesignWelcomeScreen extends StatefulWidget {
  final VoidCallback? onTryFree;
  final VoidCallback? onSignIn;

  const RedesignWelcomeScreen({
    super.key,
    this.onTryFree,
    this.onSignIn,
  });

  @override
  State<RedesignWelcomeScreen> createState() => _RedesignWelcomeScreenState();
}

class _RedesignWelcomeScreenState extends State<RedesignWelcomeScreen> {
  int? _pickedOption;

  @override
  Widget build(BuildContext context) {
    final c = RedesignColors.of(context);

    return Scaffold(
      backgroundColor: c.bgPage,
      body: SafeArea(
        child: Column(
          children: [
            Expanded(
              child: ListView(
                padding: const EdgeInsets.symmetric(
                  horizontal: RedesignSpacing.s20,
                  vertical: RedesignSpacing.s16,
                ),
                children: [
                  // Official Prep404 brand logo (replaces placeholder "P" mark in Figma)
                  const Align(
                    alignment: Alignment.centerLeft,
                    child: Prep404Logo(height: 36),
                  ),
                  const SizedBox(height: RedesignSpacing.s24),

                  Text(
                    'Get admission-ready in one short session a day.',
                    style: RedesignTypography.displayH2(c.textPrimary).copyWith(
                      fontSize: 28,
                      fontWeight: FontWeight.w800,
                      height: 34 / 28,
                    ),
                  ).animate().fadeIn(duration: 240.ms).slideY(begin: 0.04, end: 0),
                  const SizedBox(height: RedesignSpacing.s12),
                  Text(
                    'Real past questions from BUET, Medical and Varsity tests, with step-by-step Bangla explanations.',
                    style: RedesignTypography.bodyRegular(c.textSecondary).copyWith(
                      fontSize: 15,
                      fontWeight: FontWeight.w500,
                      height: 22 / 15,
                    ),
                  ).animate().fadeIn(delay: 60.ms, duration: 240.ms),

                  const SizedBox(height: RedesignSpacing.s24),

                  // Interactive Sample Question Preview Card
                  Container(
                    padding: const EdgeInsets.all(RedesignSpacing.s20),
                    decoration: BoxDecoration(
                      color: c.surfaceCard,
                      borderRadius: BorderRadius.circular(RedesignRadii.lg),
                      border: Border.all(color: c.borderDefault),
                      boxShadow: RedesignShadows.raised,
                    ),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          'BUET 2022 · PHYSICS',
                          style: RedesignTypography.labelOverline(c.textMuted),
                        ),
                        const SizedBox(height: RedesignSpacing.s12),
                        Text(
                          'দুটি লম্ব বল 3 N ও 4 N হলে লব্ধি বল কত?',
                          style: RedesignTypography.banglaTitle(c.textPrimary),
                        ),
                        const SizedBox(height: RedesignSpacing.s12),
                        RedesignOptionTile(
                          letter: 'ক',
                          option: '1 N',
                          state: _pickedOption == null
                              ? RedesignOptionState.normal
                              : (_pickedOption == 0
                                  ? RedesignOptionState.wrong
                                  : RedesignOptionState.disabled),
                          onTap: _pickedOption == null
                              ? () => setState(() => _pickedOption = 0)
                              : null,
                        ),
                        const SizedBox(height: RedesignSpacing.s8),
                        RedesignOptionTile(
                          letter: 'খ',
                          option: '5 N',
                          state: _pickedOption == null
                              ? RedesignOptionState.correct
                              : RedesignOptionState.correct,
                          onTap: _pickedOption == null
                              ? () => setState(() => _pickedOption = 1)
                              : null,
                        ),
                      ],
                    ),
                  ).animate().fadeIn(delay: 120.ms, duration: 260.ms).slideY(begin: 0.04, end: 0),
                ],
              ),
            ),

            // Footer CTAs
            Padding(
              padding: const EdgeInsets.fromLTRB(
                RedesignSpacing.s20,
                RedesignSpacing.s12,
                RedesignSpacing.s20,
                RedesignSpacing.s24,
              ),
              child: Column(
                children: [
                  RedesignButton(
                    label: 'Try 3 questions free',
                    onPressed: widget.onTryFree,
                  ),
                  const SizedBox(height: RedesignSpacing.s8),
                  RedesignButton(
                    label: 'I already have an account',
                    variant: RedesignButtonVariant.ghost,
                    onPressed: widget.onSignIn,
                  ),
                  const SizedBox(height: RedesignSpacing.s8),
                  Text(
                    'No sign-up needed to try. We ask for your number only to save progress.',
                    textAlign: TextAlign.center,
                    style: RedesignTypography.bodyCaption(c.textMuted),
                  ),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }
}
