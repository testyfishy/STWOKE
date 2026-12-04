import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:intl/intl.dart';
import 'package:material_ui/material_ui.dart';

import '../../app/theme/app_theme.dart';
import '../../core/privacy/privacy_settings.dart';
import '../../domain/models/case_package.dart';
import '../../domain/models/clinical_enums.dart';
import '../../guidelines/engine/stroke_decision_engine.dart';
import '../../state/app_providers.dart';
import '../decision_trees/decision_trees_hub_screen.dart';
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

  Future<void> _handleSwipeAction(
    BuildContext context,
    WidgetRef ref,
    CasePackage pkg,
    SwipeCaseAction action,
  ) async {
    final notifier = ref.read(casesProvider.notifier);
    final messenger = ScaffoldMessenger.maybeOf(context);

    switch (action) {
      case SwipeCaseAction.pin:
        final willPin = !pkg.isPinned;
        await notifier.togglePin(pkg.id);
        messenger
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
        messenger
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
        await notifier.toggleArchive(pkg.id, scrubOnArchive: true);
        messenger
          ?..hideCurrentSnackBar()
          ..showSnackBar(
            SnackBar(
              content: Text('${pkg.displayTitle} archived & times scrubbed.'),
              duration: const Duration(seconds: 4),
              action: SnackBarAction(
                label: 'Undo',
                onPressed: () {
                  notifier.restoreCase(snapshot);
                },
              ),
            ),
          );
      case SwipeCaseAction.delete:
        final snapshot = pkg;
        await notifier.deleteCase(pkg.id);
        messenger
          ?..hideCurrentSnackBar()
          ..showSnackBar(
            SnackBar(
              content: Text('${pkg.displayTitle} deleted.'),
              duration: const Duration(seconds: 4),
              action: SnackBarAction(
                label: 'Undo',
                onPressed: () {
                  notifier.restoreCase(snapshot);
                },
              ),
            ),
          );
      case SwipeCaseAction.none:
        break;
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
            Container(
              key: const Key('home_stwoke_logo'),
              width: 34,
              height: 34,
              decoration: BoxDecoration(
                borderRadius: BorderRadius.circular(9),
                border: Border.all(
                  color: palette.isHighContrast
                      ? palette.strongBorder
                      : palette.accent.withValues(alpha: 0.65),
                  width: palette.borderWidth,
                ),
              ),
              clipBehavior: Clip.antiAlias,
              child: Image.asset(
                'assets/icon/stwoke_icon_1024.png',
                fit: BoxFit.cover,
                semanticLabel: 'STWOKE Neurology Brain Logo',
              ),
            ),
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
          final active = cases.where((c) => !c.isArchived).toList()
            ..sort((a, b) {
              if (a.isPinned != b.isPinned) return a.isPinned ? -1 : 1;
              return b.updatedAt.compareTo(a.updatedAt);
            });
          final archived = cases.where((c) => c.isArchived).toList();

          return ListView(
            key: const Key('home_cases_list'),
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

              // Pillar 1: Code Stroke Launch Buttons (Adult + Optional Pediatric)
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

              const SizedBox(height: 12),

              // Pillar 2: Stroke Decision Trees Hub Entry Card
              Card(
                key: const Key('home_decision_trees_hub_card'),
                clipBehavior: Clip.antiAlias,
                shape: RoundedRectangleBorder(
                  borderRadius: BorderRadius.circular(14),
                  side: BorderSide(
                    color: palette.isHighContrast
                        ? palette.strongBorder
                        : palette.accent.withValues(alpha: 0.55),
                    width: palette.borderWidth,
                  ),
                ),
                child: InkWell(
                  onTap: () {
                    Navigator.push(
                      context,
                      MaterialPageRoute<void>(
                        builder: (_) => const DecisionTreesHubScreen(),
                      ),
                    );
                  },
                  child: Padding(
                    padding: const EdgeInsets.symmetric(
                      horizontal: 14,
                      vertical: 12,
                    ),
                    child: Row(
                      children: [
                        Container(
                          width: 40,
                          height: 40,
                          decoration: BoxDecoration(
                            color: palette.accentSurface,
                            borderRadius: BorderRadius.circular(10),
                            border: Border.all(
                              color: palette.accent,
                              width: palette.borderWidth,
                            ),
                          ),
                          child: Icon(
                            Icons.account_tree_outlined,
                            color: palette.accent,
                            size: 21,
                          ),
                        ),
                        const SizedBox(width: 12),
                        Expanded(
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Text(
                                'Stroke Decision Trees',
                                style: theme.textTheme.titleSmall?.copyWith(
                                  fontWeight: FontWeight.w800,
                                  color: palette.onSurface,
                                ),
                              ),
                              const SizedBox(height: 2),
                              Text(
                                'Antiplatelet (Fig. 4) · Anticoag · BP Goals · Lipids',
                                style: theme.textTheme.bodySmall?.copyWith(
                                  color: palette.mutedText,
                                ),
                              ),
                            ],
                          ),
                        ),
                        const SizedBox(width: 6),
                        Icon(
                          Icons.chevron_right_rounded,
                          color: palette.accent,
                        ),
                      ],
                    ),
                  ),
                ),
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
                    _SwipeableCaseCard(
                      key: Key('swipe_case_${pkg.id}'),
                      pkg: pkg,
                      engine: _engine,
                      use24HourClock: settings.use24HourClock,
                      swipeRightAction: settings.swipeRightAction,
                      swipeLeftAction: settings.swipeLeftAction,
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
                        childrenPadding:
                            const EdgeInsets.fromLTRB(10, 0, 10, 12),
                        children: [
                          for (final pkg in archived) ...[
                            _CaseSummaryCard(
                              pkg: pkg,
                              engine: _engine,
                              use24HourClock: settings.use24HourClock,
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
        },
      ),
    );
  }
}

/// Wraps an Active Case card with deliberate, high-threshold (~0.42) left/right
/// swipe gestures featuring animated icon scaling, accent color fill, clear
/// "Slide to ..." -> "Release to ..." feedback, and haptic confirmation.
class _SwipeableCaseCard extends StatefulWidget {
  const _SwipeableCaseCard({
    super.key,
    required this.pkg,
    required this.engine,
    required this.use24HourClock,
    required this.swipeRightAction,
    required this.swipeLeftAction,
    required this.onTriggerAction,
  });

  final CasePackage pkg;
  final StrokeDecisionEngine engine;
  final bool use24HourClock;
  final SwipeCaseAction swipeRightAction;
  final SwipeCaseAction swipeLeftAction;
  final Future<void> Function(SwipeCaseAction action) onTriggerAction;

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
                  ? Theme.of(context).colorScheme.onPrimary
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

    return AnimatedContainer(
      duration: const Duration(milliseconds: 120),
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

    final card = _CaseSummaryCard(
      pkg: widget.pkg,
      engine: widget.engine,
      use24HourClock: widget.use24HourClock,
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
        setState(() {
          _progress = details.progress;
          _reached = details.reached;
          _activeDirection = details.direction;
        });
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
          widget.onTriggerAction(action);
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
    this.onUnarchive,
  });

  final CasePackage pkg;
  final StrokeDecisionEngine engine;
  final bool use24HourClock;
  final VoidCallback? onUnarchive;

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
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(14),
        side: BorderSide(
          color: pkg.isPinned
              ? palette.accent
              : (palette.isHighContrast ? palette.strongBorder : palette.border),
          width: pkg.isPinned ? 1.5 : palette.borderWidth,
        ),
      ),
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
                    icon: const Icon(Icons.unarchive_outlined, size: 16),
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
