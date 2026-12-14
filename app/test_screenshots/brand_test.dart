// The images of the brand (spec 0005), rendered from the one drawing in
// lib/src/brand/envelo_mark.dart (R9) and compared with the committed
// ones, like the screenshots: see docs/screenshots/README.md.
import 'dart:math' as math;
import 'dart:ui' as ui;

import 'package:envelo/src/brand/envelo_mark.dart';
import 'package:flutter/rendering.dart' show RenderRepaintBoundary;
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';

/// Android's screen densities and their scale from mdpi.
const _densities = {
  'mdpi': 1.0,
  'hdpi': 1.5,
  'xhdpi': 2.0,
  'xxhdpi': 3.0,
  'xxxhdpi': 4.0,
};

const _res = '../android/app/src/main/res';

/// The adaptive icon's layers are 108 dp; launchers show the central
/// 72 dp, and no mask cuts the central circle of 66 dp (R4).
const _layer = 108.0;
const _visible = 72.0;
const _safeDiameter = 66.0;

/// The mark on the adaptive layers: as wide as on every tile, measured on
/// the visible part.
const _layerMarkWidth = EnveloTilePainter.markWidth * _visible / _layer;

/// The legacy icon, for launchers without adaptive icons: 48 dp.
const _legacy = 48.0;

/// The launch screen's mark (R6): a 128 dp tile, inside the 192 dp circle
/// that Android 12+ keeps of its 288 dp splash icon.
const _launch = 128.0;

final _key = GlobalKey();

Future<ui.Image> _render(
  WidgetTester tester,
  Widget child,
  double pixelRatio,
) async {
  await tester.pumpWidget(
    Directionality(
      textDirection: TextDirection.ltr,
      child: Center(
        child: RepaintBoundary(key: _key, child: child),
      ),
    ),
  );
  final boundary = tester.renderObject<RenderRepaintBoundary>(find.byKey(_key));
  final image = await tester.runAsync<ui.Image>(
    () => boundary.toImage(pixelRatio: pixelRatio),
  );
  addTearDown(image!.dispose);
  return image;
}

Widget _paint(double side, CustomPainter painter) =>
    CustomPaint(size: Size.square(side), painter: painter);

/// The pixels farther than [radius] from the image's centre that are not
/// fully transparent.
Future<int> _pixelsOutside(
  WidgetTester tester,
  ui.Image image,
  double radius,
) async {
  final bytes = await tester.runAsync(
    () => image.toByteData(format: ui.ImageByteFormat.rawRgba),
  );
  final centre = image.width / 2;
  var outside = 0;
  for (var y = 0; y < image.height; y++) {
    for (var x = 0; x < image.width; x++) {
      final distance = math.sqrt(
        math.pow(x + 0.5 - centre, 2) + math.pow(y + 0.5 - centre, 2),
      );
      if (distance > radius &&
          bytes!.getUint8((y * image.width + x) * 4 + 3) > 0) {
        outside++;
      }
    }
  }
  return outside;
}

void main() {
  group('Android icon', () {
    for (final MapEntry(key: density, value: scale) in _densities.entries) {
      testWidgets('legacy $density', (tester) async {
        final image = await _render(
          tester,
          _paint(_legacy, const EnveloTilePainter()),
          scale,
        );
        await expectLater(
          image,
          matchesGoldenFile('$_res/mipmap-$density/ic_launcher.png'),
        );
      });

      for (final (name, style) in [
        ('foreground', MarkStyle.colour),
        ('monochrome', MarkStyle.monochrome),
      ]) {
        testWidgets('$name $density', (tester) async {
          final image = await _render(
            tester,
            _paint(
              _layer,
              EnveloMarkPainter(style: style, widthFactor: _layerMarkWidth),
            ),
            scale,
          );
          await expectLater(
            image,
            matchesGoldenFile('$_res/mipmap-$density/ic_launcher_$name.png'),
          );
        });
      }

      testWidgets('launch screen $density', (tester) async {
        final image = await _render(
          tester,
          _paint(_launch, const EnveloTilePainter()),
          scale,
        );
        await expectLater(
          image,
          matchesGoldenFile('$_res/drawable-$density/launch_mark.png'),
        );
      });
    }

    for (final style in MarkStyle.values) {
      testWidgets('R4: the ${style.name} layer stays in the safe zone', (
        tester,
      ) async {
        const scale = 4.0;
        final image = await _render(
          tester,
          _paint(
            _layer,
            EnveloMarkPainter(style: style, widthFactor: _layerMarkWidth),
          ),
          scale,
        );
        expect(
          await _pixelsOutside(tester, image, _safeDiameter / 2 * scale),
          0,
        );
      });
    }
  });

  group('READMEs', () {
    testWidgets('the mark', (tester) async {
      final image = await _render(
        tester,
        _paint(128, const EnveloTilePainter()),
        2,
      );
      await expectLater(image, matchesGoldenFile('../../docs/brand/mark.png'));
    });

    // The icon of the app's page in F-Droid clients, read from the fastlane
    // metadata (ADR 0015): 512 × 512 pixels, in each language's folder.
    for (final locale in ['en-US', 'fr-FR']) {
      testWidgets('the F-Droid icon, $locale', (tester) async {
        final image = await _render(
          tester,
          _paint(128, const EnveloTilePainter()),
          4,
        );
        await expectLater(
          image,
          matchesGoldenFile(
            '../../fastlane/metadata/android/$locale/images/icon.png',
          ),
        );
      });
    }

    // R7: the mark and "Envelo" in Manrope ExtraBold, for GitHub's light
    // and dark modes.
    for (final (theme, ink) in [
      ('light', const Color(0xFF15171A)),
      ('dark', const Color(0xFFF1F2F4)),
    ]) {
      testWidgets('the wordmark, $theme', (tester) async {
        final image = await _render(
          tester,
          Row(
            mainAxisSize: MainAxisSize.min,
            children: [
              _paint(64, const EnveloTilePainter()),
              const SizedBox(width: 16),
              Text(
                'Envelo',
                textScaler: TextScaler.noScaling,
                style: TextStyle(
                  fontFamily: 'Manrope',
                  fontWeight: FontWeight.w800,
                  fontSize: 52,
                  height: 1,
                  letterSpacing: -1,
                  color: ink,
                ),
              ),
            ],
          ),
          2,
        );
        await expectLater(
          image,
          matchesGoldenFile('../../docs/brand/wordmark-$theme.png'),
        );
      });
    }
  });
}
