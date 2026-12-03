import 'dart:async';

import 'package:material_ui/material_ui.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:intl/intl.dart';

import '../../app/theme/app_theme.dart';
import '../../core/widgets/rapid_time_picker_sheet.dart';
import '../../domain/models/case_metrics.dart';
import '../../domain/models/case_package.dart';
import '../../domain/models/clinical_enums.dart';
import '../../state/app_providers.dart';

class MetricsTab extends ConsumerStatefulWidget {
  const MetricsTab({super.key, required this.casePackage});

  final CasePackage casePackage;

  @override
  ConsumerState<MetricsTab> createState() => _MetricsTabState();
}

class _MetricsTabState extends ConsumerState<MetricsTab> {
  Timer? _ticker;

  @override
  void initState() {
    super.initState();
    _ticker = Timer.periodic(const Duration(seconds: 30), (_) {
      if (mounted) setState(() {});
    });
  }

  @override
  void dispose() {
    _ticker?.cancel();
    super.dispose();
  }

  Future<void> _updateMetrics(CaseMetrics next) async {
    await ref.read(casesProvider.notifier).updateCase(
          widget.casePackage.copyWith(metrics: next),
        );
  }

  Future<void> _pickTime({
    required String title,
    required DateTime? current,
    required ValueChanged<DateTime> onPicked,
  }) async {
    final use24h = ref.read(privacySettingsProvider).use24HourClock;
    final picked = await RapidTimePickerSheet.show(
      context,
      title: title,
      initialDateTime: current,
      use24HourClock: use24h,
    );
    if (picked != null) {
      onPicked(picked);
    }
  }

  String _formatDateTime(DateTime? dt, bool use24h) {
    if (dt == null) return 'Tap to set';
    final now = DateTime.now();
    final today = DateTime(now.year, now.month, now.day);
    final target = DateTime(dt.year, dt.month, dt.day);
    final diffDays = today.difference(target).inDays;
    final dayPrefix = switch (diffDays) {
      0 => 'Today',
      1 => 'Yesterday',
      _ => DateFormat('MMM d').format(dt),
    };
    final clock = use24h ? DateFormat('HH:mm').format(dt) : DateFormat('h:mm a').format(dt);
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
    final effectiveWindow = m.effectiveWindow();
    final elapsedLkw = m.elapsedSinceLkwMinutes();

    return ListView(
      padding: const EdgeInsets.fromLTRB(14, 14, 14, 32),
      children: [
        // Derived Window & Key Stroke Metrics Summary Card
        Card(
          color: palette.accentSurface,
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(14),
            side: BorderSide(
              color: palette.isHighContrast
                  ? palette.strongBorder
                  : palette.accent.withValues(alpha: 0.45),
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
                    Padding(
                      padding: const EdgeInsets.only(top: 2),
                      child: Icon(Icons.timer_outlined, color: palette.accent, size: 20),
                    ),
                    const SizedBox(width: 8),
                    Expanded(
                      child: Wrap(
                        spacing: 8,
                        runSpacing: 6,
                        crossAxisAlignment: WrapCrossAlignment.center,
                        children: [
                          Text(
                            effectiveWindow?.fullLabel ?? 'Time Window Not Set',
                            style: Theme.of(context).textTheme.titleSmall?.copyWith(
                                  fontWeight: FontWeight.w800,
                                  color: palette.accent,
                                ),
                          ),
                          if (m.isTimeScrubbed)
                            Container(
                              padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 3),
                              decoration: BoxDecoration(
                                color: palette.clearSurface,
                                borderRadius: BorderRadius.circular(8),
                                border: Border.all(
                                  color: palette.isHighContrast
                                      ? palette.clear
                                      : palette.clear.withValues(alpha: 0.45),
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
                    ),
                  ],
                ),
                const SizedBox(height: 12),
                Wrap(
                  spacing: 10,
                  runSpacing: 8,
                  children: [
                    _MetricPill(label: 'Since LKW', value: _formatDurationMinutes(elapsedLkw)),
                    _MetricPill(label: 'Page → Bedside', value: _formatDurationMinutes(m.pagedToBedsideMinutes)),
                    _MetricPill(label: 'Page → CT', value: _formatDurationMinutes(m.pagedToCtMinutes)),
                    _MetricPill(label: 'Page → IVT', value: _formatDurationMinutes(m.pagedToIvtMinutes)),
                    _MetricPill(label: 'LKW → IVT', value: _formatDurationMinutes(m.lkwToIvtMinutes)),
                    _MetricPill(label: 'Page → Groin', value: _formatDurationMinutes(m.pagedToGroinMinutes)),
                  ],
                ),
              ],
            ),
          ),
        ),

        const SizedBox(height: 16),

        // Categorical Window Override (zero exact time needed if desired)
        Text(
          'Categorical Window Override (Optional)',
          style: Theme.of(context).textTheme.titleSmall?.copyWith(fontWeight: FontWeight.w700),
        ),
        const SizedBox(height: 6),
        Wrap(
          spacing: 8,
          runSpacing: 8,
          children: [
            ChoiceChip(
              label: const Text('Auto from LKW'),
              selected: m.manualWindowOverride == null,
              onSelected: (_) => _updateMetrics(m.copyWith(clearManualWindowOverride: true)),
            ),
            for (final cat in LkwWindowCategory.values)
              ChoiceChip(
                label: Text(cat.shortLabel),
                selected: m.manualWindowOverride == cat,
                onSelected: (_) => _updateMetrics(m.copyWith(manualWindowOverride: cat)),
              ),
          ],
        ),

        const SizedBox(height: 18),

        // Core Onset & Alert Timestamps (Scrollable Wheel Picker)
        Text(
          'Onset & Alert Timestamps (Scrollable Wheel · No Keyboard)',
          style: Theme.of(context).textTheme.titleSmall?.copyWith(fontWeight: FontWeight.w700),
        ),
        const SizedBox(height: 8),

        Card(
          child: Column(
            children: [
              SwitchListTile(
                title: const Text(
                  'Wake-Up / Unknown Onset',
                  style: TextStyle(fontWeight: FontWeight.w600),
                ),
                subtitle: const Text('Routes decision tree to MRI DWI/FLAIR or CTP mismatch selection'),
                value: m.lkwUnknownWakeUp,
                onChanged: m.isTimeScrubbed
                    ? null
                    : (v) => _updateMetrics(m.copyWith(lkwUnknownWakeUp: v)),
              ),
              const Divider(height: 1),
              _TimestampRow(
                icon: Icons.history_toggle_off,
                title: 'Last Known Well (LKW)',
                valueText: m.isTimeScrubbed
                    ? 'Scrubbed (${_formatDurationMinutes(elapsedLkw)})'
                    : _formatDateTime(m.lkwTime, use24h),
                isSet: m.lkwTime != null,
                disabled: m.isTimeScrubbed,
                onTapPicker: () => _pickTime(
                  title: 'Last Known Well (LKW)',
                  current: m.lkwTime,
                  onPicked: (dt) => _updateMetrics(
                    m.copyWith(lkwTime: dt, lkwUnknownWakeUp: false),
                  ),
                ),
                onTapNow: () => _updateMetrics(
                  m.copyWith(lkwTime: DateTime.now(), lkwUnknownWakeUp: false),
                ),
              ),
              const Divider(height: 1),
              _TimestampRow(
                icon: Icons.warning_amber_rounded,
                title: 'First Known Sick (Discovery)',
                valueText: m.isTimeScrubbed
                    ? 'Scrubbed'
                    : _formatDateTime(m.firstKnownSickTime, use24h),
                isSet: m.firstKnownSickTime != null,
                disabled: m.isTimeScrubbed,
                onTapPicker: () => _pickTime(
                  title: 'First Known Sick',
                  current: m.firstKnownSickTime,
                  onPicked: (dt) => _updateMetrics(m.copyWith(firstKnownSickTime: dt)),
                ),
                onTapNow: () => _updateMetrics(m.copyWith(firstKnownSickTime: DateTime.now())),
              ),
              const Divider(height: 1),
              _TimestampRow(
                icon: Icons.notifications_active_outlined,
                title: 'Paged Time',
                valueText: m.isTimeScrubbed ? 'Scrubbed' : _formatDateTime(m.pagedTime, use24h),
                isSet: m.pagedTime != null,
                disabled: m.isTimeScrubbed,
                onTapPicker: () => _pickTime(
                  title: 'Paged Time',
                  current: m.pagedTime,
                  onPicked: (dt) => _updateMetrics(m.copyWith(pagedTime: dt)),
                ),
                onTapNow: () => _updateMetrics(m.copyWith(pagedTime: DateTime.now())),
              ),
            ],
          ),
        ),

        const SizedBox(height: 18),

        // Stroke Code Milestones
        Text(
          'Stroke Code Milestones',
          style: Theme.of(context).textTheme.titleSmall?.copyWith(fontWeight: FontWeight.w700),
        ),
        const SizedBox(height: 8),
        Card(
          child: Column(
            children: [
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
                  onPicked: (dt) => _updateMetrics(m.copyWith(bedsideArrivalTime: dt)),
                ),
                onTapNow: () => _updateMetrics(m.copyWith(bedsideArrivalTime: DateTime.now())),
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
                  onPicked: (dt) => _updateMetrics(m.copyWith(ctTime: dt)),
                ),
                onTapNow: () => _updateMetrics(m.copyWith(ctTime: DateTime.now())),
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
                  onPicked: (dt) => _updateMetrics(m.copyWith(ivtBolusTime: dt)),
                ),
                onTapNow: () => _updateMetrics(m.copyWith(ivtBolusTime: DateTime.now())),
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
                  onPicked: (dt) => _updateMetrics(m.copyWith(groinPunctureTime: dt)),
                ),
                onTapNow: () => _updateMetrics(m.copyWith(groinPunctureTime: DateTime.now())),
              ),
            ],
          ),
        ),

        const SizedBox(height: 18),

        // Zero-PHI Timestamp Scrub Control
        if (!m.isTimeScrubbed)
          OutlinedButton.icon(
            onPressed: () async {
              await ref.read(casesProvider.notifier).scrubCaseTimestamps(pkg.id);
              if (context.mounted) {
                ScaffoldMessenger.of(context).showSnackBar(
                  const SnackBar(
                    content: Text('Exact clock times scrubbed — elapsed durations & window kept.'),
                  ),
                );
              }
            },
            icon: const Icon(Icons.shield_outlined),
            label: const Text('De-Identify Now (Scrub Exact Clock Times)'),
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
                visualDensity: VisualDensity.compact,
              ),
              child: const Text('Now'),
            ),
    );
  }
}
