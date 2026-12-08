import 'package:material_ui/material_ui.dart';

/// Motion of the design language (spec 0002, R19, R20): short, standard
/// easing, and none at all when the system asks to remove animations.
abstract final class Motion {
  /// Small changes: a colour, a check mark.
  static const short = Duration(milliseconds: 150);

  /// Most transitions: a bottom sheet, a progress bar.
  static const medium = Duration(milliseconds: 250);

  /// An amount counting to its new value.
  static const long = Duration(milliseconds: 300);

  static const curve = Easing.standard;

  /// [duration], or zero when Android's "remove animations" setting is on
  /// (R20): the change then happens at once.
  static Duration of(BuildContext context, Duration duration) =>
      MediaQuery.disableAnimationsOf(context) ? Duration.zero : duration;
}
