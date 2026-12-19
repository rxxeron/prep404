import 'package:flutter/material.dart';

import '../localization/app_strings.dart';

/// Compact, keyboard- and screen-reader-accessible app language selector.
class AppLanguageMenuButton extends StatelessWidget {
  final AppLanguage language;
  final ValueChanged<AppLanguage> onChanged;
  final Color? foregroundColor;

  const AppLanguageMenuButton({
    super.key,
    required this.language,
    required this.onChanged,
    this.foregroundColor,
  });

  @override
  Widget build(BuildContext context) {
    final strings = AppStrings(language);
    final scheme = Theme.of(context).colorScheme;
    final iconColor = foregroundColor ?? scheme.onSurface;
    return PopupMenuButton<AppLanguage>(
      tooltip: strings.appLanguageLabel,
      color: scheme.surface,
      icon: Icon(Icons.language_rounded, color: iconColor),
      onSelected: onChanged,
      itemBuilder: (context) => [
        PopupMenuItem(
          value: AppLanguage.english,
          child: Text(
            strings.languageEnglish,
            style: TextStyle(color: scheme.onSurface),
          ),
        ),
        PopupMenuItem(
          value: AppLanguage.bangla,
          child: Text(
            strings.languageBangla,
            style: TextStyle(color: scheme.onSurface),
          ),
        ),
      ],
    );
  }
}
