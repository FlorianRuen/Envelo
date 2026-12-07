import 'package:flutter/material.dart';

import '../../l10n/app_localizations.dart';

/// Placeholder for a screen with nothing to show yet.
class EmptyState extends StatelessWidget {
  const EmptyState({
    required this.icon,
    required this.title,
    required this.body,
    this.comingSoon = false,
    super.key,
  });

  final IconData icon;
  final String title;
  final String body;

  /// Shows a "coming in the next version" badge, for screens not built yet.
  final bool comingSoon;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    return Center(
      child: Padding(
        padding: const EdgeInsets.all(32),
        child: ConstrainedBox(
          constraints: const BoxConstraints(maxWidth: 420),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              Icon(icon, size: 64, color: theme.colorScheme.primary),
              const SizedBox(height: 24),
              Text(
                title,
                style: theme.textTheme.titleLarge,
                textAlign: TextAlign.center,
              ),
              const SizedBox(height: 8),
              Text(
                body,
                style: theme.textTheme.bodyMedium?.copyWith(
                  color: theme.colorScheme.onSurfaceVariant,
                ),
                textAlign: TextAlign.center,
              ),
              if (comingSoon) ...[
                const SizedBox(height: 16),
                Chip(label: Text(AppLocalizations.of(context).comingSoon)),
              ],
            ],
          ),
        ),
      ),
    );
  }
}
