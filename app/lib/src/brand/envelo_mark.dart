// The mark of Envelo (spec 0005): an open envelope, a gold coin going in.
// Every image of the brand is drawn here, once (R9): the app icon, its
// adaptive and themed layers, the launch screen, the READMEs' wordmark,
// and the mark in the app. test_screenshots/brand_test.dart renders the
// images from it.
import 'package:flutter/widgets.dart';

import '../../l10n/app_localizations.dart';

/// The colours of the mark (spec 0005, R2).
abstract final class BrandColors {
  /// The app's accent: the icon's background.
  static const accent = Color(0xFF0B7560);
  static const envelope = Color(0xFFFFFFFF);

  /// The open flap, behind the pocket: the light accent.
  static const flap = Color(0xFFD3EFE6);

  /// The fold of the pocket.
  static const fold = Color(0xFFD7E1DD);
  static const coin = Color(0xFFF4BE50);
  static const coinRing = Color(0xFFD6962A);
}

/// How the mark is painted.
enum MarkStyle {
  /// In colour, on nothing: the foreground layer of the adaptive icon.
  colour,

  /// One flat white shape, the fold, the coin's ring and the gap around
  /// the coin cut out: the themed icon of Android 13+ (R5). The system
  /// colours it from its alpha.
  monochrome,
}

/// The mark: the envelope and the coin, in a box [Size.width] wide.
///
/// The drawing is defined on a grid 280 units wide and 268 high: the
/// pocket fills the bottom, the flap stands open above it, the coin is
/// about to go in, just above the pocket. It is drawn centred in the painter's size, and
/// as wide as [widthFactor] of it.
class EnveloMarkPainter extends CustomPainter {
  const EnveloMarkPainter({
    this.style = MarkStyle.colour,
    this.widthFactor = 1,
    this.coinDrop = 0,
  });

  final MarkStyle style;

  /// How far the coin is moved down, in units of the grid: negative above
  /// its place, positive into the pocket, which hides it. Only the intro
  /// slides move it (spec 0006); the brand images keep it at 0.
  final double coinDrop;

  /// The width of the drawing, as a fraction of the painter's width.
  final double widthFactor;

  /// The drawing's grid.
  static const gridWidth = 280.0;
  static const gridHeight = 268.0;

  @override
  void paint(Canvas canvas, Size size) {
    final scale = size.width * widthFactor / gridWidth;
    canvas
      ..save()
      ..translate(size.width / 2, size.height / 2)
      ..scale(scale)
      // The grid's origin at the top left of the pocket's width; the coin's
      // top is at y = 12, so the drawing spans y = 12 to 280.
      ..translate(-gridWidth / 2, -12 - gridHeight / 2);
    switch (style) {
      case MarkStyle.colour:
        _paintColour(canvas);
      case MarkStyle.monochrome:
        _paintMonochrome(canvas);
    }
    canvas.restore();
  }

  static final _pocket = RRect.fromLTRBR(
    0,
    110,
    280,
    280,
    const Radius.circular(30),
  );
  static final _flap = Path()
    ..moveTo(0, 118)
    ..lineTo(140, 24)
    ..lineTo(280, 118)
    ..close();
  static const _coinCentre = Offset(140, 56);
  static const _coinRadius = 44.0;
  static const _ringRadius = 26.0;
  static const _ringWidth = 8.0;
  static final _fold = Path()
    ..moveTo(6, 134)
    ..lineTo(140, 206)
    ..lineTo(274, 134);
  static const _foldWidth = 10.0;

  static Paint _fill(Color color) => Paint()
    ..color = color
    ..isAntiAlias = true;

  static Paint _stroke(Color color, double width) => Paint()
    ..color = color
    ..style = PaintingStyle.stroke
    ..strokeWidth = width
    ..strokeCap = StrokeCap.round
    ..strokeJoin = StrokeJoin.round
    ..isAntiAlias = true;

  void _paintColour(Canvas canvas) {
    final coin = _coinCentre.translate(0, coinDrop);
    canvas
      ..drawPath(_flap, _fill(BrandColors.flap))
      ..drawCircle(coin, _coinRadius, _fill(BrandColors.coin))
      ..drawCircle(coin, _ringRadius, _stroke(BrandColors.coinRing, _ringWidth))
      ..drawRRect(_pocket, _fill(BrandColors.envelope))
      ..drawPath(_fold, _stroke(BrandColors.fold, _foldWidth));
  }

  void _paintMonochrome(Canvas canvas) {
    const white = Color(0xFFFFFFFF);
    final clear = Paint()..blendMode = BlendMode.clear;
    canvas
      ..saveLayer(const Rect.fromLTWH(-20, 0, 320, 300), Paint())
      ..drawPath(_flap, _fill(white))
      // A gap around the coin, so that it stands apart from the flap.
      ..drawCircle(_coinCentre, _coinRadius + 8, clear)
      ..drawCircle(_coinCentre, _coinRadius, _fill(white))
      ..drawCircle(
        _coinCentre,
        _ringRadius,
        Paint()
          ..blendMode = BlendMode.clear
          ..style = PaintingStyle.stroke
          ..strokeWidth = _ringWidth,
      )
      // The same gap above the pocket, where the coin goes in.
      ..drawRRect(_pocket.inflate(8), clear)
      ..drawRRect(_pocket, _fill(white))
      ..drawPath(
        _fold,
        Paint()
          ..blendMode = BlendMode.clear
          ..style = PaintingStyle.stroke
          ..strokeWidth = _foldWidth
          ..strokeCap = StrokeCap.round
          ..strokeJoin = StrokeJoin.round,
      )
      ..restore();
  }

  @override
  bool shouldRepaint(EnveloMarkPainter oldDelegate) =>
      oldDelegate.style != style ||
      oldDelegate.widthFactor != widthFactor ||
      oldDelegate.coinDrop != coinDrop;
}

/// The mark on its tile: the accent, a rounded square (or a full square
/// for the adaptive icon's background, drawn by the system).
class EnveloTilePainter extends CustomPainter {
  const EnveloTilePainter({this.cornerFactor = tileCorner});

  /// The tile's corner radius, as a fraction of its side.
  final double cornerFactor;

  /// The corner of the rounded square, as on a squircle launcher.
  static const tileCorner = 0.23;

  /// The mark's width on its tile: the same in every image.
  static const markWidth = 0.62;

  @override
  void paint(Canvas canvas, Size size) {
    canvas.drawRRect(
      RRect.fromRectAndRadius(
        Offset.zero & size,
        Radius.circular(size.shortestSide * cornerFactor),
      ),
      Paint()
        ..color = BrandColors.accent
        ..isAntiAlias = true,
    );
    const EnveloMarkPainter(widthFactor: markWidth).paint(canvas, size);
  }

  @override
  bool shouldRepaint(EnveloTilePainter oldDelegate) =>
      oldDelegate.cornerFactor != cornerFactor;
}

/// The mark in the app (R8): a picture labelled "Envelo", never a button.
class EnveloLogo extends StatelessWidget {
  const EnveloLogo({this.size = 40, super.key});

  final double size;

  @override
  Widget build(BuildContext context) => Semantics(
    container: true,
    label: AppLocalizations.of(context).appLogoLabel,
    image: true,
    excludeSemantics: true,
    child: CustomPaint(
      size: Size.square(size),
      painter: const EnveloTilePainter(),
    ),
  );
}
