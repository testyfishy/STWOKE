import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';

import '../../app/theme/app_theme.dart';
import '../../domain/models/clinical_enums.dart';
import '../../state/app_providers.dart';
import '../decision_tree/decision_tree_tab.dart';
import '../metrics/metrics_tab.dart';
import '../nihss/nihss_tab.dart';

/// Focused 3-tab bedside workspace inside a single zero-PHI Case Package:
/// Tab 0: Clock (default entry) | Tab 1: NIHSS & BATHE | Tab 2: 2026 AHA Decision Tree
class CaseWorkspaceScreen extends ConsumerStatefulWidget {
  const CaseWorkspaceScreen({
    super.key,
    required this.caseId,
    this.initialTabIndex = 0,
  });

  final String caseId;
  final int initialTabIndex;

  @override
  ConsumerState<CaseWorkspaceScreen> createState() =>
      _CaseWorkspaceScreenState();
}

class _CaseWorkspaceScreenState extends ConsumerState<CaseWorkspaceScreen> {
  late int _tabIndex;

  @override
  void initState() {
    super.initState();
    _tabIndex = widget.initialTabIndex.clamp(0, 2);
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

    final modeColor = isPeds ? palette.pediatric : palette.accent;
    final modeSurface = isPeds ? palette.pediatricSurface : palette.accentSurface;

    return Scaffold(
      appBar: AppBar(
        titleSpacing: 4,
        title: SingleChildScrollView(
          scrollDirection: Axis.horizontal,
          child: Row(
            children: [
              Text(
                pkg.displayTitle,
                style: const TextStyle(
                  fontWeight: FontWeight.w800,
                  fontSize: 17,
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
              if (latestNihss != null) ...[
                const SizedBox(width: 6),
                Container(
                  padding:
                      const EdgeInsets.symmetric(horizontal: 7, vertical: 2),
                  decoration: BoxDecoration(
                    color: palette.cardSurface,
                    borderRadius: BorderRadius.circular(6),
                    border: Border.all(
                      color: palette.isHighContrast
                          ? palette.strongBorder
                          : palette.border,
                      width: palette.borderWidth,
                    ),
                  ),
                  child: Text(
                    '${isPeds ? 'PedNIHSS' : 'NIHSS'} $latestNihss',
                    style: TextStyle(
                      fontSize: 11,
                      fontWeight: FontWeight.w700,
                      color: palette.onSurface,
                    ),
                  ),
                ),
              ],
              if (window != null) ...[
                const SizedBox(width: 6),
                Text(
                  window.shortLabel,
                  style: TextStyle(
                    fontSize: 11.5,
                    fontWeight: FontWeight.w700,
                    color: window == LkwWindowCategory.under4_5h
                        ? palette.clear
                        : palette.caution,
                  ),
                ),
              ],
            ],
          ),
        ),
        actions: [
          PopupMenuButton<String>(
            onSelected: (action) async {
              if (action == 'scrub') {
                await ref
                    .read(casesProvider.notifier)
                    .scrubCaseTimestamps(pkg.id);
              } else if (action == 'archive') {
                await ref.read(casesProvider.notifier).toggleArchive(pkg.id);
                if (context.mounted) Navigator.pop(context);
              } else if (action == 'delete') {
                await ref.read(casesProvider.notifier).deleteCase(pkg.id);
                if (context.mounted) Navigator.pop(context);
              }
            },
            itemBuilder: (_) => [
              if (!pkg.metrics.isTimeScrubbed)
                const PopupMenuItem(
                  value: 'scrub',
                  child: Text('Scrub Exact Clock Times (Zero-PHI)'),
                ),
              PopupMenuItem(
                value: 'archive',
                child: Text(
                  pkg.isArchived ? 'Reopen Case' : 'Archive & Scrub Times',
                ),
              ),
              const PopupMenuItem(
                value: 'delete',
                child: Text('Delete Case Permanently'),
              ),
            ],
          ),
        ],
      ),
      body: IndexedStack(
        index: _tabIndex,
        children: [
          MetricsTab(
            casePackage: pkg,
            onContinueToNihss: () => setState(() => _tabIndex = 1),
          ),
          NihssTab(
            casePackage: pkg,
            onContinueToTree: () => setState(() => _tabIndex = 2),
          ),
          DecisionTreeTab(
            casePackage: pkg,
            onOpenClockTab: () => setState(() => _tabIndex = 0),
            onOpenNihssTab: () => setState(() => _tabIndex = 1),
          ),
        ],
      ),
      bottomNavigationBar: NavigationBar(
        selectedIndex: _tabIndex,
        onDestinationSelected: (i) => setState(() => _tabIndex = i),
        destinations: const [
          NavigationDestination(
            icon: Icon(Icons.schedule_outlined),
            selectedIcon: Icon(Icons.schedule),
            label: 'Clock',
          ),
          NavigationDestination(
            icon: Icon(Icons.fact_check_outlined),
            selectedIcon: Icon(Icons.fact_check),
            label: 'NIHSS',
          ),
          NavigationDestination(
            icon: Icon(Icons.account_tree_outlined),
            selectedIcon: Icon(Icons.account_tree),
            label: 'Decision Tree',
          ),
        ],
      ),
    );
  }
}
