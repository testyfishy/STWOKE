import 'package:material_ui/material_ui.dart';

import '../../app/theme/app_theme.dart';

/// Transparent-background, razor-sharp vector line-art funny brain icon for STWOKE.
///
/// Renders a playful, quirky neurologist's brain silhouette with symmetric curved
/// cortical gyri/sulci, expressive eyes looking up at a crisp geometric neural
/// spark, and a subtle happy grin. Uses zero background fill and zero outer frame,
/// adapting cleanly across Dark Mode, Light Mode, Color-Blind palettes, and
/// High-Contrast AAA via [Theme.of(context).colorScheme].
class StwokeBrainMark extends StatelessWidget {
  const StwokeBrainMark({
    super.key,
    this.size = 34,
    this.color,
    this.sparkColor,
    this.semanticLabel = 'STWOKE Neurology Brain Logo',
  });

  /// Square bounding dimension of the vector mark in logical pixels.
  final double size;

  /// Optional monochrome override for the brain line-art and facial details.
  /// When null, uses [ColorScheme.primary] for cortical line-art and
  /// [ColorScheme.onSurface] for the playful eyes and smile.
  final Color? color;

  /// Optional override for the top geometric neural spark.
  /// When null, adapts to [ColorScheme.tertiary] (or [ColorScheme.onSurface] in
  /// High-Contrast AAA mode).
  final Color? sparkColor;

  /// Accessibility label exposed via [Semantics].
  final String semanticLabel;

  @override
  Widget build(BuildContext context) {
    final colorScheme = Theme.of(context).colorScheme;
    final palette = Theme.of(context).extension<ClinicalPalette>();
    final isHighContrast = palette?.isHighContrast ?? false;

    final brainColor = color ?? colorScheme.primary;
    final faceColor = color ?? colorScheme.onSurface;
    final boltColor = sparkColor ??
        color ??
        (isHighContrast ? colorScheme.onSurface : colorScheme.tertiary);

    return Semantics(
      label: semanticLabel,
      image: true,
      child: SizedBox(
        width: size,
        height: size,
        child: CustomPaint(
          painter: _StwokeBrainPainter(
            brainColor: brainColor,
            faceColor: faceColor,
            sparkColor: boltColor,
            isHighContrast: isHighContrast,
          ),
        ),
      ),
    );
  }
}

class _StwokeBrainPainter extends CustomPainter {
  const _StwokeBrainPainter({
    required this.brainColor,
    required this.faceColor,
    required this.sparkColor,
    required this.isHighContrast,
  });

  final Color brainColor;
  final Color faceColor;
  final Color sparkColor;
  final bool isHighContrast;

  @override
  void paint(Canvas canvas, Size size) {
    final side = size.shortestSide;
    if (side <= 0) return;

    final dx = (size.width - side) / 2;
    final dy = (size.height - side) / 2;
    final unit = side / 100.0;

    canvas.save();
    canvas.translate(dx, dy);
    canvas.scale(unit, unit);

    final weightBoost = isHighContrast ? 1.15 : 1.0;

    final outlinePaint = Paint()
      ..color = brainColor
      ..style = PaintingStyle.stroke
      ..strokeWidth = 6.0 * weightBoost
      ..strokeCap = StrokeCap.round
      ..strokeJoin = StrokeJoin.round
      ..isAntiAlias = true;

    final sulciPaint = Paint()
      ..color = brainColor
      ..style = PaintingStyle.stroke
      ..strokeWidth = 4.4 * weightBoost
      ..strokeCap = StrokeCap.round
      ..strokeJoin = StrokeJoin.round
      ..isAntiAlias = true;

    final faceStrokePaint = Paint()
      ..color = faceColor
      ..style = PaintingStyle.stroke
      ..strokeWidth = 4.8 * weightBoost
      ..strokeCap = StrokeCap.round
      ..strokeJoin = StrokeJoin.round
      ..isAntiAlias = true;

    final pupilPaint = Paint()
      ..color = faceColor
      ..style = PaintingStyle.fill
      ..isAntiAlias = true;

    final sparkPaint = Paint()
      ..color = sparkColor
      ..style = PaintingStyle.stroke
      ..strokeWidth = 5.4 * weightBoost
      ..strokeCap = StrokeCap.round
      ..strokeJoin = StrokeJoin.round
      ..isAntiAlias = true;

    final sparkTickPaint = Paint()
      ..color = sparkColor
      ..style = PaintingStyle.stroke
      ..strokeWidth = 4.0 * weightBoost
      ..strokeCap = StrokeCap.round
      ..isAntiAlias = true;

    // 1. Geometric vertex-line neural lightning spark above central cleft.
    final sparkPath = Path()
      ..moveTo(53.5, 4.5)
      ..lineTo(44.0, 15.5)
      ..lineTo(54.5, 15.5)
      ..lineTo(46.5, 26.5);
    canvas.drawPath(sparkPath, sparkPaint);

    // Subtle quirky radial spark ticks.
    canvas.drawLine(const Offset(34.0, 10.5), const Offset(38.0, 13.5), sparkTickPaint);
    canvas.drawLine(const Offset(66.0, 10.5), const Offset(62.0, 13.5), sparkTickPaint);

    // 2. Symmetric two-hemisphere lobulated brain silhouette (transparent interior).
    final brainOutline = Path()
      ..moveTo(50.0, 36.0)
      // Right hemisphere (clockwise)
      ..cubicTo(53.5, 28.0, 67.5, 28.0, 72.5, 37.0)
      ..cubicTo(85.0, 35.5, 92.0, 47.0, 86.0, 58.0)
      ..cubicTo(94.5, 67.0, 88.5, 82.0, 75.0, 83.0)
      ..cubicTo(71.0, 93.5, 54.0, 94.0, 50.0, 86.0)
      // Left hemisphere (exact horizontal mirror)
      ..cubicTo(46.0, 94.0, 29.0, 93.5, 25.0, 83.0)
      ..cubicTo(11.5, 82.0, 5.5, 67.0, 14.0, 58.0)
      ..cubicTo(8.0, 47.0, 15.0, 35.5, 27.5, 37.0)
      ..cubicTo(32.5, 28.0, 46.5, 28.0, 50.0, 36.0)
      ..close();
    canvas.drawPath(brainOutline, outlinePaint);

    // 3. Symmetric curved cortical gyri/sulci line-art folds.
    final sulciPath = Path()
      // Top longitudinal fissure + Y-curls
      ..moveTo(50.0, 36.0)
      ..lineTo(50.0, 47.5)
      ..moveTo(50.0, 43.0)
      ..quadraticBezierTo(44.5, 42.0, 40.5, 46.0)
      ..moveTo(50.0, 43.0)
      ..quadraticBezierTo(55.5, 42.0, 59.5, 46.0)
      // Upper-lateral sulci
      ..moveTo(27.5, 37.0)
      ..quadraticBezierTo(28.0, 44.0, 33.0, 46.0)
      ..moveTo(72.5, 37.0)
      ..quadraticBezierTo(72.0, 44.0, 67.0, 46.0)
      // Mid-lateral temporal sulci
      ..moveTo(14.0, 58.0)
      ..quadraticBezierTo(20.0, 58.5, 23.0, 64.0)
      ..moveTo(86.0, 58.0)
      ..quadraticBezierTo(80.0, 58.5, 77.0, 64.0)
      // Lower-medial sulci
      ..moveTo(25.0, 83.0)
      ..quadraticBezierTo(29.0, 77.5, 35.0, 78.5)
      ..moveTo(75.0, 83.0)
      ..quadraticBezierTo(71.0, 77.5, 65.0, 78.5)
      // Bottom central fissure notch
      ..moveTo(50.0, 86.0)
      ..lineTo(50.0, 80.5);
    canvas.drawPath(sulciPath, sulciPaint);

    // 4. Playful quirky neurologist eyes (gazing up toward the neural spark) + grin.
    canvas.drawCircle(const Offset(37.5, 60.0), 7.0, faceStrokePaint);
    canvas.drawCircle(const Offset(62.5, 60.0), 7.0, faceStrokePaint);
    canvas.drawCircle(const Offset(39.0, 58.3), 3.0, pupilPaint);
    canvas.drawCircle(const Offset(61.0, 58.3), 3.0, pupilPaint);

    final smilePath = Path()
      ..moveTo(44.0, 71.5)
      ..quadraticBezierTo(50.0, 77.5, 56.0, 71.5);
    canvas.drawPath(smilePath, faceStrokePaint);

    canvas.restore();
  }

  @override
  bool shouldRepaint(covariant _StwokeBrainPainter oldDelegate) {
    return oldDelegate.brainColor != brainColor ||
        oldDelegate.faceColor != faceColor ||
        oldDelegate.sparkColor != sparkColor ||
        oldDelegate.isHighContrast != isHighContrast;
  }
}
