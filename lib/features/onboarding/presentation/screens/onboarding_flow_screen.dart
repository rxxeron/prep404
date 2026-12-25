import 'package:flutter/material.dart';
import '../../../../core/models/user_profile.dart';
import '../../../../core/localization/app_strings.dart';
import '../../../../core/theme/app_theme.dart';
import '../../../../core/theme/animated_bubble_background.dart';
import '../../../../core/widgets/app_language_menu_button.dart';
import '../../../../core/widgets/prep404_logo.dart';
import '../controllers/onboarding_controller.dart';
import '../widgets/medium_selector_step.dart';
import '../widgets/academic_info_step.dart';
import '../widgets/university_selection_step.dart';
import '../../../../core/widgets/feature_gate.dart';

/// Master Onboarding Screen with Stepper
class OnboardingFlowScreen extends StatefulWidget {
  final ValueChanged<UserProfile> onCompleted;
  final VoidCallback? onSignOut;
  final String initialName;
  final String initialPhone;
  final UserProfile? initialProfile;
  final int initialStep;
  final bool isEditing;

  /// When editing: show [initialStep] alone, with Save, not the whole setup.
  final bool onlyThisStep;
  final AppLanguage language;
  final ValueChanged<AppLanguage>? onLanguageChanged;

  const OnboardingFlowScreen({
    super.key,
    required this.onCompleted,
    this.onSignOut,
    this.initialName = '',
    this.initialPhone = '',
    this.initialProfile,
    this.initialStep = 0,
    this.isEditing = false,
    this.onlyThisStep = false,
    this.language = AppLanguage.english,
    this.onLanguageChanged,
  });

  @override
  State<OnboardingFlowScreen> createState() => _OnboardingFlowScreenState();
}

class _OnboardingFlowScreenState extends State<OnboardingFlowScreen> {
  static const double _desktopBreakpoint = 900.0;
  final GlobalKey _stepsHostKey = GlobalKey();
  late final OnboardingController _controller;

  /// Decided when the page opens. On the web the page is built again while the
  /// profile saves, and by then the address no longer says it was an edit.
  late final bool _isEditing;
  late final bool _onlyThisStep;
  late final bool _onlyTargets;

  @override
  void initState() {
    super.initState();
    _isEditing = widget.isEditing;
    _onlyThisStep = widget.isEditing && widget.onlyThisStep;
    _onlyTargets = _onlyThisStep && widget.initialStep == 2;
    _controller = OnboardingController(
      initialName: widget.initialName,
      initialPhone: widget.initialPhone,
      initialProfile: widget.initialProfile,
      initialStep: widget.initialStep,
    );
  }

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) => _isEditing
      ? _page(context)
      : FeatureGate(
          feature: 'registration',
          onLeave: widget.onSignOut,
          builder: _page,
        );

  String _title(AppStrings strings) => _onlyThisStep
      ? (_onlyTargets ? strings.editTargets : strings.editEducation)
      : _isEditing
          ? strings.editAdmissionProfile
          : strings.onboardingTitle;

  Widget _page(BuildContext context) {
    final strings = AppStrings(widget.language);
    final colors = context.colors;

    final stepsContent = KeyedSubtree(
      key: _stepsHostKey,
      child: AnimatedBuilder(
        animation: _controller,
        builder: (context, _) => IndexedStack(
          index: _onlyThisStep ? 0 : _controller.currentStep,
          children: [
            if (!_onlyThisStep)
              MediumSelectorStep(
                controller: _controller,
                language: widget.language,
              ),
            if (!_onlyTargets)
              AcademicInfoStep(
                controller: _controller,
                language: widget.language,
              ),
            if (!_onlyThisStep || _onlyTargets)
              UniversitySelectionStep(
                controller: _controller,
                choicesOnly: _onlyThisStep,
                language: widget.language,
              ),
          ],
        ),
      ),
    );

    return LayoutBuilder(
      builder: (context, constraints) {
        final isDesktop =
            !_onlyThisStep && constraints.maxWidth >= _desktopBreakpoint;
        if (isDesktop) {
          return Scaffold(
            backgroundColor: colors.background,
            body: SafeArea(
              child: Row(
                children: [
                  _buildDesktopStepSidebar(strings, colors),
                  Expanded(
                    child: AnimatedBubbleBackground(
                      child: Padding(
                        padding: const EdgeInsets.all(28),
                        child: Center(
                          child: ConstrainedBox(
                            constraints: const BoxConstraints(maxWidth: 820),
                            child: Container(
                              decoration: BoxDecoration(
                                color: colors.surface,
                                borderRadius: BorderRadius.circular(24),
                                border: Border.all(color: colors.border),
                                boxShadow: colors.cardShadow,
                              ),
                              clipBehavior: Clip.antiAlias,
                              child: Column(
                                children: [
                                  Expanded(
                                    child: Padding(
                                      padding: const EdgeInsets.fromLTRB(
                                          28, 24, 28, 8),
                                      child: stepsContent,
                                    ),
                                  ),
                                  _buildActionFooter(strings, colors),
                                ],
                              ),
                            ),
                          ),
                        ),
                      ),
                    ),
                  ),
                ],
              ),
            ),
          );
        }

        return Scaffold(
          backgroundColor: colors.background,
          appBar: AppBar(
            backgroundColor: colors.surface,
            elevation: 0.5,
            centerTitle: false,
            leading: _isEditing
                ? IconButton(
                    icon: Icon(Icons.arrow_back, color: colors.textPrimary),
                    tooltip: 'Back',
                    onPressed: () => Navigator.pop(context),
                  )
                : null,
            title: Row(
              children: [
                if (!_onlyThisStep) ...[
                  const Prep404Logo(height: 24),
                  const SizedBox(width: 10),
                ],
                Flexible(
                  child: Text(
                    _title(strings),
                    overflow: TextOverflow.ellipsis,
                    style: TextStyle(
                      fontSize: 16,
                      fontWeight: FontWeight.bold,
                      color: colors.textPrimary,
                    ),
                  ),
                ),
              ],
            ),
            actions: [
              const ThemeToggleIconButton(),
              if (widget.onLanguageChanged != null)
                AppLanguageMenuButton(
                  language: widget.language,
                  onChanged: widget.onLanguageChanged!,
                ),
              if (widget.onSignOut != null && !_isEditing)
                IconButton(
                  icon: Icon(Icons.logout_rounded,
                      color: colors.textSecondary, size: 20),
                  tooltip: 'Sign Out / Back to Login',
                  onPressed: _confirmSignOut,
                ),
              const SizedBox(width: 8),
            ],
            bottom: _onlyThisStep
                ? null
                : PreferredSize(
                    preferredSize: const Size.fromHeight(4),
                    child: AnimatedBuilder(
                      animation: _controller,
                      builder: (context, _) {
                        return LinearProgressIndicator(
                          value: (_controller.currentStep + 1) / 3.0,
                          backgroundColor: colors.surfaceElevated,
                          valueColor:
                              AlwaysStoppedAnimation<Color>(colors.primary),
                          minHeight: 3,
                        );
                      },
                    ),
                  ),
          ),
          body: AnimatedBubbleBackground(
            child: SafeArea(
              child: Center(
                child: ConstrainedBox(
                  constraints: const BoxConstraints(maxWidth: 600),
                  child: AnimatedBuilder(
                    animation: _controller,
                    builder: (context, _) {
                      return Column(
                        children: [
                          // Step Indicator Badges
                          if (!_onlyThisStep)
                            Padding(
                              padding: const EdgeInsets.symmetric(
                                  horizontal: 20, vertical: 14),
                              child: Row(
                                mainAxisAlignment: MainAxisAlignment.center,
                                children: [
                                  Flexible(
                                    child: _buildStepPill(
                                        stepIndex: 0,
                                        title: strings.step1Title,
                                        colors: colors),
                                  ),
                                  _buildStepDivider(colors),
                                  Flexible(
                                    child: _buildStepPill(
                                        stepIndex: 1,
                                        title: strings.step2Short,
                                        colors: colors),
                                  ),
                                  _buildStepDivider(colors),
                                  Flexible(
                                    child: _buildStepPill(
                                        stepIndex: 2,
                                        title: strings.step3Title,
                                        colors: colors),
                                  ),
                                ],
                              ),
                            ),

                          // Main Step Body
                          Expanded(
                            child: Padding(
                              padding: const EdgeInsets.symmetric(
                                  horizontal: 20, vertical: 4),
                              child: stepsContent,
                            ),
                          ),

                          _buildActionFooter(strings, colors),
                        ],
                      );
                    },
                  ),
                ),
              ),
            ),
          ),
        );
      },
    );
  }

  Widget _buildActionFooter(AppStrings strings, AppColors colors) {
    return AnimatedBuilder(
      animation: _controller,
      builder: (context, _) => Container(
        padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 16),
        decoration: BoxDecoration(
          color: colors.surface,
          border: Border(
            top: BorderSide(color: colors.border),
          ),
          boxShadow: colors.cardShadow,
        ),
        child: Row(
          children: [
            if (_controller.currentStep > 0 && !_onlyThisStep)
              OutlinedButton(
                onPressed: _controller.prevStep,
                style: OutlinedButton.styleFrom(
                  foregroundColor: colors.textSecondary,
                  side: BorderSide(color: colors.border),
                  padding:
                      const EdgeInsets.symmetric(horizontal: 20, vertical: 14),
                  shape: RoundedRectangleBorder(
                      borderRadius: BorderRadius.circular(12)),
                ),
                child: Text(strings.prevBtn),
              ),
            if (_controller.currentStep > 0 && !_onlyThisStep)
              const SizedBox(width: 12),
            Expanded(
              child: ElevatedButton(
                onPressed: _controller.isSubmitting ? null : _onNextOrComplete,
                style: ElevatedButton.styleFrom(
                  backgroundColor: colors.primary,
                  foregroundColor: Colors.white,
                  padding: const EdgeInsets.symmetric(vertical: 14),
                  shape: RoundedRectangleBorder(
                      borderRadius: BorderRadius.circular(12)),
                  elevation: 3,
                  shadowColor: colors.primary.withValues(alpha: 0.35),
                ),
                child: _controller.isSubmitting
                    ? const SizedBox(
                        height: 20,
                        width: 20,
                        child: CircularProgressIndicator(
                            color: Colors.white, strokeWidth: 2),
                      )
                    : Text(
                        _controller.currentStep == 2 || _onlyThisStep
                            ? (_isEditing
                                ? strings.saveChanges
                                : strings.startPrepBtn)
                            : strings.nextBtn,
                        style: const TextStyle(
                            fontWeight: FontWeight.bold, fontSize: 15),
                      ),
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildDesktopStepSidebar(AppStrings strings, AppColors colors) {
    final steps = [
      (title: strings.step1Title, subtitle: 'Curriculum & medium'),
      (title: strings.step2Title, subtitle: 'Division, district & GPA'),
      (title: strings.step3Title, subtitle: 'Universities & target dates'),
    ];
    return Container(
      width: 288,
      color: const Color(0xFF2E1426),
      child: LayoutBuilder(
        builder: (context, sidebarConstraints) => SingleChildScrollView(
          padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 28),
          child: ConstrainedBox(
            constraints: BoxConstraints(
              minHeight: (sidebarConstraints.maxHeight - 56)
                  .clamp(0.0, double.infinity),
            ),
            child: AnimatedBuilder(
              animation: _controller,
              builder: (context, _) => Column(
                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      const Prep404Logo(height: 36, onDark: true),
                      const SizedBox(height: 20),
                      Text(
                        _title(strings),
                        style: const TextStyle(
                          color: Colors.white,
                          fontSize: 18,
                          fontWeight: FontWeight.w800,
                        ),
                      ),
                      const SizedBox(height: 6),
                      Text(
                        'Step ${_controller.currentStep + 1} of 3 · Personalized setup',
                        style: const TextStyle(
                          color: Color(0xFFC4B5C0),
                          fontSize: 13,
                        ),
                      ),
                      const SizedBox(height: 12),
                      ClipRRect(
                        borderRadius: BorderRadius.circular(999),
                        child: LinearProgressIndicator(
                          value: (_controller.currentStep + 1) / 3.0,
                          backgroundColor: Colors.white.withValues(alpha: 0.14),
                          valueColor: const AlwaysStoppedAnimation<Color>(
                              Color(0xFFFF7A36)),
                          minHeight: 5,
                        ),
                      ),
                      const SizedBox(height: 24),
                      for (var i = 0; i < steps.length; i++) ...[
                        _DesktopOnboardingStepItem(
                          index: i,
                          title: steps[i].title,
                          subtitle: steps[i].subtitle,
                          isActive: _controller.currentStep == i,
                          isDone: _controller.currentStep > i,
                          onTap: () => _handleStepTap(i),
                        ),
                        if (i < steps.length - 1) const SizedBox(height: 8),
                      ],
                      const SizedBox(height: 20),
                    ],
                  ),
                  Column(
                    crossAxisAlignment: CrossAxisAlignment.stretch,
                    children: [
                      Row(
                        children: [
                          const ThemeToggleIconButton(),
                          if (widget.onLanguageChanged != null) ...[
                            const SizedBox(width: 8),
                            AppLanguageMenuButton(
                              language: widget.language,
                              onChanged: widget.onLanguageChanged!,
                            ),
                          ],
                        ],
                      ),
                      if (_isEditing) ...[
                        const SizedBox(height: 10),
                        OutlinedButton.icon(
                          onPressed: () => Navigator.pop(context),
                          icon: const Icon(Icons.arrow_back_rounded, size: 18),
                          label: const Text('Back'),
                          style: OutlinedButton.styleFrom(
                            foregroundColor: Colors.white,
                            side: BorderSide(
                                color: Colors.white.withValues(alpha: 0.2)),
                            minimumSize: const Size.fromHeight(42),
                          ),
                        ),
                      ] else if (widget.onSignOut != null) ...[
                        const SizedBox(height: 10),
                        OutlinedButton.icon(
                          onPressed: _confirmSignOut,
                          icon: const Icon(Icons.logout_rounded, size: 18),
                          label: const Text('Sign Out'),
                          style: OutlinedButton.styleFrom(
                            foregroundColor: Colors.white,
                            side: BorderSide(
                                color: Colors.white.withValues(alpha: 0.2)),
                            minimumSize: const Size.fromHeight(42),
                          ),
                        ),
                      ],
                    ],
                  ),
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }

  Future<void> _confirmSignOut() async {
    final confirm = await showDialog<bool>(
      context: context,
      builder: (ctx) => AlertDialog(
        title: const Text('Sign Out'),
        content: const Text('Do you want to return to the login screen?'),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(ctx, false),
            child: const Text('Cancel'),
          ),
          TextButton(
            onPressed: () => Navigator.pop(ctx, true),
            child: const Text('Sign Out',
                style: TextStyle(color: Colors.redAccent)),
          ),
        ],
      ),
    );
    if (confirm == true) {
      widget.onSignOut?.call();
    }
  }

  void _handleStepTap(int stepIndex) {
    if (_controller.jumpToStep(stepIndex)) return;
    final msg = _controller.lastErrorMessage;
    if (msg != null && mounted) {
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text(msg),
          backgroundColor: const Color(0xFFEF4444),
        ),
      );
    }
  }

  void _onNextOrComplete() async {
    final strings = AppStrings(widget.language);
    if (_controller.currentStep == 0) {
      _controller.nextStep();
    } else if (_controller.currentStep == 1) {
      if (!_controller.canProceedToStep2) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text(strings.missingAcademicInfoMsg),
            backgroundColor: const Color(0xFFEF4444),
          ),
        );
        return;
      }
      final step2Err = _controller.validateStep2Error();
      if (step2Err != null) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text(step2Err),
            backgroundColor: const Color(0xFFEF4444),
          ),
        );
        return;
      }
      if (_onlyThisStep) {
        await _save(strings);
      } else {
        _controller.nextStep();
      }
    } else {
      if (!_controller.canComplete) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text(strings.missingTargetUniMsg),
            backgroundColor: const Color(0xFFEF4444),
          ),
        );
        return;
      }
      await _save(strings);
    }
  }

  Future<void> _save(AppStrings strings) async {
    final profile = _onlyTargets
        ? await _controller.saveTargets()
        : await _controller.completeOnboarding();
    if (profile != null && mounted) {
      widget.onCompleted(profile);
      if (_isEditing) {
        // The changed profile refreshes the router. Closing before that has
        // settled would put this page back, as a first-time setup.
        await WidgetsBinding.instance.endOfFrame;
        await WidgetsBinding.instance.endOfFrame;
        if (!mounted) return;
      }
      if (_isEditing && Navigator.canPop(context)) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text(strings.profileSavedMsg),
            backgroundColor: const Color(0xFF059669),
            duration: const Duration(seconds: 2),
          ),
        );
        Navigator.pop(context, profile);
      }
    } else if (mounted) {
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text(
            _controller.lastErrorMessage ??
                'Your profile could not be saved. Check your connection and try again.',
          ),
          backgroundColor: const Color(0xFFEF4444),
        ),
      );
    }
  }

  Widget _buildStepPill(
      {required int stepIndex,
      required String title,
      required AppColors colors}) {
    final isActive = _controller.currentStep == stepIndex;
    final isDone = _controller.currentStep > stepIndex;

    return InkWell(
      onTap: () => _handleStepTap(stepIndex),
      borderRadius: BorderRadius.circular(8),
      child: Container(
        padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
        decoration: BoxDecoration(
          color: isActive
              ? colors.primaryLight
              : (isDone
                  ? colors.accentEmerald.withValues(alpha: 0.15)
                  : Colors.transparent),
          borderRadius: BorderRadius.circular(8),
          border: isActive
              ? Border.all(color: colors.primary)
              : (isDone
                  ? Border.all(
                      color: colors.accentEmerald.withValues(alpha: 0.4))
                  : null),
        ),
        child: Row(
          mainAxisSize: MainAxisSize.min,
          children: [
            if (isDone) ...[
              Icon(Icons.check, size: 12, color: colors.accentEmerald),
              const SizedBox(width: 4),
            ],
            Flexible(
              // Shrinks on narrow phones rather than cutting the word.
              child: FittedBox(
                  fit: BoxFit.scaleDown,
                  child: Text(
                    title,
                    maxLines: 1,
                    style: TextStyle(
                      fontSize: 13,
                      fontWeight: isActive ? FontWeight.bold : FontWeight.w500,
                      color: isActive
                          ? colors.primary
                          : (isDone ? colors.accentEmerald : colors.textMuted),
                    ),
                  )),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildStepDivider(AppColors colors) {
    return SizedBox(
      width: 20,
      child: Padding(
        padding: const EdgeInsets.symmetric(horizontal: 4),
        child: Divider(color: colors.border, thickness: 1.5),
      ),
    );
  }
}

class _DesktopOnboardingStepItem extends StatelessWidget {
  final int index;
  final String title;
  final String subtitle;
  final bool isActive;
  final bool isDone;
  final VoidCallback onTap;

  const _DesktopOnboardingStepItem({
    required this.index,
    required this.title,
    required this.subtitle,
    required this.isActive,
    required this.isDone,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    return InkWell(
      onTap: onTap,
      borderRadius: BorderRadius.circular(14),
      child: Container(
        padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 11),
        decoration: BoxDecoration(
          color: isActive
              ? const Color(0xFFFF7A36)
              : Colors.white.withValues(alpha: isDone ? 0.09 : 0.04),
          borderRadius: BorderRadius.circular(14),
          border: Border.all(
            color: isActive
                ? const Color(0xFFFF7A36)
                : Colors.white.withValues(alpha: 0.1),
          ),
        ),
        child: Row(
          children: [
            Container(
              width: 26,
              height: 26,
              decoration: BoxDecoration(
                shape: BoxShape.circle,
                color: isActive
                    ? Colors.white
                    : (isDone
                        ? const Color(0xFF10B981)
                        : Colors.white.withValues(alpha: 0.12)),
              ),
              child: Center(
                child: isDone
                    ? const Icon(Icons.check, size: 15, color: Colors.white)
                    : Text(
                        '${index + 1}',
                        style: TextStyle(
                          fontSize: 13,
                          fontWeight: FontWeight.w800,
                          color:
                              isActive ? const Color(0xFFFF7A36) : Colors.white,
                        ),
                      ),
              ),
            ),
            const SizedBox(width: 12),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    title,
                    style: const TextStyle(
                      color: Colors.white,
                      fontSize: 14,
                      fontWeight: FontWeight.w700,
                    ),
                  ),
                  Text(
                    subtitle,
                    style: TextStyle(
                      color: isActive
                          ? Colors.white.withValues(alpha: 0.9)
                          : const Color(0xFFC4B5C0),
                      fontSize: 12,
                    ),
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
