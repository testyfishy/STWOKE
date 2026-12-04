import 'package:material_ui/material_ui.dart';

import '../../app/theme/app_theme.dart';

/// Canonical ordering of the 10 MCA ASPECTS regions across the two standard
/// axial NCCT levels (Basal Ganglia + Supraganglionic).
const List<String> kAspectsRegionOrder = [
  'C',
  'L',
  'IC',
  'I',
  'M1',
  'M2',
  'M3',
  'M4',
  'M5',
  'M6',
];

const List<String> kAspectsGanglionicRegions = [
  'C',
  'L',
  'IC',
  'I',
  'M1',
  'M2',
  'M3',
];

const List<String> kAspectsSupraganglionicRegions = [
  'M4',
  'M5',
  'M6',
];

const Map<String, String> kAspectsRegionNames = {
  'C': 'Caudate',
  'L': 'Lentiform',
  'IC': 'Internal Capsule',
  'I': 'Insula',
  'M1': 'Anterior MCA cortex',
  'M2': 'Lateral insular MCA',
  'M3': 'Posterior MCA cortex',
  'M4': 'Anterior MCA (superior)',
  'M5': 'Lateral MCA (superior)',
  'M6': 'Posterior MCA (superior)',
};

/// Computes the 0–10 ASPECTS score from the set of infarcted/hypodense regions.
int computeAspectsScore(Set<String> selectedRegions) {
  final validCount = selectedRegions
      .where((r) => kAspectsRegionNames.containsKey(r))
      .length;
  return (10 - validCount).clamp(0, 10);
}

/// Formats an attending-ready ASPECTS readout such as
/// `'Left ASPECTS 7 (I, M2, M5)'` or `'Right ASPECTS 10'`.
String formatAspectsReadout({
  required String side,
  required int score,
  required Set<String> regions,
}) {
  final sideLabel = side == 'right' ? 'Right' : 'Left';
  final ordered = kAspectsRegionOrder.where(regions.contains).toList();
  if (ordered.isEmpty) {
    return '$sideLabel ASPECTS $score';
  }
  return '$sideLabel ASPECTS $score (${ordered.join(', ')})';
}

/// Interactive 2-slice 10-region ASPECTS schematic mirroring for Left / Right
/// hemispheres in standard radiologic axial orientation (patient R on viewer
/// left, patient L on viewer right).
class AspectsMapWidget extends StatelessWidget {
  const AspectsMapWidget({
    super.key,
    required this.side,
    required this.selectedRegions,
    required this.score,
    required this.onToggleRegion,
    this.onClearAll,
  });

  /// `'left'` or `'right'`.
  final String side;
  final Set<String> selectedRegions;
  final int score;
  final ValueChanged<String> onToggleRegion;
  final VoidCallback? onClearAll;

  bool get _isLeftHemisphere => side != 'right';

  @override
  Widget build(BuildContext context) {
    final palette = ClinicalPalette.of(context);
    final theme = Theme.of(context);
    final readout = formatAspectsReadout(
      side: side,
      score: score,
      regions: selectedRegions,
    );
    final scoreColor = score >= 6
        ? palette.clear
        : (score >= 3 ? palette.caution : palette.critical);
    final scoreSurface = score >= 6
        ? palette.clearSurface
        : (score >= 3 ? palette.cautionSurface : palette.criticalSurface);

    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        // Attending readout header + Clear button
        Container(
          padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 8),
          decoration: BoxDecoration(
            color: scoreSurface,
            borderRadius: BorderRadius.circular(10),
            border: Border.all(
              color: scoreColor,
              width: palette.borderWidth,
            ),
          ),
          child: Row(
            children: [
              Expanded(
                child: Text(
                  readout,
                  key: const Key('aspects_map_readout'),
                  style: TextStyle(
                    fontWeight: FontWeight.w800,
                    fontSize: 13,
                    color: scoreColor,
                  ),
                ),
              ),
              if (selectedRegions.isNotEmpty && onClearAll != null)
                TextButton(
                  key: const Key('aspects_map_clear_button'),
                  onPressed: onClearAll,
                  style: TextButton.styleFrom(
                    visualDensity: VisualDensity.compact,
                    foregroundColor: scoreColor,
                    padding: const EdgeInsets.symmetric(horizontal: 8),
                  ),
                  child: const Text(
                    'Reset (10)',
                    style: TextStyle(fontWeight: FontWeight.w700),
                  ),
                ),
            ],
          ),
        ),
        const SizedBox(height: 8),
        Text(
          'Tap affected regions (each deducts 1 pt · Axial CT view: R on left, L on right)',
          style: theme.textTheme.bodySmall?.copyWith(
            color: palette.mutedText,
          ),
        ),
        const SizedBox(height: 10),
        LayoutBuilder(
          builder: (context, constraints) {
            final textScale = MediaQuery.textScalerOf(context).scale(1.0);
            final stackSlices = constraints.maxWidth < 460 || textScale >= 1.2;

            final ganglionic = _AspectsSliceCard(
              title: 'Basal Ganglia Level',
              subtitle: 'C · L · IC · I · M1 · M2 · M3',
              isLeftHemisphere: _isLeftHemisphere,
              isSupraganglionic: false,
              selectedRegions: selectedRegions,
              onToggleRegion: onToggleRegion,
            );
            final supraganglionic = _AspectsSliceCard(
              title: 'Supraganglionic Level',
              subtitle: 'M4 · M5 · M6',
              isLeftHemisphere: _isLeftHemisphere,
              isSupraganglionic: true,
              selectedRegions: selectedRegions,
              onToggleRegion: onToggleRegion,
            );

            if (stackSlices) {
              return Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  ganglionic,
                  const SizedBox(height: 10),
                  supraganglionic,
                ],
              );
            }
            return Row(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Expanded(child: ganglionic),
                const SizedBox(width: 10),
                Expanded(child: supraganglionic),
              ],
            );
          },
        ),
      ],
    );
  }
}

class _AspectsSliceCard extends StatelessWidget {
  const _AspectsSliceCard({
    required this.title,
    required this.subtitle,
    required this.isLeftHemisphere,
    required this.isSupraganglionic,
    required this.selectedRegions,
    required this.onToggleRegion,
  });

  final String title;
  final String subtitle;
  final bool isLeftHemisphere;
  final bool isSupraganglionic;
  final Set<String> selectedRegions;
  final ValueChanged<String> onToggleRegion;

  @override
  Widget build(BuildContext context) {
    final palette = ClinicalPalette.of(context);
    final theme = Theme.of(context);

    // Radiologic axial orientation: patient's Right is on viewer's LEFT;
    // patient's Left is on viewer's RIGHT.
    final activeHemi = _buildActiveHemisphere(palette);
    final inactiveHemi = _buildInactiveReferenceHemisphere(palette);

    final leftViewerSide = isLeftHemisphere ? inactiveHemi : activeHemi;
    final rightViewerSide = isLeftHemisphere ? activeHemi : inactiveHemi;

    return Container(
      padding: const EdgeInsets.all(10),
      decoration: BoxDecoration(
        color: palette.surface,
        borderRadius: BorderRadius.circular(12),
        border: Border.all(
          color: palette.isHighContrast ? palette.strongBorder : palette.border,
          width: palette.borderWidth,
        ),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Row(
            children: [
              Text(
                'R',
                style: TextStyle(
                  fontSize: 11,
                  fontWeight: FontWeight.w900,
                  color: !isLeftHemisphere ? palette.accent : palette.mutedText,
                ),
              ),
              Expanded(
                child: Column(
                  children: [
                    Text(
                      title,
                      textAlign: TextAlign.center,
                      style: theme.textTheme.labelMedium?.copyWith(
                        fontWeight: FontWeight.w800,
                        color: palette.onSurface,
                      ),
                    ),
                    Text(
                      subtitle,
                      textAlign: TextAlign.center,
                      style: theme.textTheme.labelSmall?.copyWith(
                        color: palette.mutedText,
                        fontSize: 10.5,
                      ),
                    ),
                  ],
                ),
              ),
              Text(
                'L',
                style: TextStyle(
                  fontSize: 11,
                  fontWeight: FontWeight.w900,
                  color: isLeftHemisphere ? palette.accent : palette.mutedText,
                ),
              ),
            ],
          ),
          const SizedBox(height: 8),
          // Axial oval schematic container with midline falx divider
          Container(
            padding: const EdgeInsets.all(8),
            decoration: BoxDecoration(
              color: palette.cardSurface,
              borderRadius: BorderRadius.circular(28),
              border: Border.all(
                color: palette.isHighContrast
                    ? palette.strongBorder
                    : palette.border,
                width: palette.borderWidth,
              ),
            ),
            child: IntrinsicHeight(
              child: Row(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  Expanded(
                    flex: isLeftHemisphere ? 2 : 5,
                    child: leftViewerSide,
                  ),
                  Padding(
                    padding: const EdgeInsets.symmetric(horizontal: 6),
                    child: Container(
                      width: 1.5,
                      color: palette.border,
                    ),
                  ),
                  Expanded(
                    flex: isLeftHemisphere ? 5 : 2,
                    child: rightViewerSide,
                  ),
                ],
              ),
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildInactiveReferenceHemisphere(ClinicalPalette palette) {
    return Container(
      alignment: Alignment.center,
      padding: const EdgeInsets.symmetric(vertical: 18, horizontal: 4),
      decoration: BoxDecoration(
        color: palette.surface.withValues(alpha: 0.45),
        borderRadius: BorderRadius.circular(18),
      ),
      child: Text(
        isLeftHemisphere ? 'R\nIntact' : 'L\nIntact',
        textAlign: TextAlign.center,
        style: TextStyle(
          fontSize: 10.5,
          fontWeight: FontWeight.w600,
          color: palette.mutedText.withValues(alpha: 0.7),
        ),
      ),
    );
  }

  Widget _buildActiveHemisphere(ClinicalPalette palette) {
    if (isSupraganglionic) {
      // M4 (anterior), M5 (lateral), M6 (posterior) stacked anterior -> posterior
      return Column(
        mainAxisAlignment: MainAxisAlignment.spaceBetween,
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          _RegionButton(
            code: 'M4',
            selected: selectedRegions.contains('M4'),
            onTap: () => onToggleRegion('M4'),
          ),
          const SizedBox(height: 6),
          _RegionButton(
            code: 'M5',
            selected: selectedRegions.contains('M5'),
            onTap: () => onToggleRegion('M5'),
          ),
          const SizedBox(height: 6),
          _RegionButton(
            code: 'M6',
            selected: selectedRegions.contains('M6'),
            onTap: () => onToggleRegion('M6'),
          ),
        ],
      );
    }

    // Ganglionic level:
    // Medial column (next to falx): C, IC, L + I (Insula)
    // Lateral cortical rim: M1 (anterior), M2 (middle/insular), M3 (posterior)
    // Mirror medial vs lateral based on hemisphere!
    final deepCol = Expanded(
      child: Column(
        mainAxisAlignment: MainAxisAlignment.spaceBetween,
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          _RegionButton(
            code: 'C',
            selected: selectedRegions.contains('C'),
            onTap: () => onToggleRegion('C'),
          ),
          const SizedBox(height: 5),
          Row(
            children: [
              Expanded(
                child: _RegionButton(
                  code: 'IC',
                  selected: selectedRegions.contains('IC'),
                  onTap: () => onToggleRegion('IC'),
                ),
              ),
              const SizedBox(width: 4),
              Expanded(
                child: _RegionButton(
                  code: 'L',
                  selected: selectedRegions.contains('L'),
                  onTap: () => onToggleRegion('L'),
                ),
              ),
            ],
          ),
          const SizedBox(height: 5),
          _RegionButton(
            code: 'I',
            selected: selectedRegions.contains('I'),
            onTap: () => onToggleRegion('I'),
          ),
        ],
      ),
    );

    final corticalCol = Expanded(
      child: Column(
        mainAxisAlignment: MainAxisAlignment.spaceBetween,
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          _RegionButton(
            code: 'M1',
            selected: selectedRegions.contains('M1'),
            onTap: () => onToggleRegion('M1'),
          ),
          const SizedBox(height: 5),
          _RegionButton(
            code: 'M2',
            selected: selectedRegions.contains('M2'),
            onTap: () => onToggleRegion('M2'),
          ),
          const SizedBox(height: 5),
          _RegionButton(
            code: 'M3',
            selected: selectedRegions.contains('M3'),
            onTap: () => onToggleRegion('M3'),
          ),
        ],
      ),
    );

    // For Left hemisphere (viewer RIGHT side): deep is medial (left), cortex is lateral (right).
    // For Right hemisphere (viewer LEFT side): cortex is lateral (left), deep is medial (right).
    return Row(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: isLeftHemisphere
          ? [deepCol, const SizedBox(width: 5), corticalCol]
          : [corticalCol, const SizedBox(width: 5), deepCol],
    );
  }
}

class _RegionButton extends StatelessWidget {
  const _RegionButton({
    required this.code,
    required this.selected,
    required this.onTap,
  });

  final String code;
  final bool selected;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final palette = ClinicalPalette.of(context);
    final tooltip = kAspectsRegionNames[code] ?? code;

    return Tooltip(
      message: '$code — $tooltip',
      child: Semantics(
        button: true,
        selected: selected,
        label: 'ASPECTS region $code ($tooltip)',
        child: InkWell(
          key: Key('aspects_region_$code'),
          onTap: onTap,
          borderRadius: BorderRadius.circular(8),
          child: AnimatedContainer(
            duration: const Duration(milliseconds: 120),
            constraints: const BoxConstraints(minHeight: 34),
            padding: const EdgeInsets.symmetric(horizontal: 4, vertical: 6),
            alignment: Alignment.center,
            decoration: BoxDecoration(
              color: selected ? palette.criticalSurface : palette.surface,
              borderRadius: BorderRadius.circular(8),
              border: Border.all(
                color: selected
                    ? palette.critical
                    : (palette.isHighContrast
                        ? palette.strongBorder
                        : palette.border),
                width: selected ? 1.8 : palette.borderWidth,
              ),
            ),
            child: FittedBox(
              fit: BoxFit.scaleDown,
              child: Text(
                code,
                maxLines: 1,
                style: TextStyle(
                  fontSize: 12,
                  fontWeight: FontWeight.w800,
                  color: selected ? palette.critical : palette.onSurface,
                ),
              ),
            ),
          ),
        ),
      ),
    );
  }
}
