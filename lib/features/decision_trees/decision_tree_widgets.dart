import 'package:material_ui/material_ui.dart';

import '../../app/theme/app_theme.dart';

/// AHA/ASA Class of Recommendation (COR) visual classification.
enum GuidelineCor {
  cor1,
  cor2a,
  cor2b,
  cor3NoBenefit,
  cor3Harm,
}

extension GuidelineCorPresentation on GuidelineCor {
  String get shortLabel => switch (this) {
        GuidelineCor.cor1 => 'COR 1',
        GuidelineCor.cor2a => 'COR 2a',
        GuidelineCor.cor2b => 'COR 2b',
        GuidelineCor.cor3NoBenefit => 'COR 3: No Benefit',
        GuidelineCor.cor3Harm => 'COR 3: Harm',
      };

  IconData get icon => switch (this) {
        GuidelineCor.cor1 => Icons.check_circle_outline_rounded,
        GuidelineCor.cor2a => Icons.recommend_outlined,
        GuidelineCor.cor2b => Icons.help_outline_rounded,
        GuidelineCor.cor3NoBenefit => Icons.do_not_disturb_alt_rounded,
        GuidelineCor.cor3Harm => Icons.dangerous_outlined,
      };

  (Color foreground, Color surface) colors(ClinicalPalette palette) =>
      switch (this) {
        GuidelineCor.cor1 => (palette.clear, palette.clearSurface),
        GuidelineCor.cor2a => (palette.accent, palette.accentSurface),
        GuidelineCor.cor2b => (palette.caution, palette.cautionSurface),
        GuidelineCor.cor3NoBenefit => (
            palette.pediatric,
            palette.pediatricSurface,
          ),
        GuidelineCor.cor3Harm => (palette.critical, palette.criticalSurface),
      };
}

/// Color-blind & WCAG AAA safe COR badge (`COR · LOE`).
class CorLoeBadge extends StatelessWidget {
  const CorLoeBadge({
    super.key,
    required this.cor,
    required this.loe,
  });

  final GuidelineCor cor;
  final String loe;

  @override
  Widget build(BuildContext context) {
    final palette = ClinicalPalette.of(context);
    final (fg, bg) = cor.colors(palette);

    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 3),
      decoration: BoxDecoration(
        color: bg,
        borderRadius: BorderRadius.circular(7),
        border: Border.all(color: fg, width: palette.borderWidth),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          Icon(cor.icon, size: 13, color: fg),
          const SizedBox(width: 4),
          Flexible(
            child: Text(
              '${cor.shortLabel} · LOE $loe',
              style: TextStyle(
                fontSize: 11,
                fontWeight: FontWeight.w800,
                color: fg,
              ),
            ),
          ),
        ],
      ),
    );
  }
}

/// Compact metadata badge (guideline section, trial tag, or numeric target).
class MetaTagBadge extends StatelessWidget {
  const MetaTagBadge({
    super.key,
    required this.label,
    this.foreground,
    this.background,
    this.icon,
  });

  final String label;
  final Color? foreground;
  final Color? background;
  final IconData? icon;

  @override
  Widget build(BuildContext context) {
    final palette = ClinicalPalette.of(context);
    final fg = foreground ?? palette.onSurface;
    final bg = background ?? palette.surface;
    final borderColor = foreground ??
        (palette.isHighContrast ? palette.strongBorder : palette.border);

    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 3),
      decoration: BoxDecoration(
        color: bg,
        borderRadius: BorderRadius.circular(7),
        border: Border.all(color: borderColor, width: palette.borderWidth),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          if (icon != null) ...[
            Icon(icon, size: 13, color: fg),
            const SizedBox(width: 4),
          ],
          Flexible(
            child: Text(
              label,
              style: TextStyle(
                fontSize: 11,
                fontWeight: FontWeight.w700,
                color: fg,
              ),
            ),
          ),
        ],
      ),
    );
  }
}

/// Compact COR legend bar at top of each decision tree.
class DecisionCorLegendBar extends StatelessWidget {
  const DecisionCorLegendBar({super.key});

  @override
  Widget build(BuildContext context) {
    final palette = ClinicalPalette.of(context);
    return Container(
      width: double.infinity,
      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 8),
      decoration: BoxDecoration(
        color: palette.cardSurface,
        borderRadius: BorderRadius.circular(10),
        border: Border.all(
          color: palette.isHighContrast ? palette.strongBorder : palette.border,
          width: palette.borderWidth,
        ),
      ),
      child: Wrap(
        spacing: 6,
        runSpacing: 6,
        children: [
          for (final entry in const [
            (GuidelineCor.cor1, 'COR 1 Strong'),
            (GuidelineCor.cor2a, 'COR 2a Moderate'),
            (GuidelineCor.cor2b, 'COR 2b Weak'),
            (GuidelineCor.cor3NoBenefit, 'COR 3 No Benefit'),
            (GuidelineCor.cor3Harm, 'COR 3 Harm'),
          ])
            _LegendChip(cor: entry.$1, label: entry.$2),
        ],
      ),
    );
  }
}

class _LegendChip extends StatelessWidget {
  const _LegendChip({required this.cor, required this.label});

  final GuidelineCor cor;
  final String label;

  @override
  Widget build(BuildContext context) {
    final palette = ClinicalPalette.of(context);
    final (fg, bg) = cor.colors(palette);
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 7, vertical: 2),
      decoration: BoxDecoration(
        color: bg,
        borderRadius: BorderRadius.circular(6),
        border: Border.all(color: fg, width: palette.borderWidth),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          Icon(cor.icon, size: 12, color: fg),
          const SizedBox(width: 4),
          Flexible(
            child: Text(
              label,
              style: TextStyle(
                fontSize: 11,
                fontWeight: FontWeight.w800,
                color: fg,
              ),
            ),
          ),
        ],
      ),
    );
  }
}

/// Vertical directional tree connector linking decision nodes.
class TreeBranchConnector extends StatelessWidget {
  const TreeBranchConnector({
    super.key,
    required this.label,
    this.color,
  });

  final String label;
  final Color? color;

  @override
  Widget build(BuildContext context) {
    final palette = ClinicalPalette.of(context);
    final c = color ?? palette.accent;
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 4),
      child: Row(
        children: [
          const SizedBox(width: 18),
          Container(
            width: 2.5,
            height: 22,
            color: c,
          ),
          const SizedBox(width: 8),
          Icon(Icons.subdirectory_arrow_right_rounded, size: 16, color: c),
          const SizedBox(width: 4),
          Expanded(
            child: Text(
              label,
              style: Theme.of(context).textTheme.labelMedium?.copyWith(
                    fontWeight: FontWeight.w800,
                    color: c,
                  ),
            ),
          ),
        ],
      ),
    );
  }
}

/// Root clinical decision prompt banner ("Entry Node").
class TreeRootBanner extends StatelessWidget {
  const TreeRootBanner({
    super.key,
    required this.icon,
    required this.title,
    required this.subtitle,
    this.accentColor,
    this.surfaceColor,
  });

  final IconData icon;
  final String title;
  final String subtitle;
  final Color? accentColor;
  final Color? surfaceColor;

  @override
  Widget build(BuildContext context) {
    final palette = ClinicalPalette.of(context);
    final theme = Theme.of(context);
    final accent = accentColor ?? palette.accent;
    final surface = surfaceColor ?? palette.accentSurface;

    return Container(
      width: double.infinity,
      padding: const EdgeInsets.all(12),
      decoration: BoxDecoration(
        color: surface,
        borderRadius: BorderRadius.circular(12),
        border: Border.all(color: accent, width: palette.borderWidth),
      ),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Padding(
            padding: const EdgeInsets.only(top: 1),
            child: Icon(icon, size: 20, color: accent),
          ),
          const SizedBox(width: 10),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  title,
                  style: theme.textTheme.titleSmall?.copyWith(
                    fontWeight: FontWeight.w800,
                    color: palette.onSurface,
                  ),
                ),
                const SizedBox(height: 2),
                Text(
                  subtitle,
                  style: theme.textTheme.bodySmall?.copyWith(
                    color: palette.onSurface,
                    height: 1.35,
                  ),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}

/// Scannable recommendation leaf card inside a decision branch.
class RecommendationNodeCard extends StatelessWidget {
  const RecommendationNodeCard({
    super.key,
    required this.cor,
    required this.loe,
    required this.sectionTag,
    required this.headline,
    required this.summary,
    this.targetHighlight,
    this.trialTags = const [],
    this.bullets = const [],
  });

  final GuidelineCor cor;
  final String loe;
  final String sectionTag;
  final String headline;
  final String summary;
  final String? targetHighlight;
  final List<String> trialTags;
  final List<String> bullets;

  @override
  Widget build(BuildContext context) {
    final palette = ClinicalPalette.of(context);
    final theme = Theme.of(context);
    final (fg, bg) = cor.colors(palette);
    final isHarm = cor == GuidelineCor.cor3Harm;

    return Container(
      width: double.infinity,
      padding: const EdgeInsets.all(12),
      decoration: BoxDecoration(
        color: isHarm ? bg : palette.surface,
        borderRadius: BorderRadius.circular(12),
        border: Border.all(
          color: fg,
          width: isHarm
              ? (palette.isHighContrast ? 2.5 : 1.75)
              : palette.borderWidth,
        ),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Wrap(
            spacing: 6,
            runSpacing: 6,
            crossAxisAlignment: WrapCrossAlignment.center,
            children: [
              CorLoeBadge(cor: cor, loe: loe),
              MetaTagBadge(
                label: sectionTag,
                foreground: palette.mutedText,
                background: palette.cardSurface,
              ),
              for (final trial in trialTags)
                MetaTagBadge(
                  label: trial,
                  foreground: palette.onSurface,
                  background: palette.cardSurface,
                ),
            ],
          ),
          if (targetHighlight != null) ...[
            const SizedBox(height: 8),
            Container(
              width: double.infinity,
              padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 7),
              decoration: BoxDecoration(
                color: isHarm ? palette.surface : bg,
                borderRadius: BorderRadius.circular(8),
                border: Border.all(color: fg, width: palette.borderWidth),
              ),
              child: Text(
                targetHighlight!,
                style: theme.textTheme.titleSmall?.copyWith(
                  fontWeight: FontWeight.w900,
                  color: fg,
                ),
              ),
            ),
          ],
          const SizedBox(height: 8),
          Text(
            headline,
            style: theme.textTheme.titleSmall?.copyWith(
              fontWeight: FontWeight.w800,
              color: palette.onSurface,
            ),
          ),
          const SizedBox(height: 4),
          Text(
            summary,
            style: theme.textTheme.bodySmall?.copyWith(
              color: palette.onSurface,
              height: 1.4,
            ),
          ),
          if (bullets.isNotEmpty) ...[
            const SizedBox(height: 8),
            for (final bullet in bullets) ...[
              Padding(
                padding: const EdgeInsets.only(bottom: 4),
                child: Row(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Padding(
                      padding: const EdgeInsets.only(top: 6),
                      child: Icon(Icons.circle, size: 5, color: fg),
                    ),
                    const SizedBox(width: 8),
                    Expanded(
                      child: Text(
                        bullet,
                        style: theme.textTheme.bodySmall?.copyWith(
                          color: palette.onSurface,
                          height: 1.38,
                        ),
                      ),
                    ),
                  ],
                ),
              ),
            ],
          ],
        ],
      ),
    );
  }
}

/// High-level clinical branch section container.
class DecisionBranchSection extends StatelessWidget {
  const DecisionBranchSection({
    super.key,
    required this.icon,
    required this.title,
    required this.sourceLabel,
    required this.accentColor,
    required this.surfaceColor,
    required this.children,
    this.subtitle,
  });

  final IconData icon;
  final String title;
  final String sourceLabel;
  final Color accentColor;
  final Color surfaceColor;
  final String? subtitle;
  final List<Widget> children;

  @override
  Widget build(BuildContext context) {
    final palette = ClinicalPalette.of(context);
    final theme = Theme.of(context);

    return Card(
      clipBehavior: Clip.antiAlias,
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(14),
        side: BorderSide(
          color: palette.isHighContrast
              ? accentColor
              : accentColor.withValues(alpha: 0.55),
          width: palette.borderWidth,
        ),
      ),
      child: Padding(
        padding: const EdgeInsets.all(14),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Row(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Container(
                  width: 36,
                  height: 36,
                  decoration: BoxDecoration(
                    color: surfaceColor,
                    borderRadius: BorderRadius.circular(9),
                    border: Border.all(
                      color: accentColor,
                      width: palette.borderWidth,
                    ),
                  ),
                  child: Icon(icon, size: 20, color: accentColor),
                ),
                const SizedBox(width: 10),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        title,
                        style: theme.textTheme.titleMedium?.copyWith(
                          fontWeight: FontWeight.w800,
                          color: palette.onSurface,
                        ),
                      ),
                      const SizedBox(height: 3),
                      MetaTagBadge(
                        label: sourceLabel,
                        foreground: accentColor,
                        background: surfaceColor,
                      ),
                    ],
                  ),
                ),
              ],
            ),
            if (subtitle != null) ...[
              const SizedBox(height: 8),
              Text(
                subtitle!,
                style: theme.textTheme.bodySmall?.copyWith(
                  color: palette.mutedText,
                  height: 1.35,
                ),
              ),
            ],
            const SizedBox(height: 12),
            ...children,
          ],
        ),
      ),
    );
  }
}

/// Touch-target-safe (`>= 48pt` padded) filter chip wrapper for flowsheets.
class FlowsheetFilterChip extends StatelessWidget {
  const FlowsheetFilterChip({
    super.key,
    required this.label,
    required this.selected,
    required this.onSelected,
    this.selectedColor,
  });

  final String label;
  final bool selected;
  final ValueChanged<bool> onSelected;
  final Color? selectedColor;

  @override
  Widget build(BuildContext context) {
    return ChoiceChip(
      label: Text(label),
      selected: selected,
      selectedColor: selectedColor,
      visualDensity: VisualDensity.standard,
      materialTapTargetSize: MaterialTapTargetSize.padded,
      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 8),
      onSelected: onSelected,
    );
  }
}

/// Independent non-affiliation footer note shared across all 5 Flowsheets.
class FlowsheetIndependentFooterNote extends StatelessWidget {
  const FlowsheetIndependentFooterNote({
    super.key,
    this.referenceLabel = 'AHA/ASA & ACC/AHA Guideline Reference',
  });

  final String referenceLabel;

  @override
  Widget build(BuildContext context) {
    final palette = ClinicalPalette.of(context);
    final theme = Theme.of(context);
    return Text(
      'Offline & Zero-PHI · $referenceLabel · '
      'Independent educational reference — not affiliated with or endorsed by AHA/ASA or ACC',
      textAlign: TextAlign.center,
      style: theme.textTheme.labelSmall?.copyWith(
        color: palette.mutedText,
        height: 1.35,
      ),
    );
  }
}

/// Offline guideline citation & clinical framing footer card.
class GuidelineCitationsFooter extends StatelessWidget {
  const GuidelineCitationsFooter({
    super.key,
    required this.citations,
  });

  final List<String> citations;

  @override
  Widget build(BuildContext context) {
    final palette = ClinicalPalette.of(context);
    final theme = Theme.of(context);

    return Container(
      width: double.infinity,
      padding: const EdgeInsets.all(12),
      decoration: BoxDecoration(
        color: palette.cardSurface,
        borderRadius: BorderRadius.circular(12),
        border: Border.all(
          color: palette.isHighContrast ? palette.strongBorder : palette.border,
          width: palette.borderWidth,
        ),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Icon(Icons.menu_book_outlined, size: 16, color: palette.accent),
              const SizedBox(width: 6),
              Expanded(
                child: Text(
                  'Authoritative AHA/ASA & ACC/AHA Guideline Sources',
                  style: theme.textTheme.labelLarge?.copyWith(
                    fontWeight: FontWeight.w800,
                    color: palette.onSurface,
                  ),
                ),
              ),
            ],
          ),
          const SizedBox(height: 6),
          for (final cite in citations) ...[
            Padding(
              padding: const EdgeInsets.only(bottom: 4),
              child: Text(
                '• $cite',
                style: theme.textTheme.bodySmall?.copyWith(
                  color: palette.mutedText,
                  height: 1.35,
                ),
              ),
            ),
          ],
          const Divider(height: 14),
          Text(
            'Independent educational reference — not affiliated with or endorsed '
            'by AHA/ASA or ACC. Not a medical device, clinical service, '
            'diagnostic tool, or drug dosing calculator. Independent clinical '
            'judgment and institutional protocols always supersede.',
            style: theme.textTheme.bodySmall?.copyWith(
              color: palette.mutedText,
              fontStyle: FontStyle.italic,
              height: 1.35,
            ),
          ),
        ],
      ),
    );
  }
}
