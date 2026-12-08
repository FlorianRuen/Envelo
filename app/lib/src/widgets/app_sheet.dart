import 'package:material_ui/material_ui.dart';

/// Opens a bottom sheet for a quick action, such as adding an expense or
/// picking an envelope (spec 0002, R15): it slides up, takes the height
/// it needs, and stays clear of the system bars. It opens above the
/// floating navigation bar, which would otherwise hide its buttons.
Future<T?> showAppSheet<T>(BuildContext context, WidgetBuilder builder) =>
    showModalBottomSheet<T>(
      context: context,
      isScrollControlled: true,
      useRootNavigator: true,
      useSafeArea: true,
      showDragHandle: true,
      builder: builder,
    );
