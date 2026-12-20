import 'package:flutter/material.dart';
import '../localization/app_strings.dart';

/// Shown when a signed-in learner's profile could not be loaded.
class ProfileLoadErrorScreen extends StatelessWidget {
  final VoidCallback onRetry;
  final VoidCallback onSignOut;

  const ProfileLoadErrorScreen({
    super.key,
    required this.onRetry,
    required this.onSignOut,
  });

  @override
  Widget build(BuildContext context) {
    final strings = AppStrings.of(context);
    final theme = Theme.of(context);
    return Scaffold(
      body: SafeArea(
        child: Center(
          child: SingleChildScrollView(
            padding: const EdgeInsets.all(24),
            child: ConstrainedBox(
              constraints: const BoxConstraints(maxWidth: 380),
              child: Column(
                mainAxisSize: MainAxisSize.min,
                children: [
                  Icon(Icons.cloud_off_rounded,
                      size: 48, color: theme.colorScheme.onSurfaceVariant),
                  const SizedBox(height: 16),
                  Text(strings.profileLoadFailedTitle,
                      textAlign: TextAlign.center,
                      style: theme.textTheme.titleLarge
                          ?.copyWith(fontWeight: FontWeight.w800)),
                  const SizedBox(height: 8),
                  Text(strings.profileLoadFailedBody,
                      textAlign: TextAlign.center),
                  const SizedBox(height: 24),
                  SizedBox(
                    width: double.infinity,
                    height: 48,
                    child: FilledButton(
                        onPressed: onRetry, child: Text(strings.tryAgain)),
                  ),
                  const SizedBox(height: 8),
                  TextButton(
                      onPressed: onSignOut, child: Text(strings.signOutLabel)),
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }
}
