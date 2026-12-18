import 'dart:async';

import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:intl/intl.dart';
import 'package:material_ui/material_ui.dart';

import '../../app/theme/app_theme.dart';
import '../../core/utils/calendar_date_utils.dart';
import '../../core/widgets/rapid_time_picker_sheet.dart';
import '../../domain/models/case_metrics.dart';
import '../../domain/models/case_package.dart';
import '../../domain/models/clinical_enums.dart';
import '../../state/app_providers.dart';

class MetricsTab extends ConsumerStatefulWidget {
  const MetricsTab({
    super.key,
    required this.casePackage,
    this.onContinueToNihss,
  });

  final CasePackage casePackage;
  final VoidCallback? onContinueToNihss;

  @override
  ConsumerState<MetricsTab> createState() => _MetricsTabState();
}

class _MetricsTabState extends ConsumerState<MetricsTab> {
  final ScrollController _scrollController = ScrollController();
  Timer? _ticker;

  bool _shouldRunTicker(CaseMetrics m) =>
      !m.isTimeScrubbed && !m.lkwUnknownWakeUp && m.lkwTime != null;

  void _syncTicker() {
    final needTicker = _shouldRunTicker(widget.casePackage.metrics);
    if (needTicker && _ticker == null) {
      _ticker = Timer.periodic(const Duration(seconds: 15), (_) {
        if (mounted) setState(() {});
      });
    } else if (!needTicker && _ticker != null) {
      _ticker?.cancel();
      _ticker = null;
    }
  }

  @override
  void initState() {
    super.initState();
    _syncTicker();
  }

  @override
  void didUpdateWidget(covariant MetricsTab oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (oldWidget.casePackage.id != widget.casePackage.id) {
      if (_scrollController.hasClients) {
        _scrollController.jumpTo(0);
      }
    }
    _syncTicker();
  }

  @override
  void dispose() {
    _ticker?.cancel();
    _scrollController.dispose();
    super.dispose();
  }

  Future<void> _updateMetrics(
    CaseMetrics Function(CaseMetrics latest) merge, {
    String? caseId,
  }) async {
    final targetId = caseId ?? widget.casePackage.id;
    final fresh = ref.read(caseByIdProvider(targetId));
    if (fresh == null) return;
    await ref.read(casesProvider.notifier).updateCase(
          fresh.copyWith(metrics: merge(fresh.metrics)),
        );
  }

  Future<void> _pickTime({
    required String title,
    required DateTime? current,
    required CaseMetrics Function(CaseMetrics latest, DateTime picked) merge,
  }) async {
    final targetCaseId = widget.casePackage.id;
    final use24h = ref.read(privacySettingsProvider).use24HourClock;
    final picked = await RapidTimePickerSheet.show(
      context,
      title: title,
      initialDateTime: current,
      use24HourClock: use24h,
    );
    if (!mounted || picked == null) return;
    final freshCase = ref.read(caseByIdProvider(targetCaseId));
    if (freshCase == null || freshCase.metrics.isTimeScrubbed) return;
    await ref.read(casesProvider.notifier).updateCase(
          freshCase.copyWith(metrics: merge(freshCase.metrics, picked)),
        );
  }

  String _formatDateTime(
    DateTime? dt,
    bool use24h, {
    String emptyLabel = 'Tap to set',
  }) {
    if (dt == null) return emptyLabel;
    final now = DateTime.now();
    final dayPrefix = CalendarDateUtils.relativeDayLabel(dt, now) ??
        DateFormat('MMM d').format(dt);
    final clock =
        use24h ? DateFormat('HH:mm').format(dt) : DateFormat('h:mm a').format(dt);
    return '$dayPrefix · $clock';
  }

  String _formatDurationMinutes(int? mins) {
    if (mins == null) return '—';
    if (mins < 0) return 'Check times';
    final h = mins ~/ 60;
    final m = mins % 60;
    if (h == 0) return '${m}m';
    return '${h}h ${m}m';
  }

  @override
  Widget build(BuildContext context) {
    final pkg = widget.casePackage;
    final m = pkg.metrics;
    final use24h = ref.watch(privacySettingsProvider).use24HourClock;
    final palette = ClinicalPalette.of(context);
    final theme = Theme.of(context);
    final effectiveWindow = m.effectiveWindow();
    final elapsedLkw = m.elapsedSinceLkwMinutes();

    final isAcuteWindow = effectiveWindow == LkwWindowCategory.under4_5h;
    final windowBadgeColor = effectiveWindow == null
        ? palette.mutedText
        : (isAcuteWindow ? palette.clear : palette.caution);
    final windowBadgeSurface = effectiveWindow == null
        ? palette.surface
        : (isAcuteWindow ? palette.clearSurface : palette.cautionSurface);

    final lkwPrimaryValue = m.isTimeScrubbed
        ? (elapsedLkw != null
            ? 'Times Scrubbed (${_formatDurationMinutes(elapsedLkw)})'
            : 'Times Scrubbed')
        : (m.lkwUnknownWakeUp
            ? 'Wake-Up / Unknown Onset'
            : _formatDateTime(
                m.lkwTime,
                use24h,
                emptyLabel: 'Tap to set LKW time',
              ));

    final hasLkwSet =
        m.lkwTime != null || m.lkwUnknownWakeUp || m.isTimeScrubbed;

    final elapsedBadgeText = () {
      if (effectiveWindow == null) return null;
      if (elapsedLkw != null &&
          elapsedLkw >= 0 &&
          effectiveWindow != LkwWindowCategory.wakeUpUnknown) {
        return '${_formatDurationMinutes(elapsedLkw)} · ${effectiveWindow.shortLabel}';
      }
      return effectiveWindow.shortLabel;
    }();

    final loggedMilestonesCount = [
      m.bedsideArrivalTime != null || m.scrubbedPagedToBedsideMinutes != null,
      m.ctTime != null || m.scrubbedPagedToCtMinutes != null,
      m.ivtBolusTime != null || m.scrubbedPagedToIvtMinutes != null,
      m.groinPunctureTime != null || m.scrubbedPagedToGroinMinutes != null,
    ].where((v) => v).length;

    return ListView(
      key: const Key('clock_tab_list'),
      controller: _scrollController,
      padding: const EdgeInsets.fromLTRB(14, 14, 14, 32),
      children: [
        // 1. Hero Last Known Well (LKW) Card — Front & Center
        Card(
          color: palette.cardSurface,
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(14),
            side: BorderSide(
              color: palette.isHighContrast
                  ? palette.strongBorder
                  : palette.accent.withValues(alpha: 0.55),
              width: palette.isHighContrast ? 2.0 : 1.4,
            ),
          ),
          clipBehavior: Clip.antiAlias,
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              InkWell(
                key: const Key('clock_lkw_tap_area'),
                onTap: m.isTimeScrubbed
                    ? null
                    : () => _pickTime(
                          title: 'Last Known Well (LKW)',
                          current: m.lkwTime,
                          merge: (latest, dt) => latest.copyWith(
                            lkwTime: dt,
                            lkwUnknownWakeUp: false,
                            clearManualWindowOverride: true,
                          ),
                        ),
                child: Padding(
                  padding: const EdgeInsets.fromLTRB(14, 14, 10, 14),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Wrap(
                        spacing: 8,
                        runSpacing: 6,
                        crossAxisAlignment: WrapCrossAlignment.center,
                        children: [
                          Row(
                            mainAxisSize: MainAxisSize.min,
                            children: [
                              Icon(
                                Icons.history_toggle_off,
                                color: palette.accent,
                                size: 20,
                              ),
                              const SizedBox(width: 6),
                              Flexible(
                                child: Text(
                                  'Last Known Well (LKW)',
                                  style: theme.textTheme.titleSmall?.copyWith(
                                    fontWeight: FontWeight.w800,
                                    color: palette.onSurface,
                                  ),
                                ),
                              ),
                            ],
                          ),
                          if (elapsedBadgeText != null)
                            Container(
                              padding: const EdgeInsets.symmetric(
                                horizontal: 8,
                                vertical: 3,
                              ),
                              decoration: BoxDecoration(
                                color: windowBadgeSurface,
                                borderRadius: BorderRadius.circular(8),
                                border: Border.all(
                                  color: palette.isHighContrast
                                      ? windowBadgeColor
                                      : windowBadgeColor.withValues(alpha: 0.5),
                                  width: palette.borderWidth,
                                ),
                              ),
                              child: Text(
                                elapsedBadgeText,
                                style: TextStyle(
                                  fontSize: 12,
                                  fontWeight: FontWeight.w800,
                                  color: windowBadgeColor,
                                ),
                              ),
                            ),
                          if (m.isTimeScrubbed)
                            Container(
                              padding: const EdgeInsets.symmetric(
                                horizontal: 8,
                                vertical: 3,
                              ),
                              decoration: BoxDecoration(
                                color: palette.clearSurface,
                                borderRadius: BorderRadius.circular(8),
                                border: Border.all(
                                  color: palette.clear,
                                  width: palette.borderWidth,
                                ),
                              ),
                              child: Text(
                                'Times Scrubbed',
                                style: TextStyle(
                                  fontSize: 11,
                                  fontWeight: FontWeight.w700,
                                  color: palette.clear,
                                ),
                              ),
                            ),
                        ],
                      ),
                      const SizedBox(height: 10),
                      Row(
                        crossAxisAlignment: CrossAxisAlignment.center,
                        children: [
                          Expanded(
                            child: Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                Text(
                                  lkwPrimaryValue,
                                  style: theme.textTheme.titleLarge?.copyWith(
                                    fontWeight: FontWeight.w800,
                                    color: hasLkwSet
                                        ? palette.accent
                                        : palette.mutedText,
                                  ),
                                ),
                                if (effectiveWindow != null) ...[
                                  const SizedBox(height: 2),
                                  Text(
                                    effectiveWindow.fullLabel,
                                    style: theme.textTheme.bodySmall?.copyWith(
                                      color: palette.mutedText,
                                      fontWeight: FontWeight.w600,
                                    ),
                                  ),
                                ],
                              ],
                            ),
                          ),
                          if (!m.isTimeScrubbed) ...[
                            const SizedBox(width: 6),
                            TextButton(
                              key: const Key('clock_lkw_now_button'),
                              onPressed: () => _updateMetrics(
                                (latest) => latest.copyWith(
                                  lkwTime: DateTime.now(),
                                  lkwUnknownWakeUp: false,
                                  clearManualWindowOverride: true,
                                ),
                              ),
                              style: TextButton.styleFrom(
                                foregroundColor: palette.accent,
                                minimumSize: const Size(52, 44),
                                tapTargetSize: MaterialTapTargetSize.padded,
                                padding: const EdgeInsets.symmetric(
                                  horizontal: 12,
                                  vertical: 10,
                                ),
                              ),
                              child: const Text(
                                'Now',
                                style: TextStyle(fontWeight: FontWeight.w700),
                              ),
                            ),
                          ],
                        ],
                      ),
                    ],
                  ),
                ),
              ),
              const Divider(height: 1),
              SwitchListTile(
                key: const Key('clock_wakeup_switch'),
                dense: true,
                title: const Text(
                  'Wake-Up / Unknown Onset',
                  style: TextStyle(fontWeight: FontWeight.w700, fontSize: 14),
                ),
                subtitle: Text(
                  'Routes to DWI/FLAIR or perfusion mismatch selection',
                  style: theme.textTheme.bodySmall?.copyWith(
                    color: palette.mutedText,
                  ),
                ),
                value: m.lkwUnknownWakeUp,
                onChanged: m.isTimeScrubbed
                    ? null
                    : (v) => _updateMetrics(
                          (latest) => latest.copyWith(
                            lkwUnknownWakeUp: v,
                            clearManualWindowOverride: v,
                          ),
                        ),
              ),
            ],
          ),
        ),

        const SizedBox(height: 12),

        // 2 & 3. First Known Sick + Paged Time
        Card(
          child: Column(
            children: [
              _TimestampRow(
                icon: Icons.warning_amber_rounded,
                title: 'First Known Sick',
                valueText: m.isTimeScrubbed
                    ? 'Scrubbed'
                    : (m.firstKnownSickTime != null
                        ? '${_formatDateTime(m.firstKnownSickTime, use24h)} · Tap to adjust'
                        : 'Tap to set'),
                isSet: m.firstKnownSickTime != null,
                disabled: m.isTimeScrubbed,
                onTapPicker: () => _pickTime(
                  title: 'First Known Sick',
                  current: m.firstKnownSickTime,
                  merge: (latest, dt) => latest.copyWith(firstKnownSickTime: dt),
                ),
                onTapNow: () => _updateMetrics(
                  (latest) => latest.copyWith(firstKnownSickTime: DateTime.now()),
                ),
              ),
              const Divider(height: 1),
              _TimestampRow(
                icon: Icons.notifications_active_outlined,
                title: 'Paged Time',
                valueText: m.isTimeScrubbed
                    ? 'Scrubbed'
                    : (m.pagedTime != null
                        ? '${_formatDateTime(m.pagedTime, use24h)} · Tap to adjust'
                        : 'Tap to set'),
                isSet: m.pagedTime != null,
                disabled: m.isTimeScrubbed,
                onTapPicker: () => _pickTime(
                  title: 'Paged Time',
                  current: m.pagedTime,
                  merge: (latest, dt) => latest.copyWith(pagedTime: dt),
                ),
                onTapNow: () => _updateMetrics(
                  (latest) => latest.copyWith(pagedTime: DateTime.now()),
                ),
              ),
            ],
          ),
        ),

        if (widget.onContinueToNihss != null) ...[
          const SizedBox(height: 14),
          FilledButton.icon(
            key: const Key('clock_continue_to_nihss_button'),
            onPressed: widget.onContinueToNihss,
            style: FilledButton.styleFrom(
              minimumSize: const Size(0, 48),
              padding: const EdgeInsets.symmetric(vertical: 14, horizontal: 16),
              textStyle: const TextStyle(
                fontSize: 15.5,
                fontWeight: FontWeight.w800,
              ),
            ),
            icon: const Icon(Icons.arrow_forward_rounded),
            iconAlignment: IconAlignment.end,
            label: const Text(
              'Continue to NIHSS & BATHE',
              textAlign: TextAlign.center,
            ),
          ),
        ],

        const SizedBox(height: 18),

        // 4. Secondary / Collapsed: Manual Time Window (default-closed caret + active window summary chip)
        KeyedSubtree(
          key: ValueKey('clock_manual_card_${pkg.id}'),
          child: Card(
          clipBehavior: Clip.antiAlias,
          child: Theme(
            data: theme.copyWith(dividerColor: Colors.transparent),
            child: ExpansionTile(
              key: const Key('clock_manual_window_tile'),
              initiallyExpanded: false,
              leading: Icon(
                Icons.tune_outlined,
                color: palette.accent,
              ),
              title: Wrap(
                spacing: 8,
                runSpacing: 4,
                crossAxisAlignment: WrapCrossAlignment.center,
                children: [
                  const Text(
                    'Manual Time Window',
                    style: TextStyle(fontWeight: FontWeight.w700, fontSize: 14.5),
                  ),
                  Container(
                    key: const Key('clock_manual_window_summary_chip'),
                    padding: const EdgeInsets.symmetric(
                      horizontal: 8,
                      vertical: 2,
                    ),
                    decoration: BoxDecoration(
                      color: windowBadgeSurface,
                      borderRadius: BorderRadius.circular(8),
                      border: Border.all(
                        color: palette.isHighContrast
                            ? windowBadgeColor
                            : windowBadgeColor.withValues(alpha: 0.5),
                        width: palette.borderWidth,
                      ),
                    ),
                    child: Text(
                      m.manualWindowOverride != null
                          ? 'Manual · ${m.manualWindowOverride!.shortLabel}'
                          : (effectiveWindow != null
                              ? 'Auto · ${effectiveWindow.shortLabel}'
                              : 'Auto · Not set'),
                      style: TextStyle(
                        fontSize: 11,
                        fontWeight: FontWeight.w800,
                        color: windowBadgeColor,
                      ),
                    ),
                  ),
                ],
              ),
              subtitle: Text(
                'Optional — tap to override if exact LKW time is unavailable',
                style: theme.textTheme.bodySmall?.copyWith(
                  color: palette.mutedText,
                ),
              ),
              childrenPadding: const EdgeInsets.fromLTRB(14, 0, 14, 14),
              children: [
                const Divider(height: 1),
                const SizedBox(height: 10),
                Align(
                  alignment: Alignment.centerLeft,
                  child: Wrap(
                    spacing: 8,
                    runSpacing: 8,
                    children: [
                      ChoiceChip(
                        key: const Key('clock_manual_window_auto'),
                        materialTapTargetSize: MaterialTapTargetSize.padded,
                        padding: const EdgeInsets.symmetric(
                          horizontal: 10,
                          vertical: 8,
                        ),
                        label: const Text('Auto'),
                        selected: m.manualWindowOverride == null,
                        onSelected: (_) => _updateMetrics(
                          (latest) =>
                              latest.copyWith(clearManualWindowOverride: true),
                        ),
                      ),
                      for (final cat in LkwWindowCategory.values)
                        ChoiceChip(
                          key: Key('clock_manual_window_${cat.name}'),
                          materialTapTargetSize: MaterialTapTargetSize.padded,
                          padding: const EdgeInsets.symmetric(
                            horizontal: 10,
                            vertical: 8,
                          ),
                          label: Text(
                            cat == LkwWindowCategory.wakeUpUnknown
                                ? 'Wake-Up'
                                : cat.shortLabel,
                          ),
                          selected: m.manualWindowOverride == cat,
                          onSelected: (_) => _updateMetrics(
                            (latest) =>
                                latest.copyWith(manualWindowOverride: cat),
                          ),
                        ),
                    ],
                  ),
                ),
              ],
            ),
          ),
        ),
        ),

        const SizedBox(height: 12),

        // 5. Secondary / Collapsed: Optional Code Milestones
        KeyedSubtree(
          key: ValueKey('clock_milestones_card_${pkg.id}'),
          child: Card(
          clipBehavior: Clip.antiAlias,
          child: Theme(
            data: theme.copyWith(dividerColor: Colors.transparent),
            child: ExpansionTile(
              key: const Key('clock_optional_milestones_tile'),
              initiallyExpanded: false,
              leading: Icon(
                Icons.timeline_outlined,
                color: palette.accent,
              ),
              title: const Text(
                'Optional Code Milestones',
                style: TextStyle(fontWeight: FontWeight.w700, fontSize: 14.5),
              ),
              subtitle: Text(
                loggedMilestonesCount > 0
                    ? '$loggedMilestonesCount/4 logged · Bedside, CT, IVT, EVT & intervals'
                    : 'Bedside arrival, Head CT, IVT bolus, EVT groin',
                style: theme.textTheme.bodySmall?.copyWith(
                  color: palette.mutedText,
                ),
              ),
              children: [
                const Divider(height: 1),
                Padding(
                  padding: const EdgeInsets.fromLTRB(14, 12, 14, 8),
                  child: Align(
                    alignment: Alignment.centerLeft,
                    child: Wrap(
                      spacing: 8,
                      runSpacing: 8,
                      children: [
                        _MetricPill(
                          label: 'Since LKW',
                          value: _formatDurationMinutes(elapsedLkw),
                        ),
                        _MetricPill(
                          label: 'Page → Bedside',
                          value:
                              _formatDurationMinutes(m.pagedToBedsideMinutes),
                        ),
                        _MetricPill(
                          label: 'Page → CT',
                          value: _formatDurationMinutes(m.pagedToCtMinutes),
                        ),
                        _MetricPill(
                          label: 'Page → IVT',
                          value: _formatDurationMinutes(m.pagedToIvtMinutes),
                        ),
                        _MetricPill(
                          label: 'LKW → IVT',
                          value: _formatDurationMinutes(m.lkwToIvtMinutes),
                        ),
                        _MetricPill(
                          label: 'Page → Groin',
                          value: _formatDurationMinutes(m.pagedToGroinMinutes),
                        ),
                      ],
                    ),
                  ),
                ),
                const Divider(height: 1),
                _TimestampRow(
                  icon: Icons.directions_run,
                  title: 'Bedside Arrival',
                  valueText: m.isTimeScrubbed
                      ? _formatDurationMinutes(m.pagedToBedsideMinutes)
                      : _formatDateTime(m.bedsideArrivalTime, use24h),
                  isSet: m.bedsideArrivalTime != null,
                  disabled: m.isTimeScrubbed,
                  onTapPicker: () => _pickTime(
                    title: 'Bedside Arrival',
                    current: m.bedsideArrivalTime,
                    merge: (latest, dt) =>
                        latest.copyWith(bedsideArrivalTime: dt),
                  ),
                  onTapNow: () => _updateMetrics(
                    (latest) =>
                        latest.copyWith(bedsideArrivalTime: DateTime.now()),
                  ),
                ),
                const Divider(height: 1),
                _TimestampRow(
                  icon: Icons.document_scanner_outlined,
                  title: 'Head CT Start',
                  valueText: m.isTimeScrubbed
                      ? _formatDurationMinutes(m.pagedToCtMinutes)
                      : _formatDateTime(m.ctTime, use24h),
                  isSet: m.ctTime != null,
                  disabled: m.isTimeScrubbed,
                  onTapPicker: () => _pickTime(
                    title: 'Head CT Start',
                    current: m.ctTime,
                    merge: (latest, dt) => latest.copyWith(ctTime: dt),
                  ),
                  onTapNow: () => _updateMetrics(
                    (latest) => latest.copyWith(ctTime: DateTime.now()),
                  ),
                ),
                const Divider(height: 1),
                _TimestampRow(
                  icon: Icons.vaccines_outlined,
                  title: 'IVT Bolus (Needle)',
                  valueText: m.isTimeScrubbed
                      ? _formatDurationMinutes(m.pagedToIvtMinutes)
                      : _formatDateTime(m.ivtBolusTime, use24h),
                  isSet: m.ivtBolusTime != null,
                  disabled: m.isTimeScrubbed,
                  onTapPicker: () => _pickTime(
                    title: 'IVT Bolus (Needle)',
                    current: m.ivtBolusTime,
                    merge: (latest, dt) => latest.copyWith(ivtBolusTime: dt),
                  ),
                  onTapNow: () => _updateMetrics(
                    (latest) => latest.copyWith(ivtBolusTime: DateTime.now()),
                  ),
                ),
                const Divider(height: 1),
                _TimestampRow(
                  icon: Icons.medical_services_outlined,
                  title: 'EVT Groin Puncture',
                  valueText: m.isTimeScrubbed
                      ? _formatDurationMinutes(m.pagedToGroinMinutes)
                      : _formatDateTime(m.groinPunctureTime, use24h),
                  isSet: m.groinPunctureTime != null,
                  disabled: m.isTimeScrubbed,
                  onTapPicker: () => _pickTime(
                    title: 'EVT Groin Puncture',
                    current: m.groinPunctureTime,
                    merge: (latest, dt) =>
                        latest.copyWith(groinPunctureTime: dt),
                  ),
                  onTapNow: () => _updateMetrics(
                    (latest) =>
                        latest.copyWith(groinPunctureTime: DateTime.now()),
                  ),
                ),
              ],
            ),
          ),
        ),
        ),

        const SizedBox(height: 18),

        // 6. Zero-PHI Timestamp Scrub Control
        if (!m.isTimeScrubbed)
          OutlinedButton.icon(
            key: const Key('clock_deidentify_button'),
            style: OutlinedButton.styleFrom(
              minimumSize: const Size(0, 48),
              padding: const EdgeInsets.symmetric(vertical: 12, horizontal: 16),
            ),
            onPressed: () async {
              final targetId = pkg.id;
              await ref
                  .read(casesProvider.notifier)
                  .scrubCaseTimestamps(targetId);
              if (!context.mounted) return;
              ScaffoldMessenger.maybeOf(context)
                ?..hideCurrentSnackBar()
                ..showSnackBar(
                  const SnackBar(
                    content: Text(
                      'Exact clock times scrubbed — elapsed durations & window kept.',
                    ),
                  ),
                );
            },
            icon: const Icon(Icons.shield_outlined),
            label: const Text(
              'De-Identify Now (Scrub Exact Clock Times)',
              textAlign: TextAlign.center,
            ),
          )
        else
          Container(
            padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 10),
            decoration: BoxDecoration(
              color: palette.clearSurface,
              borderRadius: BorderRadius.circular(12),
              border: Border.all(
                color: palette.clear,
                width: palette.borderWidth,
              ),
            ),
            child: Row(
              children: [
                Icon(Icons.shield_outlined, color: palette.clear, size: 18),
                const SizedBox(width: 8),
                Expanded(
                  child: Text(
                    'Exact clock times scrubbed — elapsed durations & time window kept.',
                    style: theme.textTheme.bodySmall?.copyWith(
                      color: palette.clear,
                      fontWeight: FontWeight.w700,
                    ),
                  ),
                ),
              ],
            ),
          ),
      ],
    );
  }
}

class _MetricPill extends StatelessWidget {
  const _MetricPill({required this.label, required this.value});

  final String label;
  final String value;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final palette = ClinicalPalette.of(context);
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 6),
      decoration: BoxDecoration(
        color: palette.surface,
        borderRadius: BorderRadius.circular(10),
        border: Border.all(
          color: palette.isHighContrast ? palette.strongBorder : palette.border,
          width: palette.borderWidth,
        ),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        mainAxisSize: MainAxisSize.min,
        children: [
          Text(
            label,
            style: theme.textTheme.labelSmall?.copyWith(
              color: palette.mutedText,
            ),
          ),
          Text(
            value,
            style: theme.textTheme.titleSmall?.copyWith(
              fontWeight: FontWeight.w800,
              color: palette.onSurface,
            ),
          ),
        ],
      ),
    );
  }
}

class _TimestampRow extends StatelessWidget {
  const _TimestampRow({
    required this.icon,
    required this.title,
    required this.valueText,
    required this.isSet,
    required this.disabled,
    required this.onTapPicker,
    required this.onTapNow,
  });

  final IconData icon;
  final String title;
  final String valueText;
  final bool isSet;
  final bool disabled;
  final VoidCallback onTapPicker;
  final VoidCallback onTapNow;

  @override
  Widget build(BuildContext context) {
    final palette = ClinicalPalette.of(context);
    return ListTile(
      leading: Icon(
        icon,
        color: isSet ? palette.accent : palette.mutedText,
      ),
      title: Text(
        title,
        style: TextStyle(
          fontWeight: FontWeight.w600,
          fontSize: 14,
          color: palette.onSurface,
        ),
      ),
      subtitle: Text(
        valueText,
        style: TextStyle(
          color: isSet ? palette.accent : palette.mutedText,
          fontWeight: isSet ? FontWeight.w700 : FontWeight.w400,
        ),
      ),
      onTap: disabled ? null : onTapPicker,
      trailing: disabled
          ? null
          : TextButton(
              onPressed: onTapNow,
              style: TextButton.styleFrom(
                foregroundColor: palette.accent,
                minimumSize: const Size(52, 44),
                tapTargetSize: MaterialTapTargetSize.padded,
                padding: const EdgeInsets.symmetric(
                  horizontal: 12,
                  vertical: 10,
                ),
              ),
              child: const Text(
                'Now',
                style: TextStyle(fontWeight: FontWeight.w700),
              ),
            ),
    );
  }
}
