import 'dart:async';

import 'package:flutter/semantics.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:intl/intl.dart';
import 'package:material_ui/material_ui.dart';

import '../../app/theme/app_theme.dart';
import '../../core/layout/adaptive_layout.dart';
import '../../core/privacy/privacy_settings.dart';
import '../../core/utils/calendar_date_utils.dart';
import '../../core/widgets/stwoke_brain_mark.dart';
import '../../domain/models/case_package.dart';
import '../../domain/models/clinical_enums.dart';
import '../../guidelines/engine/stroke_decision_engine.dart';
import '../../state/app_providers.dart';
import '../decision_trees/decision_trees_hub_screen.dart';
import '../nihss/nihss_summary.dart';
import '../settings/settings_and_about_screen.dart';
import 'case_workspace_screen.dart';

/// Persists the selected Case ID on Dual-Screen / Foldable Home Master–Detail
/// across fold/unfold transitions and quick-launch deep links.
class SelectedHomeCaseIdNotifier extends Notifier<String?> {
  @override
  String? build() => null;

  void select(String? caseId) => state = caseId;
}

final selectedHomeCaseIdProvider =
    NotifierProvider<SelectedHomeCaseIdNotifier, String?>(
  SelectedHomeCaseIdNotifier.new,
);

/// Persists the selected Flowsheet topic on Dual-Screen / Foldable Master–Detail.
class SelectedFlowsheetNotifier extends Notifier<FlowsheetTopic> {
  @override
  FlowsheetTopic build() => FlowsheetTopic.antiplatelet;

  void select(FlowsheetTopic topic) => state = topic;
}

final selectedFlowsheetProvider =
    NotifierProvider<SelectedFlowsheetNotifier, FlowsheetTopic>(
  SelectedFlowsheetNotifier.new,
);

class CasesHomeScreen extends ConsumerWidget {
  const CasesHomeScreen({super.key});

  static const _engine = StrokeDecisionEngine();

  Future<void> _startNewCase(
    BuildContext context,
    WidgetRef ref, {
    PathwayMode mode = PathwayMode.adult,
  }) async {
    final casesNotifier = ref.read(casesProvider.notifier);
    final selectedNotifier = ref.read(selectedHomeCaseIdProvider.notifier);
    final pkg = await casesNotifier.createNewCase(pathwayMode: mode);
    selectedNotifier.select(pkg.id);
    if (context.mounted) {
      await Navigator.push(
        context,
        MaterialPageRoute<void>(
          builder: (_) => CaseWorkspaceScreen(caseId: pkg.id),
        ),
      );
    }
  }

  void _openCaseWorkspace(
    BuildContext context,
    WidgetRef ref,
    String caseId, {
    int initialTabIndex = 0,
  }) {
    ref.read(selectedHomeCaseIdProvider.notifier).select(caseId);
    Navigator.push(
      context,
      MaterialPageRoute<void>(
        builder: (_) => CaseWorkspaceScreen(
          caseId: caseId,
          initialTabIndex: initialTabIndex,
        ),
      ),
    );
  }

  void _openSettings(BuildContext context) {
    Navigator.push(
      context,
      MaterialPageRoute<void>(
        builder: (_) => const SettingsAndAboutScreen(),
      ),
    );
  }

  Future<void> _handleSwipeAction(
    BuildContext context,
    WidgetRef ref,
    CasePackage pkg,
    SwipeCaseAction action,
  ) async {
    final notifier = ref.read(casesProvider.notifier);

    switch (action) {
      case SwipeCaseAction.pin:
        final willPin = !pkg.isPinned;
        await notifier.togglePin(pkg.id);
        if (!context.mounted) return;
        ScaffoldMessenger.maybeOf(context)
          ?..hideCurrentSnackBar()
          ..showSnackBar(
            SnackBar(
              content: Text(
                willPin
                    ? '${pkg.displayTitle} pinned to top.'
                    : '${pkg.displayTitle} unpinned.',
              ),
              duration: const Duration(seconds: 2),
            ),
          );
      case SwipeCaseAction.scrubTimestamps:
        await notifier.scrubCaseTimestamps(pkg.id);
        if (!context.mounted) return;
        ScaffoldMessenger.maybeOf(context)
          ?..hideCurrentSnackBar()
          ..showSnackBar(
            SnackBar(
              content: Text(
                '${pkg.displayTitle}: exact clock times scrubbed (elapsed window kept).',
              ),
              duration: const Duration(seconds: 2),
            ),
          );
      case SwipeCaseAction.archive:
        final snapshot = pkg;
        // Optimistic synchronous state update inside toggleArchive() prevents
        // Dismissible mid-I/O tree assertion failures (P0-4).
        await notifier.toggleArchive(pkg.id, scrubOnArchive: true);
        if (!context.mounted) return;
        ScaffoldMessenger.maybeOf(context)
          ?..hideCurrentSnackBar()
          ..showSnackBar(
            SnackBar(
              content: Text('${pkg.displayTitle} archived & times scrubbed.'),
              duration: const Duration(seconds: 4),
              persist: false,
              action: SnackBarAction(
                label: 'Undo',
                onPressed: () {
                  unawaited(notifier.restoreCase(snapshot));
                },
              ),
            ),
          );
      case SwipeCaseAction.delete:
        final snapshot = pkg;
        // Optimistic synchronous state removal inside deleteCase() prevents
        // Dismissible mid-I/O tree assertion failures (P0-4).
        await notifier.deleteCase(pkg.id);
        if (!context.mounted) return;
        ScaffoldMessenger.maybeOf(context)
          ?..hideCurrentSnackBar()
          ..showSnackBar(
            SnackBar(
              content: Text('${pkg.displayTitle} deleted.'),
              duration: const Duration(seconds: 4),
              persist: false,
              action: SnackBarAction(
                label: 'Undo',
                onPressed: () {
                  unawaited(notifier.restoreCase(snapshot));
                },
              ),
            ),
          );
      case SwipeCaseAction.none:
        break;
    }
  }

  Widget _buildCasesList({
    required BuildContext context,
    required WidgetRef ref,
    required List<CasePackage> cases,
    required PrivacySettings settings,
    required ClinicalPalette palette,
    required ThemeData theme,
    required bool isDualPane,
    required String? selectedCaseId,
  }) {
    final active = cases.where((c) => !c.isArchived).toList()
      ..sort((a, b) {
        if (a.isPinned != b.isPinned) return a.isPinned ? -1 : 1;
        return b.updatedAt.compareTo(a.updatedAt);
      });
    final archived = cases.where((c) => c.isArchived).toList();

    return ListView(
      key: const Key('home_cases_list'),
      padding: EdgeInsets.fromLTRB(16, 14, 16, isDualPane ? 24 : 72),
      children: [
        // Zero-PHI + 2026 AHA/ASA Guideline Reference Status Header
        Container(
          padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 10),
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
                  'Offline Zero-PHI Case Packages · 2026 AHA/ASA Guideline Reference',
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

        // Code Stroke Launch Buttons (Adult + Optional Pediatric)
        LayoutBuilder(
          builder: (context, constraints) {
            final textScale = MediaQuery.textScalerOf(context).scale(1.0);
            final stackButtons =
                constraints.maxWidth < 330 || textScale >= 1.25;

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
            padding: const EdgeInsets.symmetric(vertical: 42),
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
                  'Tap "New Stroke Code" to open a zero-PHI package with rapid onset clock, live NIHSS & BATHE, and the 2026 AHA/ASA guideline decision tree.',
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
              _SwipeableCaseCard(
                key: Key('swipe_case_${pkg.id}'),
                pkg: pkg,
                engine: _engine,
                use24HourClock: settings.use24HourClock,
                swipeRightAction: settings.swipeRightAction,
                swipeLeftAction: settings.swipeLeftAction,
                isSelected: isDualPane && selectedCaseId == pkg.id,
                showChevron: !isDualPane,
                onTap: () {
                  if (isDualPane) {
                    if (selectedCaseId == pkg.id) {
                      _openCaseWorkspace(context, ref, pkg.id);
                    } else {
                      ref
                          .read(selectedHomeCaseIdProvider.notifier)
                          .select(pkg.id);
                    }
                  } else {
                    _openCaseWorkspace(context, ref, pkg.id);
                  }
                },
                onTriggerAction: (action) =>
                    _handleSwipeAction(context, ref, pkg, action),
              ),
              const SizedBox(height: 10),
            ],
          ],
          if (archived.isNotEmpty) ...[
            const SizedBox(height: 10),
            Card(
              clipBehavior: Clip.antiAlias,
              child: Theme(
                data: theme.copyWith(dividerColor: Colors.transparent),
                child: ExpansionTile(
                  key: const Key('home_archived_cases_tile'),
                  initiallyExpanded: false,
                  leading: Icon(
                    Icons.inventory_2_outlined,
                    color: palette.mutedText,
                  ),
                  title: Text(
                    'Archived Cases (${archived.length})',
                    style: theme.textTheme.titleSmall?.copyWith(
                      fontWeight: FontWeight.w700,
                      color: palette.mutedText,
                    ),
                  ),
                  subtitle: Text(
                    'De-identified local archive · Tap to view or unarchive',
                    style: theme.textTheme.bodySmall?.copyWith(
                      color: palette.mutedText,
                    ),
                  ),
                  childrenPadding: const EdgeInsets.fromLTRB(10, 0, 10, 12),
                  children: [
                    for (final pkg in archived) ...[
                      _CaseSummaryCard(
                        pkg: pkg,
                        engine: _engine,
                        use24HourClock: settings.use24HourClock,
                        isSelected: isDualPane && selectedCaseId == pkg.id,
                        showChevron: !isDualPane,
                        onTap: () {
                          if (isDualPane) {
                            ref
                                .read(selectedHomeCaseIdProvider.notifier)
                                .select(pkg.id);
                          } else {
                            _openCaseWorkspace(context, ref, pkg.id);
                          }
                        },
                        onUnarchive: () async {
                          await ref
                              .read(casesProvider.notifier)
                              .toggleArchive(
                                pkg.id,
                                scrubOnArchive: false,
                              );
                          if (context.mounted) {
                            ScaffoldMessenger.maybeOf(context)
                              ?..hideCurrentSnackBar()
                              ..showSnackBar(
                                SnackBar(
                                  content: Text(
                                    '${pkg.displayTitle} restored to Active Cases.',
                                  ),
                                  duration: const Duration(seconds: 2),
                                ),
                              );
                          }
                        },
                      ),
                      const SizedBox(height: 8),
                    ],
                  ],
                ),
              ),
            ),
          ],
        ],
      ],
    );
  }

  Widget _buildErrorRecovery(
    BuildContext context,
    WidgetRef ref,
    Object err,
    ClinicalPalette palette,
  ) {
    return Center(
      child: Padding(
        padding: const EdgeInsets.all(24),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Icon(Icons.error_outline, size: 44, color: palette.critical),
            const SizedBox(height: 12),
            Text(
              'Error loading local cases: $err',
              textAlign: TextAlign.center,
            ),
            const SizedBox(height: 14),
            FilledButton.icon(
              onPressed: () => ref.invalidate(casesProvider),
              icon: const Icon(Icons.refresh_rounded),
              label: const Text('Retry Loading Cases'),
            ),
          ],
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final casesAsync = ref.watch(casesProvider);
    final settings = ref.watch(privacySettingsProvider);
    final tabIndex = ref.watch(homeTabIndexProvider);
    final palette = ClinicalPalette.of(context);
    final theme = Theme.of(context);
    final metrics = AdaptiveLayoutMetrics.of(context);

    // =========================================================================
    // COMPACT LAYOUT (< 640dp): Preserves crisp iPhone single-pane shell
    // =========================================================================
    if (metrics.isCompact) {
      final codeStrokeBody = casesAsync.when(
        loading: () => const Center(child: CircularProgressIndicator()),
        error: (err, _) => _buildErrorRecovery(context, ref, err, palette),
        data: (cases) => _buildCasesList(
          context: context,
          ref: ref,
          cases: cases,
          settings: settings,
          palette: palette,
          theme: theme,
          isDualPane: false,
          selectedCaseId: null,
        ),
      );

      return Scaffold(
        appBar: AppBar(
          title: const Row(
            mainAxisSize: MainAxisSize.min,
            children: [
              StwokeBrainMark(
                key: Key('home_stwoke_logo'),
                size: 34,
              ),
              SizedBox(width: 10),
              Flexible(
                child: Text(
                  'STWOKE',
                  overflow: TextOverflow.ellipsis,
                  style: TextStyle(
                    fontWeight: FontWeight.w900,
                    letterSpacing: 0.8,
                  ),
                ),
              ),
            ],
          ),
          actions: [
            IconButton(
              tooltip: 'Settings & About',
              icon: const Icon(Icons.settings_outlined),
              onPressed: () => _openSettings(context),
            ),
          ],
        ),
        body: IndexedStack(
          index: tabIndex,
          children: [
            codeStrokeBody,
            const DecisionTreesHubBody(),
          ],
        ),
        bottomNavigationBar: DecoratedBox(
          decoration: BoxDecoration(
            border: Border(
              top: BorderSide(
                color: palette.isHighContrast
                    ? palette.strongBorder
                    : palette.border,
                width: palette.isHighContrast ? 1.5 : 0.8,
              ),
            ),
          ),
          child: NavigationBar(
            key: const Key('home_bottom_nav'),
            selectedIndex: tabIndex,
            onDestinationSelected: (i) =>
                ref.read(homeTabIndexProvider.notifier).selectTab(i),
            destinations: [
              NavigationDestination(
                key: const Key('home_nav_code_stroke'),
                icon: const Icon(Icons.flash_on_outlined),
                selectedIcon:
                    Icon(Icons.flash_on_rounded, color: palette.accent),
                label: 'Code Stroke',
              ),
              NavigationDestination(
                key: const Key('home_nav_flowsheets'),
                icon: const Icon(Icons.account_tree_outlined),
                selectedIcon:
                    Icon(Icons.account_tree_rounded, color: palette.accent),
                label: 'Flowsheets',
              ),
            ],
          ),
        ),
      );
    }

    // =========================================================================
    // DUAL-SCREEN / FOLDABLE / SPLIT-VIEW LAYOUT (>= 640dp):
    // Slim NavigationRail + Hinge-Aware Master–Detail Split View
    // =========================================================================
    final selectedCaseId = ref.watch(selectedHomeCaseIdProvider);
    final selectedTopic = ref.watch(selectedFlowsheetProvider);
    final isExpandedRail = metrics.isExpanded;
    final railWidth = isExpandedRail
        ? AdaptiveLayoutMetrics.kRailExtendedWidth
        : AdaptiveLayoutMetrics.kRailCompactWidth;
    final railDividerWidth = palette.isHighContrast ? 1.5 : 1.0;
    final totalLeadingInset = railWidth + railDividerWidth;

    final dualCodeStrokeBody = casesAsync.when(
      loading: () => const Center(child: CircularProgressIndicator()),
      error: (err, _) => _buildErrorRecovery(context, ref, err, palette),
      data: (cases) {
        final active = cases.where((c) => !c.isArchived).toList()
          ..sort((a, b) {
            if (a.isPinned != b.isPinned) return a.isPinned ? -1 : 1;
            return b.updatedAt.compareTo(a.updatedAt);
          });
        final CasePackage? resolvedCase = () {
          if (cases.isEmpty) return null;
          if (selectedCaseId != null) {
            for (final c in cases) {
              if (c.id == selectedCaseId) return c;
            }
          }
          return active.isNotEmpty ? active.first : cases.first;
        }();

        return DualPaneSplitView(
          key: const Key('home_dual_code_stroke_split'),
          leadingInset: totalLeadingInset,
          leftFraction: 0.42,
          minLeftWidth: 270,
          maxLeftWidth: 420,
          left: _buildCasesList(
            context: context,
            ref: ref,
            cases: cases,
            settings: settings,
            palette: palette,
            theme: theme,
            isDualPane: true,
            selectedCaseId: resolvedCase?.id,
          ),
          right: _DualScreenCasePreviewPane(
            pkg: resolvedCase,
            engine: _engine,
            use24HourClock: settings.use24HourClock,
            enablePediatricSection: settings.enablePediatricSection,
            onStartNewCase: (mode) =>
                _startNewCase(context, ref, mode: mode),
            onOpenCockpit: (caseId, initialTab) => _openCaseWorkspace(
              context,
              ref,
              caseId,
              initialTabIndex: initialTab,
            ),
            onTriggerAction: (pkg, action) =>
                _handleSwipeAction(context, ref, pkg, action),
          ),
        );
      },
    );

    final dualFlowsheetsBody = DualPaneSplitView(
      key: const Key('home_dual_flowsheets_split'),
      leadingInset: totalLeadingInset,
      leftFraction: 0.42,
      minLeftWidth: 270,
      maxLeftWidth: 420,
      left: DecisionTreesHubBody(
        padding: const EdgeInsets.fromLTRB(14, 14, 14, 28),
        selectedTopicId: selectedTopic.id,
        onSelectTopic: (topic) =>
            ref.read(selectedFlowsheetProvider.notifier).select(topic),
      ),
      right: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Container(
            padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
            decoration: BoxDecoration(
              color: palette.surface,
              border: Border(
                bottom: BorderSide(
                  color: palette.isHighContrast
                      ? palette.strongBorder
                      : palette.border,
                  width: palette.isHighContrast ? 1.5 : 1.0,
                ),
              ),
            ),
            child: Row(
              children: [
                Icon(
                  selectedTopic.icon,
                  color: selectedTopic.colors(palette).$1,
                  size: 20,
                ),
                const SizedBox(width: 10),
                Expanded(
                  child: Text(
                    selectedTopic.title,
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: theme.textTheme.titleMedium?.copyWith(
                      fontWeight: FontWeight.w800,
                      color: palette.onSurface,
                    ),
                  ),
                ),
              ],
            ),
          ),
          Expanded(
            child: KeyedSubtree(
              key: ValueKey('dual_flowsheet_body_${selectedTopic.id}'),
              child: selectedTopic.buildBody(),
            ),
          ),
        ],
      ),
    );

    return Scaffold(
      body: SafeArea(
        child: Row(
          children: [
            NavigationRail(
              key: const Key('home_nav_rail'),
              extended: isExpandedRail,
              minWidth: AdaptiveLayoutMetrics.kRailCompactWidth,
              minExtendedWidth: AdaptiveLayoutMetrics.kRailExtendedWidth,
              labelType: isExpandedRail
                  ? NavigationRailLabelType.none
                  : NavigationRailLabelType.all,
              selectedIndex: tabIndex,
              onDestinationSelected: (i) =>
                  ref.read(homeTabIndexProvider.notifier).selectTab(i),
              leading: Padding(
                padding: EdgeInsets.fromLTRB(
                  isExpandedRail ? 14 : 8,
                  10,
                  isExpandedRail ? 14 : 8,
                  16,
                ),
                child: Row(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    const StwokeBrainMark(
                      key: Key('home_stwoke_logo'),
                      size: 34,
                    ),
                    if (isExpandedRail) ...[
                      const SizedBox(width: 10),
                      const Text(
                        'STWOKE',
                        style: TextStyle(
                          fontWeight: FontWeight.w900,
                          fontSize: 18,
                          letterSpacing: 0.8,
                        ),
                      ),
                    ],
                  ],
                ),
              ),
              destinations: [
                NavigationRailDestination(
                  icon: const Icon(
                    Icons.flash_on_outlined,
                    key: Key('home_nav_code_stroke'),
                  ),
                  selectedIcon: Icon(
                    Icons.flash_on_rounded,
                    key: const Key('home_nav_code_stroke'),
                    color: palette.accent,
                  ),
                  label: Text(
                    isExpandedRail ? 'Code Stroke' : 'Code\nStroke',
                    textAlign: TextAlign.center,
                  ),
                ),
                NavigationRailDestination(
                  icon: const Icon(
                    Icons.account_tree_outlined,
                    key: Key('home_nav_flowsheets'),
                  ),
                  selectedIcon: Icon(
                    Icons.account_tree_rounded,
                    key: const Key('home_nav_flowsheets'),
                    color: palette.accent,
                  ),
                  label: const Text('Flowsheets'),
                ),
              ],
              trailing: Expanded(
                child: Align(
                  alignment: Alignment.bottomCenter,
                  child: Padding(
                    padding: const EdgeInsets.only(bottom: 12),
                    child: isExpandedRail
                        ? Padding(
                            padding: const EdgeInsets.symmetric(horizontal: 12),
                            child: OutlinedButton.icon(
                              onPressed: () => _openSettings(context),
                              style: OutlinedButton.styleFrom(
                                minimumSize: const Size(140, 44),
                              ),
                              icon: const Icon(
                                Icons.settings_outlined,
                                size: 18,
                              ),
                              label: const Text('Settings'),
                            ),
                          )
                        : IconButton(
                            tooltip: 'Settings & About',
                            icon: const Icon(Icons.settings_outlined),
                            onPressed: () => _openSettings(context),
                          ),
                  ),
                ),
              ),
            ),
            VerticalDivider(
              width: railDividerWidth,
              thickness: railDividerWidth,
              color: palette.isHighContrast
                  ? palette.strongBorder
                  : palette.border,
            ),
            Expanded(
              child: IndexedStack(
                index: tabIndex,
                children: [
                  dualCodeStrokeBody,
                  dualFlowsheetsBody,
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }
}

/// Live Right-Pane Case Summary & Dual-Screen Cockpit Launcher for `CasesHomeScreen`.
class _DualScreenCasePreviewPane extends StatelessWidget {
  const _DualScreenCasePreviewPane({
    required this.pkg,
    required this.engine,
    required this.use24HourClock,
    required this.enablePediatricSection,
    required this.onStartNewCase,
    required this.onOpenCockpit,
    required this.onTriggerAction,
  });

  final CasePackage? pkg;
  final StrokeDecisionEngine engine;
  final bool use24HourClock;
  final bool enablePediatricSection;
  final ValueChanged<PathwayMode> onStartNewCase;
  final void Function(String caseId, int initialTab) onOpenCockpit;
  final Future<void> Function(CasePackage pkg, SwipeCaseAction action)
      onTriggerAction;

  @override
  Widget build(BuildContext context) {
    final palette = ClinicalPalette.of(context);
    final theme = Theme.of(context);
    final current = pkg;

    if (current == null) {
      return Center(
        child: SingleChildScrollView(
          padding: const EdgeInsets.all(28),
          child: ConstrainedBox(
            constraints: const BoxConstraints(maxWidth: 440),
            child: Card(
              child: Padding(
                padding: const EdgeInsets.all(24),
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [
                    const Center(
                      child: StwokeBrainMark(size: 56),
                    ),
                    const SizedBox(height: 14),
                    Text(
                      'Dual-Screen Code Stroke Ready',
                      textAlign: TextAlign.center,
                      style: theme.textTheme.titleLarge?.copyWith(
                        fontWeight: FontWeight.w800,
                      ),
                    ),
                    const SizedBox(height: 8),
                    Text(
                      'Launch a Zero-PHI Code Stroke workspace with Clock & NIHSS on the left pane and the live 2026 AHA/ASA Decision Tree updating in real time on the right pane.',
                      textAlign: TextAlign.center,
                      style: theme.textTheme.bodyMedium?.copyWith(
                        color: palette.mutedText,
                        height: 1.4,
                      ),
                    ),
                    const SizedBox(height: 18),
                    const _WorkflowStepRow(
                      step: '1',
                      text: 'Rapid LKW & Wake-Up Onset Clock',
                    ),
                    const SizedBox(height: 8),
                    const _WorkflowStepRow(
                      step: '2',
                      text: '15-Item NIHSS / PedNIHSS + Table 4 BATHE',
                    ),
                    const SizedBox(height: 8),
                    const _WorkflowStepRow(
                      step: '3',
                      text: 'Live 2026 AHA/ASA IVT, EVT & ICH Decision Tree',
                    ),
                    const SizedBox(height: 20),
                    FilledButton.icon(
                      onPressed: () => onStartNewCase(PathwayMode.adult),
                      style: FilledButton.styleFrom(
                        minimumSize: const Size.fromHeight(50),
                        textStyle: const TextStyle(
                          fontSize: 15.5,
                          fontWeight: FontWeight.w800,
                        ),
                      ),
                      icon: const Icon(Icons.flash_on_rounded),
                      label: const Text('Start New Stroke Code'),
                    ),
                    if (enablePediatricSection) ...[
                      const SizedBox(height: 10),
                      OutlinedButton.icon(
                        onPressed: () =>
                            onStartNewCase(PathwayMode.pediatric),
                        style: OutlinedButton.styleFrom(
                          foregroundColor: palette.pediatric,
                          minimumSize: const Size.fromHeight(46),
                          side: BorderSide(
                            color: palette.pediatric,
                            width: palette.borderWidth,
                          ),
                        ),
                        icon: const Icon(Icons.child_care, size: 18),
                        label: const Text(
                          'Start Pediatric Code Stroke',
                          style: TextStyle(fontWeight: FontWeight.w700),
                        ),
                      ),
                    ],
                  ],
                ),
              ),
            ),
          ),
        ),
      );
    }

    final latestNihss = current.latestNihss;
    final window = current.metrics.effectiveWindow();
    final isPeds = current.pathwayMode == PathwayMode.pediatric;
    final eval = engine.evaluate(
      pathwayMode: current.pathwayMode,
      latestNihss: latestNihss?.totalScore,
      window: window,
      state: current.decisionState,
    );
    final deficitSummary = latestNihss != null
        ? summarizeNihssDeficits(latestNihss)
        : 'Exam not started';
    final elapsedMins = current.metrics.elapsedSinceLkwMinutes();
    final elapsedLabel = current.metrics.lkwUnknownWakeUp
        ? 'Wake-Up / Unknown'
        : (elapsedMins != null
            ? '${elapsedMins ~/ 60}h ${elapsedMins % 60}m'
            : 'Not set');
    final stampLabel = _formatCaseTimestamp(current, use24HourClock);

    final ivtColor = eval.isIvtShortCircuited
        ? palette.critical
        : (eval.isIvtEligible ? palette.clear : palette.caution);
    final ivtSurface = eval.isIvtShortCircuited
        ? palette.criticalSurface
        : (eval.isIvtEligible ? palette.clearSurface : palette.cautionSurface);

    final isEvtStopped = eval.evtStatus == EvtDecisionStatus.hemorrhageStop ||
        eval.evtStatus == EvtDecisionStatus.notRecommendedNoBenefit;
    final evtColor = isEvtStopped
        ? palette.critical
        : (eval.isEvtCandidate ? palette.clear : palette.caution);
    final evtSurface = isEvtStopped
        ? palette.criticalSurface
        : (eval.isEvtCandidate ? palette.clearSurface : palette.cautionSurface);

    return SingleChildScrollView(
      key: Key('home_case_preview_${current.id}'),
      padding: const EdgeInsets.fromLTRB(20, 18, 20, 28),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          // Header Card
          Card(
            child: Padding(
              padding: const EdgeInsets.all(16),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Row(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Expanded(
                        child: Wrap(
                          spacing: 8,
                          runSpacing: 6,
                          crossAxisAlignment: WrapCrossAlignment.center,
                          children: [
                            Text(
                              current.displayTitle,
                              style: theme.textTheme.headlineSmall?.copyWith(
                                fontWeight: FontWeight.w900,
                              ),
                            ),
                            _SmallTag(
                              label: current.pathwayMode.label,
                              color:
                                  isPeds ? palette.pediatric : palette.accent,
                              surface: isPeds
                                  ? palette.pediatricSurface
                                  : palette.accentSurface,
                            ),
                            if (current.isArchived)
                              _SmallTag(
                                label: 'Archived',
                                color: palette.mutedText,
                                surface: palette.surface,
                              ),
                          ],
                        ),
                      ),
                      Text(
                        stampLabel,
                        style: theme.textTheme.bodySmall?.copyWith(
                          color: palette.mutedText,
                          fontWeight: FontWeight.w700,
                        ),
                      ),
                    ],
                  ),
                  const SizedBox(height: 14),
                  Wrap(
                    spacing: 10,
                    runSpacing: 8,
                    children: [
                      _PreviewMetricChip(
                        icon: Icons.schedule_outlined,
                        label: 'LKW',
                        value: window != null
                            ? '$elapsedLabel (${window.shortLabel})'
                            : elapsedLabel,
                        accent: window == LkwWindowCategory.under4_5h
                            ? palette.clear
                            : palette.caution,
                      ),
                      _PreviewMetricChip(
                        icon: Icons.fact_check_outlined,
                        label: isPeds ? 'PedNIHSS' : 'NIHSS',
                        value: latestNihss != null
                            ? '${latestNihss.totalScore} · $deficitSummary'
                            : 'Not scored',
                        accent: palette.accent,
                      ),
                      _PreviewMetricChip(
                        icon: Icons.accessibility_new_rounded,
                        label: 'BATHE',
                        value: switch (current.decisionState.disablingDeficit) {
                          true => 'Disabling',
                          false => 'Non-Disabling',
                          null => 'Pending',
                        },
                        accent: switch (current.decisionState.disablingDeficit) {
                          true => palette.clear,
                          false => palette.caution,
                          null => palette.mutedText,
                        },
                      ),
                    ],
                  ),
                ],
              ),
            ),
          ),
          const SizedBox(height: 14),

          // Prominent 1-Tap Dual-Screen Cockpit CTA
          FilledButton.icon(
            key: const Key('home_open_dual_screen_cockpit_button'),
            onPressed: () => onOpenCockpit(current.id, 0),
            style: FilledButton.styleFrom(
              minimumSize: const Size.fromHeight(52),
              textStyle: const TextStyle(
                fontSize: 16,
                fontWeight: FontWeight.w800,
              ),
            ),
            icon: const Icon(Icons.view_column_rounded),
            label: const Text('Open Dual-Screen Cockpit'),
          ),
          const SizedBox(height: 10),

          // Direct Jump Buttons
          Wrap(
            spacing: 8,
            runSpacing: 8,
            children: [
              OutlinedButton.icon(
                onPressed: () => onOpenCockpit(current.id, 0),
                style: OutlinedButton.styleFrom(
                  minimumSize: const Size(0, 44),
                ),
                icon: const Icon(Icons.schedule_outlined, size: 18),
                label: const Text('Clock'),
              ),
              OutlinedButton.icon(
                onPressed: () => onOpenCockpit(current.id, 1),
                style: OutlinedButton.styleFrom(
                  minimumSize: const Size(0, 44),
                ),
                icon: const Icon(Icons.fact_check_outlined, size: 18),
                label: Text(isPeds ? 'PedNIHSS & BATHE' : 'NIHSS & BATHE'),
              ),
              OutlinedButton.icon(
                onPressed: () => onOpenCockpit(current.id, 2),
                style: OutlinedButton.styleFrom(
                  minimumSize: const Size(0, 44),
                ),
                icon: const Icon(Icons.account_tree_outlined, size: 18),
                label: const Text('Decision Tree'),
              ),
            ],
          ),
          const SizedBox(height: 16),

          // Live IVT Verdict Summary
          _VerdictPreviewCard(
            title: 'LIVE IVT GUIDELINE STATUS',
            headline: eval.ivtHeadline,
            detail: eval.ivtDetail,
            accent: ivtColor,
            surface: ivtSurface,
          ),
          const SizedBox(height: 12),

          // Live EVT Verdict Summary
          _VerdictPreviewCard(
            title: 'LIVE EVT GUIDELINE STATUS',
            headline: eval.evtHeadline,
            detail: eval.evtDetail,
            accent: evtColor,
            surface: evtSurface,
          ),
          const SizedBox(height: 16),

          // Quick Case Actions Row
          Card(
            child: Padding(
              padding: const EdgeInsets.all(12),
              child: Wrap(
                spacing: 8,
                runSpacing: 8,
                children: [
                  if (!current.isArchived)
                    TextButton.icon(
                      onPressed: () => unawaited(
                        onTriggerAction(current, SwipeCaseAction.pin),
                      ),
                      icon: Icon(
                        current.isPinned
                            ? Icons.push_pin_outlined
                            : Icons.push_pin_rounded,
                        size: 18,
                      ),
                      label: Text(current.isPinned ? 'Unpin' : 'Pin to Top'),
                    ),
                  if (!current.metrics.isTimeScrubbed)
                    TextButton.icon(
                      onPressed: () => unawaited(
                        onTriggerAction(
                          current,
                          SwipeCaseAction.scrubTimestamps,
                        ),
                      ),
                      icon: const Icon(Icons.shield_outlined, size: 18),
                      label: const Text('Scrub Exact Times'),
                    ),
                  TextButton.icon(
                    onPressed: () => unawaited(
                      onTriggerAction(current, SwipeCaseAction.archive),
                    ),
                    icon: Icon(
                      current.isArchived
                          ? Icons.unarchive_outlined
                          : Icons.archive_outlined,
                      size: 18,
                    ),
                    label: Text(current.isArchived ? 'Unarchive' : 'Archive'),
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

class _WorkflowStepRow extends StatelessWidget {
  const _WorkflowStepRow({required this.step, required this.text});

  final String step;
  final String text;

  @override
  Widget build(BuildContext context) {
    final palette = ClinicalPalette.of(context);
    return Row(
      children: [
        Container(
          width: 24,
          height: 24,
          alignment: Alignment.center,
          decoration: BoxDecoration(
            color: palette.accentSurface,
            shape: BoxShape.circle,
            border: Border.all(
              color: palette.accent,
              width: palette.borderWidth,
            ),
          ),
          child: Text(
            step,
            style: TextStyle(
              fontSize: 12,
              fontWeight: FontWeight.w800,
              color: palette.accent,
            ),
          ),
        ),
        const SizedBox(width: 10),
        Expanded(
          child: Text(
            text,
            style: Theme.of(context).textTheme.bodyMedium?.copyWith(
                  fontWeight: FontWeight.w600,
                  color: palette.onSurface,
                ),
          ),
        ),
      ],
    );
  }
}

class _PreviewMetricChip extends StatelessWidget {
  const _PreviewMetricChip({
    required this.icon,
    required this.label,
    required this.value,
    required this.accent,
  });

  final IconData icon;
  final String label;
  final String value;
  final Color accent;

  @override
  Widget build(BuildContext context) {
    final palette = ClinicalPalette.of(context);
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 8),
      decoration: BoxDecoration(
        color: palette.surface,
        borderRadius: BorderRadius.circular(10),
        border: Border.all(
          color: palette.isHighContrast ? palette.strongBorder : palette.border,
          width: palette.borderWidth,
        ),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          Icon(icon, size: 16, color: accent),
          const SizedBox(width: 6),
          Flexible(
            child: Text.rich(
              TextSpan(
                children: [
                  TextSpan(
                    text: '$label: ',
                    style: TextStyle(
                      fontSize: 12,
                      fontWeight: FontWeight.w700,
                      color: palette.mutedText,
                    ),
                  ),
                  TextSpan(
                    text: value,
                    style: TextStyle(
                      fontSize: 12.5,
                      fontWeight: FontWeight.w800,
                      color: palette.onSurface,
                    ),
                  ),
                ],
              ),
              maxLines: 2,
              overflow: TextOverflow.ellipsis,
            ),
          ),
        ],
      ),
    );
  }
}

class _VerdictPreviewCard extends StatelessWidget {
  const _VerdictPreviewCard({
    required this.title,
    required this.headline,
    required this.detail,
    required this.accent,
    required this.surface,
  });

  final String title;
  final String headline;
  final String detail;
  final Color accent;
  final Color surface;

  @override
  Widget build(BuildContext context) {
    final palette = ClinicalPalette.of(context);
    final theme = Theme.of(context);
    return Container(
      padding: const EdgeInsets.all(14),
      decoration: BoxDecoration(
        color: surface,
        borderRadius: BorderRadius.circular(14),
        border: Border.all(
          color: accent,
          width: palette.isHighContrast ? 2.0 : 1.25,
        ),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            title,
            style: TextStyle(
              fontSize: 11,
              fontWeight: FontWeight.w800,
              letterSpacing: 0.5,
              color: accent,
            ),
          ),
          const SizedBox(height: 4),
          Text(
            headline,
            style: theme.textTheme.titleSmall?.copyWith(
              fontWeight: FontWeight.w800,
              color: palette.onSurface,
            ),
          ),
          const SizedBox(height: 4),
          Text(
            detail,
            maxLines: 3,
            overflow: TextOverflow.ellipsis,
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

String _formatCaseTimestamp(CasePackage pkg, bool use24HourClock) {
  if (pkg.metrics.isTimeScrubbed) {
    return 'Times Scrubbed';
  }
  final dt = pkg.metrics.pagedTime ?? pkg.createdAt;
  final now = DateTime.now();
  // DST-safe calendar day label (P0-2 fix).
  final dayPrefix = CalendarDateUtils.relativeDayLabel(dt, now) ??
      DateFormat('MMM d').format(dt);
  final clock = use24HourClock
      ? DateFormat('HH:mm').format(dt)
      : DateFormat('h:mm a').format(dt);
  return '$dayPrefix $clock';
}

/// Wraps an Active Case card with deliberate, high-threshold (~0.42) left/right
/// swipe gestures featuring progress-driven visuals (zero AnimatedContainer fight),
/// haptic confirmation, and VoiceOver/TalkBack [CustomSemanticsAction]s.
class _SwipeableCaseCard extends StatefulWidget {
  const _SwipeableCaseCard({
    super.key,
    required this.pkg,
    required this.engine,
    required this.use24HourClock,
    required this.swipeRightAction,
    required this.swipeLeftAction,
    required this.onTriggerAction,
    required this.onTap,
    this.isSelected = false,
    this.showChevron = true,
  });

  final CasePackage pkg;
  final StrokeDecisionEngine engine;
  final bool use24HourClock;
  final SwipeCaseAction swipeRightAction;
  final SwipeCaseAction swipeLeftAction;
  final Future<void> Function(SwipeCaseAction action) onTriggerAction;
  final VoidCallback onTap;
  final bool isSelected;
  final bool showChevron;

  @override
  State<_SwipeableCaseCard> createState() => _SwipeableCaseCardState();
}

class _SwipeableCaseCardState extends State<_SwipeableCaseCard> {
  static const double _kThreshold = 0.42;

  double _progress = 0.0;
  bool _reached = false;
  DismissDirection _activeDirection = DismissDirection.none;

  ({Color accent, Color surface, IconData icon, String verb}) _actionVisuals(
    SwipeCaseAction action,
    ClinicalPalette palette,
  ) {
    return switch (action) {
      SwipeCaseAction.pin => (
          accent: palette.accent,
          surface: palette.accentSurface,
          icon: widget.pkg.isPinned
              ? Icons.push_pin_outlined
              : Icons.push_pin_rounded,
          verb: widget.pkg.isPinned ? 'Unpin' : 'Pin',
        ),
      SwipeCaseAction.archive => (
          accent: palette.caution,
          surface: palette.cautionSurface,
          icon: Icons.archive_outlined,
          verb: 'Archive',
        ),
      SwipeCaseAction.scrubTimestamps => (
          accent: palette.clear,
          surface: palette.clearSurface,
          icon: Icons.shield_outlined,
          verb: 'Scrub Times',
        ),
      SwipeCaseAction.delete => (
          accent: palette.critical,
          surface: palette.criticalSurface,
          icon: Icons.delete_outline,
          verb: 'Delete',
        ),
      SwipeCaseAction.none => (
          accent: palette.mutedText,
          surface: palette.surface,
          icon: Icons.block,
          verb: '',
        ),
    };
  }

  Widget _buildSwipeBackground({
    required SwipeCaseAction action,
    required Alignment alignment,
    required ClinicalPalette palette,
  }) {
    final visuals = _actionVisuals(action, palette);
    final isTargetDirection = (alignment == Alignment.centerLeft &&
            _activeDirection == DismissDirection.startToEnd) ||
        (alignment == Alignment.centerRight &&
            _activeDirection == DismissDirection.endToStart);
    final effectiveProgress = isTargetDirection ? _progress : 0.0;
    final effectiveReached = isTargetDirection && _reached;
    final normalized = (effectiveProgress / _kThreshold).clamp(0.0, 1.0);
    final iconScale = 0.85 + (0.30 * normalized);
    final bgColor = effectiveReached
        ? visuals.accent.withValues(alpha: 0.24)
        : Color.lerp(
            palette.surface,
            visuals.surface,
            normalized,
          )!;
    final label = effectiveReached
        ? 'Release to ${visuals.verb}'
        : 'Slide to ${visuals.verb}';

    final content = Row(
      mainAxisSize: MainAxisSize.min,
      children: [
        if (alignment == Alignment.centerRight) ...[
          Flexible(
            child: Text(
              label,
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
              style: TextStyle(
                color: visuals.accent,
                fontWeight: FontWeight.w800,
                fontSize: 13,
              ),
            ),
          ),
          const SizedBox(width: 8),
        ],
        Transform.scale(
          scale: iconScale,
          child: Container(
            padding: const EdgeInsets.all(6),
            decoration: BoxDecoration(
              color: effectiveReached ? visuals.accent : visuals.surface,
              shape: BoxShape.circle,
              border: Border.all(
                color: visuals.accent,
                width: palette.borderWidth,
              ),
            ),
            child: Icon(
              visuals.icon,
              size: 18,
              color: effectiveReached
                  ? palette.onSemantic(visuals.accent)
                  : visuals.accent,
            ),
          ),
        ),
        if (alignment == Alignment.centerLeft) ...[
          const SizedBox(width: 8),
          Flexible(
            child: Text(
              label,
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
              style: TextStyle(
                color: visuals.accent,
                fontWeight: FontWeight.w800,
                fontSize: 13,
              ),
            ),
          ),
        ],
      ],
    );

    // Direct Container driven by _progress avoids AnimatedContainer frame-fight (P1-6).
    return Container(
      alignment: alignment,
      padding: const EdgeInsets.symmetric(horizontal: 18),
      decoration: BoxDecoration(
        color: bgColor,
        borderRadius: BorderRadius.circular(14),
        border: Border.all(
          color: effectiveReached
              ? visuals.accent
              : visuals.accent.withValues(alpha: 0.45),
          width: effectiveReached ? 1.8 : palette.borderWidth,
        ),
      ),
      child: content,
    );
  }

  @override
  Widget build(BuildContext context) {
    final palette = ClinicalPalette.of(context);
    final rightEnabled = widget.swipeRightAction != SwipeCaseAction.none;
    final leftEnabled = widget.swipeLeftAction != SwipeCaseAction.none;

    final card = Semantics(
      customSemanticsActions: {
        CustomSemanticsAction(
          label: widget.pkg.isPinned ? 'Unpin case' : 'Pin case to top',
        ): () => unawaited(widget.onTriggerAction(SwipeCaseAction.pin)),
        if (!widget.pkg.metrics.isTimeScrubbed)
          const CustomSemanticsAction(label: 'Scrub exact clock times'): () =>
              unawaited(
                widget.onTriggerAction(SwipeCaseAction.scrubTimestamps),
              ),
        const CustomSemanticsAction(label: 'Archive and scrub case'): () =>
            unawaited(widget.onTriggerAction(SwipeCaseAction.archive)),
        const CustomSemanticsAction(label: 'Delete case'): () =>
            unawaited(widget.onTriggerAction(SwipeCaseAction.delete)),
      },
      child: _CaseSummaryCard(
        pkg: widget.pkg,
        engine: widget.engine,
        use24HourClock: widget.use24HourClock,
        isSelected: widget.isSelected,
        showChevron: widget.showChevron,
        onTap: widget.onTap,
        onQuickAction: (action) => unawaited(widget.onTriggerAction(action)),
      ),
    );

    if (!rightEnabled && !leftEnabled) {
      return card;
    }

    final dismissDirection = rightEnabled && leftEnabled
        ? DismissDirection.horizontal
        : (rightEnabled
            ? DismissDirection.startToEnd
            : DismissDirection.endToStart);

    return Dismissible(
      key: ValueKey('case_dismissible_${widget.pkg.id}'),
      direction: dismissDirection,
      dismissThresholds: const {
        DismissDirection.startToEnd: _kThreshold,
        DismissDirection.endToStart: _kThreshold,
      },
      movementDuration: const Duration(milliseconds: 240),
      onUpdate: (details) {
        if (details.reached && !_reached) {
          HapticFeedback.selectionClick();
        }
        if (_progress != details.progress ||
            _reached != details.reached ||
            _activeDirection != details.direction) {
          setState(() {
            _progress = details.progress;
            _reached = details.reached;
            _activeDirection = details.direction;
          });
        }
      },
      background: rightEnabled
          ? _buildSwipeBackground(
              action: widget.swipeRightAction,
              alignment: Alignment.centerLeft,
              palette: palette,
            )
          : const SizedBox.shrink(),
      secondaryBackground: leftEnabled
          ? _buildSwipeBackground(
              action: widget.swipeLeftAction,
              alignment: Alignment.centerRight,
              palette: palette,
            )
          : const SizedBox.shrink(),
      confirmDismiss: (direction) async {
        final action = direction == DismissDirection.startToEnd
            ? widget.swipeRightAction
            : widget.swipeLeftAction;
        if (action == SwipeCaseAction.none) return false;

        HapticFeedback.mediumImpact();

        final isDestructive = action == SwipeCaseAction.archive ||
            action == SwipeCaseAction.delete;
        if (!isDestructive) {
          // Non-destructive actions (Pin, Scrub Timestamps) execute immediately
          // and spring the card back smoothly.
          await widget.onTriggerAction(action);
          if (mounted) {
            setState(() {
              _progress = 0.0;
              _reached = false;
              _activeDirection = DismissDirection.none;
            });
          }
          return false;
        }
        return true;
      },
      onDismissed: (direction) {
        final action = direction == DismissDirection.startToEnd
            ? widget.swipeRightAction
            : widget.swipeLeftAction;
        if (action != SwipeCaseAction.none) {
          // Fires synchronously up to optimistic state mutation in CasesNotifier
          // before awaiting SQLite, preventing Dismissible tree assertion crashes.
          unawaited(widget.onTriggerAction(action));
        }
      },
      child: card,
    );
  }
}

class _CaseSummaryCard extends StatelessWidget {
  const _CaseSummaryCard({
    required this.pkg,
    required this.engine,
    required this.use24HourClock,
    required this.onTap,
    this.isSelected = false,
    this.showChevron = true,
    this.onUnarchive,
    this.onQuickAction,
  });

  final CasePackage pkg;
  final StrokeDecisionEngine engine;
  final bool use24HourClock;
  final VoidCallback onTap;
  final bool isSelected;
  final bool showChevron;
  final VoidCallback? onUnarchive;
  final ValueChanged<SwipeCaseAction>? onQuickAction;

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
    final headerStamp = _formatCaseTimestamp(pkg, use24HourClock);

    return Card(
      clipBehavior: Clip.antiAlias,
      color: isSelected
          ? palette.accentSurface.withValues(alpha: 0.45)
          : null,
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(14),
        side: BorderSide(
          color: isSelected || pkg.isPinned
              ? palette.accent
              : (palette.isHighContrast ? palette.strongBorder : palette.border),
          width: isSelected
              ? (palette.isHighContrast ? 2.5 : 2.0)
              : (pkg.isPinned ? 1.5 : palette.borderWidth),
        ),
      ),
      child: InkWell(
        borderRadius: BorderRadius.circular(14),
        onTap: onTap,
        child: IntrinsicHeight(
          child: Row(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              if (isSelected)
                Container(
                  width: 4,
                  color: palette.accent,
                ),
              Expanded(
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
                                if (pkg.isPinned)
                                  Icon(
                                    Icons.push_pin_rounded,
                                    key: Key('case_pin_icon_${pkg.id}'),
                                    size: 16,
                                    color: palette.accent,
                                  ),
                                Text(
                                  '${pkg.displayTitle} · $headerStamp',
                                  style: theme.textTheme.titleMedium?.copyWith(
                                    fontWeight: FontWeight.w800,
                                  ),
                                ),
                                _SmallTag(
                                  label: pkg.pathwayMode.label,
                                  color: isPeds
                                      ? palette.pediatric
                                      : palette.accent,
                                  surface: isPeds
                                      ? palette.pediatricSurface
                                      : palette.accentSurface,
                                ),
                              ],
                            ),
                          ),
                          const SizedBox(width: 4),
                          Row(
                            mainAxisSize: MainAxisSize.min,
                            children: [
                              if (pkg.metrics.isTimeScrubbed) ...[
                                Icon(
                                  Icons.shield_outlined,
                                  size: 16,
                                  color: palette.clear,
                                ),
                                const SizedBox(width: 2),
                              ],
                              if (onQuickAction != null)
                                SizedBox(
                                  width: 36,
                                  height: 36,
                                  child: PopupMenuButton<SwipeCaseAction>(
                                    key: Key('case_actions_menu_${pkg.id}'),
                                    tooltip: 'Case actions',
                                    padding: EdgeInsets.zero,
                                    icon: Icon(
                                      Icons.more_vert_rounded,
                                      size: 20,
                                      color: palette.mutedText,
                                    ),
                                    onSelected: onQuickAction,
                                    itemBuilder: (_) => [
                                      PopupMenuItem(
                                        value: SwipeCaseAction.pin,
                                        child: Text(
                                          pkg.isPinned ? 'Unpin' : 'Pin to Top',
                                        ),
                                      ),
                                      if (!pkg.metrics.isTimeScrubbed)
                                        const PopupMenuItem(
                                          value:
                                              SwipeCaseAction.scrubTimestamps,
                                          child: Text('Scrub Exact Times'),
                                        ),
                                      const PopupMenuItem(
                                        value: SwipeCaseAction.archive,
                                        child: Text('Archive & Scrub Times'),
                                      ),
                                      PopupMenuItem(
                                        value: SwipeCaseAction.delete,
                                        child: Text(
                                          'Delete Case',
                                          style: TextStyle(
                                            color: palette.critical,
                                            fontWeight: FontWeight.w700,
                                          ),
                                        ),
                                      ),
                                    ],
                                  ),
                                )
                              else if (showChevron)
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
                                color:
                                    delta <= 0 ? palette.clear : palette.critical,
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
                      if (onUnarchive != null) ...[
                        const SizedBox(height: 10),
                        Align(
                          alignment: Alignment.centerRight,
                          child: OutlinedButton.icon(
                            key: Key('unarchive_case_${pkg.id}'),
                            onPressed: onUnarchive,
                            style: OutlinedButton.styleFrom(
                              foregroundColor: palette.accent,
                              visualDensity: VisualDensity.compact,
                              side: BorderSide(
                                color: palette.accent,
                                width: palette.borderWidth,
                              ),
                            ),
                            icon: const Icon(
                              Icons.unarchive_outlined,
                              size: 16,
                            ),
                            label: const Text(
                              'Unarchive',
                              style: TextStyle(fontWeight: FontWeight.w700),
                            ),
                          ),
                        ),
                      ],
                    ],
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
