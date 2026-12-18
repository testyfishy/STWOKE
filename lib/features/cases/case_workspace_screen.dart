import 'dart:async';

import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';

import '../../app/theme/app_theme.dart';
import '../../core/layout/adaptive_layout.dart';
import '../../domain/models/case_package.dart';
import '../../domain/models/clinical_enums.dart';
import '../../state/app_providers.dart';
import '../decision_tree/decision_tree_tab.dart';
import '../metrics/metrics_tab.dart';
import '../nihss/nihss_tab.dart';

/// Adaptive bedside workspace inside a single zero-PHI Case Package:
/// - Compact (`< 640dp`): 3-tab flow (`Clock` | `NIHSS` | `Decision Tree`)
/// - Dual-Screen / Foldable (`>= 640dp`): Live Split-Pane Cockpit with
///   `Clock | NIHSS & BATHE` on the left pane and the live 2026 AHA/ASA
///   `DecisionTreeTab` updating in real time on the right pane.
class CaseWorkspaceScreen extends ConsumerStatefulWidget {
  const CaseWorkspaceScreen({
    super.key,
    required this.caseId,
    this.initialTabIndex = 0,
    this.onCaseRemoved,
  });

  final String caseId;
  final int initialTabIndex;

  /// Optional callback invoked when the case is archived or permanently deleted
  /// (useful when embedded inside a master–detail host rather than pushed).
  final VoidCallback? onCaseRemoved;

  @override
  ConsumerState<CaseWorkspaceScreen> createState() =>
      _CaseWorkspaceScreenState();
}

class _CaseWorkspaceScreenState extends ConsumerState<CaseWorkspaceScreen> {
  late GlobalKey _metricsTabKey;
  late GlobalKey _nihssTabKey;
  late GlobalKey _decisionTreeTabKey;
  late int _tabIndex;
  late int _leftPaneIndex;
  DualPaneFocus _paneFocus = DualPaneFocus.split;

  @override
  void initState() {
    super.initState();
    _resetForCase(widget.initialTabIndex);
  }

  @override
  void didUpdateWidget(covariant CaseWorkspaceScreen oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (oldWidget.caseId != widget.caseId) {
      _resetForCase(widget.initialTabIndex);
    }
  }

  void _resetForCase(int initialIndex) {
    _metricsTabKey = GlobalKey(debugLabel: '${widget.caseId}_metrics');
    _nihssTabKey = GlobalKey(debugLabel: '${widget.caseId}_nihss');
    _decisionTreeTabKey =
        GlobalKey(debugLabel: '${widget.caseId}_decision_tree');
    _tabIndex = initialIndex.clamp(0, 2);
    _leftPaneIndex = _tabIndex == 1 ? 1 : 0;
    _paneFocus = DualPaneFocus.split;
  }

  void _selectCompactTab(int index) {
    setState(() {
      _tabIndex = index.clamp(0, 2);
      if (_tabIndex == 0 || _tabIndex == 1) {
        _leftPaneIndex = _tabIndex;
      }
    });
  }

  void _focusLeftPaneTab(int leftIndex) {
    setState(() {
      _leftPaneIndex = leftIndex.clamp(0, 1);
      _tabIndex = _leftPaneIndex;
      if (_paneFocus == DualPaneFocus.rightOnly) {
        _paneFocus = DualPaneFocus.split;
      }
    });
  }

  void _closeWorkspace() {
    if (widget.onCaseRemoved != null) {
      widget.onCaseRemoved!();
      return;
    }
    if (Navigator.canPop(context)) {
      Navigator.pop(context);
    }
  }

  Future<void> _confirmAndDeleteCase(CasePackage pkg) async {
    final palette = ClinicalPalette.of(context);
    final casesNotifier = ref.read(casesProvider.notifier);

    final confirmed = await showDialog<bool>(
      context: context,
      builder: (ctx) => AlertDialog(
        key: const Key('workspace_delete_confirm_dialog'),
        title: const Text('Delete Case Permanently?'),
        content: Text(
          'Permanently delete ${pkg.displayTitle}? '
          'Because STWOKE is 100% offline with zero cloud backup, this cannot be undone.',
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(ctx, false),
            child: const Text('Cancel'),
          ),
          FilledButton(
            key: const Key('workspace_delete_confirm_button'),
            style: FilledButton.styleFrom(
              backgroundColor: palette.critical,
              foregroundColor: palette.onSemantic(palette.critical),
            ),
            onPressed: () => Navigator.pop(ctx, true),
            child: const Text('Delete Permanently'),
          ),
        ],
      ),
    );

    if (confirmed != true || !mounted) return;
    // Close BEFORE deleting so `caseByIdProvider` never flashes "Case not found."
    _closeWorkspace();
    unawaited(casesNotifier.deleteCase(pkg.id));
  }

  Future<void> _handleMenuAction(String action, CasePackage pkg) async {
    final casesNotifier = ref.read(casesProvider.notifier);
    if (action == 'scrub') {
      await casesNotifier.scrubCaseTimestamps(pkg.id);
      if (!mounted) return;
      ScaffoldMessenger.maybeOf(context)
        ?..hideCurrentSnackBar()
        ..showSnackBar(
          SnackBar(
            content: Text('${pkg.displayTitle}: exact clock times scrubbed.'),
            duration: const Duration(seconds: 2),
          ),
        );
    } else if (action == 'archive') {
      _closeWorkspace();
      unawaited(casesNotifier.toggleArchive(pkg.id));
    } else if (action == 'delete') {
      await _confirmAndDeleteCase(pkg);
    }
  }

  Widget _buildPaneFocusToggle(ClinicalPalette palette) {
    return Padding(
      padding: const EdgeInsets.only(right: 4),
      child: SegmentedButton<DualPaneFocus>(
        key: const Key('workspace_pane_focus_toggle'),
        showSelectedIcon: false,
        style: ButtonStyle(
          visualDensity: VisualDensity.compact,
          tapTargetSize: MaterialTapTargetSize.padded,
          padding: const WidgetStatePropertyAll(
            EdgeInsets.symmetric(horizontal: 10, vertical: 6),
          ),
        ),
        segments: const [
          ButtonSegment<DualPaneFocus>(
            value: DualPaneFocus.leftOnly,
            label: Text('Left', style: TextStyle(fontSize: 12, fontWeight: FontWeight.w700)),
            tooltip: 'Expand Clock & NIHSS pane',
          ),
          ButtonSegment<DualPaneFocus>(
            value: DualPaneFocus.split,
            label: Text('Split', style: TextStyle(fontSize: 12, fontWeight: FontWeight.w700)),
            tooltip: 'Show Dual-Screen Split Cockpit',
          ),
          ButtonSegment<DualPaneFocus>(
            value: DualPaneFocus.rightOnly,
            label: Text('Right', style: TextStyle(fontSize: 12, fontWeight: FontWeight.w700)),
            tooltip: 'Expand live Decision Tree pane',
          ),
        ],
        selected: {_paneFocus},
        onSelectionChanged: (selection) {
          setState(() => _paneFocus = selection.first);
        },
      ),
    );
  }

  Widget _buildLeftPaneHeader({
    required ClinicalPalette palette,
    required bool isPeds,
  }) {
    return Container(
      padding: const EdgeInsets.fromLTRB(12, 10, 12, 10),
      decoration: BoxDecoration(
        color: palette.surface,
        border: Border(
          bottom: BorderSide(
            color: palette.isHighContrast ? palette.strongBorder : palette.border,
            width: palette.isHighContrast ? 1.5 : 1.0,
          ),
        ),
      ),
      child: SizedBox(
        width: double.infinity,
        child: SegmentedButton<int>(
          key: const Key('workspace_left_pane_switcher'),
          showSelectedIcon: false,
          style: ButtonStyle(
            minimumSize: const WidgetStatePropertyAll(Size(0, 44)),
            padding: const WidgetStatePropertyAll(
              EdgeInsets.symmetric(horizontal: 10, vertical: 8),
            ),
          ),
          segments: [
            const ButtonSegment<int>(
              value: 0,
              icon: Icon(Icons.schedule_outlined, size: 18),
              label: Text(
                'Clock',
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
                style: TextStyle(fontWeight: FontWeight.w700),
              ),
            ),
            ButtonSegment<int>(
              value: 1,
              icon: const Icon(Icons.fact_check_outlined, size: 18),
              label: Text(
                isPeds ? 'PedNIHSS & BATHE' : 'NIHSS & BATHE',
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
                style: const TextStyle(fontWeight: FontWeight.w700),
              ),
            ),
          ],
          selected: {_leftPaneIndex},
          onSelectionChanged: (selection) {
            _focusLeftPaneTab(selection.first);
          },
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final pkg = ref.watch(caseByIdProvider(widget.caseId));
    if (pkg == null) {
      return Scaffold(
        appBar: AppBar(title: const Text('Case Package')),
        body: const Center(child: Text('Case not found.')),
      );
    }

    final latestNihss = pkg.latestNihss?.totalScore;
    final window = pkg.metrics.effectiveWindow();
    final isPeds = pkg.pathwayMode == PathwayMode.pediatric;
    final palette = ClinicalPalette.of(context);
    final metrics = AdaptiveLayoutMetrics.of(context);

    final modeColor = isPeds ? palette.pediatric : palette.accent;
    final modeSurface = isPeds ? palette.pediatricSurface : palette.accentSurface;

    // Stable per-case GlobalKeys preserve live scroll position, NIHSS
    // selected exam index, language choice, ExpansionTile state, and lab
    // controllers across state updates & live fold/unfold transitions while
    // resetting cleanly whenever `widget.caseId` changes.
    final metricsTab = MetricsTab(
      key: _metricsTabKey,
      casePackage: pkg,
      onContinueToNihss: () =>
          metrics.isDualPane ? _focusLeftPaneTab(1) : _selectCompactTab(1),
    );
    final nihssTab = NihssTab(
      key: _nihssTabKey,
      casePackage: pkg,
      onContinueToTree: metrics.isDualPane ? null : () => _selectCompactTab(2),
    );
    final decisionTreeTab = DecisionTreeTab(
      key: _decisionTreeTabKey,
      casePackage: pkg,
      onOpenClockTab: () =>
          metrics.isDualPane ? _focusLeftPaneTab(0) : _selectCompactTab(0),
      onOpenNihssTab: () =>
          metrics.isDualPane ? _focusLeftPaneTab(1) : _selectCompactTab(1),
    );

    final Widget appBarTitle = Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      mainAxisSize: MainAxisSize.min,
      children: [
        Row(
          mainAxisSize: MainAxisSize.min,
          children: [
            Flexible(
              child: Text(
                pkg.displayTitle,
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
                style: const TextStyle(
                  fontWeight: FontWeight.w800,
                  fontSize: 16.5,
                ),
              ),
            ),
            const SizedBox(width: 8),
            Container(
              padding: const EdgeInsets.symmetric(horizontal: 7, vertical: 2),
              decoration: BoxDecoration(
                color: modeSurface,
                borderRadius: BorderRadius.circular(6),
                border: Border.all(
                  color: modeColor.withValues(
                    alpha: palette.isHighContrast ? 1.0 : 0.45,
                  ),
                  width: palette.borderWidth,
                ),
              ),
              child: Text(
                pkg.pathwayMode.label,
                style: TextStyle(
                  fontSize: 11,
                  fontWeight: FontWeight.w700,
                  color: modeColor,
                ),
              ),
            ),
          ],
        ),
        if (latestNihss != null || window != null) ...[
          const SizedBox(height: 2),
          Row(
            mainAxisSize: MainAxisSize.min,
            children: [
              if (latestNihss != null)
                Text(
                  '${isPeds ? 'PedNIHSS' : 'NIHSS'} $latestNihss',
                  style: TextStyle(
                    fontSize: 11.5,
                    fontWeight: FontWeight.w700,
                    color: palette.onSurface,
                  ),
                ),
              if (latestNihss != null && window != null)
                Text(
                  ' · ',
                  style: TextStyle(
                    fontSize: 11.5,
                    fontWeight: FontWeight.w700,
                    color: palette.mutedText,
                  ),
                ),
              if (window != null)
                Flexible(
                  child: Text(
                    window.shortLabel,
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: TextStyle(
                      fontSize: 11.5,
                      fontWeight: FontWeight.w700,
                      color: window == LkwWindowCategory.under4_5h
                          ? palette.clear
                          : palette.caution,
                    ),
                  ),
                ),
            ],
          ),
        ],
      ],
    );

    return Scaffold(
      appBar: AppBar(
        titleSpacing: 4,
        title: appBarTitle,
        actions: [
          if (metrics.isDualPane) _buildPaneFocusToggle(palette),
          PopupMenuButton<String>(
            key: const Key('workspace_overflow_menu'),
            onSelected: (action) => unawaited(_handleMenuAction(action, pkg)),
            itemBuilder: (_) => [
              if (!pkg.metrics.isTimeScrubbed)
                const PopupMenuItem(
                  value: 'scrub',
                  child: Row(
                    children: [
                      Icon(Icons.shield_outlined, size: 18),
                      SizedBox(width: 10),
                      Flexible(
                        child: Text('Scrub Exact Clock Times (Zero-PHI)'),
                      ),
                    ],
                  ),
                ),
              PopupMenuItem(
                value: 'archive',
                child: Row(
                  children: [
                    Icon(
                      pkg.isArchived
                          ? Icons.unarchive_outlined
                          : Icons.archive_outlined,
                      size: 18,
                    ),
                    const SizedBox(width: 10),
                    Flexible(
                      child: Text(
                        pkg.isArchived ? 'Reopen Case' : 'Archive & Scrub Times',
                      ),
                    ),
                  ],
                ),
              ),
              PopupMenuItem(
                value: 'delete',
                child: Row(
                  children: [
                    Icon(
                      Icons.delete_outline,
                      size: 18,
                      color: palette.critical,
                    ),
                    const SizedBox(width: 10),
                    Flexible(
                      child: Text(
                        'Delete Case Permanently',
                        style: TextStyle(
                          color: palette.critical,
                          fontWeight: FontWeight.w700,
                        ),
                      ),
                    ),
                  ],
                ),
              ),
            ],
          ),
        ],
      ),
      body: metrics.isDualPane
          ? DualPaneSplitView(
              key: Key('workspace_dual_cockpit_${pkg.id}'),
              leftFraction: 0.44,
              minLeftWidth: 300,
              maxLeftWidth: 480,
              focus: _paneFocus,
              left: Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  _buildLeftPaneHeader(palette: palette, isPeds: isPeds),
                  Expanded(
                    child: IndexedStack(
                      index: _leftPaneIndex,
                      children: [
                        metricsTab,
                        nihssTab,
                      ],
                    ),
                  ),
                ],
              ),
              right: decisionTreeTab,
            )
          : KeyedSubtree(
              key: ValueKey('workspace_compact_${pkg.id}'),
              child: IndexedStack(
                index: _tabIndex,
                children: [
                  metricsTab,
                  nihssTab,
                  decisionTreeTab,
                ],
              ),
            ),
      bottomNavigationBar: metrics.isDualPane
          ? null
          : DecoratedBox(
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
                selectedIndex: _tabIndex,
                onDestinationSelected: _selectCompactTab,
                destinations: [
                  NavigationDestination(
                    icon: const Icon(Icons.schedule_outlined),
                    selectedIcon: Icon(Icons.schedule, color: palette.accent),
                    label: 'Clock',
                  ),
                  NavigationDestination(
                    icon: const Icon(Icons.fact_check_outlined),
                    selectedIcon: Icon(Icons.fact_check, color: palette.accent),
                    label: 'NIHSS',
                  ),
                  NavigationDestination(
                    icon: const Icon(Icons.account_tree_outlined),
                    selectedIcon:
                        Icon(Icons.account_tree, color: palette.accent),
                    label: 'Decision Tree',
                  ),
                ],
              ),
            ),
    );
  }
}
