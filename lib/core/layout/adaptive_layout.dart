import 'dart:math' as math;
import 'dart:ui' show DisplayFeature, DisplayFeatureState, DisplayFeatureType;

import 'package:material_ui/material_ui.dart';

import '../../app/theme/app_theme.dart';

/// Canonical layout tiers across Compact iPhone, Dual-Screen / Foldable, and Large Tablets.
enum AdaptiveLayoutClass {
  /// `< 640dp` — Compact iPhone / cover screen / narrow slide-over.
  compact,

  /// `640–1023dp` — iPhone Dual-Screen unfolded (~720–880), Android Foldable unfolded, iPad Split View.
  dualPane,

  /// `>= 1024dp` — Full iPad Landscape / Desktop / Wide Display.
  expanded,
}

/// Optional 1-tap pane expansion state for dual-pane clinical cockpits.
enum DualPaneFocus { split, leftOnly, rightOnly }

@immutable
class DualPaneSplitGeometry {
  const DualPaneSplitGeometry({
    required this.leftWidth,
    required this.gapWidth,
    required this.rightWidth,
    required this.alignedToPhysicalHinge,
  });

  final double leftWidth;
  final double gapWidth;
  final double rightWidth;
  final bool alignedToPhysicalHinge;
}

/// Hinge- and fold-aware adaptive geometry computed from [MediaQuery.sizeOf] and
/// [MediaQuery.displayFeaturesOf] with zero third-party dependencies.
@immutable
class AdaptiveLayoutMetrics {
  const AdaptiveLayoutMetrics({
    required this.screenSize,
    required this.leadingInset,
    required this.availableWidth,
    required this.layoutClass,
    required this.verticalHinge,
    required this.horizontalHinge,
    required this.isTabletopPosture,
  });

  static const double kDualPaneBreakpoint = 640.0;
  static const double kExpandedBreakpoint = 1024.0;
  static const double kRailCompactWidth = 72.0;
  static const double kRailExtendedWidth = 184.0;

  final Size screenSize;

  /// Horizontal inset already consumed on the leading edge (e.g. a `NavigationRail`).
  final double leadingInset;

  /// Remaining horizontal width after subtracting [leadingInset].
  final double availableWidth;

  final AdaptiveLayoutClass layoutClass;

  /// Screen-space [Rect] of a vertical fold/hinge bisecting left & right screens, if present.
  final Rect? verticalHinge;

  /// Screen-space [Rect] of a horizontal fold/hinge (e.g. tent/tabletop posture), if present.
  final Rect? horizontalHinge;

  /// True when a horizontal fold is half-opened (tabletop bedside posture).
  final bool isTabletopPosture;

  bool get isCompact => layoutClass == AdaptiveLayoutClass.compact;
  bool get isDualPane => layoutClass != AdaptiveLayoutClass.compact;
  bool get isExpanded => layoutClass == AdaptiveLayoutClass.expanded;
  bool get hasVerticalHinge => verticalHinge != null;

  /// Inspects [MediaQuery.sizeOf] and [MediaQuery.displayFeaturesOf] to compute
  /// hinge-aware layout geometry cleanly.
  ///
  /// Pass [leadingInset] when this view sits beside a fixed leading rail so
  /// [availableWidth] and [computeSplit] align panes with a physical crease
  /// without straddling the hinge.
  static AdaptiveLayoutMetrics of(
    BuildContext context, {
    double leadingInset = 0.0,
  }) {
    final size = MediaQuery.sizeOf(context);
    final features = MediaQuery.displayFeaturesOf(context);
    final effectiveInset = math.max(0.0, leadingInset);
    final available = math.max(0.0, size.width - effectiveInset);

    Rect? vHinge;
    Rect? hHinge;
    bool tabletop = false;

    for (final DisplayFeature f in features) {
      final isFoldOrHinge = f.type == DisplayFeatureType.hinge ||
          f.type == DisplayFeatureType.fold;
      if (!isFoldOrHinge) continue;

      final b = f.bounds;
      final spansVertically =
          b.height >= size.height * 0.80 && b.left > 0 && b.right < size.width;
      final spansHorizontally =
          b.width >= size.width * 0.80 && b.top > 0 && b.bottom < size.height;

      // Separating hinges OR any vertical fold in dual-screen book posture.
      if (spansVertically &&
          (f.type == DisplayFeatureType.hinge ||
              f.state == DisplayFeatureState.postureHalfOpened ||
              f.state == DisplayFeatureState.postureFlat)) {
        vHinge = b;
      } else if (spansHorizontally) {
        hHinge = b;
        if (f.state == DisplayFeatureState.postureHalfOpened) {
          tabletop = true;
        }
      }
    }

    final AdaptiveLayoutClass layoutClass;
    if (available >= kExpandedBreakpoint) {
      layoutClass = AdaptiveLayoutClass.expanded;
    } else if (available >= kDualPaneBreakpoint || vHinge != null) {
      layoutClass = AdaptiveLayoutClass.dualPane;
    } else {
      layoutClass = AdaptiveLayoutClass.compact;
    }

    return AdaptiveLayoutMetrics(
      screenSize: size,
      leadingInset: effectiveInset,
      availableWidth: available,
      layoutClass: layoutClass,
      verticalHinge: vHinge,
      horizontalHinge: hHinge,
      isTabletopPosture: tabletop,
    );
  }

  /// Computes exact pixel widths for Left Pane, Center Hinge/Divider, and Right Pane,
  /// accounting for any [leadingInset] (such as a `NavigationRail`) so the split
  /// stays aligned with a physical hinge whenever one exists.
  DualPaneSplitGeometry computeSplit({
    double? leadingInset,
    double? constrainedWidth,
    double leftFraction = 0.44,
    double minLeftWidth = 260.0,
    double maxLeftWidth = 440.0,
    double hairlineWidth = 1.0,
  }) {
    final inset = math.max(0.0, leadingInset ?? this.leadingInset);
    final totalAvailable = constrainedWidth != null
        ? math.max(0.0, constrainedWidth)
        : math.max(0.0, screenSize.width - inset);
    final hinge = verticalHinge;

    if (hinge != null) {
      final left = math.max(0.0, hinge.left - inset);
      final gap = math.max(hinge.width, hairlineWidth);
      final right = math.max(0.0, totalAvailable - left - gap);
      if (left >= 200.0 && right >= 220.0) {
        return DualPaneSplitGeometry(
          leftWidth: left,
          gapWidth: gap,
          rightWidth: right,
          alignedToPhysicalHinge: true,
        );
      }
    }

    final usable = math.max(0.0, totalAvailable - hairlineWidth);
    final effectiveMin = math.min(minLeftWidth, usable * 0.45);
    final effectiveMax = math.max(
      effectiveMin,
      math.min(maxLeftWidth, usable * 0.55),
    );
    final left = (usable * leftFraction).clamp(effectiveMin, effectiveMax);
    final right = math.max(0.0, usable - left);

    return DualPaneSplitGeometry(
      leftWidth: left,
      gapWidth: hairlineWidth,
      rightWidth: right,
      alignedToPhysicalHinge: false,
    );
  }
}

/// Reusable hinge-aware 2-pane split container with optional 1-tap pane focus override.
class DualPaneSplitView extends StatelessWidget {
  const DualPaneSplitView({
    super.key,
    required this.left,
    required this.right,
    this.leadingInset = 0.0,
    this.leftFraction = 0.44,
    this.minLeftWidth = 260.0,
    this.maxLeftWidth = 440.0,
    this.focus = DualPaneFocus.split,
    this.leftBackground,
    this.rightBackground,
  });

  final Widget left;
  final Widget right;
  final double leadingInset;
  final double leftFraction;
  final double minLeftWidth;
  final double maxLeftWidth;
  final DualPaneFocus focus;
  final Color? leftBackground;
  final Color? rightBackground;

  @override
  Widget build(BuildContext context) {
    final palette = ClinicalPalette.of(context);
    final metrics = AdaptiveLayoutMetrics.of(
      context,
      leadingInset: leadingInset,
    );

    if (focus == DualPaneFocus.leftOnly) {
      return ColoredBox(
        color: leftBackground ?? palette.background,
        child: left,
      );
    }
    if (focus == DualPaneFocus.rightOnly) {
      return ColoredBox(
        color: rightBackground ?? palette.background,
        child: right,
      );
    }

    final dividerThickness = palette.isHighContrast ? 1.5 : 1.0;
    final dividerColor =
        palette.isHighContrast ? palette.strongBorder : palette.border;

    return LayoutBuilder(
      builder: (context, constraints) {
        final parentWidth = constraints.maxWidth.isFinite
            ? constraints.maxWidth
            : metrics.availableWidth;
        final effectiveLeadingInset =
            (leadingInset > 0 && parentWidth < metrics.screenSize.width)
                ? (metrics.screenSize.width - parentWidth)
                : leadingInset;
        final split = metrics.computeSplit(
          leadingInset: effectiveLeadingInset,
          constrainedWidth: parentWidth,
          leftFraction: leftFraction,
          minLeftWidth: minLeftWidth,
          maxLeftWidth: maxLeftWidth,
          hairlineWidth: dividerThickness,
        );

        return Row(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            SizedBox(
              width: split.leftWidth,
              child: ColoredBox(
                color: leftBackground ?? palette.background,
                child: left,
              ),
            ),
            if (split.alignedToPhysicalHinge && split.gapWidth > 4.0)
              SizedBox(
                key: const Key('dual_pane_physical_hinge_gap'),
                width: split.gapWidth,
                child: ColoredBox(color: palette.background),
              )
            else
              Container(
                key: const Key('dual_pane_divider'),
                width: split.gapWidth,
                color: dividerColor,
              ),
            Expanded(
              child: ColoredBox(
                color: rightBackground ?? palette.background,
                child: right,
              ),
            ),
          ],
        );
      },
    );
  }
}

/// Comfortable reading-width container for single-flow screens (Settings, Legal, ToS).
class CenteredReadingContainer extends StatelessWidget {
  const CenteredReadingContainer({
    super.key,
    required this.child,
    this.maxWidth = 720.0,
  });

  final Widget child;
  final double maxWidth;

  @override
  Widget build(BuildContext context) {
    return Align(
      alignment: Alignment.topCenter,
      heightFactor: 1.0,
      child: ConstrainedBox(
        constraints: BoxConstraints(maxWidth: maxWidth),
        child: child,
      ),
    );
  }
}
