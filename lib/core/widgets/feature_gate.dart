import 'package:flutter/material.dart';
import '../localization/app_strings.dart';
import '../services/remote_config_service.dart';
import '../theme/redesign_tokens.dart';

/// A page that belongs to a part of Prep404 staff can switch off in admin.
/// While it is off, the page says so instead of showing errors.
///
/// Somebody who is already on the page stays there: the server refuses only
/// what would begin something new.
class FeatureGate extends StatefulWidget {
  /// The name of the switch, as in admin (`features` in the app config).
  final String feature;
  final WidgetBuilder builder;

  /// What the button does. Without it, the button goes back, if it can.
  final VoidCallback? onLeave;

  const FeatureGate({
    super.key,
    required this.feature,
    required this.builder,
    this.onLeave,
  });

  @override
  State<FeatureGate> createState() => _FeatureGateState();
}

class _FeatureGateState extends State<FeatureGate> {
  final _config = RemoteConfigService();
  late bool _on = _config.isFeatureEnabled(widget.feature);

  /// The switches were known when the page opened, or have arrived since.
  late bool _known = _config.isLoaded;

  @override
  void initState() {
    super.initState();
    _config.addListener(_update);
  }

  @override
  void dispose() {
    _config.removeListener(_update);
    super.dispose();
  }

  void _update() {
    final on = _config.isFeatureEnabled(widget.feature);
    final next = _known ? _on || on : on;
    _known = _known || _config.isLoaded;
    if (next != _on && mounted) setState(() => _on = next);
  }

  @override
  Widget build(BuildContext context) =>
      _on ? widget.builder(context) : _off(context);

  Widget _off(BuildContext context) {
    final c = RedesignColors.of(context);
    final leave = widget.onLeave ??
        (Navigator.of(context).canPop()
            ? () => Navigator.of(context).maybePop()
            : null);
    return Material(
      color: Theme.of(context).scaffoldBackgroundColor,
      child: SafeArea(
        child: Center(
          child: SingleChildScrollView(
            padding: const EdgeInsets.all(RedesignSpacing.s24),
            child: ConstrainedBox(
              constraints: const BoxConstraints(maxWidth: 420),
              child: Column(
                mainAxisSize: MainAxisSize.min,
                children: [
                  Icon(Icons.pause_circle_outline_rounded,
                      size: 48, color: c.textBrand),
                  const SizedBox(height: RedesignSpacing.s16),
                  Text(
                    context.tr('This is switched off for a short while',
                        'এই অংশটা কিছুক্ষণের জন্য বন্ধ আছে'),
                    textAlign: TextAlign.center,
                    style: RedesignTypography.displayH2(c.textPrimary),
                  ),
                  const SizedBox(height: RedesignSpacing.s8),
                  Text(
                    context.tr(
                        'We are putting something right. Nothing you did is lost. Please come back later.',
                        'আমরা একটা সমস্যা ঠিক করছি। তোমার কিছুই হারায়নি। একটু পরে আবার এসো।'),
                    textAlign: TextAlign.center,
                    style: RedesignTypography.bodyRegular(c.textSecondary),
                  ),
                  if (leave != null) ...[
                    const SizedBox(height: RedesignSpacing.s24),
                    OutlinedButton(
                      onPressed: leave,
                      child: Text(context.tr('Go back', 'ফিরে যাও')),
                    ),
                  ],
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }
}
