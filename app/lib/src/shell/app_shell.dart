import 'package:material_ui/material_ui.dart';
import 'package:go_router/go_router.dart';

import '../../l10n/app_localizations.dart';

/// Main navigation: a bottom bar on phones, a side rail on wide screens
/// (tablets, desktop, web).
class AppShell extends StatelessWidget {
  const AppShell({required this.navigationShell, super.key});

  final StatefulNavigationShell navigationShell;

  /// Width from which the side rail replaces the bottom bar.
  static const wideLayoutBreakpoint = 840.0;

  void _goTo(int index) => navigationShell.goBranch(
    index,
    // Tapping the current tab again returns to its first screen.
    initialLocation: index == navigationShell.currentIndex,
  );

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    final destinations = [
      (
        Icons.space_dashboard_rounded,
        Icons.space_dashboard_rounded,
        l10n.navHome,
      ),
      (Icons.mail_outline_rounded, Icons.mail_rounded, l10n.navEnvelopes),
      (
        Icons.receipt_long_rounded,
        Icons.receipt_long_rounded,
        l10n.navTransactions,
      ),
      (Icons.autorenew_rounded, Icons.autorenew_rounded, l10n.navRecurring),
      (Icons.settings_rounded, Icons.settings_rounded, l10n.navSettings),
    ];
    final wide = MediaQuery.sizeOf(context).width >= wideLayoutBreakpoint;

    if (wide) {
      return Scaffold(
        body: Row(
          children: [
            NavigationRail(
              selectedIndex: navigationShell.currentIndex,
              onDestinationSelected: _goTo,
              labelType: NavigationRailLabelType.all,
              destinations: [
                for (final (icon, selectedIcon, label) in destinations)
                  NavigationRailDestination(
                    icon: Icon(icon),
                    selectedIcon: Icon(selectedIcon),
                    label: Text(label),
                  ),
              ],
            ),
            const VerticalDivider(width: 1),
            Expanded(child: navigationShell),
          ],
        ),
      );
    }

    return Scaffold(
      body: navigationShell,
      // Five labels side by side: "Transactions" just fits at the normal
      // size and would break in the middle of the word if it grew. They
      // keep their size; screen readers read them in full (spec 0002,
      // R22).
      bottomNavigationBar: MediaQuery.withClampedTextScaling(
        maxScaleFactor: 1,
        child: NavigationBar(
          selectedIndex: navigationShell.currentIndex,
          onDestinationSelected: _goTo,
          destinations: [
            for (final (icon, selectedIcon, label) in destinations)
              NavigationDestination(
                icon: Icon(icon),
                selectedIcon: Icon(selectedIcon),
                label: label,
              ),
          ],
        ),
      ),
    );
  }
}
