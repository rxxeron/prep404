import 'package:flutter/material.dart';

import '../localization/app_strings.dart';

/// Shown over the whole app when an admin has blocked this account
/// (the server answers `403 account_suspended` to every signed-in request).
class AccountBlockedScreen extends StatefulWidget {
  final Future<void> Function() onCheckAgain;
  final Future<void> Function() onSignOut;

  const AccountBlockedScreen({
    super.key,
    required this.onCheckAgain,
    required this.onSignOut,
  });

  @override
  State<AccountBlockedScreen> createState() => _AccountBlockedScreenState();
}

class _AccountBlockedScreenState extends State<AccountBlockedScreen> {
  bool _busy = false;

  Future<void> _run(Future<void> Function() action) async {
    setState(() => _busy = true);
    try {
      await action();
    } finally {
      if (mounted) setState(() => _busy = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final s = AppStrings.of(context);
    final theme = Theme.of(context);
    return Scaffold(
      body: SafeArea(
        child: Center(
          child: SingleChildScrollView(
            padding: const EdgeInsets.all(24),
            child: ConstrainedBox(
              constraints: const BoxConstraints(maxWidth: 440),
              child: Column(
                mainAxisSize: MainAxisSize.min,
                children: [
                  const Icon(Icons.lock_outline_rounded,
                      size: 56, color: Color(0xFFFF7A36)),
                  const SizedBox(height: 20),
                  Text(s.accountBlockedTitle,
                      textAlign: TextAlign.center,
                      style: theme.textTheme.titleLarge
                          ?.copyWith(fontWeight: FontWeight.w800)),
                  const SizedBox(height: 12),
                  Text(s.accountBlockedBody,
                      textAlign: TextAlign.center,
                      style: theme.textTheme.bodyMedium?.copyWith(height: 1.5)),
                  const SizedBox(height: 24),
                  SizedBox(
                    width: double.infinity,
                    height: 48,
                    child: ElevatedButton(
                      onPressed: _busy ? null : () => _run(widget.onCheckAgain),
                      child: Text(s.accountBlockedCheckAgain),
                    ),
                  ),
                  const SizedBox(height: 8),
                  SizedBox(
                    width: double.infinity,
                    height: 48,
                    child: TextButton(
                      onPressed: _busy ? null : () => _run(widget.onSignOut),
                      child: Text(s.signOut),
                    ),
                  ),
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }
}
