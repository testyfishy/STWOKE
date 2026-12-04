import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';

import '../../app/theme/app_theme.dart';
import '../../domain/models/case_package.dart';
import '../../domain/models/clinical_enums.dart';
import '../../guidelines/aha_2026/guideline_metadata.dart';
import '../../guidelines/aha_2026/ivt_contraindications.dart';
import '../../guidelines/engine/stroke_decision_engine.dart';
import '../../state/app_providers.dart';
import 'antiplatelet_flowchart_widget.dart';

class DecisionTreeTab extends ConsumerStatefulWidget {
  const DecisionTreeTab({
    super.key,
    required this.casePackage,
    this.onOpenClockTab,
  });

  final CasePackage casePackage;
  final VoidCallback? onOpenClockTab;

  @override
  ConsumerState<DecisionTreeTab> createState() => _DecisionTreeTabState();
}

class _DecisionTreeTabState extends ConsumerState<DecisionTreeTab> {
  static const _engine = StrokeDecisionEngine();
  final _evtSectionKey = GlobalKey();
  bool _expandContraindicationsOverride = false;
  bool _expandRelativeAndBenefitDrawer = false;
  bool? _expandAntiplateletFlowchartOverride;

  Future<void> _updateDecision(CaseDecisionState next) async {
    await ref.read(casesProvider.notifier).updateCase(
          widget.casePackage.copyWith(decisionState: next),
        );
  }

  Future<void> _toggleAbsoluteContraindication(String id) async {
    final ds = widget.casePackage.decisionState;
    final nextHits = Set<String>.from(ds.hitAbsoluteContraindications);
    final adding = !nextHits.contains(id);
    if (adding) {
      nextHits.add(id);
    } else {
      nextHits.remove(id);
    }

    await _updateDecision(
      ds.copyWith(
        hitAbsoluteContraindications: nextHits,
        contraindicationsCleared: adding ? false : ds.contraindicationsCleared,
        ncctShowsIch: id == 'ich_on_ncct' ? adding : ds.ncctShowsIch,
      ),
    );

    if (adding && mounted) {
      setState(() => _expandContraindicationsOverride = false);
      // Immediately jump clinician focus to EVT / Next Steps on absolute short-circuit.
      WidgetsBinding.instance.addPostFrameCallback((_) {
        final ctx = _evtSectionKey.currentContext;
        if (ctx != null) {
          Scrollable.ensureVisible(
            ctx,
            duration: const Duration(milliseconds: 300),
            curve: Curves.easeOutCubic,
          );
        }
      });
    }
  }

  Future<void> _toggleRelativeContraindication(String id) async {
    final ds = widget.casePackage.decisionState;
    final nextRel = Set<String>.from(ds.hitRelativeContraindications);
    if (nextRel.contains(id)) {
      nextRel.remove(id);
    } else {
      nextRel.add(id);
    }
    await _updateDecision(ds.copyWith(hitRelativeContraindications: nextRel));
  }

  Future<void> _toggleRelativeGroup(List<String> ids) async {
    final ds = widget.casePackage.decisionState;
    final nextRel = Set<String>.from(ds.hitRelativeContraindications);
    final anySelected = ids.any(nextRel.contains);
    if (anySelected) {
      nextRel.removeAll(ids);
    } else {
      nextRel.addAll(ids);
    }
    await _updateDecision(ds.copyWith(hitRelativeContraindications: nextRel));
  }

  String _formatLkwStripValue(LkwWindowCategory? window, int? elapsedMinutes) {
    if (window == null) return 'Not set';
    if (elapsedMinutes != null &&
        window != LkwWindowCategory.wakeUpUnknown) {
      final safeMins = elapsedMinutes < 0 ? 0 : elapsedMinutes;
      final hours = safeMins ~/ 60;
      final mins = safeMins % 60;
      final elapsedLabel = hours == 0
          ? '${mins}m'
          : (mins == 0 ? '${hours}h' : '${hours}h ${mins}m');
      return '$elapsedLabel · ${window.shortLabel}';
    }
    return window.shortLabel;
  }

  @override
  Widget build(BuildContext context) {
    final pkg = widget.casePackage;
    final ds = pkg.decisionState;
    final latestNihss = pkg.latestNihss?.totalScore;
    final window = pkg.metrics.effectiveWindow();
    final elapsedLkwMins = pkg.metrics.elapsedSinceLkwMinutes();
    final lkwStripText = _formatLkwStripValue(window, elapsedLkwMins);
    final settings = ref.watch(privacySettingsProvider);
    final palette = ClinicalPalette.of(context);
    final theme = Theme.of(context);

    final batheStatusText = switch (ds.disablingDeficit) {
      true => 'Disabling',
      false => 'Non-Disabling',
      null => 'Pending',
    };
    final batheStatusColor = switch (ds.disablingDeficit) {
      true => palette.caution,
      false => palette.accent,
      null => palette.mutedText,
    };
    final batheStatusSurface = switch (ds.disablingDeficit) {
      true => palette.cautionSurface,
      false => palette.accentSurface,
      null => palette.surface,
    };

    final eval = _engine.evaluate(
      pathwayMode: pkg.pathwayMode,
      latestNihss: latestNihss,
      window: window,
      state: ds,
    );

    final isPeds = pkg.pathwayMode == PathwayMode.pediatric;
    final showPathwayToggle = settings.enablePediatricSection || isPeds;
    final normalizedPedAgeBand =
        PediatricAgeBandIds.normalizeLegacy(ds.pediatricAgeBand);

    final showAbsoluteWall = _expandContraindicationsOverride ||
        (!eval.isIvtShortCircuited && !ds.contraindicationsCleared);

    final showContraindicationsCard =
        eval.ivtStatus != IvtDecisionStatus.minorNonDisablingNoIvt &&
            eval.ivtStatus != IvtDecisionStatus.outsideIvtWindow &&
            eval.ivtStatus != IvtDecisionStatus.hemorrhageStop;

    final showAdvancedImagingCard = !isPeds &&
        eval.ivtStatus != IvtDecisionStatus.hemorrhageStop &&
        (window == LkwWindowCategory.h4_5To6 ||
            window == LkwWindowCategory.h6To9 ||
            window == LkwWindowCategory.h9To24 ||
            window == LkwWindowCategory.wakeUpUnknown);

    final showLargeCoreGate = !isPeds &&
        ds.vesselOcclusion == VesselOcclusionType.anteriorLvo &&
        ds.preStrokeMrs == PreStrokeMrsBand.mrs0To1 &&
        window != null &&
        ((window.isEarlyEvt0To6h &&
                ds.aspectsBand == AspectsBand.veryLarge0To2) ||
            (window.isLateEvt6To24h &&
                ds.aspectsBand == AspectsBand.largeCore3To5));

    final showEvtAvailabilityToggle = !isPeds &&
        ds.vesselOcclusion.isEvtTargetVessel &&
        (window == LkwWindowCategory.h4_5To6 ||
            window == LkwWindowCategory.h6To9 ||
            window == LkwWindowCategory.h9To24 ||
            window == LkwWindowCategory.wakeUpUnknown);

    final showPediatricSalvageableGate = isPeds &&
        ds.vesselOcclusion.isEvtTargetVessel &&
        window != LkwWindowCategory.over24h &&
        (normalizedPedAgeBand == PediatricAgeBandIds.youngChild28dTo5y ||
            (normalizedPedAgeBand == PediatricAgeBandIds.child6To17y &&
                window != null &&
                window.isLateEvt6To24h));

    final showAntiplateletFlowchartCard =
        !isPeds && eval.ivtStatus != IvtDecisionStatus.hemorrhageStop;
    final eligibleForRevascularization =
        eval.isIvtEligible || eval.isEvtCandidate;
    final autoExpandAntiplateletFlowchart = !eligibleForRevascularization &&
        (eval.ivtStatus == IvtDecisionStatus.minorNonDisablingNoIvt ||
            eval.ivtStatus == IvtDecisionStatus.outsideIvtWindow ||
            eval.ivtStatus == IvtDecisionStatus.contraindicatedShortCircuit ||
            window == LkwWindowCategory.over24h);
    final isAntiplateletFlowchartExpanded =
        _expandAntiplateletFlowchartOverride ?? autoExpandAntiplateletFlowchart;

    return SingleChildScrollView(
      key: const Key('decision_tree_list'),
      padding: const EdgeInsets.fromLTRB(14, 12, 14, 36),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
        // Verified Guideline Status Banner
        Container(
          padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 9),
          decoration: BoxDecoration(
            color: eval.ivtStatus == IvtDecisionStatus.hemorrhageStop
                ? palette.criticalSurface
                : palette.clearSurface,
            borderRadius: BorderRadius.circular(10),
            border: Border.all(
              color: eval.ivtStatus == IvtDecisionStatus.hemorrhageStop
                  ? palette.critical
                  : palette.clear,
              width: palette.borderWidth,
            ),
          ),
          child: Row(
            children: [
              Icon(
                eval.ivtStatus == IvtDecisionStatus.hemorrhageStop
                    ? Icons.emergency_outlined
                    : Icons.verified_outlined,
                size: 18,
                color: eval.ivtStatus == IvtDecisionStatus.hemorrhageStop
                    ? palette.critical
                    : palette.clear,
              ),
              const SizedBox(width: 8),
              Expanded(
                child: Text(
                  eval.ivtStatus == IvtDecisionStatus.hemorrhageStop
                      ? '2022 AHA/ASA ICH Protocol · ${eval.metadata.citation}'
                      : '${eval.metadata.auditStatus.badgeLabel} · ${eval.metadata.citation}',
                  style: TextStyle(
                    fontSize: 12,
                    fontWeight: FontWeight.w700,
                    color: eval.ivtStatus == IvtDecisionStatus.hemorrhageStop
                        ? palette.critical
                        : palette.clear,
                  ),
                ),
              ),
            ],
          ),
        ),
        const SizedBox(height: 12),

        // 1. Synced Case Context + Binary CT Bleed / Glucose Gate (Zero Duplicate Time Entry)
        Card(
          key: const Key('decision_tree_context_card'),
          child: Padding(
            padding: const EdgeInsets.all(14),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Wrap(
                  alignment: WrapAlignment.spaceBetween,
                  crossAxisAlignment: WrapCrossAlignment.center,
                  spacing: 10,
                  runSpacing: 8,
                  children: [
                    Text(
                      'Case Context & CT Gate',
                      style: theme.textTheme.titleSmall?.copyWith(
                        fontWeight: FontWeight.w800,
                      ),
                    ),
                    if (showPathwayToggle)
                      SegmentedButton<PathwayMode>(
                        style: const ButtonStyle(
                          visualDensity: VisualDensity.compact,
                        ),
                        segments: const [
                          ButtonSegment(
                            value: PathwayMode.adult,
                            label: Text('Adult'),
                          ),
                          ButtonSegment(
                            value: PathwayMode.pediatric,
                            label: Text('Peds'),
                          ),
                        ],
                        selected: {pkg.pathwayMode},
                        onSelectionChanged: (s) async {
                          final mode = s.first;
                          final updatedHistory = pkg.nihssHistory
                              .map(
                                (n) => n.copyWith(
                                  isPediatric: mode == PathwayMode.pediatric,
                                ),
                              )
                              .toList();
                          await ref.read(casesProvider.notifier).updateCase(
                                pkg.copyWith(
                                  pathwayMode: mode,
                                  nihssHistory: updatedHistory,
                                ),
                              );
                        },
                      ),
                  ],
                ),
                const SizedBox(height: 10),

                // Synced Case Package Status Strip: LKW Window, NIHSS, BATHE
                Wrap(
                  key: const Key('decision_tree_synced_strip'),
                  spacing: 6,
                  runSpacing: 6,
                  crossAxisAlignment: WrapCrossAlignment.center,
                  children: [
                    _SyncedStatusPill(
                      key: const Key('tree_status_lkw'),
                      icon: Icons.schedule,
                      label: 'LKW Window',
                      value: lkwStripText,
                      accentColor: window == null
                          ? palette.caution
                          : (window == LkwWindowCategory.under4_5h
                              ? palette.clear
                              : palette.caution),
                      surfaceColor: window == null
                          ? palette.cautionSurface
                          : (window == LkwWindowCategory.under4_5h
                              ? palette.clearSurface
                              : palette.cautionSurface),
                      onTap: widget.onOpenClockTab,
                    ),
                    if (window == null && widget.onOpenClockTab != null)
                      ActionChip(
                        key: const Key('tree_set_time_in_clock_chip'),
                        visualDensity: VisualDensity.compact,
                        backgroundColor: palette.accentSurface,
                        side: BorderSide(
                          color: palette.accent,
                          width: palette.borderWidth,
                        ),
                        avatar: Icon(
                          Icons.schedule_outlined,
                          size: 16,
                          color: palette.accent,
                        ),
                        label: Text(
                          'Set Time in Clock →',
                          style: TextStyle(
                            fontWeight: FontWeight.w800,
                            fontSize: 12,
                            color: palette.accent,
                          ),
                        ),
                        onPressed: widget.onOpenClockTab,
                      ),
                    _SyncedStatusPill(
                      key: const Key('tree_status_nihss'),
                      icon: Icons.fact_check_outlined,
                      label: isPeds ? 'PedNIHSS' : 'NIHSS',
                      value: latestNihss != null ? '$latestNihss' : 'Pending',
                      accentColor: latestNihss != null
                          ? (isPeds ? palette.pediatric : palette.accent)
                          : palette.mutedText,
                      surfaceColor: latestNihss != null
                          ? (isPeds
                              ? palette.pediatricSurface
                              : palette.accentSurface)
                          : palette.surface,
                    ),
                    _SyncedStatusPill(
                      key: const Key('tree_status_bathe'),
                      icon: Icons.accessibility_new,
                      label: 'BATHE',
                      value: batheStatusText,
                      accentColor: batheStatusColor,
                      surfaceColor: batheStatusSurface,
                    ),
                  ],
                ),

                const SizedBox(height: 12),

                // Single Clean Binary Intracranial Bleed Gate + POC Glucose Checked
                Wrap(
                  spacing: 10,
                  runSpacing: 10,
                  crossAxisAlignment: WrapCrossAlignment.center,
                  children: [
                    _BinaryCtBleedGate(
                      value: ds.ncctShowsIch,
                      onChanged: (showsIch) => _updateDecision(
                        ds.copyWith(
                          ncctShowsIch: showsIch,
                          hitAbsoluteContraindications: showsIch
                              ? ds.hitAbsoluteContraindications
                              : (Set<String>.from(
                                  ds.hitAbsoluteContraindications,
                                )..remove('ich_on_ncct')),
                        ),
                      ),
                    ),
                    FilterChip(
                      key: const Key('tree_poc_glucose_chip'),
                      avatar: Icon(
                        ds.glucoseChecked
                            ? Icons.check_circle
                            : Icons.bloodtype_outlined,
                        size: 16,
                        color: ds.glucoseChecked
                            ? palette.clear
                            : palette.mutedText,
                      ),
                      label: const Text('POC Glucose Checked'),
                      selected: ds.glucoseChecked,
                      selectedColor: palette.clearSurface,
                      onSelected: (v) =>
                          _updateDecision(ds.copyWith(glucoseChecked: v)),
                    ),
                  ],
                ),

                // Pediatric Categorical Age Band Chips (Zero DOB / Exact Age) + SCD Alert
                if (isPeds) ...[
                  const Divider(height: 22),
                  Text(
                    'Pediatric Age Band (Figure 3 · Categorical Only, Zero DOB)',
                    style: theme.textTheme.labelSmall?.copyWith(
                      fontWeight: FontWeight.w700,
                      color: palette.pediatric,
                    ),
                  ),
                  const SizedBox(height: 6),
                  Wrap(
                    spacing: 6,
                    runSpacing: 6,
                    children: [
                      for (final band in PediatricAgeBandIds.all)
                        ChoiceChip(
                          label: Text(band.label),
                          selected: normalizedPedAgeBand == band.id,
                          selectedColor: palette.pediatricSurface,
                          onSelected: (_) => _updateDecision(
                            ds.copyWith(pediatricAgeBand: band.id),
                          ),
                        ),
                    ],
                  ),
                  const SizedBox(height: 8),
                  SwitchListTile(
                    dense: true,
                    contentPadding: EdgeInsets.zero,
                    title: Text(
                      'Sickle Cell Disease (SCD) Alert',
                      style: TextStyle(
                        fontWeight: FontWeight.w700,
                        color: palette.pediatric,
                      ),
                    ),
                    subtitle: const Text(
                      'IVT risk/benefit unknown in <18y (Knowledge Gap) · Urgent Pediatric Hematology consult',
                    ),
                    value: ds.pediatricSickleCellAlert,
                    onChanged: (v) => _updateDecision(
                      ds.copyWith(pediatricSickleCellAlert: v),
                    ),
                  ),
                ],
              ],
            ),
          ),
        ),

        const SizedBox(height: 12),

        // 2. RAPID IVT EXCLUSION SCREEN — TOP PRIORITY ("Fastest Way to Contraindicate IVT")
        // Row A: Objective Lab & Vital Instant-Exclusion Chips
        // Row B: Continuous Rapid-Fire 2026 Table 8 Absolute Contraindications + Clear CTA
        // Row C: High-Yield 2026 Relative Exclusions Quick Strip (Amber) + All 18 Relative & 9 Benefit > Risk Drawer
        if (showContraindicationsCard) ...[
          Card(
            key: const Key('rapid_exclusion_card'),
            shape: RoundedRectangleBorder(
              borderRadius: BorderRadius.circular(14),
              side: BorderSide(
                color: eval.isIvtShortCircuited
                    ? palette.critical
                    : (ds.contraindicationsCleared
                        ? palette.clear
                        : palette.critical),
                width: palette.isHighContrast ? 2.0 : 1.4,
              ),
            ),
            child: Padding(
              padding: const EdgeInsets.all(14),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Row(
                    crossAxisAlignment: CrossAxisAlignment.center,
                    children: [
                      Icon(
                        eval.isIvtShortCircuited
                            ? Icons.block
                            : (ds.contraindicationsCleared
                                ? Icons.verified_outlined
                                : Icons.bolt_rounded),
                        color: eval.isIvtShortCircuited
                            ? palette.critical
                            : (ds.contraindicationsCleared
                                ? palette.clear
                                : palette.critical),
                      ),
                      const SizedBox(width: 8),
                      Expanded(
                        child: Text(
                          'Rapid IVT Exclusion Screen',
                          style: theme.textTheme.titleSmall?.copyWith(
                            fontWeight: FontWeight.w800,
                          ),
                        ),
                      ),
                      TextButton(
                        key: const Key('rapid_exclusion_edit_toggle'),
                        onPressed: () => setState(
                          () => _expandContraindicationsOverride =
                              !showAbsoluteWall,
                        ),
                        child: Text(showAbsoluteWall ? 'Hide' : 'Edit'),
                      ),
                    ],
                  ),
                  if (eval.isIvtShortCircuited && !showAbsoluteWall) ...[
                    const SizedBox(height: 6),
                    Text(
                      'Short-circuited due to: ${eval.shortCircuitReasons.join(" · ")}. Moved straight to EVT below.',
                      style: TextStyle(
                        color: palette.critical,
                        fontWeight: FontWeight.w700,
                      ),
                    ),
                  ] else if (ds.contraindicationsCleared &&
                      !showAbsoluteWall) ...[
                    const SizedBox(height: 6),
                    Text(
                      'Objective labs/BP & all Table 8 absolute contraindications screened negative.',
                      style: TextStyle(
                        color: palette.clear,
                        fontWeight: FontWeight.w700,
                      ),
                    ),
                  ],
                  if (showAbsoluteWall) ...[
                    const SizedBox(height: 6),
                    Text(
                      'Tap ANY objective lab/BP cutoff or Table 8 absolute exclusion to stop IVT and jump straight to EVT.',
                      style: theme.textTheme.bodySmall?.copyWith(
                        color: palette.mutedText,
                      ),
                    ),
                    const SizedBox(height: 10),

                    // ROW A — Objective Lab & Vital Instant-Exclusion Chips
                    Text(
                      'Objective Labs & BP (1-Tap Instant IVT Stop)',
                      style: theme.textTheme.labelMedium?.copyWith(
                        fontWeight: FontWeight.w800,
                        color: palette.critical,
                      ),
                    ),
                    const SizedBox(height: 6),
                    Wrap(
                      key: const Key('rapid_exclusion_row_a'),
                      spacing: 6,
                      runSpacing: 6,
                      children: [
                        for (final item in kObjectiveInstantExclusions)
                          _QuickExclusionChip(
                            key: Key('exclusion_chip_${item.id}'),
                            label: item.chipLabel ?? item.shortTitle,
                            selected: ds.hitAbsoluteContraindications
                                .contains(item.id),
                            icon: ds.hitAbsoluteContraindications
                                    .contains(item.id)
                                ? Icons.cancel
                                : Icons.warning_amber_rounded,
                            accentColor: palette.critical,
                            surfaceColor: palette.criticalSurface,
                            emphasizeUnselected: true,
                            onTap: () =>
                                _toggleAbsoluteContraindication(item.id),
                          ),
                      ],
                    ),

                    const SizedBox(height: 12),

                    // ROW B — Continuous Rapid-Fire 2026 Table 8 Absolute Contraindications (8 remaining)
                    Text(
                      '2026 Table 8 Absolute Contraindications',
                      style: theme.textTheme.labelMedium?.copyWith(
                        fontWeight: FontWeight.w800,
                        color: palette.critical,
                      ),
                    ),
                    const SizedBox(height: 6),
                    Column(
                      key: const Key('rapid_exclusion_row_b'),
                      crossAxisAlignment: CrossAxisAlignment.stretch,
                      children: [
                        for (final item
                            in kRapidFireAbsoluteContraindications) ...[
                          _Table8ContraTile(
                            item: item,
                            isSelected: ds.hitAbsoluteContraindications
                                .contains(item.id),
                            onTap: () =>
                                _toggleAbsoluteContraindication(item.id),
                          ),
                          const SizedBox(height: 6),
                        ],
                      ],
                    ),
                    const SizedBox(height: 6),
                    SizedBox(
                      width: double.infinity,
                      child: FilledButton.icon(
                        key: const Key('clear_for_ivt_button'),
                        style: FilledButton.styleFrom(
                          backgroundColor: palette.clear,
                          foregroundColor: theme.brightness == Brightness.dark
                              ? const Color(0xFF001A0C)
                              : Colors.white,
                          padding: const EdgeInsets.symmetric(vertical: 14),
                          textStyle: const TextStyle(
                            fontWeight: FontWeight.w800,
                            fontSize: 15,
                          ),
                        ),
                        onPressed: () async {
                          await _updateDecision(
                            ds.copyWith(
                              hitAbsoluteContraindications: const {},
                              contraindicationsCleared: true,
                              ncctShowsIch: ds.ncctShowsIch == true
                                  ? false
                                  : ds.ncctShowsIch,
                            ),
                          );
                          setState(
                            () => _expandContraindicationsOverride = false,
                          );
                        },
                        icon: const Icon(Icons.check_circle_outline),
                        label: const Text('NONE PRESENT — CLEAR FOR IVT'),
                      ),
                    ),
                  ],

                  // ROW C — High-Yield 2026 Relative Exclusions Quick Strip (Amber — Does NOT auto-short-circuit)
                  const Divider(height: 22),
                  Text(
                    'High-Yield Relative Exclusions (Individualize · Does NOT Auto-Stop IVT)',
                    style: theme.textTheme.labelMedium?.copyWith(
                      fontWeight: FontWeight.w800,
                      color: palette.caution,
                    ),
                  ),
                  const SizedBox(height: 6),
                  Wrap(
                    key: const Key('rapid_exclusion_row_c'),
                    spacing: 6,
                    runSpacing: 6,
                    children: [
                      for (final spec in kHighYieldRelativeChips)
                        _QuickExclusionChip(
                          key: Key('relative_quick_${spec.keyId}'),
                          label: spec.label,
                          selected: spec.relativeIds.any(
                            ds.hitRelativeContraindications.contains,
                          ),
                          icon: spec.relativeIds.any(
                            ds.hitRelativeContraindications.contains,
                          )
                              ? Icons.warning_amber_rounded
                              : Icons.info_outline,
                          accentColor: palette.caution,
                          surfaceColor: palette.cautionSurface,
                          emphasizeUnselected: false,
                          onTap: () => _toggleRelativeGroup(spec.relativeIds),
                        ),
                    ],
                  ),

                  // 1-Tap Collapsible All 18 Relative & 9 Benefit > Risk Drawer
                  const SizedBox(height: 10),
                  InkWell(
                    key: const Key('all_relative_benefit_drawer_toggle'),
                    borderRadius: BorderRadius.circular(10),
                    onTap: () => setState(
                      () => _expandRelativeAndBenefitDrawer =
                          !_expandRelativeAndBenefitDrawer,
                    ),
                    child: Padding(
                      padding: const EdgeInsets.symmetric(
                        vertical: 6,
                        horizontal: 4,
                      ),
                      child: Row(
                        children: [
                          Icon(
                            Icons.playlist_add_check_outlined,
                            size: 20,
                            color: palette.caution,
                          ),
                          const SizedBox(width: 8),
                          Expanded(
                            child: Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                Text(
                                  'All 18 Relative & 9 Benefit > Risk',
                                  style: theme.textTheme.titleSmall?.copyWith(
                                    fontWeight: FontWeight.w700,
                                  ),
                                ),
                                Text(
                                  ds.hitRelativeContraindications.isEmpty
                                      ? '2026 Table 8 Tiers 2 & 1 · Tap to inspect or flag cautions'
                                      : '${ds.hitRelativeContraindications.length} relative caution(s) flagged for individualized review',
                                  style: theme.textTheme.bodySmall?.copyWith(
                                    color: ds.hitRelativeContraindications.isEmpty
                                        ? palette.mutedText
                                        : palette.caution,
                                    fontWeight:
                                        ds.hitRelativeContraindications.isEmpty
                                            ? FontWeight.w400
                                            : FontWeight.w700,
                                  ),
                                ),
                              ],
                            ),
                          ),
                          Icon(
                            _expandRelativeAndBenefitDrawer
                                ? Icons.expand_less
                                : Icons.expand_more,
                            color: palette.mutedText,
                          ),
                        ],
                      ),
                    ),
                  ),
                  if (_expandRelativeAndBenefitDrawer) ...[
                    const SizedBox(height: 10),
                    Text(
                      'Tier 2 — Relative Contraindications (18 · Individualized Risk-Benefit)',
                      style: theme.textTheme.labelMedium?.copyWith(
                        fontWeight: FontWeight.w800,
                        color: palette.caution,
                      ),
                    ),
                    const SizedBox(height: 4),
                    Text(
                      'Tap any item to flag for bedside discussion (does NOT short-circuit IVT).',
                      style: theme.textTheme.bodySmall?.copyWith(
                        color: palette.mutedText,
                      ),
                    ),
                    const SizedBox(height: 8),
                    for (final item in kIvtRelativeContraindications) ...[
                      _Table8ContraTile(
                        item: item,
                        isSelected:
                            ds.hitRelativeContraindications.contains(item.id),
                        onTap: () => _toggleRelativeContraindication(item.id),
                      ),
                      const SizedBox(height: 6),
                    ],
                    const SizedBox(height: 12),
                    Text(
                      'Tier 1 — Benefits Generally > Risks of Bleeding (9 · Reference)',
                      style: theme.textTheme.labelMedium?.copyWith(
                        fontWeight: FontWeight.w800,
                        color: palette.accent,
                      ),
                    ),
                    const SizedBox(height: 8),
                    for (final item in kIvtBenefitGreaterThanRisk) ...[
                      _Table8ContraTile(
                        item: item,
                        isSelected: false,
                        onTap: null,
                      ),
                      const SizedBox(height: 6),
                    ],
                  ],
                ],
              ),
            ),
          ),
          const SizedBox(height: 12),
        ],

        // 3. Minor Stroke (NIHSS 0-5) Disabling Deficit Gate (BATHE Criteria)
        if (eval.requiresDisablingGate) ...[
          Card(
            shape: RoundedRectangleBorder(
              borderRadius: BorderRadius.circular(14),
              side: BorderSide(
                color: palette.caution,
                width: palette.borderWidth,
              ),
            ),
            child: Padding(
              padding: const EdgeInsets.all(14),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Row(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Icon(
                        Icons.accessibility_new,
                        color: palette.caution,
                        size: 20,
                      ),
                      const SizedBox(width: 8),
                      Expanded(
                        child: Text(
                          '${isPeds ? "PedNIHSS" : "NIHSS"} is $latestNihss (0–5) — Is the Deficit Clearly Disabling?',
                          style: theme.textTheme.titleSmall?.copyWith(
                            fontWeight: FontWeight.w800,
                            color: palette.caution,
                          ),
                        ),
                      ),
                    ],
                  ),
                  const SizedBox(height: 6),
                  Text(
                    'Table 4 BATHE ADLs: Bathing/dressing, Ambulating, Toileting, Hygiene, Eating (+ return to work & independent swallowing). Clearly disabling: complete hemianopsia (≥2), severe aphasia (≥2), severe neglect/extinction (≥2), or weakness limiting sustained effort against gravity (≥2).',
                    style: theme.textTheme.bodySmall?.copyWith(
                      color: palette.mutedText,
                      height: 1.35,
                    ),
                  ),
                  const SizedBox(height: 10),
                  Wrap(
                    spacing: 10,
                    runSpacing: 8,
                    children: [
                      FilledButton.tonalIcon(
                        style: FilledButton.styleFrom(
                          backgroundColor: ds.disablingDeficit == true
                              ? palette.cautionSurface
                              : null,
                          foregroundColor: ds.disablingDeficit == true
                              ? palette.caution
                              : palette.onSurface,
                          side: ds.disablingDeficit == true
                              ? BorderSide(
                                  color: palette.caution,
                                  width: palette.borderWidth,
                                )
                              : null,
                          padding: const EdgeInsets.symmetric(
                            horizontal: 14,
                            vertical: 12,
                          ),
                        ),
                        onPressed: () =>
                            _updateDecision(ds.copyWith(disablingDeficit: true)),
                        icon: const Icon(Icons.warning_amber_rounded, size: 18),
                        label: const Text(
                          'YES — Disabling',
                          style: TextStyle(fontWeight: FontWeight.w700),
                        ),
                      ),
                      FilledButton.tonalIcon(
                        style: FilledButton.styleFrom(
                          backgroundColor: ds.disablingDeficit == false
                              ? palette.accentSurface
                              : null,
                          foregroundColor: ds.disablingDeficit == false
                              ? palette.accent
                              : palette.onSurface,
                          side: ds.disablingDeficit == false
                              ? BorderSide(
                                  color: palette.accent,
                                  width: palette.borderWidth,
                                )
                              : null,
                          padding: const EdgeInsets.symmetric(
                            horizontal: 14,
                            vertical: 12,
                          ),
                        ),
                        onPressed: () => _updateDecision(
                          ds.copyWith(disablingDeficit: false),
                        ),
                        icon: const Icon(Icons.check_circle_outline, size: 18),
                        label: const Text(
                          'NO — Non-Disabling (DAPT)',
                          style: TextStyle(fontWeight: FontWeight.w700),
                        ),
                      ),
                    ],
                  ),
                  const SizedBox(height: 12),
                  Text(
                    'Optional Coarse Clinical Landmarks (Zero-PHI)',
                    style: theme.textTheme.labelSmall?.copyWith(
                      color: palette.mutedText,
                    ),
                  ),
                  const SizedBox(height: 6),
                  Wrap(
                    spacing: 6,
                    runSpacing: 6,
                    children: [
                      for (final lm in ClinicalLandmark.values)
                        FilterChip(
                          visualDensity: VisualDensity.compact,
                          label: Text(
                            lm.label,
                            style: const TextStyle(fontSize: 12),
                          ),
                          selected: ds.selectedLandmarks.contains(lm),
                          onSelected: (sel) {
                            final next =
                                Set<ClinicalLandmark>.from(ds.selectedLandmarks);
                            if (sel) {
                              next.add(lm);
                            } else {
                              next.remove(lm);
                            }
                            _updateDecision(ds.copyWith(selectedLandmarks: next));
                          },
                        ),
                    ],
                  ),
                ],
              ),
            ),
          ),
          const SizedBox(height: 12),
        ],

        // 4. IVT VERDICT BANNER (with 1-tap expandable Guideline Basis drawer)
        _VerdictBannerCard(
          title: isPeds
              ? 'PEDIATRIC IV THROMBOLYSIS (ALTEPLASE ONLY)'
              : 'IV THROMBOLYSIS (TENECTEPLASE / ALTEPLASE)',
          headline: eval.ivtHeadline,
          detail: eval.ivtDetail,
          evidence: eval.ivtEvidence,
          metadata: eval.metadata,
          accentColor: _ivtColor(eval.ivtStatus, palette),
          surfaceColor: _ivtSurface(eval.ivtStatus, palette),
          icon: _ivtIcon(eval.ivtStatus),
          flaggedRelativeItems: eval.relativeCautionTitles,
        ),

        const SizedBox(height: 12),

        // 5. Extended / Wake-Up Advanced Selection Imaging Card
        if (showAdvancedImagingCard) ...[
          Card(
            child: Padding(
              padding: const EdgeInsets.all(14),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    'Advanced Selection Imaging (Table 3 · CTP / Rapid MRI)',
                    style: theme.textTheme.titleSmall?.copyWith(
                      fontWeight: FontWeight.w800,
                    ),
                  ),
                  const SizedBox(height: 4),
                  Text(
                    'Wake-up ≤4.5h recognition: MRI DWI <1/3 MCA + no FLAIR (COR 2a). 4.5–9h non-EVT: perfusion ratio >1.2, mismatch >10 mL, core <70 mL (COR 2a). 4.5–24h LVO no EVT: ratio >1.8, mismatch >15 mL, core <70 mL (COR 2b).',
                    style: theme.textTheme.bodySmall?.copyWith(
                      color: palette.mutedText,
                      height: 1.3,
                    ),
                  ),
                  const SizedBox(height: 8),
                  Wrap(
                    spacing: 6,
                    runSpacing: 6,
                    children: [
                      for (final opt in AdvancedImagingResult.values)
                        ChoiceChip(
                          label: Text(opt.label),
                          selected: ds.advancedImaging == opt,
                          onSelected: (_) =>
                              _updateDecision(ds.copyWith(advancedImaging: opt)),
                        ),
                    ],
                  ),
                ],
              ),
            ),
          ),
          const SizedBox(height: 12),
        ],

        // 6. SMART PROGRESSIVE DISCLOSURE EVT SECTION (Short-circuit scroll target)
        Container(
          key: _evtSectionKey,
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              if (eval.evtStatus != EvtDecisionStatus.hemorrhageStop) ...[
                Card(
                  child: Padding(
                    padding: const EdgeInsets.all(14),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          isPeds
                              ? 'Pediatric Endovascular Thrombectomy (EVT · Sec 4.7.5)'
                              : 'Endovascular Thrombectomy (EVT · Figure 3)',
                          style: theme.textTheme.titleSmall?.copyWith(
                            fontWeight: FontWeight.w800,
                          ),
                        ),
                        const SizedBox(height: 8),
                        Text(
                          'CTA / MRA Vessel Occlusion',
                          style: theme.textTheme.labelSmall?.copyWith(
                            color: palette.mutedText,
                          ),
                        ),
                        const SizedBox(height: 6),
                        Wrap(
                          spacing: 6,
                          runSpacing: 6,
                          children: [
                            for (final occ in VesselOcclusionType.values)
                              ChoiceChip(
                                label: Text(occ.label),
                                selected: ds.vesselOcclusion == occ,
                                onSelected: (_) => _updateDecision(
                                  ds.copyWith(vesselOcclusion: occ),
                                ),
                              ),
                          ],
                        ),

                        // Progressive Disclosure 1: Pre-Stroke mRS (Adult target vessels)
                        if (!isPeds && ds.vesselOcclusion.isEvtTargetVessel) ...[
                          const SizedBox(height: 12),
                          Text(
                            'Pre-Stroke Functional Baseline (mRS)',
                            style: theme.textTheme.labelSmall?.copyWith(
                              color: palette.mutedText,
                            ),
                          ),
                          const SizedBox(height: 6),
                          Wrap(
                            spacing: 6,
                            runSpacing: 6,
                            children: [
                              for (final mrs in PreStrokeMrsBand.values)
                                ChoiceChip(
                                  label: Text(mrs.label),
                                  selected: ds.preStrokeMrs == mrs,
                                  onSelected: (_) => _updateDecision(
                                    ds.copyWith(preStrokeMrs: mrs),
                                  ),
                                ),
                            ],
                          ),
                        ],

                        // Progressive Disclosure 2: Anterior ASPECTS Band
                        if (!isPeds &&
                            (ds.vesselOcclusion ==
                                    VesselOcclusionType.anteriorLvo ||
                                ds.vesselOcclusion ==
                                    VesselOcclusionType.dominantProxM2)) ...[
                          const SizedBox(height: 12),
                          Text(
                            'Baseline NCCT / MRI ASPECTS Band',
                            style: theme.textTheme.labelSmall?.copyWith(
                              color: palette.mutedText,
                            ),
                          ),
                          const SizedBox(height: 6),
                          Wrap(
                            spacing: 6,
                            runSpacing: 6,
                            children: [
                              for (final asp in AspectsBand.values)
                                ChoiceChip(
                                  label: Text(asp.label),
                                  selected: ds.aspectsBand == asp,
                                  onSelected: (_) => _updateDecision(
                                    ds.copyWith(aspectsBand: asp),
                                  ),
                                ),
                            ],
                          ),
                        ],

                        // Progressive Disclosure 3: Large-Core Recs 4.7.2.3 & 4.7.2.4 Gate
                        if (showLargeCoreGate) ...[
                          const SizedBox(height: 12),
                          Container(
                            width: double.infinity,
                            padding: const EdgeInsets.all(10),
                            decoration: BoxDecoration(
                              color: palette.cautionSurface,
                              borderRadius: BorderRadius.circular(10),
                              border: Border.all(
                                color: palette.caution,
                                width: palette.borderWidth,
                              ),
                            ),
                            child: Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                Text(
                                  'Mandatory Large-Core Check (Recs 4.7.2.3–4): Age < 80 AND No Significant Mass Effect?',
                                  style: theme.textTheme.labelMedium?.copyWith(
                                    fontWeight: FontWeight.w800,
                                    color: palette.caution,
                                  ),
                                ),
                                const SizedBox(height: 6),
                                Wrap(
                                  spacing: 8,
                                  runSpacing: 6,
                                  children: [
                                    ChoiceChip(
                                      label: const Text(
                                        'Yes — Age <80 & No Mass Effect',
                                      ),
                                      selected:
                                          ds.largeCoreEligibleProfile == true,
                                      selectedColor: palette.clearSurface,
                                      onSelected: (_) => _updateDecision(
                                        ds.copyWith(
                                          largeCoreEligibleProfile: true,
                                        ),
                                      ),
                                    ),
                                    ChoiceChip(
                                      label: const Text(
                                        'No — Age ≥80 or Mass Effect',
                                      ),
                                      selected:
                                          ds.largeCoreEligibleProfile == false,
                                      selectedColor: palette.criticalSurface,
                                      onSelected: (_) => _updateDecision(
                                        ds.copyWith(
                                          largeCoreEligibleProfile: false,
                                        ),
                                      ),
                                    ),
                                  ],
                                ),
                              ],
                            ),
                          ),
                        ],

                        // Progressive Disclosure 4: Basilar PC-ASPECTS >= 6 Gate
                        if (!isPeds &&
                            ds.vesselOcclusion ==
                                VesselOcclusionType.basilarPosterior) ...[
                          const SizedBox(height: 12),
                          Container(
                            width: double.infinity,
                            padding: const EdgeInsets.all(10),
                            decoration: BoxDecoration(
                              color: palette.accentSurface,
                              borderRadius: BorderRadius.circular(10),
                              border: Border.all(
                                color: palette.accent,
                                width: palette.borderWidth,
                              ),
                            ),
                            child: Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                Text(
                                  'PC-ASPECTS (10-pt Scale · Figure 2)',
                                  style: theme.textTheme.labelMedium?.copyWith(
                                    fontWeight: FontWeight.w800,
                                    color: palette.accent,
                                  ),
                                ),
                                const SizedBox(height: 2),
                                Text(
                                  'Start at 10; deduct Pons (−2), Midbrain (−2), Thalami (−1 ea), Occipital lobes (−1 ea), Cerebellar hemispheres (−1 ea).',
                                  style: theme.textTheme.bodySmall?.copyWith(
                                    color: palette.mutedText,
                                  ),
                                ),
                                const SizedBox(height: 8),
                                Wrap(
                                  spacing: 8,
                                  runSpacing: 6,
                                  children: [
                                    ChoiceChip(
                                      label: const Text(
                                        'PC-ASPECTS ≥ 6 (Mild Injury)',
                                      ),
                                      selected: ds.pcAspectsGe6 == true,
                                      selectedColor: palette.clearSurface,
                                      onSelected: (_) => _updateDecision(
                                        ds.copyWith(pcAspectsGe6: true),
                                      ),
                                    ),
                                    ChoiceChip(
                                      label: const Text(
                                        'PC-ASPECTS < 6 (Extensive)',
                                      ),
                                      selected: ds.pcAspectsGe6 == false,
                                      selectedColor: palette.criticalSurface,
                                      onSelected: (_) => _updateDecision(
                                        ds.copyWith(pcAspectsGe6: false),
                                      ),
                                    ),
                                  ],
                                ),
                              ],
                            ),
                          ),
                        ],

                        // Progressive Disclosure 5: EVT Availability Toggle (TRACE-III 4.5-24h IVT)
                        if (showEvtAvailabilityToggle) ...[
                          const SizedBox(height: 10),
                          SwitchListTile(
                            dense: true,
                            contentPadding: EdgeInsets.zero,
                            title: const Text(
                              'Timely EVT Available',
                              style: TextStyle(fontWeight: FontWeight.w700),
                            ),
                            subtitle: Text(
                              ds.evtAvailable
                                  ? 'Turn OFF if EVT is unavailable or delayed to evaluate TRACE-III 4.5–24h IVT (COR 2b B-R).'
                                  : 'EVT marked unavailable/delayed — TRACE-III 4.5–24h perfusion IVT pathway activated above.',
                            ),
                            value: ds.evtAvailable,
                            onChanged: (v) =>
                                _updateDecision(ds.copyWith(evtAvailable: v)),
                          ),
                        ],

                        // Progressive Disclosure 6: Pediatric Salvageable Tissue Gate
                        if (showPediatricSalvageableGate) ...[
                          const SizedBox(height: 12),
                          Container(
                            width: double.infinity,
                            padding: const EdgeInsets.all(10),
                            decoration: BoxDecoration(
                              color: palette.pediatricSurface,
                              borderRadius: BorderRadius.circular(10),
                              border: Border.all(
                                color: palette.pediatric,
                                width: palette.borderWidth,
                              ),
                            ),
                            child: Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                Text(
                                  'Potentially Salvageable Brain Tissue? (Sec 4.7.5.2–3)',
                                  style: theme.textTheme.labelMedium?.copyWith(
                                    fontWeight: FontWeight.w800,
                                    color: palette.pediatric,
                                  ),
                                ),
                                const SizedBox(height: 6),
                                Wrap(
                                  spacing: 8,
                                  runSpacing: 6,
                                  children: [
                                    ChoiceChip(
                                      label: const Text('Yes — Salvageable'),
                                      selected:
                                          ds.pediatricSalvageableTissue == true,
                                      selectedColor: palette.clearSurface,
                                      onSelected: (_) => _updateDecision(
                                        ds.copyWith(
                                          pediatricSalvageableTissue: true,
                                        ),
                                      ),
                                    ),
                                    ChoiceChip(
                                      label: const Text('No — Completed Infarct'),
                                      selected:
                                          ds.pediatricSalvageableTissue == false,
                                      selectedColor: palette.criticalSurface,
                                      onSelected: (_) => _updateDecision(
                                        ds.copyWith(
                                          pediatricSalvageableTissue: false,
                                        ),
                                      ),
                                    ),
                                  ],
                                ),
                              ],
                            ),
                          ),
                        ],
                      ],
                    ),
                  ),
                ),
                const SizedBox(height: 12),
              ],
              _VerdictBannerCard(
                title: isPeds
                    ? 'PEDIATRIC THROMBECTOMY (EVT)'
                    : 'ENDOVASCULAR THROMBECTOMY (EVT)',
                headline: eval.evtHeadline,
                detail: eval.evtDetail,
                evidence: eval.evtEvidence,
                metadata: eval.metadata,
                accentColor: _evtColor(eval.evtStatus, palette),
                surfaceColor: _evtSurface(eval.evtStatus, palette),
                icon: _evtIcon(eval.evtStatus),
              ),
            ],
          ),
        ),

        const SizedBox(height: 16),

        // 6B. Interactive Antiplatelet Flowchart (2026 AHA/ASA Figure 4, p. e379)
        if (showAntiplateletFlowchartCard) ...[
          Card(
            key: const Key('antiplatelet_flowchart_card'),
            shape: RoundedRectangleBorder(
              borderRadius: BorderRadius.circular(14),
              side: BorderSide(
                color: isAntiplateletFlowchartExpanded
                    ? palette.accent
                    : (palette.isHighContrast
                        ? palette.strongBorder
                        : palette.border),
                width: isAntiplateletFlowchartExpanded
                    ? (palette.isHighContrast ? 2.0 : 1.5)
                    : palette.borderWidth,
              ),
            ),
            child: Padding(
              padding: const EdgeInsets.all(14),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  InkWell(
                    key: const Key('antiplatelet_flowchart_toggle'),
                    borderRadius: BorderRadius.circular(10),
                    onTap: () => setState(
                      () => _expandAntiplateletFlowchartOverride =
                          !isAntiplateletFlowchartExpanded,
                    ),
                    child: Padding(
                      padding: const EdgeInsets.symmetric(vertical: 2),
                      child: Row(
                        children: [
                          Icon(
                            Icons.account_tree_outlined,
                            color: palette.accent,
                            size: 20,
                          ),
                          const SizedBox(width: 8),
                          Expanded(
                            child: Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                Text(
                                  'Interactive Antiplatelet Flowchart (2026 AHA Fig. 4)',
                                  style: theme.textTheme.titleSmall?.copyWith(
                                    fontWeight: FontWeight.w800,
                                  ),
                                ),
                                const SizedBox(height: 2),
                                Text(
                                  eligibleForRevascularization
                                      ? 'Revascularization active (IVT/EVT) · Tap to inspect post-protocol branches'
                                      : 'DAPT vs SAPT for noncardioembolic AIS / TIA · Synced with NIHSS & LKN',
                                  style: theme.textTheme.bodySmall?.copyWith(
                                    color: palette.mutedText,
                                  ),
                                ),
                              ],
                            ),
                          ),
                          Icon(
                            isAntiplateletFlowchartExpanded
                                ? Icons.expand_less
                                : Icons.expand_more,
                            color: palette.mutedText,
                          ),
                        ],
                      ),
                    ),
                  ),
                  if (isAntiplateletFlowchartExpanded) ...[
                    const Divider(height: 20),
                    AntiplateletFlowchartWidget(
                      eligibleForRevascularization:
                          eligibleForRevascularization,
                      latestNihss: latestNihss,
                      window: window,
                      decisionState: ds,
                      onUpdateDecision: _updateDecision,
                    ),
                  ],
                ],
              ),
            ),
          ),
          const SizedBox(height: 16),
        ],

        // 7. Recommended Imaging Steps
        if (eval.imagingActions.isNotEmpty) ...[
          Text(
            'Imaging Pathway Recommendations',
            style: theme.textTheme.titleSmall?.copyWith(
              fontWeight: FontWeight.w800,
            ),
          ),
          const SizedBox(height: 8),
          for (final act in eval.imagingActions) ...[
            _ActionCardWidget(action: act),
            const SizedBox(height: 8),
          ],
        ],

        // 8. Immediate Next Clinical Steps (incl. exact Sec 4.3 BP Targets / 2022 ICH Bundle)
        if (eval.nextSteps.isNotEmpty) ...[
          const SizedBox(height: 8),
          Text(
            eval.ivtStatus == IvtDecisionStatus.hemorrhageStop
                ? '2022 AHA/ASA Acute ICH Stabilization Bundle'
                : 'Immediate Next Steps & BP Targets',
            style: theme.textTheme.titleSmall?.copyWith(
              fontWeight: FontWeight.w800,
            ),
          ),
          const SizedBox(height: 8),
          for (final act in eval.nextSteps) ...[
            _ActionCardWidget(action: act),
            const SizedBox(height: 8),
          ],
        ],
        ],
      ),
    );
  }

  Color _ivtColor(IvtDecisionStatus status, ClinicalPalette p) =>
      switch (status) {
        IvtDecisionStatus.hemorrhageStop => p.critical,
        IvtDecisionStatus.contraindicatedShortCircuit => p.critical,
        IvtDecisionStatus.eligibleAcuteWindow => p.clear,
        IvtDecisionStatus.eligibleExtendedOrWakeUp => p.clear,
        IvtDecisionStatus.needsAdvancedImaging => p.caution,
        IvtDecisionStatus.pediatricSpecialistReview => p.pediatric,
        IvtDecisionStatus.minorNonDisablingNoIvt => p.accent,
        _ => p.caution,
      };

  Color _ivtSurface(IvtDecisionStatus status, ClinicalPalette p) =>
      switch (status) {
        IvtDecisionStatus.hemorrhageStop => p.criticalSurface,
        IvtDecisionStatus.contraindicatedShortCircuit => p.criticalSurface,
        IvtDecisionStatus.eligibleAcuteWindow => p.clearSurface,
        IvtDecisionStatus.eligibleExtendedOrWakeUp => p.clearSurface,
        IvtDecisionStatus.needsAdvancedImaging => p.cautionSurface,
        IvtDecisionStatus.pediatricSpecialistReview => p.pediatricSurface,
        IvtDecisionStatus.minorNonDisablingNoIvt => p.accentSurface,
        _ => p.cautionSurface,
      };

  IconData _ivtIcon(IvtDecisionStatus status) => switch (status) {
        IvtDecisionStatus.hemorrhageStop => Icons.dangerous_outlined,
        IvtDecisionStatus.contraindicatedShortCircuit => Icons.block,
        IvtDecisionStatus.eligibleAcuteWindow => Icons.check_circle_outline,
        IvtDecisionStatus.eligibleExtendedOrWakeUp =>
          Icons.check_circle_outline,
        IvtDecisionStatus.pediatricSpecialistReview => Icons.child_care,
        IvtDecisionStatus.minorNonDisablingNoIvt => Icons.medication_outlined,
        _ => Icons.pending_actions,
      };

  Color _evtColor(EvtDecisionStatus status, ClinicalPalette p) =>
      switch (status) {
        EvtDecisionStatus.candidateEarlyWindow ||
        EvtDecisionStatus.candidateExtendedWindow ||
        EvtDecisionStatus.candidateLargeCore ||
        EvtDecisionStatus.candidateBasilarPosterior ||
        EvtDecisionStatus.candidateDominantM2 =>
          p.clear,
        EvtDecisionStatus.pediatricEvtConsult => p.pediatric,
        EvtDecisionStatus.hemorrhageStop ||
        EvtDecisionStatus.notRecommendedNoBenefit =>
          p.critical,
        EvtDecisionStatus.pendingSelectionCriteria ||
        EvtDecisionStatus.insufficientDataIdd =>
          p.caution,
        _ => p.accent,
      };

  Color _evtSurface(EvtDecisionStatus status, ClinicalPalette p) =>
      switch (status) {
        EvtDecisionStatus.candidateEarlyWindow ||
        EvtDecisionStatus.candidateExtendedWindow ||
        EvtDecisionStatus.candidateLargeCore ||
        EvtDecisionStatus.candidateBasilarPosterior ||
        EvtDecisionStatus.candidateDominantM2 =>
          p.clearSurface,
        EvtDecisionStatus.pediatricEvtConsult => p.pediatricSurface,
        EvtDecisionStatus.hemorrhageStop ||
        EvtDecisionStatus.notRecommendedNoBenefit =>
          p.criticalSurface,
        EvtDecisionStatus.pendingSelectionCriteria ||
        EvtDecisionStatus.insufficientDataIdd =>
          p.cautionSurface,
        _ => p.accentSurface,
      };

  IconData _evtIcon(EvtDecisionStatus status) => switch (status) {
        EvtDecisionStatus.hemorrhageStop => Icons.dangerous_outlined,
        EvtDecisionStatus.notRecommendedNoBenefit => Icons.do_not_disturb_alt,
        EvtDecisionStatus.insufficientDataIdd => Icons.help_outline,
        EvtDecisionStatus.pendingSelectionCriteria => Icons.rule_outlined,
        EvtDecisionStatus.pediatricEvtConsult => Icons.child_care,
        _ => Icons.hub_outlined,
      };
}

class _Table8ContraTile extends StatelessWidget {
  const _Table8ContraTile({
    required this.item,
    required this.isSelected,
    required this.onTap,
  });

  final ContraindicationItem item;
  final bool isSelected;
  final VoidCallback? onTap;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final palette = ClinicalPalette.of(context);

    final tierColor = switch (item.tier) {
      ContraindicationTier.tier3Absolute => palette.critical,
      ContraindicationTier.tier2Relative => palette.caution,
      ContraindicationTier.tier1BenefitOverRisk => palette.accent,
    };
    final tierSurface = switch (item.tier) {
      ContraindicationTier.tier3Absolute => palette.criticalSurface,
      ContraindicationTier.tier2Relative => palette.cautionSurface,
      ContraindicationTier.tier1BenefitOverRisk => palette.accentSurface,
    };

    final iconData = switch (item.tier) {
      ContraindicationTier.tier3Absolute =>
        isSelected ? Icons.cancel : Icons.radio_button_unchecked,
      ContraindicationTier.tier2Relative =>
        isSelected ? Icons.warning_amber_rounded : Icons.check_box_outline_blank,
      ContraindicationTier.tier1BenefitOverRisk => Icons.info_outline,
    };

    final content = Container(
      padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 10),
      decoration: BoxDecoration(
        color: isSelected ? tierSurface : palette.surface,
        borderRadius: BorderRadius.circular(10),
        border: Border.all(
          color: isSelected
              ? tierColor
              : (palette.isHighContrast ? palette.strongBorder : palette.border),
          width: isSelected ? 1.8 : palette.borderWidth,
        ),
      ),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Padding(
            padding: const EdgeInsets.only(top: 1),
            child: Icon(
              iconData,
              color: isSelected ||
                      item.tier == ContraindicationTier.tier1BenefitOverRisk
                  ? tierColor
                  : palette.mutedText,
              size: 20,
            ),
          ),
          const SizedBox(width: 10),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  item.shortTitle,
                  style: TextStyle(
                    fontWeight: FontWeight.w700,
                    fontSize: 13.5,
                    color: isSelected ? tierColor : palette.onSurface,
                  ),
                ),
                const SizedBox(height: 2),
                Text(
                  item.detail,
                  style: theme.textTheme.bodySmall?.copyWith(
                    color: palette.mutedText,
                    height: 1.3,
                  ),
                ),
                if (item.fdaLabelNote != null) ...[
                  const SizedBox(height: 6),
                  Container(
                    padding: const EdgeInsets.symmetric(
                      horizontal: 8,
                      vertical: 5,
                    ),
                    decoration: BoxDecoration(
                      color: palette.cautionSurface,
                      borderRadius: BorderRadius.circular(6),
                      border: Border.all(
                        color: palette.caution,
                        width: palette.borderWidth,
                      ),
                    ),
                    child: Row(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Icon(
                          Icons.label_important_outline,
                          size: 14,
                          color: palette.caution,
                        ),
                        const SizedBox(width: 5),
                        Expanded(
                          child: Text(
                            item.fdaLabelNote!,
                            style: TextStyle(
                              fontSize: 11.5,
                              fontWeight: FontWeight.w600,
                              color: palette.caution,
                              height: 1.25,
                            ),
                          ),
                        ),
                      ],
                    ),
                  ),
                ],
              ],
            ),
          ),
        ],
      ),
    );

    if (onTap == null) return content;
    return InkWell(
      onTap: onTap,
      borderRadius: BorderRadius.circular(10),
      child: content,
    );
  }
}

class _VerdictBannerCard extends StatefulWidget {
  const _VerdictBannerCard({
    required this.title,
    required this.headline,
    required this.detail,
    required this.evidence,
    required this.metadata,
    required this.accentColor,
    required this.surfaceColor,
    required this.icon,
    this.flaggedRelativeItems = const [],
  });

  final String title;
  final String headline;
  final String detail;
  final EvidenceTag evidence;
  final GuidelineMetadata metadata;
  final Color accentColor;
  final Color surfaceColor;
  final IconData icon;
  final List<String> flaggedRelativeItems;

  @override
  State<_VerdictBannerCard> createState() => _VerdictBannerCardState();
}

class _VerdictBannerCardState extends State<_VerdictBannerCard> {
  bool _basisExpanded = false;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final palette = ClinicalPalette.of(context);

    return Card(
      color: widget.surfaceColor,
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(14),
        side: BorderSide(
          color: widget.accentColor,
          width: palette.isHighContrast ? 2.0 : 1.5,
        ),
      ),
      child: Padding(
        padding: const EdgeInsets.all(14),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Wrap(
              alignment: WrapAlignment.spaceBetween,
              crossAxisAlignment: WrapCrossAlignment.center,
              spacing: 8,
              runSpacing: 6,
              children: [
                Row(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    Icon(widget.icon, color: widget.accentColor, size: 20),
                    const SizedBox(width: 6),
                    Flexible(
                      child: Text(
                        widget.title,
                        style: TextStyle(
                          fontSize: 11,
                          fontWeight: FontWeight.w800,
                          letterSpacing: 0.6,
                          color: widget.accentColor,
                        ),
                      ),
                    ),
                  ],
                ),
                Wrap(
                  spacing: 6,
                  runSpacing: 4,
                  children: [
                    Container(
                      padding: const EdgeInsets.symmetric(
                        horizontal: 8,
                        vertical: 3,
                      ),
                      decoration: BoxDecoration(
                        color: palette.surface.withValues(alpha: 0.7),
                        borderRadius: BorderRadius.circular(6),
                        border: Border.all(
                          color: widget.accentColor,
                          width: palette.borderWidth,
                        ),
                      ),
                      child: Text(
                        widget.evidence.compactLabel,
                        style: TextStyle(
                          fontSize: 10.5,
                          fontWeight: FontWeight.w800,
                          color: widget.accentColor,
                        ),
                      ),
                    ),
                    if (widget.evidence.fdaLabelNote != null)
                      Container(
                        padding: const EdgeInsets.symmetric(
                          horizontal: 7,
                          vertical: 3,
                        ),
                        decoration: BoxDecoration(
                          color: palette.cautionSurface,
                          borderRadius: BorderRadius.circular(6),
                          border: Border.all(
                            color: palette.caution,
                            width: palette.borderWidth,
                          ),
                        ),
                        child: Text(
                          'FDA Note',
                          style: TextStyle(
                            fontSize: 10.5,
                            fontWeight: FontWeight.w800,
                            color: palette.caution,
                          ),
                        ),
                      ),
                  ],
                ),
              ],
            ),
            const SizedBox(height: 8),
            Text(
              widget.headline,
              style: theme.textTheme.titleMedium?.copyWith(
                fontWeight: FontWeight.w800,
                color: palette.onSurface,
              ),
            ),
            const SizedBox(height: 6),
            Text(
              widget.detail,
              style: theme.textTheme.bodyMedium?.copyWith(
                height: 1.35,
                color: palette.onSurface,
              ),
            ),
            if (widget.flaggedRelativeItems.isNotEmpty) ...[
              const SizedBox(height: 8),
              Container(
                width: double.infinity,
                padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 6),
                decoration: BoxDecoration(
                  color: palette.cautionSurface,
                  borderRadius: BorderRadius.circular(8),
                  border: Border.all(
                    color: palette.caution,
                    width: palette.borderWidth,
                  ),
                ),
                child: Text(
                  'Flagged Relative Cautions (Individualize): ${widget.flaggedRelativeItems.join(" · ")}',
                  style: TextStyle(
                    fontSize: 12,
                    fontWeight: FontWeight.w700,
                    color: palette.caution,
                  ),
                ),
              ),
            ],
            const SizedBox(height: 10),
            // 1-Tap Expandable Guideline Basis Drawer Trigger
            InkWell(
              borderRadius: BorderRadius.circular(8),
              onTap: () => setState(() => _basisExpanded = !_basisExpanded),
              child: Container(
                width: double.infinity,
                padding:
                    const EdgeInsets.symmetric(horizontal: 10, vertical: 7),
                decoration: BoxDecoration(
                  color: palette.surface.withValues(alpha: 0.72),
                  borderRadius: BorderRadius.circular(8),
                  border: Border.all(
                    color: palette.isHighContrast
                        ? palette.strongBorder
                        : palette.border,
                    width: palette.borderWidth,
                  ),
                ),
                child: Row(
                  children: [
                    Icon(
                      Icons.menu_book_outlined,
                      size: 16,
                      color: widget.accentColor,
                    ),
                    const SizedBox(width: 6),
                    Expanded(
                      child: Text(
                        _basisExpanded
                            ? 'Hide Guideline Basis'
                            : 'Guideline Basis · ${widget.evidence.section}',
                        style: TextStyle(
                          fontSize: 12,
                          fontWeight: FontWeight.w700,
                          color: palette.onSurface,
                        ),
                      ),
                    ),
                    Icon(
                      _basisExpanded ? Icons.expand_less : Icons.expand_more,
                      size: 18,
                      color: palette.mutedText,
                    ),
                  ],
                ),
              ),
            ),
            if (_basisExpanded) ...[
              const SizedBox(height: 8),
              Container(
                width: double.infinity,
                padding: const EdgeInsets.all(10),
                decoration: BoxDecoration(
                  color: palette.surface,
                  borderRadius: BorderRadius.circular(10),
                  border: Border.all(
                    color: palette.border,
                    width: palette.borderWidth,
                  ),
                ),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    _BasisLine(
                      label: 'Section',
                      value: widget.evidence.section,
                    ),
                    _BasisLine(
                      label: 'Strength',
                      value: widget.evidence.compactLabel,
                    ),
                    if (widget.evidence.trials.isNotEmpty)
                      _BasisLine(
                        label: 'Key Trials',
                        value: widget.evidence.trials,
                      ),
                    if (widget.evidence.rationaleSummary != null)
                      _BasisLine(
                        label: 'Rationale',
                        value: widget.evidence.rationaleSummary!,
                      ),
                    _BasisLine(
                      label: 'Source',
                      value: widget.metadata.citation,
                    ),
                    if (widget.evidence.fdaLabelNote != null) ...[
                      const SizedBox(height: 6),
                      Container(
                        width: double.infinity,
                        padding: const EdgeInsets.all(8),
                        decoration: BoxDecoration(
                          color: palette.cautionSurface,
                          borderRadius: BorderRadius.circular(8),
                          border: Border.all(
                            color: palette.caution,
                            width: palette.borderWidth,
                          ),
                        ),
                        child: Row(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Icon(
                              Icons.label_important_outline,
                              size: 16,
                              color: palette.caution,
                            ),
                            const SizedBox(width: 6),
                            Expanded(
                              child: Text(
                                widget.evidence.fdaLabelNote!,
                                style: TextStyle(
                                  fontSize: 12,
                                  fontWeight: FontWeight.w700,
                                  color: palette.caution,
                                  height: 1.3,
                                ),
                              ),
                            ),
                          ],
                        ),
                      ),
                    ],
                  ],
                ),
              ),
            ],
          ],
        ),
      ),
    );
  }
}

class _BasisLine extends StatelessWidget {
  const _BasisLine({required this.label, required this.value});

  final String label;
  final String value;

  @override
  Widget build(BuildContext context) {
    final palette = ClinicalPalette.of(context);
    return Padding(
      padding: const EdgeInsets.only(bottom: 4),
      child: Text.rich(
        TextSpan(
          children: [
            TextSpan(
              text: '$label: ',
              style: TextStyle(
                fontSize: 12,
                fontWeight: FontWeight.w800,
                color: palette.mutedText,
              ),
            ),
            TextSpan(
              text: value,
              style: TextStyle(
                fontSize: 12,
                color: palette.onSurface,
                height: 1.3,
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _ActionCardWidget extends StatelessWidget {
  const _ActionCardWidget({required this.action});

  final ClinicalActionCard action;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final palette = ClinicalPalette.of(context);

    final color = switch (action.urgency) {
      ActionUrgency.critical => palette.critical,
      ActionUrgency.caution => palette.caution,
      ActionUrgency.recommended => palette.accent,
      ActionUrgency.info => palette.mutedText,
    };

    return Card(
      child: Padding(
        padding: const EdgeInsets.all(12),
        child: IntrinsicHeight(
          child: Row(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              Container(
                width: 4,
                decoration: BoxDecoration(
                  color: color,
                  borderRadius: BorderRadius.circular(4),
                ),
              ),
              const SizedBox(width: 12),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Wrap(
                      alignment: WrapAlignment.spaceBetween,
                      crossAxisAlignment: WrapCrossAlignment.center,
                      spacing: 8,
                      runSpacing: 4,
                      children: [
                        Text(
                          action.title,
                          style: TextStyle(
                            fontWeight: FontWeight.w700,
                            fontSize: 14,
                            color: palette.onSurface,
                          ),
                        ),
                        Container(
                          padding: const EdgeInsets.symmetric(
                            horizontal: 7,
                            vertical: 2,
                          ),
                          decoration: BoxDecoration(
                            color: color.withValues(alpha: 0.14),
                            borderRadius: BorderRadius.circular(6),
                            border: Border.all(
                              color: color,
                              width: palette.borderWidth,
                            ),
                          ),
                          child: Text(
                            action.evidence.compactLabel,
                            style: TextStyle(
                              fontSize: 10.5,
                              fontWeight: FontWeight.w800,
                              color: color,
                            ),
                          ),
                        ),
                      ],
                    ),
                    const SizedBox(height: 5),
                    Text(
                      action.detail,
                      style: theme.textTheme.bodySmall?.copyWith(
                        height: 1.35,
                        color: palette.onSurface,
                      ),
                    ),
                    if (action.evidence.section.isNotEmpty) ...[
                      const SizedBox(height: 4),
                      Text(
                        '${action.evidence.section}${action.evidence.trials.isNotEmpty ? " · ${action.evidence.trials}" : ""}',
                        style: theme.textTheme.labelSmall?.copyWith(
                          color: palette.mutedText,
                        ),
                      ),
                    ],
                    if (action.evidence.fdaLabelNote != null) ...[
                      const SizedBox(height: 6),
                      Container(
                        width: double.infinity,
                        padding: const EdgeInsets.symmetric(
                          horizontal: 8,
                          vertical: 5,
                        ),
                        decoration: BoxDecoration(
                          color: palette.cautionSurface,
                          borderRadius: BorderRadius.circular(6),
                          border: Border.all(
                            color: palette.caution,
                            width: palette.borderWidth,
                          ),
                        ),
                        child: Text(
                          action.evidence.fdaLabelNote!,
                          style: TextStyle(
                            fontSize: 11.5,
                            fontWeight: FontWeight.w700,
                            color: palette.caution,
                          ),
                        ),
                      ),
                    ],
                  ],
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class _SyncedStatusPill extends StatelessWidget {
  const _SyncedStatusPill({
    super.key,
    required this.icon,
    required this.label,
    required this.value,
    required this.accentColor,
    required this.surfaceColor,
    this.onTap,
  });

  final IconData icon;
  final String label;
  final String value;
  final Color accentColor;
  final Color surfaceColor;
  final VoidCallback? onTap;

  @override
  Widget build(BuildContext context) {
    final palette = ClinicalPalette.of(context);
    final pill = Container(
      padding: const EdgeInsets.symmetric(horizontal: 9, vertical: 6),
      decoration: BoxDecoration(
        color: surfaceColor,
        borderRadius: BorderRadius.circular(8),
        border: Border.all(
          color: palette.isHighContrast
              ? accentColor
              : accentColor.withValues(alpha: 0.55),
          width: palette.borderWidth,
        ),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          Icon(icon, size: 14, color: accentColor),
          const SizedBox(width: 5),
          Flexible(
            child: Text.rich(
              TextSpan(
                children: [
                  TextSpan(
                    text: '$label: ',
                    style: TextStyle(
                      fontSize: 11.5,
                      fontWeight: FontWeight.w600,
                      color: palette.mutedText,
                    ),
                  ),
                  TextSpan(
                    text: value,
                    style: TextStyle(
                      fontSize: 12,
                      fontWeight: FontWeight.w800,
                      color: accentColor,
                    ),
                  ),
                ],
              ),
            ),
          ),
        ],
      ),
    );

    if (onTap == null) return pill;
    return InkWell(
      borderRadius: BorderRadius.circular(8),
      onTap: onTap,
      child: pill,
    );
  }
}

class _BinaryCtBleedGate extends StatelessWidget {
  const _BinaryCtBleedGate({
    required this.value,
    required this.onChanged,
  });

  /// `null` = unselected initially; `false` = No ICH; `true` = ICH PRESENT.
  final bool? value;
  final ValueChanged<bool> onChanged;

  @override
  Widget build(BuildContext context) {
    final palette = ClinicalPalette.of(context);
    final borderColor = switch (value) {
      true => palette.critical,
      false => palette.clear,
      null => palette.isHighContrast ? palette.strongBorder : palette.border,
    };

    return Container(
      key: const Key('ct_bleed_toggle'),
      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 7),
      decoration: BoxDecoration(
        color: switch (value) {
          true => palette.criticalSurface.withValues(alpha: 0.45),
          false => palette.clearSurface.withValues(alpha: 0.45),
          null => palette.surface,
        },
        borderRadius: BorderRadius.circular(10),
        border: Border.all(
          color: borderColor,
          width: value != null ? 1.6 : palette.borderWidth,
        ),
      ),
      child: Wrap(
        spacing: 8,
        runSpacing: 6,
        crossAxisAlignment: WrapCrossAlignment.center,
        children: [
          Row(
            mainAxisSize: MainAxisSize.min,
            children: [
              Icon(
                value == true
                    ? Icons.emergency_outlined
                    : (value == false
                        ? Icons.check_circle_outline
                        : Icons.medical_information_outlined),
                size: 16,
                color: value == true
                    ? palette.critical
                    : (value == false ? palette.clear : palette.mutedText),
              ),
              const SizedBox(width: 6),
              Flexible(
                child: Text(
                  'Intracranial Bleed on CT?',
                  style: TextStyle(
                    fontSize: 12.5,
                    fontWeight: FontWeight.w800,
                    color: palette.onSurface,
                  ),
                ),
              ),
            ],
          ),
          Container(
            decoration: BoxDecoration(
              color: palette.cardSurface,
              borderRadius: BorderRadius.circular(8),
              border: Border.all(
                color: palette.isHighContrast
                    ? palette.strongBorder
                    : palette.border,
                width: palette.borderWidth,
              ),
            ),
            clipBehavior: Clip.antiAlias,
            child: IntrinsicHeight(
              child: Row(
                mainAxisSize: MainAxisSize.min,
                children: [
                  _CtBleedSegment(
                    key: const Key('ct_bleed_no'),
                    label: 'No',
                    selected: value == false,
                    activeColor: palette.clear,
                    activeSurface: palette.clearSurface,
                    onTap: () => onChanged(false),
                  ),
                  VerticalDivider(
                    width: 1,
                    thickness: 1,
                    color: palette.isHighContrast
                        ? palette.strongBorder
                        : palette.border,
                  ),
                  _CtBleedSegment(
                    key: const Key('ct_bleed_yes'),
                    label: 'YES',
                    selected: value == true,
                    activeColor: palette.critical,
                    activeSurface: palette.criticalSurface,
                    onTap: () => onChanged(true),
                  ),
                ],
              ),
            ),
          ),
        ],
      ),
    );
  }
}

class _CtBleedSegment extends StatelessWidget {
  const _CtBleedSegment({
    super.key,
    required this.label,
    required this.selected,
    required this.activeColor,
    required this.activeSurface,
    required this.onTap,
  });

  final String label;
  final bool selected;
  final Color activeColor;
  final Color activeSurface;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final palette = ClinicalPalette.of(context);
    return Semantics(
      button: true,
      selected: selected,
      child: InkWell(
        onTap: onTap,
        child: Container(
          constraints: const BoxConstraints(minWidth: 50, minHeight: 34),
          padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 6),
          alignment: Alignment.center,
          color: selected ? activeSurface : Colors.transparent,
          child: Text(
            label,
            style: TextStyle(
              fontSize: 12.5,
              fontWeight: FontWeight.w800,
              color: selected ? activeColor : palette.mutedText,
            ),
          ),
        ),
      ),
    );
  }
}

class _QuickExclusionChip extends StatelessWidget {
  const _QuickExclusionChip({
    super.key,
    required this.label,
    required this.selected,
    required this.icon,
    required this.accentColor,
    required this.surfaceColor,
    required this.emphasizeUnselected,
    required this.onTap,
  });

  final String label;
  final bool selected;
  final IconData icon;
  final Color accentColor;
  final Color surfaceColor;
  final bool emphasizeUnselected;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final palette = ClinicalPalette.of(context);
    final bgColor = selected
        ? surfaceColor
        : (emphasizeUnselected
            ? surfaceColor.withValues(
                alpha: palette.isHighContrast ? 0.5 : 0.35,
              )
            : palette.surface);
    final borderColor = selected || emphasizeUnselected
        ? accentColor
        : (palette.isHighContrast
            ? accentColor
            : accentColor.withValues(alpha: 0.55));

    return Semantics(
      button: true,
      selected: selected,
      child: InkWell(
        onTap: onTap,
        borderRadius: BorderRadius.circular(9),
        child: Container(
          padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 7),
          decoration: BoxDecoration(
            color: bgColor,
            borderRadius: BorderRadius.circular(9),
            border: Border.all(
              color: borderColor,
              width: selected ? 2.0 : palette.borderWidth,
            ),
          ),
          child: Row(
            mainAxisSize: MainAxisSize.min,
            children: [
              Icon(icon, size: 15, color: accentColor),
              const SizedBox(width: 5),
              Flexible(
                child: Text(
                  label,
                  style: TextStyle(
                    fontSize: 12,
                    fontWeight:
                        emphasizeUnselected || selected ? FontWeight.w800 : FontWeight.w700,
                    color: selected ? accentColor : palette.onSurface,
                  ),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
