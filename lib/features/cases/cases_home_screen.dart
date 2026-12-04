import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:intl/intl.dart';
import 'package:material_ui/material_ui.dart';

import '../../app/theme/app_theme.dart';
import '../../domain/models/case_package.dart';
import '../../domain/models/clinical_enums.dart';
import '../../guidelines/engine/stroke_decision_engine.dart';
import '../../state/app_providers.dart';
import '../settings/settings_and_about_screen.dart';
import 'case_workspace_screen.dart';

class CasesHomeScreen extends ConsumerWidget {
  const CasesHomeScreen({super.key});

  static const _engine = StrokeDecisionEngine();

  Future<void> _startNewCase(
    BuildContext context,
    WidgetRef ref, {
    PathwayMode mode = PathwayMode.adult,
  }) async {
    final pkg =
        await ref.read(casesProvider.notifier).createNewCase(pathwayMode: mode);
    if (context.mounted) {
      await Navigator.push(
        context,
        MaterialPageRoute(builder: (_) => CaseWorkspaceScreen(caseId: pkg.id)),
      );
    }
  }

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final casesAsync = ref.watch(casesProvider);
    final settings = ref.watch(privacySettingsProvider);
    final palette = ClinicalPalette.of(context);
    final theme = Theme.of(context);

    return Scaffold(
      appBar: AppBar(
        title: Row(
          mainAxisSize: MainAxisSize.min,
          children: [
            Icon(Icons.monitor_heart_outlined, color: palette.accent),
            const SizedBox(width: 10),
            const Flexible(
              child: Text(
                'STWOKE',
                overflow: TextOverflow.ellipsis,
                style: TextStyle(fontWeight: FontWeight.w900, letterSpacing: 0.8),
              ),
            ),
          ],
        ),
        actions: [
          IconButton(
            tooltip: 'Settings & About',
            icon: const Icon(Icons.settings_outlined),
            onPressed: () {
              Navigator.push(
                context,
                MaterialPageRoute<void>(
                  builder: (_) => const SettingsAndAboutScreen(),
                ),
              );
            },
          ),
        ],
      ),
      body: casesAsync.when(
        loading: () => const Center(child: CircularProgressIndicator()),
        error: (err, _) =>
            Center(child: Text('Error loading local cases: $err')),
        data: (cases) {
          final active = cases.where((c) => !c.isArchived).toList();
          final archived = cases.where((c) => c.isArchived).toList();

          return ListView(
            padding: const EdgeInsets.fromLTRB(16, 14, 16, 100),
            children: [
              // Zero-PHI + Verified 2026 Guideline Status Header
              Container(
                padding:
                    const EdgeInsets.symmetric(horizontal: 12, vertical: 10),
                decoration: BoxDecoration(
                  color: palette.accentSurface,
                  borderRadius: BorderRadius.circular(12),
                  border: Border.all(
                    color: palette.accent,
                    width: palette.borderWidth,
                  ),
                ),
                child: Row(
                  children: [
                    Icon(
                      Icons.offline_bolt_outlined,
                      color: palette.accent,
                      size: 18,
                    ),
                    const SizedBox(width: 8),
                    Expanded(
                      child: Text(
                        'Offline Zero-PHI Case Packages · 2026 AHA/ASA Verified',
                        style: theme.textTheme.bodySmall?.copyWith(
                          fontWeight: FontWeight.w700,
                          color: palette.onSurface,
                        ),
                      ),
                    ),
                  ],
                ),
              ),
              const SizedBox(height: 14),

              // 1-Tap Launch Buttons (Adult + Optional Pediatric honoring settings)
              LayoutBuilder(
                builder: (context, constraints) {
                  final textScale = MediaQuery.textScalerOf(context).scale(1.0);
                  final stackButtons =
                      constraints.maxWidth < 360 || textScale >= 1.25;

                  final adultButton = FilledButton.icon(
                    onPressed: () =>
                        _startNewCase(context, ref, mode: PathwayMode.adult),
                    style: FilledButton.styleFrom(
                      padding: const EdgeInsets.symmetric(
                        horizontal: 14,
                        vertical: 16,
                      ),
                      textStyle: const TextStyle(
                        fontSize: 15.5,
                        fontWeight: FontWeight.w800,
                      ),
                    ),
                    icon: const Icon(Icons.add_circle_outline),
                    label: const Text(
                      'New Stroke Code',
                      textAlign: TextAlign.center,
                    ),
                  );

                  if (!settings.enablePediatricSection) {
                    return SizedBox(width: double.infinity, child: adultButton);
                  }

                  final pedsButton = OutlinedButton.icon(
                    onPressed: () => _startNewCase(
                      context,
                      ref,
                      mode: PathwayMode.pediatric,
                    ),
                    style: OutlinedButton.styleFrom(
                      padding: const EdgeInsets.symmetric(
                        horizontal: 14,
                        vertical: 16,
                      ),
                      foregroundColor: palette.pediatric,
                      side: BorderSide(
                        color: palette.pediatric,
                        width: palette.isHighContrast ? 2.0 : 1.25,
                      ),
                      textStyle: const TextStyle(
                        fontSize: 14,
                        fontWeight: FontWeight.w700,
                      ),
                    ),
                    icon: const Icon(Icons.child_care, size: 18),
                    label: const Text(
                      'Pediatric',
                      textAlign: TextAlign.center,
                    ),
                  );

                  if (stackButtons) {
                    return Column(
                      crossAxisAlignment: CrossAxisAlignment.stretch,
                      children: [
                        adultButton,
                        const SizedBox(height: 10),
                        pedsButton,
                      ],
                    );
                  }

                  return Row(
                    children: [
                      Expanded(flex: 3, child: adultButton),
                      const SizedBox(width: 10),
                      Expanded(flex: 2, child: pedsButton),
                    ],
                  );
                },
              ),

              const SizedBox(height: 20),

              if (cases.isEmpty)
                Padding(
                  padding: const EdgeInsets.symmetric(vertical: 48),
                  child: Column(
                    children: [
                      Icon(
                        Icons.folder_open_outlined,
                        size: 56,
                        color: palette.mutedText.withValues(alpha: 0.5),
                      ),
                      const SizedBox(height: 12),
                      Text(
                        'No active stroke packages',
                        style: theme.textTheme.titleMedium?.copyWith(
                          fontWeight: FontWeight.w700,
                        ),
                      ),
                      const SizedBox(height: 6),
                      Text(
                        'Tap "New Stroke Code" to open a zero-PHI package with rapid onset clock, live NIHSS & BATHE, and the verified 2026 AHA/ASA decision tree.',
                        textAlign: TextAlign.center,
                        style: theme.textTheme.bodySmall?.copyWith(
                          color: palette.mutedText,
                        ),
                      ),
                    ],
                  ),
                )
              else ...[
                if (active.isNotEmpty) ...[
                  Text(
                    'Active Cases (${active.length})',
                    style: theme.textTheme.titleSmall?.copyWith(
                      fontWeight: FontWeight.w800,
                    ),
                  ),
                  const SizedBox(height: 8),
                  for (final pkg in active) ...[
                    _CaseSummaryCard(
                      pkg: pkg,
                      engine: _engine,
                      use24HourClock: settings.use24HourClock,
                    ),
                    const SizedBox(height: 10),
                  ],
                ],
                if (archived.isNotEmpty) ...[
                  const SizedBox(height: 12),
                  Text(
                    'Archived / De-Identified (${archived.length})',
                    style: theme.textTheme.titleSmall?.copyWith(
                      fontWeight: FontWeight.w700,
                      color: palette.mutedText,
                    ),
                  ),
                  const SizedBox(height: 8),
                  for (final pkg in archived) ...[
                    _CaseSummaryCard(
                      pkg: pkg,
                      engine: _engine,
                      use24HourClock: settings.use24HourClock,
                    ),
                    const SizedBox(height: 10),
                  ],
                ],
              ],
            ],
          );
        },
      ),
    );
  }
}

class _CaseSummaryCard extends StatelessWidget {
  const _CaseSummaryCard({
    required this.pkg,
    required this.engine,
    required this.use24HourClock,
  });

  final CasePackage pkg;
  final StrokeDecisionEngine engine;
  final bool use24HourClock;

  String _formatCaseHeaderStamp() {
    if (pkg.metrics.isTimeScrubbed) {
      return 'Times Scrubbed';
    }
    final dt = pkg.metrics.pagedTime ?? pkg.createdAt;
    final now = DateTime.now();
    final today = DateTime(now.year, now.month, now.day);
    final target = DateTime(dt.year, dt.month, dt.day);
    final diffDays = today.difference(target).inDays;
    final dayPrefix = switch (diffDays) {
      0 => 'Today',
      1 => 'Yesterday',
      _ => DateFormat('MMM d').format(dt),
    };
    final clock = use24HourClock
        ? DateFormat('HH:mm').format(dt)
        : DateFormat('h:mm a').format(dt);
    return '$dayPrefix $clock';
  }

  @override
  Widget build(BuildContext context) {
    final latestNihss = pkg.latestNihss;
    final delta = pkg.latestNihssDelta;
    final window = pkg.metrics.effectiveWindow();
    final palette = ClinicalPalette.of(context);
    final theme = Theme.of(context);
    final eval = engine.evaluate(
      pathwayMode: pkg.pathwayMode,
      latestNihss: latestNihss?.totalScore,
      window: window,
      state: pkg.decisionState,
    );

    final isPeds = pkg.pathwayMode == PathwayMode.pediatric;
    final headerStamp = _formatCaseHeaderStamp();

    return Card(
      child: InkWell(
        borderRadius: BorderRadius.circular(14),
        onTap: () {
          Navigator.push(
            context,
            MaterialPageRoute(
              builder: (_) => CaseWorkspaceScreen(caseId: pkg.id),
            ),
          );
        },
        child: Padding(
          padding: const EdgeInsets.all(14),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Row(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Expanded(
                    child: Wrap(
                      crossAxisAlignment: WrapCrossAlignment.center,
                      spacing: 8,
                      runSpacing: 6,
                      children: [
                        Text(
                          '${pkg.displayTitle} · $headerStamp',
                          style: theme.textTheme.titleMedium?.copyWith(
                            fontWeight: FontWeight.w800,
                          ),
                        ),
                        _SmallTag(
                          label: pkg.pathwayMode.label,
                          color: isPeds ? palette.pediatric : palette.accent,
                          surface: isPeds
                              ? palette.pediatricSurface
                              : palette.accentSurface,
                        ),
                      ],
                    ),
                  ),
                  const SizedBox(width: 6),
                  Row(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      if (pkg.metrics.isTimeScrubbed) ...[
                        Icon(
                          Icons.shield_outlined,
                          size: 16,
                          color: palette.clear,
                        ),
                        const SizedBox(width: 4),
                      ],
                      Icon(
                        Icons.chevron_right,
                        size: 20,
                        color: palette.mutedText,
                      ),
                    ],
                  ),
                ],
              ),
              const SizedBox(height: 8),
              Wrap(
                crossAxisAlignment: WrapCrossAlignment.center,
                spacing: 8,
                runSpacing: 4,
                children: [
                  Text(
                    latestNihss != null
                        ? '${isPeds ? 'PedNIHSS' : 'NIHSS'}: ${latestNihss.totalScore}'
                        : '${isPeds ? 'PedNIHSS' : 'NIHSS'}: —',
                    style: const TextStyle(
                      fontWeight: FontWeight.w800,
                      fontSize: 15,
                    ),
                  ),
                  if (delta != null)
                    Text(
                      '(${delta > 0 ? '+$delta' : '$delta'} · ${pkg.nihssHistory.length} exams)',
                      style: TextStyle(
                        fontSize: 12.5,
                        fontWeight: FontWeight.w700,
                        color: delta <= 0 ? palette.clear : palette.critical,
                      ),
                    )
                  else if (pkg.nihssHistory.length > 1)
                    Text(
                      '(${pkg.nihssHistory.length} serial exams)',
                      style: theme.textTheme.bodySmall?.copyWith(
                        color: palette.mutedText,
                      ),
                    ),
                ],
              ),
              const SizedBox(height: 6),
              Text(
                eval.ivtHeadline,
                maxLines: 2,
                overflow: TextOverflow.ellipsis,
                style: theme.textTheme.bodySmall?.copyWith(
                  fontWeight: FontWeight.w600,
                  color: eval.isIvtShortCircuited
                      ? palette.critical
                      : palette.mutedText,
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class _SmallTag extends StatelessWidget {
  const _SmallTag({
    required this.label,
    required this.color,
    required this.surface,
  });

  final String label;
  final Color color;
  final Color surface;

  @override
  Widget build(BuildContext context) {
    final palette = ClinicalPalette.of(context);
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 7, vertical: 2),
      decoration: BoxDecoration(
        color: surface,
        borderRadius: BorderRadius.circular(6),
        border: Border.all(
          color: color.withValues(alpha: palette.isHighContrast ? 1.0 : 0.45),
          width: palette.borderWidth,
        ),
      ),
      child: Text(
        label,
        style: TextStyle(
          fontSize: 11,
          fontWeight: FontWeight.w700,
          color: color,
        ),
      ),
    );
  }
}
