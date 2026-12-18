import 'package:material_ui/material_ui.dart';

import '../../app/theme/app_theme.dart';
import '../../domain/models/case_package.dart';
import '../../domain/models/clinical_enums.dart';
import '../../guidelines/engine/stroke_decision_engine.dart';
import '../decision_trees/decision_tree_widgets.dart';

/// 100% native Flutter interactive visual flowchart implementing 2026 AHA/ASA
/// Figure 4 ("DAPT for minor noncardioembolic AIS and TIA", p. e379).
///
/// Copyright-clean: renders native Flutter widgets & custom-painted connectors
/// using [ClinicalPalette.of(context)] (WCAG AAA high-contrast & color-blind
/// safe) with full AHA/ASA citation and zero copied publisher bitmap images.
class AntiplateletFlowchartWidget extends StatefulWidget {
  const AntiplateletFlowchartWidget({
    super.key,
    required this.eligibleForRevascularization,
    required this.latestNihss,
    required this.window,
    required this.decisionState,
    required this.onUpdateDecision,
  });

  final bool eligibleForRevascularization;
  final int? latestNihss;
  final LkwWindowCategory? window;
  final CaseDecisionState decisionState;
  final ValueChanged<CaseDecisionState> onUpdateDecision;

  @override
  State<AntiplateletFlowchartWidget> createState() =>
      _AntiplateletFlowchartWidgetState();
}

class _AntiplateletFlowchartWidgetState
    extends State<AntiplateletFlowchartWidget> {
  static const _engine = StrokeDecisionEngine();

  /// Local override for `LKN < 24 hr` when exploring branches or when the Case
  /// Package window is unset / wake-up unknown (resets automatically whenever
  /// the Case Package's synced [widget.window] changes).
  bool? _lknUnder24Override;

  @override
  void didUpdateWidget(covariant AntiplateletFlowchartWidget oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (oldWidget.window != widget.window) {
      _lknUnder24Override = null;
    }
  }

  @override
  Widget build(BuildContext context) {
    final palette = ClinicalPalette.of(context);
    final theme = Theme.of(context);
    final ds = widget.decisionState;
    // High-risk TIA (ABCD2 >= 4) applies strictly to TIA (no persistent stroke
    // deficit, i.e., NIHSS null or 0). Guard against stale ABCD2 flags
    // overriding NIHSS > 3 or NIHSS > 5.
    final canApplyTiaAbcd2 =
        widget.latestNihss == null || widget.latestNihss == 0;
    final effectiveState = (!canApplyTiaAbcd2 && ds.isHighRiskTiaAbcd2Ge4 == true)
        ? ds.copyWith(isHighRiskTiaAbcd2Ge4: false)
        : ds;

    final result = _engine.evaluateAntiplateletFlowchart(
      eligibleForRevascularization: widget.eligibleForRevascularization,
      latestNihss: widget.latestNihss,
      window: widget.window,
      state: effectiveState,
      lknUnder24HrOverride: _lknUnder24Override,
    );

    final lknSyncedFromCase = _lknUnder24Override == null &&
        widget.window != null &&
        widget.window != LkwWindowCategory.wakeUpUnknown;

    final activeLknUnder24 = result.resolvedLknUnder24Hr;
    final showEarlyBranch =
        !result.eligibleForRevascularization && activeLknUnder24 == true;
    final showLateBranch =
        !result.eligibleForRevascularization && activeLknUnder24 == false;

    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        // 1. Unified 5-tier COR Legend (Color + Icon + Border — color-blind & WCAG AAA safe)
        const DecisionCorLegendBar(),
        const SizedBox(height: 12),

        // 2. Entry Node: Acute noncardioembolic ischemic stroke or TIA
        Container(
          width: double.infinity,
          padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 10),
          decoration: BoxDecoration(
            color: palette.surface,
            borderRadius: BorderRadius.circular(12),
            border: Border.all(
              color: palette.isHighContrast
                  ? palette.strongBorder
                  : palette.accent,
              width: palette.borderWidth,
            ),
          ),
          child: Row(
            children: [
              Icon(Icons.account_tree_outlined, size: 18, color: palette.accent),
              const SizedBox(width: 8),
              Expanded(
                child: Text(
                  'Acute noncardioembolic ischemic stroke or TIA',
                  style: theme.textTheme.labelLarge?.copyWith(
                    fontWeight: FontWeight.w800,
                    color: palette.onSurface,
                  ),
                ),
              ),
            ],
          ),
        ),

        _FlowConnector(
          active: true,
          color: palette.clear,
        ),

        // 3. Node 1: Eligible for revascularization?
        _FlowDecisionNode(
          key: const Key('fig4_node_revasc'),
          corLabel: 'COR 1',
          corColor: palette.clear,
          corSurface: palette.clearSurface,
          isActive: result.isNodeActive(
            AntiplateletFlowchartNode.eligibleForRevascularization,
          ),
          title: 'Eligible for revascularization?',
          subtitle: result.eligibleForRevascularization
              ? 'Auto-synced: IVT and/or EVT candidate active'
              : 'Auto-synced: Not currently eligible for IVT / EVT',
          statusChipLabel: result.eligibleForRevascularization
              ? 'YES → Thrombolysis & MT'
              : 'NO → Evaluate Antiplatelet',
          statusColor: result.eligibleForRevascularization
              ? palette.caution
              : palette.clear,
          statusSurface: result.eligibleForRevascularization
              ? palette.cautionSurface
              : palette.clearSurface,
        ),

        // Branch 1 YES: Thrombolysis and MT section
        if (result.eligibleForRevascularization) ...[
          _FlowConnector(
            active: true,
            label: 'YES',
            color: palette.caution,
          ),
          _FlowTerminalBox(
            key: const Key('fig4_terminal_revasc'),
            result: result,
            palette: palette,
          ),
        ],

        // Branch 1 NO: LKN < 24 hr
        if (!result.eligibleForRevascularization) ...[
          _FlowConnector(
            active: true,
            label: 'NO',
            color: palette.clear,
          ),

          _FlowDecisionNode(
            key: const Key('fig4_node_lkn24'),
            corLabel: 'COR 1',
            corColor: palette.clear,
            corSurface: palette.clearSurface,
            isActive: result.isNodeActive(
              AntiplateletFlowchartNode.lknUnder24Hr,
            ),
            title: 'LKN < 24 hr?',
            subtitle: lknSyncedFromCase
                ? 'Auto-synced from Case Window (${widget.window!.shortLabel}) · Tap to explore'
                : (widget.window == LkwWindowCategory.wakeUpUnknown
                    ? 'Wake-Up / Unknown onset — tap YES (<24h) or NO (≥24h)'
                    : 'Set Clock window or tap YES (<24h) / NO (≥24h)'),
            controls: Wrap(
              spacing: 8,
              runSpacing: 6,
              children: [
                ChoiceChip(
                  key: const Key('fig4_lkn24_yes'),
                  label: const Text('YES (< 24 hr)'),
                  selected: activeLknUnder24 == true,
                  selectedColor: palette.clearSurface,
                  visualDensity: VisualDensity.standard,
                  materialTapTargetSize: MaterialTapTargetSize.padded,
                  onSelected: (_) => setState(() => _lknUnder24Override = true),
                ),
                ChoiceChip(
                  key: const Key('fig4_lkn24_no'),
                  label: const Text('NO (≥ 24 hr)'),
                  selected: activeLknUnder24 == false,
                  selectedColor: palette.accentSurface,
                  visualDensity: VisualDensity.standard,
                  materialTapTargetSize: MaterialTapTargetSize.padded,
                  onSelected: (_) => setState(() => _lknUnder24Override = false),
                ),
                if (_lknUnder24Override != null &&
                    widget.window != null &&
                    widget.window != LkwWindowCategory.wakeUpUnknown)
                  ActionChip(
                    key: const Key('fig4_lkn24_reset'),
                    label: Text('Reset to ${widget.window!.shortLabel}'),
                    visualDensity: VisualDensity.standard,
                    materialTapTargetSize: MaterialTapTargetSize.padded,
                    onPressed: () => setState(() => _lknUnder24Override = null),
                  ),
              ],
            ),
          ),

          // ===================================================================
          // BRANCH A: LKN < 24 hr == YES
          // ===================================================================
          if (showEarlyBranch) ...[
            _FlowConnector(
              active: true,
              label: 'YES (< 24 hr)',
              color: palette.clear,
            ),

            // Node: NIHSS <= 3 or ABCD2 >= 4
            _FlowDecisionNode(
              key: const Key('fig4_node_nihss_le3'),
              corLabel: 'COR 1',
              corColor: palette.clear,
              corSurface: palette.clearSurface,
              isActive: result.isNodeActive(
                AntiplateletFlowchartNode.nihssLe3OrAbcd2Ge4,
              ),
              title: 'NIHSS ≤ 3  or  High-Risk TIA (ABCD2 ≥ 4)?',
              subtitle: widget.latestNihss == null
                  ? 'NIHSS not scored yet — tap High-Risk TIA (ABCD2 ≥ 4) or score NIHSS tab'
                  : (widget.latestNihss == 0
                      ? 'Auto-synced NIHSS: 0 (TIA / No persistent deficit) · Confirm ABCD2 ≥ 4 if TIA'
                      : (widget.latestNihss! <= 3
                          ? 'Auto-synced NIHSS: ${widget.latestNihss} (Meets Minor AIS NIHSS ≤ 3 · ABCD2 applies to TIA only)'
                          : 'Auto-synced NIHSS: ${widget.latestNihss} (NIHSS > 3 — Persistent stroke deficit; TIA ABCD2 ≥ 4 does not apply)')),
              statusChipLabel: result.resolvedNihssLe3OrAbcd2Ge4 == null
                  ? 'Pending'
                  : (result.resolvedNihssLe3OrAbcd2Ge4! ? 'YES' : 'NO'),
              statusColor: result.resolvedNihssLe3OrAbcd2Ge4 == true
                  ? palette.clear
                  : (result.resolvedNihssLe3OrAbcd2Ge4 == false
                      ? palette.accent
                      : palette.caution),
              statusSurface: result.resolvedNihssLe3OrAbcd2Ge4 == true
                  ? palette.clearSurface
                  : (result.resolvedNihssLe3OrAbcd2Ge4 == false
                      ? palette.accentSurface
                      : palette.cautionSurface),
              controls: canApplyTiaAbcd2
                  ? Wrap(
                      spacing: 8,
                      runSpacing: 6,
                      children: [
                        ChoiceChip(
                          key: const Key('fig4_abcd2_yes'),
                          label: const Text('ABCD2 ≥ 4: YES'),
                          selected: ds.isHighRiskTiaAbcd2Ge4 == true,
                          selectedColor: palette.clearSurface,
                          visualDensity: VisualDensity.standard,
                          materialTapTargetSize: MaterialTapTargetSize.padded,
                          onSelected: (_) => widget.onUpdateDecision(
                            ds.copyWith(isHighRiskTiaAbcd2Ge4: true),
                          ),
                        ),
                        ChoiceChip(
                          key: const Key('fig4_abcd2_no'),
                          label: const Text('ABCD2 ≥ 4: NO'),
                          selected: ds.isHighRiskTiaAbcd2Ge4 == false,
                          selectedColor: palette.surface,
                          visualDensity: VisualDensity.standard,
                          materialTapTargetSize: MaterialTapTargetSize.padded,
                          onSelected: (_) => widget.onUpdateDecision(
                            ds.copyWith(isHighRiskTiaAbcd2Ge4: false),
                          ),
                        ),
                      ],
                    )
                  : null,
            ),

            // Sub-branch A1: NIHSS <= 3 or ABCD2 >= 4 == YES
            if (result.resolvedNihssLe3OrAbcd2Ge4 == true) ...[
              // Optional dashed CYP2C19 Allele Testing branch
              _DashedFlowBranch(
                key: const Key('fig4_node_cyp2c19'),
                label: 'Optional Allele testing',
                isActive: result.isNodeActive(
                  AntiplateletFlowchartNode.cyp2c19AlleleTesting,
                ),
                palette: palette,
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Wrap(
                      spacing: 6,
                      runSpacing: 4,
                      crossAxisAlignment: WrapCrossAlignment.center,
                      children: [
                        _CorBadge(
                          label: 'COR 1',
                          foreground: palette.clear,
                          background: palette.clearSurface,
                          borderWidth: palette.borderWidth,
                        ),
                        Text(
                          'CYP2C19 Loss-of-Function Allele Carrier?',
                          style: theme.textTheme.labelLarge?.copyWith(
                            fontWeight: FontWeight.w800,
                            color: palette.onSurface,
                          ),
                        ),
                      ],
                    ),
                    const SizedBox(height: 4),
                    Text(
                      'Optional pharmacogenomic branch (CHANCE 2): if LoF carrier, prefer Ticagrelor + ASA × 21d (COR 2b).',
                      style: theme.textTheme.bodySmall?.copyWith(
                        color: palette.mutedText,
                        height: 1.3,
                      ),
                    ),
                    const SizedBox(height: 8),
                    Wrap(
                      spacing: 8,
                      runSpacing: 6,
                      children: [
                        ChoiceChip(
                          key: const Key('fig4_cyp2c19_not_tested'),
                          label: const Text('Not Tested'),
                          selected: ds.cyp2c19LofCarrier == null,
                          selectedColor: palette.clearSurface,
                          visualDensity: VisualDensity.standard,
                          materialTapTargetSize: MaterialTapTargetSize.padded,
                          onSelected: (_) => widget.onUpdateDecision(
                            ds.copyWith(clearCyp2c19LofCarrier: true),
                          ),
                        ),
                        ChoiceChip(
                          key: const Key('fig4_cyp2c19_no'),
                          label: const Text('NO (Non-Carrier)'),
                          selected: ds.cyp2c19LofCarrier == false,
                          selectedColor: palette.clearSurface,
                          visualDensity: VisualDensity.standard,
                          materialTapTargetSize: MaterialTapTargetSize.padded,
                          onSelected: (_) => widget.onUpdateDecision(
                            ds.copyWith(cyp2c19LofCarrier: false),
                          ),
                        ),
                        ChoiceChip(
                          key: const Key('fig4_cyp2c19_yes'),
                          label: const Text('YES (LoF Carrier)'),
                          selected: ds.cyp2c19LofCarrier == true,
                          selectedColor: palette.cautionSurface,
                          visualDensity: VisualDensity.standard,
                          materialTapTargetSize: MaterialTapTargetSize.padded,
                          onSelected: (_) => widget.onUpdateDecision(
                            ds.copyWith(cyp2c19LofCarrier: true),
                          ),
                        ),
                      ],
                    ),
                  ],
                ),
              ),

              _FlowConnector(
                active: true,
                label: ds.cyp2c19LofCarrier == true
                    ? 'YES (LoF Carrier)'
                    : (ds.cyp2c19LofCarrier == false
                        ? 'NO (Non-Carrier)'
                        : 'Direct DAPT Path'),
                color: ds.cyp2c19LofCarrier == true
                    ? palette.caution
                    : palette.clear,
              ),

              _FlowTerminalBox(
                key: Key(
                  ds.cyp2c19LofCarrier == true
                      ? 'fig4_terminal_chance2'
                      : 'fig4_terminal_chance_point',
                ),
                result: result,
                palette: palette,
              ),
            ],

            // Sub-branch A2: NIHSS <= 3 or ABCD2 >= 4 == NO -> NIHSS 4–5
            if (result.resolvedNihssLe3OrAbcd2Ge4 == false) ...[
              _FlowConnector(
                active: true,
                label: 'NO',
                color: palette.accent,
              ),
              _FlowDecisionNode(
                key: const Key('fig4_node_nihss_4to5'),
                corLabel: 'COR 1',
                corColor: palette.clear,
                corSurface: palette.clearSurface,
                isActive: result.isNodeActive(
                  AntiplateletFlowchartNode.nihss4To5,
                ),
                title: 'NIHSS 4–5?',
                subtitle:
                    'Auto-synced NIHSS: ${widget.latestNihss} '
                    '(${result.resolvedNihss4To5 == true ? "Within NIHSS 4–5" : "NIHSS > 5 → SAPT"})',
                statusChipLabel: result.resolvedNihss4To5 == true
                    ? 'YES → DAPT'
                    : 'NO (> 5) → SAPT',
                statusColor: result.resolvedNihss4To5 == true
                    ? palette.accent
                    : palette.mutedText,
                statusSurface: result.resolvedNihss4To5 == true
                    ? palette.accentSurface
                    : palette.surface,
              ),
              _FlowConnector(
                active: true,
                label: result.resolvedNihss4To5 == true ? 'YES' : 'NO',
                color: result.resolvedNihss4To5 == true
                    ? palette.accent
                    : palette.mutedText,
              ),
              _FlowTerminalBox(
                key: Key(
                  result.resolvedNihss4To5 == true
                      ? 'fig4_terminal_nihss4to5'
                      : 'fig4_terminal_sapt_nihss_gt5',
                ),
                result: result,
                palette: palette,
              ),
            ],
          ],

          // ===================================================================
          // BRANCH B: LKN >= 24 hr (LKN < 24 hr == NO)
          // ===================================================================
          if (showLateBranch) ...[
            _FlowConnector(
              active: true,
              label: 'NO (≥ 24 hr)',
              color: palette.accent,
            ),

            // Node: Athero (>50%)
            _FlowDecisionNode(
              key: const Key('fig4_node_athero'),
              corLabel: 'COR 1',
              corColor: palette.clear,
              corSurface: palette.clearSurface,
              isActive: result.isNodeActive(
                AntiplateletFlowchartNode.atheroOver50,
              ),
              title: 'Athero (>50% stenosis)?',
              subtitle:
                  'Symptomatic intracranial or extracranial arterial stenosis >50% (or presumed LAA)',
              controls: Wrap(
                spacing: 8,
                runSpacing: 6,
                children: [
                  ChoiceChip(
                    key: const Key('fig4_athero_yes'),
                    label: const Text('YES (>50%)'),
                    selected: ds.atheroOver50Percent == true,
                    selectedColor: palette.clearSurface,
                    visualDensity: VisualDensity.standard,
                    materialTapTargetSize: MaterialTapTargetSize.padded,
                    onSelected: (_) => widget.onUpdateDecision(
                      ds.copyWith(atheroOver50Percent: true),
                    ),
                  ),
                  ChoiceChip(
                    key: const Key('fig4_athero_no'),
                    label: const Text('NO'),
                    selected: ds.atheroOver50Percent == false,
                    selectedColor: palette.surface,
                    visualDensity: VisualDensity.standard,
                    materialTapTargetSize: MaterialTapTargetSize.padded,
                    onSelected: (_) => widget.onUpdateDecision(
                      ds.copyWith(atheroOver50Percent: false),
                    ),
                  ),
                ],
              ),
            ),

            if (ds.atheroOver50Percent == false) ...[
              _FlowConnector(
                active: true,
                label: 'NO',
                color: palette.mutedText,
              ),
              _FlowTerminalBox(
                key: const Key('fig4_terminal_sapt_no_athero'),
                result: result,
                palette: palette,
              ),
            ],

            if (ds.atheroOver50Percent == true) ...[
              _FlowConnector(
                active: true,
                label: 'YES (>50% Athero)',
                color: palette.clear,
              ),

              // Node: LKN 24–72 hr + NIHSS <= 5 or ABCD2 >= 4
              _FlowDecisionNode(
                key: const Key('fig4_node_lkn24to72'),
                corLabel: 'COR 1',
                corColor: palette.clear,
                corSurface: palette.clearSurface,
                isActive: result.isNodeActive(
                  AntiplateletFlowchartNode.lkn24To72AndMinor,
                ),
                title: 'LKN 24–72 hr + (NIHSS ≤ 5 or ABCD2 ≥ 4)?',
                subtitle: widget.latestNihss == null
                    ? 'Confirm 24–72 hr window and NIHSS ≤ 5 or High-Risk TIA (ABCD2 ≥ 4)'
                    : (widget.latestNihss! <= 5
                        ? 'Auto-synced NIHSS: ${widget.latestNihss} (Meets NIHSS ≤ 5) · Confirm 24–72 hr window'
                        : 'Auto-synced NIHSS: ${widget.latestNihss} (NIHSS > 5 → SAPT; TIA ABCD2 ≥ 4 does not override NIHSS > 5)'),
                controls: Wrap(
                  spacing: 8,
                  runSpacing: 6,
                  children: [
                    ChoiceChip(
                      key: const Key('fig4_lkn24to72_yes'),
                      label: const Text('LKN 24–72 hr: YES'),
                      selected: ds.lkn24To72Hours == true,
                      selectedColor: palette.clearSurface,
                      visualDensity: VisualDensity.standard,
                      materialTapTargetSize: MaterialTapTargetSize.padded,
                      onSelected: (_) => widget.onUpdateDecision(
                        ds.copyWith(lkn24To72Hours: true),
                      ),
                    ),
                    ChoiceChip(
                      key: const Key('fig4_lkn24to72_no'),
                      label: const Text('LKN > 72 hr: NO'),
                      selected: ds.lkn24To72Hours == false,
                      selectedColor: palette.surface,
                      visualDensity: VisualDensity.standard,
                      materialTapTargetSize: MaterialTapTargetSize.padded,
                      onSelected: (_) => widget.onUpdateDecision(
                        ds.copyWith(lkn24To72Hours: false),
                      ),
                    ),
                    if (canApplyTiaAbcd2) ...[
                      ChoiceChip(
                        key: const Key('fig4_late_abcd2_yes'),
                        label: const Text('ABCD2 ≥ 4: YES'),
                        selected: ds.isHighRiskTiaAbcd2Ge4 == true,
                        selectedColor: palette.clearSurface,
                        visualDensity: VisualDensity.standard,
                        materialTapTargetSize: MaterialTapTargetSize.padded,
                        onSelected: (_) => widget.onUpdateDecision(
                          ds.copyWith(isHighRiskTiaAbcd2Ge4: true),
                        ),
                      ),
                      ChoiceChip(
                        key: const Key('fig4_late_abcd2_no'),
                        label: const Text('ABCD2 ≥ 4: NO'),
                        selected: ds.isHighRiskTiaAbcd2Ge4 == false,
                        selectedColor: palette.surface,
                        visualDensity: VisualDensity.standard,
                        materialTapTargetSize: MaterialTapTargetSize.padded,
                        onSelected: (_) => widget.onUpdateDecision(
                          ds.copyWith(isHighRiskTiaAbcd2Ge4: false),
                        ),
                      ),
                    ],
                  ],
                ),
              ),

              if (result.outcome != AntiplateletFlowchartOutcome.pendingInputs) ...[
                _FlowConnector(
                  active: true,
                  label: result.resolvedLkn24To72AndMinor == true ? 'YES' : 'NO',
                  color: result.resolvedLkn24To72AndMinor == true
                      ? palette.accent
                      : palette.mutedText,
                ),
                _FlowTerminalBox(
                  key: Key(
                    result.resolvedLkn24To72AndMinor == true
                        ? 'fig4_terminal_late_inspires'
                        : 'fig4_terminal_sapt_late',
                  ),
                  result: result,
                  palette: palette,
                ),
              ],
            ],
          ],

          // Pending helper banner when a branch input is still required
          if (result.outcome == AntiplateletFlowchartOutcome.pendingInputs) ...[
            const SizedBox(height: 10),
            _FlowPendingBox(result: result, palette: palette),
          ],
        ],

        const SizedBox(height: 12),

        // Guardrail + AHA/ASA Guideline Reference Source Citation Footer
        Container(
          width: double.infinity,
          padding: const EdgeInsets.all(10),
          decoration: BoxDecoration(
            color: palette.surface,
            borderRadius: BorderRadius.circular(10),
            border: Border.all(
              color: palette.isHighContrast
                  ? palette.strongBorder
                  : palette.border,
              width: palette.borderWidth,
            ),
          ),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Row(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Icon(
                    Icons.dangerous_outlined,
                    size: 15,
                    color: palette.critical,
                  ),
                  const SizedBox(width: 6),
                  Expanded(
                    child: Text(
                      'COR 3: Harm (Rec 4.8.10 · TARDIS) — Avoid triple antiplatelet therapy (aspirin + clopidogrel + dipyridamole).',
                      style: theme.textTheme.bodySmall?.copyWith(
                        fontWeight: FontWeight.w700,
                        color: palette.critical,
                        height: 1.3,
                      ),
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 6),
              Row(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Icon(
                    Icons.dangerous_outlined,
                    size: 15,
                    color: palette.critical,
                  ),
                  const SizedBox(width: 6),
                  Expanded(
                    child: Text(
                      'COR 3: Harm (Rec 4.8.11 · LOE B-NR · SPORTIF / GARFIELD-AF) — In AIS + AF without active CAD or recent stent, avoid routinely adding antiplatelet therapy to OAC.',
                      style: theme.textTheme.bodySmall?.copyWith(
                        fontWeight: FontWeight.w700,
                        color: palette.critical,
                        height: 1.3,
                      ),
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 6),
              Text(
                'AHA/ASA Guideline Reference: 2026 Figure 4 — DAPT for minor noncardioembolic AIS and TIA (p. e379). '
                'Prabhakaran et al., Stroke 2026;57:e316–e436 · DOI: 10.1161/STR.0000000000000513. '
                'Independent educational reference — not affiliated with or endorsed by AHA/ASA or ACC.',
                style: theme.textTheme.labelSmall?.copyWith(
                  color: palette.mutedText,
                  height: 1.35,
                ),
              ),
            ],
          ),
        ),
      ],
    );
  }
}

class _CorBadge extends StatelessWidget {
  const _CorBadge({
    required this.label,
    required this.foreground,
    required this.background,
    required this.borderWidth,
    this.icon,
  });

  final String label;
  final IconData? icon;
  final Color foreground;
  final Color background;
  final double borderWidth;

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 7, vertical: 3),
      decoration: BoxDecoration(
        color: background,
        borderRadius: BorderRadius.circular(6),
        border: Border.all(color: foreground, width: borderWidth),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          if (icon != null) ...[
            Icon(icon, size: 12, color: foreground),
            const SizedBox(width: 4),
          ],
          Flexible(
            child: Text(
              label,
              style: TextStyle(
                fontSize: 11,
                fontWeight: FontWeight.w800,
                color: foreground,
              ),
            ),
          ),
        ],
      ),
    );
  }
}

class _FlowDecisionNode extends StatelessWidget {
  const _FlowDecisionNode({
    super.key,
    required this.corLabel,
    required this.corColor,
    required this.corSurface,
    required this.isActive,
    required this.title,
    required this.subtitle,
    this.statusChipLabel,
    this.statusColor,
    this.statusSurface,
    this.controls,
  });

  final String corLabel;
  final Color corColor;
  final Color corSurface;
  final bool isActive;
  final String title;
  final String subtitle;
  final String? statusChipLabel;
  final Color? statusColor;
  final Color? statusSurface;
  final Widget? controls;

  @override
  Widget build(BuildContext context) {
    final palette = ClinicalPalette.of(context);
    final theme = Theme.of(context);

    return Container(
      width: double.infinity,
      padding: const EdgeInsets.all(12),
      decoration: BoxDecoration(
        color: isActive ? palette.cardSurface : palette.surface,
        borderRadius: BorderRadius.circular(12),
        border: Border.all(
          color: isActive
              ? corColor
              : (palette.isHighContrast ? palette.strongBorder : palette.border),
          width: isActive ? (palette.isHighContrast ? 2.4 : 1.8) : palette.borderWidth,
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
              _CorBadge(
                label: corLabel,
                icon: Icons.hexagon_outlined,
                foreground: corColor,
                background: corSurface,
                borderWidth: palette.borderWidth,
              ),
              if (statusChipLabel != null &&
                  statusColor != null &&
                  statusSurface != null)
                _CorBadge(
                  label: statusChipLabel!,
                  foreground: statusColor!,
                  background: statusSurface!,
                  borderWidth: palette.borderWidth,
                ),
            ],
          ),
          const SizedBox(height: 6),
          Text(
            title,
            style: theme.textTheme.titleSmall?.copyWith(
              fontWeight: FontWeight.w800,
              color: palette.onSurface,
            ),
          ),
          const SizedBox(height: 3),
          Text(
            subtitle,
            style: theme.textTheme.bodySmall?.copyWith(
              color: palette.mutedText,
              height: 1.3,
            ),
          ),
          if (controls != null) ...[
            const SizedBox(height: 8),
            controls!,
          ],
        ],
      ),
    );
  }
}

class _FlowConnector extends StatelessWidget {
  const _FlowConnector({
    required this.active,
    required this.color,
    this.label,
  });

  final bool active;
  final Color color;
  final String? label;

  @override
  Widget build(BuildContext context) {
    final palette = ClinicalPalette.of(context);
    final lineColor = active ? color : palette.border;

    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 2),
      child: Row(
        children: [
          const SizedBox(width: 18),
          Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              Container(
                width: active ? 2.5 : 1.5,
                height: 14,
                color: lineColor,
              ),
              Icon(
                Icons.arrow_drop_down_rounded,
                size: 18,
                color: lineColor,
              ),
            ],
          ),
          if (label != null) ...[
            const SizedBox(width: 8),
            Flexible(
              child: Container(
                padding: const EdgeInsets.symmetric(horizontal: 7, vertical: 2),
                decoration: BoxDecoration(
                  color: palette.surface,
                  borderRadius: BorderRadius.circular(6),
                  border: Border.all(
                    color: lineColor,
                    width: palette.borderWidth,
                  ),
                ),
                child: Text(
                  label!,
                  style: TextStyle(
                    fontSize: 11,
                    fontWeight: FontWeight.w800,
                    color: active ? color : palette.mutedText,
                  ),
                ),
              ),
            ),
          ],
        ],
      ),
    );
  }
}

class _DashedFlowBranch extends StatelessWidget {
  const _DashedFlowBranch({
    super.key,
    required this.label,
    required this.isActive,
    required this.palette,
    required this.child,
  });

  final String label;
  final bool isActive;
  final ClinicalPalette palette;
  final Widget child;

  @override
  Widget build(BuildContext context) {
    final dashColor = isActive ? palette.caution : palette.mutedText;

    return Padding(
      padding: const EdgeInsets.only(top: 6, bottom: 2),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              const SizedBox(width: 18),
              SizedBox(
                width: 28,
                height: 12,
                child: CustomPaint(
                  painter: _DashedLinePainter(color: dashColor),
                ),
              ),
              const SizedBox(width: 6),
              Flexible(
                child: Text(
                  label,
                  style: TextStyle(
                    fontSize: 11,
                    fontWeight: FontWeight.w800,
                    fontStyle: FontStyle.italic,
                    color: dashColor,
                  ),
                ),
              ),
            ],
          ),
          const SizedBox(height: 4),
          Container(
            margin: const EdgeInsets.only(left: 14),
            padding: const EdgeInsets.all(11),
            decoration: BoxDecoration(
              color: isActive ? palette.cautionSurface : palette.surface,
              borderRadius: BorderRadius.circular(12),
              border: Border.all(
                color: isActive
                    ? palette.caution
                    : (palette.isHighContrast
                        ? palette.strongBorder
                        : palette.border),
                width: isActive ? 1.8 : palette.borderWidth,
              ),
            ),
            child: child,
          ),
        ],
      ),
    );
  }
}

class _DashedLinePainter extends CustomPainter {
  const _DashedLinePainter({required this.color});

  final Color color;

  @override
  void paint(Canvas canvas, Size size) {
    final paint = Paint()
      ..color = color
      ..strokeWidth = 2.0
      ..strokeCap = StrokeCap.round;

    const dashWidth = 4.0;
    const dashSpace = 3.0;
    double x = 0;
    final y = size.height / 2;
    while (x < size.width) {
      final endX = (x + dashWidth).clamp(0.0, size.width);
      canvas.drawLine(Offset(x, y), Offset(endX, y), paint);
      x += dashWidth + dashSpace;
    }
  }

  @override
  bool shouldRepaint(covariant _DashedLinePainter oldDelegate) =>
      oldDelegate.color != color;
}

class _FlowTerminalBox extends StatelessWidget {
  const _FlowTerminalBox({
    super.key,
    required this.result,
    required this.palette,
  });

  final AntiplateletFlowchartResult result;
  final ClinicalPalette palette;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);

    final (Color accent, Color surface, IconData icon) = switch (result.outcome) {
      AntiplateletFlowchartOutcome.daptMinorEarlyStandard => (
          palette.clear,
          palette.clearSurface,
          Icons.medication_outlined,
        ),
      AntiplateletFlowchartOutcome.daptNihss4To5Early ||
      AntiplateletFlowchartOutcome.daptLate24To72hAthero =>
        (
          palette.accent,
          palette.accentSurface,
          Icons.medication_outlined,
        ),
      AntiplateletFlowchartOutcome.daptMinorEarlyCyp2c19Lof => (
          palette.caution,
          palette.cautionSurface,
          Icons.biotech_outlined,
        ),
      AntiplateletFlowchartOutcome.revascularizationSection => (
          palette.caution,
          palette.cautionSurface,
          Icons.medical_services_outlined,
        ),
      AntiplateletFlowchartOutcome.sapt => (
          palette.accent,
          palette.surface,
          Icons.shield_outlined,
        ),
      AntiplateletFlowchartOutcome.pendingInputs => (
          palette.caution,
          palette.cautionSurface,
          Icons.pending_actions_outlined,
        ),
    };

    final onAccent = ThemeData.estimateBrightnessForColor(accent) == Brightness.dark
        ? Colors.white
        : const Color(0xFF001414);

    return Container(
      width: double.infinity,
      padding: const EdgeInsets.all(12),
      decoration: BoxDecoration(
        color: surface,
        borderRadius: BorderRadius.circular(12),
        border: Border.all(
          color: accent,
          width: palette.isHighContrast ? 2.4 : 1.8,
        ),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Wrap(
            spacing: 8,
            runSpacing: 6,
            crossAxisAlignment: WrapCrossAlignment.center,
            children: [
              Container(
                padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 3),
                decoration: BoxDecoration(
                  color: accent,
                  borderRadius: BorderRadius.circular(6),
                ),
                child: Row(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    Icon(
                      icon,
                      size: 14,
                      color: onAccent,
                    ),
                    const SizedBox(width: 4),
                    Flexible(
                      child: Text(
                        result.therapyCategory.toUpperCase(),
                        style: TextStyle(
                          fontSize: 11,
                          fontWeight: FontWeight.w900,
                          letterSpacing: 0.5,
                          color: onAccent,
                        ),
                      ),
                    ),
                  ],
                ),
              ),
              Text(
                result.evidence.section,
                style: theme.textTheme.labelSmall?.copyWith(
                  fontWeight: FontWeight.w700,
                  color: accent,
                ),
              ),
            ],
          ),
          const SizedBox(height: 8),
          Text(
            result.headline,
            style: theme.textTheme.titleSmall?.copyWith(
              fontWeight: FontWeight.w800,
              color: palette.onSurface,
            ),
          ),
          const SizedBox(height: 8),
          for (int i = 0; i < result.regimens.length; i++) ...[
            if (i > 0) ...[
              Padding(
                padding: const EdgeInsets.symmetric(vertical: 6),
                child: Row(
                  children: [
                    Expanded(child: Divider(color: palette.border)),
                    Padding(
                      padding: const EdgeInsets.symmetric(horizontal: 8),
                      child: Text(
                        'OR',
                        style: theme.textTheme.labelSmall?.copyWith(
                          fontWeight: FontWeight.w900,
                          color: palette.mutedText,
                        ),
                      ),
                    ),
                    Expanded(child: Divider(color: palette.border)),
                  ],
                ),
              ),
            ],
            _RegimenTile(
              option: result.regimens[i],
              palette: palette,
            ),
          ],
          if (result.rec4812ClarificationNote != null) ...[
            const SizedBox(height: 10),
            Container(
              width: double.infinity,
              padding: const EdgeInsets.all(9),
              decoration: BoxDecoration(
                color: palette.surface.withValues(alpha: 0.85),
                borderRadius: BorderRadius.circular(8),
                border: Border.all(
                  color: palette.clear,
                  width: palette.borderWidth,
                ),
              ),
              child: Row(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Icon(Icons.info_outline, size: 16, color: palette.clear),
                  const SizedBox(width: 6),
                  Expanded(
                    child: Text(
                      result.rec4812ClarificationNote!,
                      style: theme.textTheme.bodySmall?.copyWith(
                        color: palette.onSurface,
                        fontWeight: FontWeight.w600,
                        height: 1.35,
                      ),
                    ),
                  ),
                ],
              ),
            ),
          ],
          const SizedBox(height: 8),
          Text(
            result.detail,
            style: theme.textTheme.bodySmall?.copyWith(
              color: palette.onSurface,
              height: 1.35,
            ),
          ),
        ],
      ),
    );
  }
}

class _RegimenTile extends StatelessWidget {
  const _RegimenTile({
    required this.option,
    required this.palette,
  });

  final AntiplateletRegimenOption option;
  final ClinicalPalette palette;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final (Color corColor, Color corSurface) = _corColors(option.cor, palette);

    return Container(
      width: double.infinity,
      padding: const EdgeInsets.all(10),
      decoration: BoxDecoration(
        color: palette.surface,
        borderRadius: BorderRadius.circular(10),
        border: Border.all(
          color: corColor,
          width: palette.borderWidth,
        ),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Wrap(
            spacing: 6,
            runSpacing: 4,
            crossAxisAlignment: WrapCrossAlignment.center,
            children: [
              _CorBadge(
                label: '${option.cor} · ${option.loe}',
                foreground: corColor,
                background: corSurface,
                borderWidth: palette.borderWidth,
              ),
              _CorBadge(
                label: option.trials,
                foreground: palette.onSurface,
                background: palette.cardSurface,
                borderWidth: palette.borderWidth,
              ),
            ],
          ),
          const SizedBox(height: 6),
          Text(
            option.regimen,
            style: theme.textTheme.bodyMedium?.copyWith(
              fontWeight: FontWeight.w800,
              color: palette.onSurface,
            ),
          ),
          if (option.qualifier != null) ...[
            const SizedBox(height: 2),
            Text(
              option.qualifier!,
              style: theme.textTheme.bodySmall?.copyWith(
                color: palette.mutedText,
                height: 1.3,
              ),
            ),
          ],
        ],
      ),
    );
  }

  static (Color, Color) _corColors(String cor, ClinicalPalette p) {
    if (cor.contains('1')) return (p.clear, p.clearSurface);
    if (cor.contains('2a')) return (p.accent, p.accentSurface);
    if (cor.contains('2b')) return (p.caution, p.cautionSurface);
    return (p.critical, p.criticalSurface);
  }
}

class _FlowPendingBox extends StatelessWidget {
  const _FlowPendingBox({
    required this.result,
    required this.palette,
  });

  final AntiplateletFlowchartResult result;
  final ClinicalPalette palette;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    return Container(
      key: const Key('fig4_terminal_pending'),
      width: double.infinity,
      padding: const EdgeInsets.all(11),
      decoration: BoxDecoration(
        color: palette.cautionSurface,
        borderRadius: BorderRadius.circular(10),
        border: Border.all(
          color: palette.caution,
          width: palette.borderWidth,
        ),
      ),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Icon(
            Icons.touch_app_outlined,
            size: 18,
            color: palette.caution,
          ),
          const SizedBox(width: 8),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  result.headline,
                  style: theme.textTheme.labelLarge?.copyWith(
                    fontWeight: FontWeight.w800,
                    color: palette.caution,
                  ),
                ),
                const SizedBox(height: 2),
                Text(
                  result.detail,
                  style: theme.textTheme.bodySmall?.copyWith(
                    color: palette.onSurface,
                    height: 1.3,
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
