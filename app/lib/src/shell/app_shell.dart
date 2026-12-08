import 'package:material_ui/material_ui.dart';
import 'package:go_router/go_router.dart';

import '../../l10n/app_localizations.dart';
import '../features/transactions/transaction_editor.dart';
import 'floating_nav_bar.dart';

/// Main navigation: a floating bar on phones, a side rail on wide screens
/// (tablets, desktop, web). Both carry the "add an expense" action
/// (spec 0004, R6).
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
    final List<NavDestination> destinations = [
      (icon: Icons.space_dashboard_rounded, label: l10n.navHome),
      (icon: Icons.mail_rounded, label: l10n.navEnvelopes),
      (icon: Icons.receipt_long_rounded, label: l10n.navTransactions),
      (icon: Icons.autorenew_rounded, label: l10n.navRecurring),
    ];
    void addExpense() => showTransactionEditor(context);
    final wide = MediaQuery.sizeOf(context).width >= wideLayoutBreakpoint;

    if (wide) {
      return Scaffold(
        body: Row(
          children: [
            NavigationRail(
              selectedIndex: navigationShell.currentIndex,
              onDestinationSelected: _goTo,
              labelType: NavigationRailLabelType.all,
              leading: Padding(
                padding: const EdgeInsets.symmetric(vertical: 8),
                child: MainActionButton(
                  label: l10n.addTransaction,
                  onPressed: addExpense,
                ),
              ),
              destinations: [
                for (final destination in destinations)
                  NavigationRailDestination(
                    icon: Icon(destination.icon),
                    label: Text(destination.label),
                  ),
              ],
            ),
            Expanded(child: navigationShell),
          ],
        ),
      );
    }

    return Scaffold(
      // The screens scroll under the floating bar; it adds its height to
      // their bottom padding.
      extendBody: true,
      body: navigationShell,
      bottomNavigationBar: FloatingNavBar(
        destinations: destinations,
        selectedIndex: navigationShell.currentIndex,
        onSelected: _goTo,
        actionLabel: l10n.addTransaction,
        onAction: addExpense,
      ),
    );
  }
}
