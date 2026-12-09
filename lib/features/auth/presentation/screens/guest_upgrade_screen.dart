import 'package:flutter/material.dart';

import '../../../../core/localization/app_strings.dart';
import '../../../../core/theme/app_theme.dart';

/// Shown when a guest opens an account-only feature (billing, account
/// details, profile edits). Offers to keep progress by linking Google, or to
/// sign out and create a regular account.
class GuestUpgradeScreen extends StatefulWidget {
  final Future<bool> Function() onLinkGoogle;
  final VoidCallback onCreateAccount;
  final VoidCallback onKeepExploring;

  const GuestUpgradeScreen({
    super.key,
    required this.onLinkGoogle,
    required this.onCreateAccount,
    required this.onKeepExploring,
  });

  @override
  State<GuestUpgradeScreen> createState() => _GuestUpgradeScreenState();
}

class _GuestUpgradeScreenState extends State<GuestUpgradeScreen> {
  bool _linking = false;

  Future<void> _linkGoogle() async {
    setState(() => _linking = true);
    final started = await widget.onLinkGoogle();
    if (!mounted) return;
    setState(() => _linking = false);
    if (!started) {
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text(AppStrings.of(context).guestLinkFailed)),
      );
    }
  }

  @override
  Widget build(BuildContext context) {
    final strings = AppStrings.of(context);
    final colors = context.colors;
    return Scaffold(
      appBar: AppBar(
        leading: IconButton(
          icon: const Icon(Icons.arrow_back),
          onPressed: widget.onKeepExploring,
        ),
      ),
      body: SafeArea(
        child: Center(
          child: ConstrainedBox(
            constraints: const BoxConstraints(maxWidth: 440),
            child: ListView(
              padding: const EdgeInsets.all(24),
              shrinkWrap: true,
              children: [
                Icon(Icons.lock_person_outlined,
                    size: 56, color: colors.primary),
                const SizedBox(height: 16),
                Text(
                  strings.guestUpgradeTitle,
                  textAlign: TextAlign.center,
                  style: const TextStyle(
                      fontSize: 20, fontWeight: FontWeight.bold),
                ),
                const SizedBox(height: 12),
                Text(strings.guestUpgradeBody, textAlign: TextAlign.center),
                const SizedBox(height: 24),
                ElevatedButton.icon(
                  onPressed: _linking ? null : _linkGoogle,
                  icon: const Icon(Icons.link),
                  label: Text(strings.guestLinkGoogle),
                ),
                const SizedBox(height: 12),
                OutlinedButton(
                  onPressed: _linking ? null : widget.onCreateAccount,
                  child: Text(strings.guestCreateAccount),
                ),
                const SizedBox(height: 8),
                TextButton(
                  onPressed: widget.onKeepExploring,
                  child: Text(strings.guestKeepExploring),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}
