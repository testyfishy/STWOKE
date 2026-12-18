import 'dart:async';
import 'dart:io';
import 'dart:math' as math;
import 'dart:ui' show DisplayFeature, DisplayFeatureState, DisplayFeatureType;

import 'package:flutter/foundation.dart' show kIsWeb;
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:intl/intl.dart' show DateFormat;
import 'package:material_ui/material_ui.dart';

import '../../app/theme/app_theme.dart';
import '../../core/media/local_plate_service.dart';
import '../../core/speech/bedside_tts_service.dart';
import '../../domain/models/case_package.dart';
import '../../domain/models/clinical_enums.dart';
import '../../domain/models/nihss_models.dart';
import '../../state/app_providers.dart';
import 'nihss_summary.dart';

class NihssTab extends ConsumerStatefulWidget {
  const NihssTab({
    super.key,
    required this.casePackage,
    this.onContinueToTree,
    this.compactHeaderForDualScreen = false,
  });

  final CasePackage casePackage;
  final VoidCallback? onContinueToTree;
  final bool compactHeaderForDualScreen;

  @override
  ConsumerState<NihssTab> createState() => _NihssTabState();
}

class _NihssTabState extends ConsumerState<NihssTab> {
  final ScrollController _scrollController = ScrollController();
  int _selectedExamIndex = 0;
  String? _selectedExamId;
  NihssBedsideLanguage _language = NihssBedsideLanguage.en;
  String? _activeSpokenPhrase;
  BedsideTtsService? _ttsService;
  StreamSubscription<void>? _ttsCompleteSub;

  int _resolveSafeExamIndex(List<NihssAssessment> history) {
    if (history.isEmpty) return 0;
    if (_selectedExamId != null) {
      final byId = history.indexWhere((e) => e.id == _selectedExamId);
      if (byId >= 0) return byId;
    }
    return _selectedExamIndex.clamp(0, history.length - 1);
  }

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    final nextTts = ref.read(bedsideTtsProvider);
    if (!identical(_ttsService, nextTts)) {
      _ttsCompleteSub?.cancel();
      _ttsService = nextTts;
      _ttsCompleteSub = nextTts.onSpeechComplete.listen((_) {
        if (mounted && _activeSpokenPhrase != null) {
          setState(() => _activeSpokenPhrase = null);
        }
      });
    }
  }

  @override
  void dispose() {
    _ttsCompleteSub?.cancel();
    _ttsService?.stop();
    _scrollController.dispose();
    super.dispose();
  }

  @override
  void didUpdateWidget(covariant NihssTab oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (oldWidget.casePackage.id != widget.casePackage.id) {
      _selectedExamIndex = 0;
      _selectedExamId = widget.casePackage.nihssHistory.isNotEmpty
          ? widget.casePackage.nihssHistory.first.id
          : null;
      _activeSpokenPhrase = null;
      unawaited(_ttsService?.stop());
      if (_scrollController.hasClients) {
        _scrollController.jumpTo(0);
      }
      return;
    }
    final history = widget.casePackage.nihssHistory;
    if (history.isEmpty) {
      _selectedExamIndex = 0;
      _selectedExamId = null;
    } else {
      final resolved = _resolveSafeExamIndex(history);
      _selectedExamIndex = resolved;
      _selectedExamId = history[resolved].id;
    }
  }

  Future<void> _setLanguage(NihssBedsideLanguage language) async {
    if (_language == language) return;
    await ref.read(bedsideTtsProvider).stop();
    if (!mounted) return;
    setState(() {
      _language = language;
      _activeSpokenPhrase = null;
    });
  }

  Future<void> _speakBedsidePrompt(String text) async {
    setState(() => _activeSpokenPhrase = text);
    await ref.read(bedsideTtsProvider).speak(
          text,
          localeCandidates: _language.ttsLocaleCandidates,
        );
  }

  Future<void> _stopSpeech() async {
    await ref.read(bedsideTtsProvider).stop();
    if (!mounted) return;
    setState(() => _activeSpokenPhrase = null);
  }

  Future<void> _setItemScore(
    NihssAssessment exam,
    String code,
    int? score, {
    bool untestable = false,
  }) async {
    final freshPkg =
        ref.read(caseByIdProvider(widget.casePackage.id)) ?? widget.casePackage;
    final history = List<NihssAssessment>.from(freshPkg.nihssHistory);
    if (history.isEmpty) return;

    final byId = history.indexWhere((e) => e.id == exam.id);
    final safeIdx =
        byId >= 0 ? byId : _selectedExamIndex.clamp(0, history.length - 1);
    final targetExam = history[safeIdx];

    final nextScores = Map<String, int>.from(targetExam.scores);
    final nextUntestable = Set<String>.from(targetExam.untestableItems);

    if (untestable) {
      nextScores[code] = 0;
      nextUntestable.add(code);
    } else if (score != null) {
      nextScores[code] = score;
      nextUntestable.remove(code);
    }

    history[safeIdx] = targetExam.copyWith(
      scores: nextScores,
      untestableItems: nextUntestable,
    );

    await ref.read(casesProvider.notifier).updateCase(
          freshPkg.copyWith(nihssHistory: history),
        );
  }

  Future<void> _copyPreviousExamScores(
    NihssAssessment current,
    NihssAssessment previous,
  ) async {
    final freshPkg =
        ref.read(caseByIdProvider(widget.casePackage.id)) ?? widget.casePackage;
    final history = List<NihssAssessment>.from(freshPkg.nihssHistory);
    if (history.isEmpty) return;

    final byId = history.indexWhere((e) => e.id == current.id);
    final safeIdx =
        byId >= 0 ? byId : _selectedExamIndex.clamp(0, history.length - 1);
    history[safeIdx] = history[safeIdx].copyWith(
      scores: Map<String, int>.from(previous.scores),
      untestableItems: Set<String>.from(previous.untestableItems),
    );
    await ref.read(casesProvider.notifier).updateCase(
          freshPkg.copyWith(nihssHistory: history),
        );
  }

  Future<void> _resetCurrentExam(NihssAssessment current) async {
    final freshPkg =
        ref.read(caseByIdProvider(widget.casePackage.id)) ?? widget.casePackage;
    final history = List<NihssAssessment>.from(freshPkg.nihssHistory);
    if (history.isEmpty) return;

    final byId = history.indexWhere((e) => e.id == current.id);
    final safeIdx =
        byId >= 0 ? byId : _selectedExamIndex.clamp(0, history.length - 1);
    history[safeIdx] = history[safeIdx].copyWith(
      scores: const {},
      untestableItems: const {},
    );
    await ref.read(casesProvider.notifier).updateCase(
          freshPkg.copyWith(nihssHistory: history),
        );
  }

  Future<void> _setDisablingDeficit(bool disabling) async {
    final freshPkg =
        ref.read(caseByIdProvider(widget.casePackage.id)) ?? widget.casePackage;
    await ref.read(casesProvider.notifier).updateCase(
          freshPkg.copyWith(
            decisionState:
                freshPkg.decisionState.copyWith(disablingDeficit: disabling),
          ),
        );
  }

  Future<void> _toggleClinicalLandmark(ClinicalLandmark landmark) async {
    final freshPkg =
        ref.read(caseByIdProvider(widget.casePackage.id)) ?? widget.casePackage;
    final ds = freshPkg.decisionState;
    final next = Set<ClinicalLandmark>.from(ds.selectedLandmarks);
    if (next.contains(landmark)) {
      next.remove(landmark);
    } else {
      next.add(landmark);
    }
    await ref.read(casesProvider.notifier).updateCase(
          freshPkg.copyWith(
            decisionState: ds.copyWith(selectedLandmarks: next),
          ),
        );
  }

  Future<void> _promptAddSerialExam() async {
    final targetCaseId = widget.casePackage.id;
    const presets = [
      'Pre-IVT',
      'Post-IVT',
      'Post-EVT',
      'Exam Change',
      '24h Follow-Up',
      'Discharge',
    ];
    final chosen = await showModalBottomSheet<String>(
      context: context,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(18)),
      ),
      builder: (ctx) {
        final palette = ClinicalPalette.of(ctx);
        return SafeArea(
          child: Padding(
            padding: const EdgeInsets.all(20),
            child: Column(
              mainAxisSize: MainAxisSize.min,
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                Text(
                  'Add Serial NIHSS Assessment',
                  style: Theme.of(ctx)
                      .textTheme
                      .titleMedium
                      ?.copyWith(fontWeight: FontWeight.w700),
                ),
                const SizedBox(height: 6),
                Text(
                  'Track serial score progression & item-by-item delta inside this Case Package.',
                  style: Theme.of(ctx)
                      .textTheme
                      .bodySmall
                      ?.copyWith(color: palette.mutedText),
                ),
                const SizedBox(height: 14),
                Wrap(
                  spacing: 8,
                  runSpacing: 8,
                  children: [
                    for (final label in presets)
                      ActionChip(
                        materialTapTargetSize: MaterialTapTargetSize.padded,
                        padding: const EdgeInsets.symmetric(
                          horizontal: 10,
                          vertical: 8,
                        ),
                        label: Text(label),
                        onPressed: () => Navigator.pop(ctx, label),
                      ),
                  ],
                ),
              ],
            ),
          ),
        );
      },
    );

    if (!mounted || chosen == null) return;
    final created = await ref
        .read(casesProvider.notifier)
        .addSerialNihss(targetCaseId, chosen);
    if (!mounted || created == null || widget.casePackage.id != targetCaseId) {
      return;
    }
    final updatedPkg = ref.read(caseByIdProvider(targetCaseId)) ?? widget.casePackage;
    final updatedHistory = updatedPkg.nihssHistory;
    if (updatedHistory.isEmpty) return;
    final byId = updatedHistory.indexWhere((e) => e.id == created.id);
    setState(() {
      _selectedExamId = created.id;
      _selectedExamIndex =
          byId >= 0 ? byId : (updatedHistory.length - 1).clamp(0, updatedHistory.length - 1);
    });
  }

  static Rect? _findVerticalHinge(BuildContext context, Size size) {
    final features = MediaQuery.displayFeaturesOf(context);
    for (final DisplayFeature f in features) {
      final isFoldOrHinge =
          f.type == DisplayFeatureType.hinge || f.type == DisplayFeatureType.fold;
      if (!isFoldOrHinge) continue;
      final b = f.bounds;
      final spansVertically =
          b.height >= size.height * 0.80 && b.left > 0 && b.right < size.width;
      if (spansVertically &&
          (f.type == DisplayFeatureType.hinge ||
              f.state == DisplayFeatureState.postureHalfOpened ||
              f.state == DisplayFeatureState.postureFlat)) {
        return b;
      }
    }
    return null;
  }

  void _showBedsideStimuliSheet({int initialTabIndex = 0}) {
    final size = MediaQuery.sizeOf(context);
    final verticalHinge = _findVerticalHinge(context, size);
    final useDualScreenDialog = size.width >= 640 || verticalHinge != null;

    if (useDualScreenDialog) {
      // Push a translucent `PageRouteBuilder` on the root navigator (rather
      // than `showDialog` / `showGeneralDialog`, which wrap routes in
      // `DisplayFeatureSubScreen` and trap them on a single screen half) so
      // `_BedsideStimuliSheet` intentionally spans BOTH halves of a Dual-Screen
      // or Foldable display: Examiner pane left, physical hinge gap center,
      // Patient Plate pane (+ 180° flip) right.
      Navigator.of(context, rootNavigator: true).push<void>(
        PageRouteBuilder<void>(
          opaque: false,
          barrierDismissible: true,
          barrierLabel:
              MaterialLocalizations.of(context).modalBarrierDismissLabel,
          barrierColor: Colors.black54,
          transitionDuration: const Duration(milliseconds: 180),
          reverseTransitionDuration: const Duration(milliseconds: 140),
          pageBuilder: (ctx, animation, secondaryAnimation) => SafeArea(
            child: Padding(
              padding: const EdgeInsets.all(16),
              child: Material(
                color: ClinicalPalette.of(ctx).surface,
                elevation: ClinicalPalette.of(ctx).isHighContrast ? 0 : 8,
                shape: RoundedRectangleBorder(
                  borderRadius: BorderRadius.circular(20),
                  side: BorderSide(
                    color: ClinicalPalette.of(ctx).isHighContrast
                        ? ClinicalPalette.of(ctx).strongBorder
                        : ClinicalPalette.of(ctx).border,
                    width: ClinicalPalette.of(ctx).borderWidth,
                  ),
                ),
                clipBehavior: Clip.antiAlias,
                child: _BedsideStimuliSheet(
                  initialTabIndex: initialTabIndex,
                  initialLanguage: _language,
                  isDualScreenDialog: true,
                  onLanguageChanged: (lang) {
                    if (mounted) {
                      setState(() {
                        _language = lang;
                        _activeSpokenPhrase = null;
                      });
                    }
                  },
                ),
              ),
            ),
          ),
        ),
      );
      return;
    }

    showModalBottomSheet<void>(
      context: context,
      isScrollControlled: true,
      useSafeArea: true,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(20)),
      ),
      builder: (ctx) => _BedsideStimuliSheet(
        initialTabIndex: initialTabIndex,
        initialLanguage: _language,
        onLanguageChanged: (lang) {
          if (mounted) {
            setState(() {
              _language = lang;
              _activeSpokenPhrase = null;
            });
          }
        },
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final pkg = widget.casePackage;
    final history = pkg.nihssHistory;
    final isPediatric = pkg.pathwayMode == PathwayMode.pediatric;
    final use24h = ref.watch(privacySettingsProvider).use24HourClock;
    final palette = ClinicalPalette.of(context);
    final modeColor = isPediatric ? palette.pediatric : palette.accent;
    final modeSurface = isPediatric ? palette.pediatricSurface : palette.accentSurface;
    final isMultilingualActive = _language != NihssBedsideLanguage.en;

    if (history.isEmpty) {
      return Center(
        child: FilledButton.icon(
          onPressed: _promptAddSerialExam,
          icon: const Icon(Icons.add),
          label: const Text('Start Baseline NIHSS'),
        ),
      );
    }

    final safeIdx = _resolveSafeExamIndex(history);
    final exam = history[safeIdx];
    final baseline = history.first;
    final diff = safeIdx > 0 ? exam.diffAgainst(baseline) : null;
    final previousExam = safeIdx > 0 ? history[safeIdx - 1] : null;
    final isLatestExam = safeIdx == history.length - 1;

    return Column(
      children: [
        // Compact Pinned Score Summary + Stimuli + Language Bar (prevents viewport starvation at 1.3x scale)
        Container(
          width: double.infinity,
          padding: const EdgeInsets.fromLTRB(12, 8, 8, 8),
          decoration: BoxDecoration(
            color: palette.surface,
            border: Border(
              bottom: BorderSide(
                color: palette.isHighContrast ? palette.strongBorder : palette.border,
                width: palette.borderWidth,
              ),
            ),
          ),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              // Lean single pinned row: Score + Deficit Summary + Stimuli + Language + Menu
              Row(
                crossAxisAlignment: CrossAxisAlignment.center,
                children: [
                  Container(
                    padding: const EdgeInsets.symmetric(horizontal: 9, vertical: 5),
                    decoration: BoxDecoration(
                      color: modeSurface,
                      borderRadius: BorderRadius.circular(10),
                      border: Border.all(
                        color: palette.isHighContrast
                            ? palette.strongBorder
                            : modeColor.withValues(alpha: 0.55),
                        width: palette.borderWidth,
                      ),
                    ),
                    child: Row(
                      mainAxisSize: MainAxisSize.min,
                      crossAxisAlignment: CrossAxisAlignment.baseline,
                      textBaseline: TextBaseline.alphabetic,
                      children: [
                        Text(
                          isPediatric ? 'Ped ' : 'NIHSS ',
                          style: TextStyle(
                            fontSize: 11,
                            fontWeight: FontWeight.w700,
                            color: modeColor,
                          ),
                        ),
                        Text(
                          '${exam.totalScore}',
                          style: TextStyle(
                            fontSize: 20,
                            fontWeight: FontWeight.w900,
                            color: modeColor,
                          ),
                        ),
                      ],
                    ),
                  ),
                  const SizedBox(width: 8),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        Row(
                          children: [
                            Expanded(
                              child: Text(
                                summarizeNihssDeficits(exam),
                                key: const Key('nihss_deficit_summary'),
                                maxLines: 1,
                                overflow: TextOverflow.ellipsis,
                                style: TextStyle(
                                  fontWeight: FontWeight.w700,
                                  fontSize: 13,
                                  color: palette.onSurface,
                                ),
                              ),
                            ),
                            if (diff != null) ...[
                              const SizedBox(width: 4),
                              _DeltaBadge(delta: diff.totalDelta),
                            ],
                          ],
                        ),
                        const SizedBox(height: 1),
                        Text(
                          '${exam.completedItemCount}/${kNihssItems.length} scored · ${_formatExamStamp(exam, use24h)}',
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                          style: Theme.of(context)
                              .textTheme
                              .bodySmall
                              ?.copyWith(color: palette.mutedText),
                        ),
                      ],
                    ),
                  ),
                  const SizedBox(width: 4),
                  IconButton(
                    tooltip: 'Bedside Stimuli (March 2025 NINDS)',
                    constraints: const BoxConstraints(minWidth: 44, minHeight: 44),
                    icon: Icon(Icons.photo_library_outlined, color: palette.accent),
                    onPressed: () => _showBedsideStimuliSheet(initialTabIndex: 0),
                  ),
                  _LanguageSelector(
                    language: _language,
                    onChanged: _setLanguage,
                    keyPrefix: 'nihss_lang',
                  ),
                  PopupMenuButton<String>(
                    padding: EdgeInsets.zero,
                    constraints: const BoxConstraints(minWidth: 44, minHeight: 44),
                    onSelected: (action) {
                      if (action == 'copy_prev' && previousExam != null) {
                        _copyPreviousExamScores(exam, previousExam);
                      } else if (action == 'reset') {
                        _resetCurrentExam(exam);
                      }
                    },
                    itemBuilder: (_) => [
                      if (previousExam != null)
                        PopupMenuItem(
                          value: 'copy_prev',
                          child: Text('Copy from ${previousExam.stageLabel}'),
                        ),
                      const PopupMenuItem(
                        value: 'reset',
                        child: Text('Clear this exam'),
                      ),
                    ],
                  ),
                ],
              ),
              if (isMultilingualActive) ...[
                const SizedBox(height: 6),
                Container(
                  width: double.infinity,
                  padding: const EdgeInsets.fromLTRB(10, 4, 4, 4),
                  decoration: BoxDecoration(
                    color: palette.accentSurface,
                    borderRadius: BorderRadius.circular(8),
                    border: Border.all(
                      color: palette.isHighContrast
                          ? palette.strongBorder
                          : palette.accent.withValues(alpha: 0.45),
                      width: palette.borderWidth,
                    ),
                  ),
                  child: Row(
                    crossAxisAlignment: CrossAxisAlignment.center,
                    children: [
                      Icon(
                        Icons.record_voice_over_outlined,
                        size: 16,
                        color: palette.accent,
                      ),
                      const SizedBox(width: 8),
                      Expanded(
                        child: Text(
                          '${_language.bannerName} bedside command aid (offline on-device voice) — speaks commands only; does not replace a qualified medical interpreter.',
                          maxLines: 2,
                          overflow: TextOverflow.ellipsis,
                          style: Theme.of(context).textTheme.labelSmall?.copyWith(
                                color: palette.onSurface,
                                fontWeight: FontWeight.w600,
                                height: 1.2,
                              ),
                        ),
                      ),
                      IconButton(
                        key: const Key('nihss_tts_stop_button'),
                        tooltip: 'Stop voice',
                        constraints: const BoxConstraints(
                          minWidth: 44,
                          minHeight: 44,
                        ),
                        onPressed: _stopSpeech,
                        icon: Icon(
                          Icons.stop_circle_outlined,
                          size: 20,
                          color: _activeSpokenPhrase != null
                              ? palette.accent
                              : palette.mutedText,
                        ),
                      ),
                    ],
                  ),
                ),
              ],
            ],
          ),
        ),

        // Rapid 1-tap NIHSS item list + scrollable Serial Exams strip + unified 2026 AHA Table 4 BATHE footer
        Expanded(
          child: ListView.separated(
            key: const Key('nihss_items_list'),
            controller: _scrollController,
            padding: const EdgeInsets.fromLTRB(12, 10, 12, 32),
            itemCount: kNihssItems.length + 2,
            separatorBuilder: (_, _) => const SizedBox(height: 10),
            itemBuilder: (context, index) {
              if (index == 0) {
                // Scrollable Serial Exams bar, delta summary, and PedNIHSS validity banner
                return Column(
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [
                    SingleChildScrollView(
                      scrollDirection: Axis.horizontal,
                      child: Row(
                        children: [
                          for (var i = 0; i < history.length; i++) ...[
                            ChoiceChip(
                              materialTapTargetSize: MaterialTapTargetSize.padded,
                              padding: const EdgeInsets.symmetric(
                                horizontal: 10,
                                vertical: 8,
                              ),
                              selected: i == safeIdx,
                              label: Text(
                                '${history[i].stageLabel}: ${history[i].totalScore}',
                                style: TextStyle(
                                  fontWeight: i == safeIdx
                                      ? FontWeight.w700
                                      : FontWeight.w500,
                                ),
                              ),
                              onSelected: (_) => setState(() {
                                _selectedExamIndex = i;
                                _selectedExamId = history[i].id;
                              }),
                            ),
                            const SizedBox(width: 8),
                          ],
                          ActionChip(
                            key: const Key('nihss_add_serial_button'),
                            materialTapTargetSize: MaterialTapTargetSize.padded,
                            padding: const EdgeInsets.symmetric(
                              horizontal: 10,
                              vertical: 8,
                            ),
                            avatar: const Icon(Icons.add, size: 16),
                            label: const Text('Serial'),
                            onPressed: _promptAddSerialExam,
                          ),
                        ],
                      ),
                    ),
                    if (isPediatric) ...[
                      const SizedBox(height: 8),
                      Container(
                        key: const Key('pednihss_validity_banner'),
                        padding: const EdgeInsets.symmetric(
                          horizontal: 10,
                          vertical: 7,
                        ),
                        decoration: BoxDecoration(
                          color: palette.pediatricSurface,
                          borderRadius: BorderRadius.circular(10),
                          border: Border.all(
                            color: palette.isHighContrast
                                ? palette.pediatric
                                : palette.pediatric.withValues(alpha: 0.45),
                            width: palette.borderWidth,
                          ),
                        ),
                        child: Text(
                          'PedNIHSS (Ichord et al.) — Validated ages 2–18 y (limited <2 y); skip reading sentences without penalty in pre-literate children (2–5 y).',
                          style: Theme.of(context).textTheme.bodySmall?.copyWith(
                                color: palette.onSurface,
                                fontWeight: FontWeight.w600,
                                height: 1.3,
                              ),
                        ),
                      ),
                    ],
                    if (diff != null && diff.itemDeltas.isNotEmpty) ...[
                      const SizedBox(height: 6),
                      Text(
                        'Changed vs ${baseline.stageLabel}: ${diff.itemDeltas.entries.map((e) => '${e.key} (${e.value > 0 ? '+${e.value}' : '${e.value}'})').join(', ')}',
                        style: Theme.of(context).textTheme.bodySmall?.copyWith(
                              color: diff.totalDelta <= 0
                                  ? palette.clear
                                  : palette.caution,
                              fontWeight: FontWeight.w600,
                            ),
                      ),
                    ],
                  ],
                );
              }

              if (index == kNihssItems.length + 1) {
                return _BatheDisablingAssessmentSection(
                  totalScore: exam.totalScore,
                  completedItemCount: exam.completedItemCount,
                  isExamComplete: exam.isComplete,
                  isLatestExam: isLatestExam,
                  examStageLabel: exam.stageLabel,
                  isPediatric: isPediatric,
                  decisionState: pkg.decisionState,
                  onSelectDisabling: _setDisablingDeficit,
                  onToggleLandmark: _toggleClinicalLandmark,
                  onContinueToTree: widget.onContinueToTree,
                );
              }

              final item = kNihssItems[index - 1];
              final selectedScore = exam.scores[item.code];
              final isUntestable = exam.untestableItems.contains(item.code);
              final itemDelta = diff?.itemDeltas[item.code];

              VoidCallback? onOpenStimuli;
              String? stimuliButtonLabel;
              if (item.code == '9') {
                onOpenStimuli = () => _showBedsideStimuliSheet(initialTabIndex: 0);
                stimuliButtonLabel = isMultilingualActive
                    ? 'Language Plates (${_language.code})'
                    : 'Language Plates';
              } else if (item.code == '10') {
                onOpenStimuli = () => _showBedsideStimuliSheet(initialTabIndex: 3);
                stimuliButtonLabel = isMultilingualActive
                    ? 'Word List (${_language.code})'
                    : 'Word List';
              }

              return _NihssItemCard(
                item: item,
                isPediatric: isPediatric,
                language: _language,
                activeSpokenPhrase: _activeSpokenPhrase,
                onSpeakPrompt: _speakBedsidePrompt,
                selectedScore: selectedScore,
                isUntestable: isUntestable,
                deltaFromBaseline: itemDelta,
                onSelectScore: (s) => _setItemScore(exam, item.code, s),
                onSelectUntestable: () => _setItemScore(exam, item.code, 0, untestable: true),
                onOpenStimuli: onOpenStimuli,
                stimuliButtonLabel: stimuliButtonLabel,
              );
            },
          ),
        ),
      ],
    );
  }

  String _formatExamStamp(NihssAssessment exam, bool use24h) {
    if (exam.recordedAt != null) {
      return use24h
          ? DateFormat('HH:mm').format(exam.recordedAt!)
          : DateFormat('h:mm a').format(exam.recordedAt!);
    }
    return 'T+${exam.relativeMinutesFromStart}m';
  }
}

class _LanguageSelector extends StatelessWidget {
  const _LanguageSelector({
    required this.language,
    required this.onChanged,
    this.keyPrefix = 'nihss_lang',
  });

  final NihssBedsideLanguage language;
  final ValueChanged<NihssBedsideLanguage> onChanged;
  final String keyPrefix;

  @override
  Widget build(BuildContext context) {
    final palette = ClinicalPalette.of(context);
    final isNonEnglish = language != NihssBedsideLanguage.en;
    final foreground = isNonEnglish
        ? Theme.of(context).colorScheme.onPrimary
        : palette.onSurface;

    return PopupMenuButton<NihssBedsideLanguage>(
      key: Key('${keyPrefix}_selector'),
      tooltip: 'Bedside prompt language (${language.englishName})',
      initialValue: language,
      onSelected: onChanged,
      itemBuilder: (ctx) {
        final itemPalette = ClinicalPalette.of(ctx);
        return [
          for (final lang in NihssBedsideLanguage.values)
            PopupMenuItem<NihssBedsideLanguage>(
              key: Key('${keyPrefix}_${lang.name}'),
              value: lang,
              child: Row(
                children: [
                  Container(
                    width: 30,
                    padding: const EdgeInsets.symmetric(vertical: 2),
                    alignment: Alignment.center,
                    decoration: BoxDecoration(
                      color: lang == language
                          ? itemPalette.accent
                          : itemPalette.accentSurface,
                      borderRadius: BorderRadius.circular(5),
                    ),
                    child: Text(
                      lang.code,
                      style: TextStyle(
                        fontSize: 10.5,
                        fontWeight: FontWeight.w800,
                        color: lang == language
                            ? Theme.of(ctx).colorScheme.onPrimary
                            : itemPalette.accent,
                      ),
                    ),
                  ),
                  const SizedBox(width: 10),
                  Expanded(
                    child: Text(
                      lang.menuLabel,
                      style: TextStyle(
                        fontWeight: lang == language ? FontWeight.w700 : FontWeight.w500,
                      ),
                    ),
                  ),
                  if (lang == language) ...[
                    const SizedBox(width: 8),
                    Icon(
                      Icons.check_rounded,
                      size: 16,
                      color: itemPalette.accent,
                    ),
                  ],
                ],
              ),
            ),
        ];
      },
      child: Container(
        constraints: const BoxConstraints(minHeight: 44, minWidth: 48),
        padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 8),
        alignment: Alignment.center,
        decoration: BoxDecoration(
          color: isNonEnglish ? palette.accent : palette.surface,
          borderRadius: BorderRadius.circular(10),
          border: Border.all(
            color: isNonEnglish
                ? palette.accent
                : (palette.isHighContrast ? palette.strongBorder : palette.border),
            width: palette.borderWidth,
          ),
        ),
        child: Row(
          mainAxisSize: MainAxisSize.min,
          children: [
            Icon(
              Icons.translate_rounded,
              size: 16,
              color: isNonEnglish ? foreground : palette.accent,
            ),
            const SizedBox(width: 4),
            Text(
              language.code,
              style: TextStyle(
                fontSize: 12,
                fontWeight: FontWeight.w800,
                color: foreground,
              ),
            ),
            Icon(
              Icons.arrow_drop_down_rounded,
              size: 18,
              color: foreground,
            ),
          ],
        ),
      ),
    );
  }
}

class _DeltaBadge extends StatelessWidget {
  const _DeltaBadge({required this.delta});

  final int delta;

  @override
  Widget build(BuildContext context) {
    final palette = ClinicalPalette.of(context);
    final Color color;
    final Color surface;
    if (delta < 0) {
      color = palette.clear;
      surface = palette.clearSurface;
    } else if (delta > 0) {
      color = palette.critical;
      surface = palette.criticalSurface;
    } else {
      color = palette.mutedText;
      surface = palette.surface;
    }
    final text = delta > 0 ? '+$delta' : '$delta';
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 2),
      decoration: BoxDecoration(
        color: surface,
        borderRadius: BorderRadius.circular(6),
        border: Border.all(
          color: palette.isHighContrast ? color : color.withValues(alpha: 0.45),
          width: palette.isHighContrast ? 1.5 : 1.0,
        ),
      ),
      child: Text(
        'Δ $text',
        style: TextStyle(fontSize: 11, fontWeight: FontWeight.w800, color: color),
      ),
    );
  }
}

class _NihssItemCard extends StatelessWidget {
  const _NihssItemCard({
    required this.item,
    required this.isPediatric,
    required this.language,
    required this.activeSpokenPhrase,
    required this.onSpeakPrompt,
    required this.selectedScore,
    required this.isUntestable,
    required this.deltaFromBaseline,
    required this.onSelectScore,
    required this.onSelectUntestable,
    this.onOpenStimuli,
    this.stimuliButtonLabel,
  });

  final NihssItemDefinition item;
  final bool isPediatric;
  final NihssBedsideLanguage language;
  final String? activeSpokenPhrase;
  final ValueChanged<String> onSpeakPrompt;
  final int? selectedScore;
  final bool isUntestable;
  final int? deltaFromBaseline;
  final ValueChanged<int> onSelectScore;
  final VoidCallback onSelectUntestable;
  final VoidCallback? onOpenStimuli;
  final String? stimuliButtonLabel;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final palette = ClinicalPalette.of(context);
    final modeColor = isPediatric ? palette.pediatric : palette.accent;
    final modeSurface = isPediatric ? palette.pediatricSurface : palette.accentSurface;
    final isScored = selectedScore != null || isUntestable;
    final activeOption = selectedScore != null && !isUntestable
        ? item.options.firstWhere(
            (o) => o.score == selectedScore,
            orElse: () => item.options.first,
          )
        : null;
    final prompts = language == NihssBedsideLanguage.en
        ? const <NihssBedsidePrompt>[]
        : item.promptsFor(language);

    final allPillButtons = <Widget>[
      for (final opt in item.options)
        _ScorePillButton(
          label: '${opt.score}',
          subLabel: opt.shortLabel,
          selected: !isUntestable && selectedScore == opt.score,
          highlightWarning: opt.score >= 2,
          onTap: () => onSelectScore(opt.score),
        ),
      if (item.allowUntestable)
        _ScorePillButton(
          label: 'UN',
          subLabel: '0',
          selected: isUntestable,
          highlightWarning: false,
          onTap: onSelectUntestable,
        ),
    ];

    return Card(
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(14),
        side: BorderSide(
          color: isScored
              ? (palette.isHighContrast ? modeColor : modeColor.withValues(alpha: 0.55))
              : (palette.isHighContrast ? palette.strongBorder : palette.border),
          width: isScored ? (palette.isHighContrast ? 2.2 : 1.4) : palette.borderWidth,
        ),
      ),
      child: Padding(
        padding: const EdgeInsets.all(12),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              crossAxisAlignment: CrossAxisAlignment.center,
              children: [
                Container(
                  padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 3),
                  decoration: BoxDecoration(
                    color: modeSurface,
                    borderRadius: BorderRadius.circular(6),
                    border: palette.isHighContrast
                        ? Border.all(color: modeColor, width: 1.4)
                        : null,
                  ),
                  child: Text(
                    item.code,
                    style: TextStyle(
                      fontWeight: FontWeight.w800,
                      fontSize: 12,
                      color: modeColor,
                    ),
                  ),
                ),
                const SizedBox(width: 8),
                Expanded(
                  child: Text(
                    item.title,
                    style: theme.textTheme.titleSmall?.copyWith(
                      fontWeight: FontWeight.w700,
                      color: palette.onSurface,
                    ),
                  ),
                ),
                if (deltaFromBaseline != null) ...[
                  const SizedBox(width: 6),
                  _DeltaBadge(delta: deltaFromBaseline!),
                ],
              ],
            ),
            const SizedBox(height: 5),
            Text(
              item.cueFor(isPediatric: isPediatric),
              style: theme.textTheme.bodySmall?.copyWith(
                color: palette.mutedText,
                height: 1.3,
              ),
            ),
            if (prompts.isNotEmpty) ...[
              const SizedBox(height: 8),
              Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  for (var i = 0; i < prompts.length; i++) ...[
                    _BedsidePromptChip(
                      prompt: prompts[i],
                      language: language,
                      isActive: activeSpokenPhrase == prompts[i].text,
                      onSpeak: () => onSpeakPrompt(prompts[i].text),
                    ),
                    if (i < prompts.length - 1) const SizedBox(height: 6),
                  ],
                ],
              ),
            ],
            if (onOpenStimuli != null && stimuliButtonLabel != null) ...[
              const SizedBox(height: 8),
              Wrap(
                children: [
                  OutlinedButton.icon(
                    onPressed: onOpenStimuli,
                    style: OutlinedButton.styleFrom(
                      foregroundColor: palette.accent,
                      minimumSize: const Size(0, 44),
                      tapTargetSize: MaterialTapTargetSize.padded,
                      padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 10),
                      side: BorderSide(
                        color: palette.isHighContrast
                            ? palette.strongBorder
                            : palette.accent.withValues(alpha: 0.55),
                        width: palette.borderWidth,
                      ),
                    ),
                    icon: const Icon(Icons.photo_library_outlined, size: 16),
                    label: Text(
                      'Open $stimuliButtonLabel',
                      style: const TextStyle(fontSize: 12.5, fontWeight: FontWeight.w700),
                    ),
                  ),
                ],
              ),
            ],
            const SizedBox(height: 10),
            // Responsive 1-tap score pills (wraps cleanly into 2 balanced rows if needed at 1.3x scale)
            LayoutBuilder(
              builder: (context, constraints) {
                final textScale = MediaQuery.textScalerOf(context).scale(1.0);
                final count = allPillButtons.length;
                final minPillWidth = textScale > 1.12 ? 76.0 : 64.0;
                final needsTwoRows = count >= 5 && (constraints.maxWidth / count) < minPillWidth;

                if (!needsTwoRows) {
                  return _PillRow(buttons: allPillButtons);
                }

                final splitIndex = (count + 1) ~/ 2;
                return Column(
                  children: [
                    _PillRow(buttons: allPillButtons.sublist(0, splitIndex)),
                    const SizedBox(height: 6),
                    _PillRow(buttons: allPillButtons.sublist(splitIndex)),
                  ],
                );
              },
            ),
            if (activeOption != null) ...[
              const SizedBox(height: 8),
              Text(
                'Selected (${activeOption.score}): ${activeOption.descriptionFor(isPediatric: isPediatric)}',
                style: theme.textTheme.bodySmall?.copyWith(
                  color: modeColor,
                  fontWeight: FontWeight.w600,
                ),
              ),
            ] else if (isUntestable) ...[
              const SizedBox(height: 8),
              Text(
                'Marked Untestable (amputation / joint fusion / intubated) — adds 0 to total.',
                style: theme.textTheme.bodySmall?.copyWith(
                  color: palette.caution,
                  fontWeight: FontWeight.w600,
                ),
              ),
            ],
          ],
        ),
      ),
    );
  }
}

class _PillRow extends StatelessWidget {
  const _PillRow({required this.buttons});

  final List<Widget> buttons;

  @override
  Widget build(BuildContext context) {
    return Row(
      children: [
        for (var i = 0; i < buttons.length; i++) ...[
          Expanded(child: buttons[i]),
          if (i < buttons.length - 1) const SizedBox(width: 6),
        ],
      ],
    );
  }
}

class _ScorePillButton extends StatelessWidget {
  const _ScorePillButton({
    required this.label,
    required this.subLabel,
    required this.selected,
    required this.highlightWarning,
    required this.onTap,
  });

  final String label;
  final String subLabel;
  final bool selected;
  final bool highlightWarning;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final palette = ClinicalPalette.of(context);
    final activeColor = highlightWarning ? palette.caution : palette.accent;
    final activeSurface = highlightWarning ? palette.cautionSurface : palette.accentSurface;
    return InkWell(
      onTap: onTap,
      borderRadius: BorderRadius.circular(10),
      child: AnimatedContainer(
        duration: const Duration(milliseconds: 120),
        constraints: const BoxConstraints(minHeight: 48),
        padding: const EdgeInsets.symmetric(vertical: 8, horizontal: 4),
        alignment: Alignment.center,
        decoration: BoxDecoration(
          color: selected ? activeSurface : palette.surface,
          borderRadius: BorderRadius.circular(10),
          border: Border.all(
            color: selected
                ? activeColor
                : (palette.isHighContrast ? palette.strongBorder : palette.border),
            width: selected ? (palette.isHighContrast ? 2.4 : 1.8) : palette.borderWidth,
          ),
        ),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            FittedBox(
              fit: BoxFit.scaleDown,
              child: Text(
                label,
                maxLines: 1,
                style: TextStyle(
                  fontSize: 16,
                  fontWeight: FontWeight.w800,
                  color: selected ? activeColor : palette.onSurface,
                ),
              ),
            ),
            const SizedBox(height: 2),
            Text(
              subLabel,
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
              textAlign: TextAlign.center,
              style: TextStyle(
                fontSize: 11,
                fontWeight: selected ? FontWeight.w700 : FontWeight.w500,
                color: selected ? activeColor : palette.mutedText,
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _BedsidePromptChip extends StatelessWidget {
  const _BedsidePromptChip({
    required this.prompt,
    required this.language,
    required this.isActive,
    required this.onSpeak,
  });

  final NihssBedsidePrompt prompt;
  final NihssBedsideLanguage language;
  final bool isActive;
  final VoidCallback onSpeak;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final palette = ClinicalPalette.of(context);
    final textDir = language.isRtl ? TextDirection.rtl : TextDirection.ltr;

    return Material(
      color: Colors.transparent,
      child: InkWell(
        onTap: onSpeak,
        borderRadius: BorderRadius.circular(10),
        child: AnimatedContainer(
          duration: const Duration(milliseconds: 140),
          padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 7),
          decoration: BoxDecoration(
            color: isActive ? palette.accentSurface : palette.surface,
            borderRadius: BorderRadius.circular(10),
            border: Border.all(
              color: isActive
                  ? palette.accent
                  : (palette.isHighContrast
                      ? palette.strongBorder
                      : palette.accent.withValues(alpha: 0.35)),
              width: isActive ? (palette.isHighContrast ? 2.2 : 1.6) : palette.borderWidth,
            ),
          ),
          child: Row(
            crossAxisAlignment: CrossAxisAlignment.center,
            children: [
              Expanded(
                child: Directionality(
                  textDirection: textDir,
                  child: Text(
                    prompt.text,
                    textDirection: textDir,
                    textAlign: language.isRtl ? TextAlign.right : TextAlign.left,
                    style: theme.textTheme.bodySmall?.copyWith(
                      fontStyle: FontStyle.italic,
                      fontWeight: isActive ? FontWeight.w700 : FontWeight.w600,
                      color: palette.onSurface,
                      height: 1.3,
                    ),
                  ),
                ),
              ),
              const SizedBox(width: 8),
              Semantics(
                button: true,
                label: 'Speak ${language.englishName}: ${prompt.text}',
                child: Tooltip(
                  message: 'Speak: ${prompt.text}',
                  child: Container(
                    padding: const EdgeInsets.all(5),
                    decoration: BoxDecoration(
                      color: isActive ? palette.accent : palette.accentSurface,
                      borderRadius: BorderRadius.circular(8),
                    ),
                    child: Icon(
                      isActive ? Icons.graphic_eq_rounded : Icons.volume_up_rounded,
                      size: 16,
                      color: isActive
                          ? theme.colorScheme.onPrimary
                          : palette.accent,
                    ),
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

class _BedsideStimuliSheet extends ConsumerStatefulWidget {
  const _BedsideStimuliSheet({
    this.initialTabIndex = 0,
    this.initialLanguage = NihssBedsideLanguage.en,
    this.onLanguageChanged,
    this.isDualScreenDialog = false,
  });

  final int initialTabIndex;
  final NihssBedsideLanguage initialLanguage;
  final ValueChanged<NihssBedsideLanguage>? onLanguageChanged;
  final bool isDualScreenDialog;

  @override
  ConsumerState<_BedsideStimuliSheet> createState() =>
      _BedsideStimuliSheetState();
}

class _BedsideStimuliSheetState extends ConsumerState<_BedsideStimuliSheet> {
  late NihssBedsideLanguage _language;
  late int _selectedTabIndex;
  String? _activeSpokenText;
  bool _flipPatientPane = false;
  bool _patientFullScreen = false;
  String? _inlineNotice;

  BedsideTtsService? _ttsService;
  StreamSubscription<void>? _ttsCompleteSub;
  final TransformationController _dualTransformController =
      TransformationController();
  bool _dualIsZoomed = false;

  String? _checkedScenePath;
  int _checkedSceneRev = -1;
  bool _sceneCustomExists = false;

  String? _checkedNamingPath;
  int _checkedNamingRev = -1;
  bool _namingCustomExists = false;

  static const _plateSpecs = [
    (index: 0, label: 'Scene', subtitle: 'Item 9 · Action Scene'),
    (index: 1, label: 'Naming', subtitle: 'Item 9 · Object Naming'),
    (index: 2, label: 'Sentences', subtitle: 'Item 9 · Reading'),
    (index: 3, label: 'Words', subtitle: 'Item 10 · Dysarthria'),
  ];

  @override
  void initState() {
    super.initState();
    _language = widget.initialLanguage;
    _selectedTabIndex = widget.initialTabIndex.clamp(0, 3);
    _dualTransformController.addListener(_onDualTransformChanged);
  }

  void _onDualTransformChanged() {
    final zoomed = _dualTransformController.value.getMaxScaleOnAxis() > 1.05;
    if (zoomed != _dualIsZoomed && mounted) {
      setState(() => _dualIsZoomed = zoomed);
    }
  }

  void _resetDualZoom() {
    _dualTransformController.value = Matrix4.identity();
  }

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    final nextTts = ref.read(bedsideTtsProvider);
    if (!identical(_ttsService, nextTts)) {
      _ttsCompleteSub?.cancel();
      _ttsService = nextTts;
      _ttsCompleteSub = nextTts.onSpeechComplete.listen((_) {
        if (mounted && _activeSpokenText != null) {
          setState(() => _activeSpokenText = null);
        }
      });
    }
  }

  @override
  void dispose() {
    _ttsCompleteSub?.cancel();
    _ttsService?.stop();
    _dualTransformController
      ..removeListener(_onDualTransformChanged)
      ..dispose();
    super.dispose();
  }

  void _syncPlateExistence(
    String? scenePath,
    String? namingPath,
    LocalPlateService plateService,
  ) {
    final rev = plateService.cacheRevision;
    if (scenePath != _checkedScenePath || rev != _checkedSceneRev) {
      _checkedScenePath = scenePath;
      _checkedSceneRev = rev;
      _verifyPlateExists(
        path: scenePath,
        revision: rev,
        plateService: plateService,
        isScene: true,
      );
    }
    if (namingPath != _checkedNamingPath || rev != _checkedNamingRev) {
      _checkedNamingPath = namingPath;
      _checkedNamingRev = rev;
      _verifyPlateExists(
        path: namingPath,
        revision: rev,
        plateService: plateService,
        isScene: false,
      );
    }
  }

  Future<void> _verifyPlateExists({
    required String? path,
    required int revision,
    required LocalPlateService plateService,
    required bool isScene,
  }) async {
    final exists =
        !kIsWeb && path != null && path.trim().isNotEmpty
            ? await plateService.plateExists(path)
            : false;
    if (!mounted) return;
    if (isScene) {
      if (_checkedScenePath == path && _checkedSceneRev == revision) {
        if (_sceneCustomExists != exists) {
          setState(() => _sceneCustomExists = exists);
        }
      }
    } else {
      if (_checkedNamingPath == path && _checkedNamingRev == revision) {
        if (_namingCustomExists != exists) {
          setState(() => _namingCustomExists = exists);
        }
      }
    }
  }

  Future<void> _setLanguage(NihssBedsideLanguage language) async {
    if (_language == language) return;
    await ref.read(bedsideTtsProvider).stop();
    if (!mounted) return;
    setState(() {
      _language = language;
      _activeSpokenText = null;
    });
    widget.onLanguageChanged?.call(language);
  }

  Future<void> _speak(String text) async {
    setState(() => _activeSpokenText = text);
    await ref.read(bedsideTtsProvider).speak(
          text,
          localeCandidates: _language.ttsLocaleCandidates,
        );
  }

  Future<void> _stopSpeech() async {
    await ref.read(bedsideTtsProvider).stop();
    if (!mounted) return;
    setState(() => _activeSpokenText = null);
  }

  Future<void> _pickCustomPlate(String slotName) async {
    final plateService = ref.read(localPlateServiceProvider);
    final savedPath = await plateService.pickAndSavePlateImage(slotName);
    if (!mounted || savedPath == null || savedPath.trim().isEmpty) return;

    final notifier = ref.read(privacySettingsProvider.notifier);
    if (slotName == kCustomScenePlateSlot) {
      await notifier.setCustomSceneImagePath(savedPath);
    } else if (slotName == kCustomNamingPlateSlot) {
      await notifier.setCustomNamingImagePath(savedPath);
    }
    if (!mounted) return;
    final label = slotName == kCustomScenePlateSlot ? 'Scene' : 'Naming';
    setState(() {
      if (slotName == kCustomScenePlateSlot) {
        _checkedScenePath = savedPath;
        _checkedSceneRev = plateService.cacheRevision;
        _sceneCustomExists = !kIsWeb;
      } else {
        _checkedNamingPath = savedPath;
        _checkedNamingRev = plateService.cacheRevision;
        _namingCustomExists = !kIsWeb;
      }
      _inlineNotice = 'Saved local custom $label plate on this device.';
    });
    ScaffoldMessenger.maybeOf(context)
      ?..hideCurrentSnackBar()
      ..showSnackBar(
        SnackBar(
          content: Text('Saved local custom $label plate on this device.'),
          duration: const Duration(seconds: 2),
        ),
      );
  }

  Future<void> _openOfficialSourceUrl(String url) async {
    final launched =
        await ref.read(localPlateServiceProvider).openExternalUrl(url);
    if (launched || !mounted) return;
    await Clipboard.setData(ClipboardData(text: url));
    if (!mounted) return;
    setState(() {
      _inlineNotice =
          'Could not open browser — copied official NINDS link to clipboard';
    });
    ScaffoldMessenger.maybeOf(context)
      ?..hideCurrentSnackBar()
      ..showSnackBar(
        const SnackBar(
          content: Text(
            'Could not open browser — copied official NINDS link to clipboard',
          ),
          duration: Duration(seconds: 2),
        ),
      );
  }

  static Rect? _findVerticalHinge(BuildContext context, Size size) {
    final features = MediaQuery.displayFeaturesOf(context);
    for (final DisplayFeature f in features) {
      final isFoldOrHinge =
          f.type == DisplayFeatureType.hinge || f.type == DisplayFeatureType.fold;
      if (!isFoldOrHinge) continue;
      final b = f.bounds;
      final spansVertically =
          b.height >= size.height * 0.80 && b.left > 0 && b.right < size.width;
      if (spansVertically &&
          (f.type == DisplayFeatureType.hinge ||
              f.state == DisplayFeatureState.postureHalfOpened ||
              f.state == DisplayFeatureState.postureFlat)) {
        return b;
      }
    }
    return null;
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final palette = ClinicalPalette.of(context);
    final settings = ref.watch(privacySettingsProvider);
    final plateService = ref.watch(localPlateServiceProvider);
    _syncPlateExistence(
      settings.customSceneImagePath,
      settings.customNamingImagePath,
      plateService,
    );

    final size = MediaQuery.sizeOf(context);
    final verticalHinge = _findVerticalHinge(context, size);
    final useDualPane = size.width >= 640 || verticalHinge != null;

    if (useDualPane) {
      return _buildDualScreenBedsideExperience(
        context: context,
        theme: theme,
        palette: palette,
        settings: settings,
        plateService: plateService,
        screenSize: size,
        verticalHinge: verticalHinge,
      );
    }

    return _buildCompactSheet(
      context: context,
      theme: theme,
      palette: palette,
      settings: settings,
      plateService: plateService,
    );
  }

  Widget _buildDualScreenBedsideExperience({
    required BuildContext context,
    required ThemeData theme,
    required ClinicalPalette palette,
    required dynamic settings,
    required LocalPlateService plateService,
    required Size screenSize,
    required Rect? verticalHinge,
  }) {
    final isEnglish = _language == NihssBedsideLanguage.en;
    final sentences = _language.readingSentences;
    final words = _language.dysarthriaWords;
    final customScenePath =
        _sceneCustomExists ? settings.customSceneImagePath as String? : null;
    final customNamingPath =
        _namingCustomExists ? settings.customNamingImagePath as String? : null;
    final rev = plateService.cacheRevision;

    final isScene = _selectedTabIndex == 0;
    final isNaming = _selectedTabIndex == 1;
    final isSentences = _selectedTabIndex == 2;
    final isWords = _selectedTabIndex == 3;

    final activeHint = switch (_selectedTabIndex) {
      0 => isEnglish
          ? 'Item 9 (Action Scene): Ask patient to describe what is happening in the picture.'
          : 'Item 9 (Action Scene · ${_language.bannerName}): Ask patient to describe what is happening in the picture.',
      1 => isEnglish
          ? 'Item 9 (Object Naming): Ask patient to name each object shown.'
          : 'Item 9 (Object Naming · ${_language.bannerName}): Ask patient to name each object shown.',
      2 => isEnglish
          ? 'Item 9 (Reading): Ask patient to read all 5 standard sentences aloud.'
          : 'Item 9 (Reading · ${_language.bannerName}): Ask patient to read all ${sentences.length} validated sentences aloud.',
      _ => isEnglish
          ? 'Item 10 (Dysarthria · 7 Words): MAMA · TIP-TOP · FIFTY-FIFTY · THANKS · HUCKLEBERRY · BASEBALL PLAYER · CATERPILLAR'
          : 'Item 10 (Dysarthria · ${_language.bannerName}): Tap any word to play aloud so the patient can repeat it.',
    };

    final scoringGuideTitle =
        isWords ? 'Item 10 · Dysarthria Rubric' : 'Item 9 · Best Language Rubric';
    final scoringGuideLines = isWords
        ? const [
            '0 = Normal articulation',
            '1 = Mild-to-moderate slurring (understood with some difficulty)',
            '2 = Severe (unintelligible or mute / anarthric)',
            'UN = Intubated or physical barrier',
          ]
        : const [
            '0 = No aphasia (normal)',
            '1 = Mild-to-moderate (some loss of fluency / comprehension)',
            '2 = Severe (fragmentary expression; listener carries burden)',
            '3 = Mute, global aphasia (no usable speech or comprehension)',
          ];

    final activeHasCustom =
        (isScene && customScenePath != null) || (isNaming && customNamingPath != null);
    final activeAttribution = switch (_selectedTabIndex) {
      0 || 1 =>
        'Not verified or validated — original placeholder line art (built with AI assistance) used because official NIHSS visual plates carry third-party copyright and are not bundled.',
      2 => isEnglish
          ? 'NINDS Know Stroke NIHSS (March 2025, p. 12) · NIH/NINDS Public Domain'
          : _language.sentencesAttribution,
      _ => isEnglish
          ? 'NINDS Know Stroke NIHSS (March 2025, p. 13) · NIH/NINDS Public Domain'
          : _language.wordsAttribution,
    };

    final activeTtsItems = !isEnglish
        ? (isSentences ? sentences : (isWords ? words : const <String>[]))
        : const <String>[];

    final leftPane = SingleChildScrollView(
      key: const Key('stimuli_dual_examiner_pane'),
      padding: const EdgeInsets.fromLTRB(16, 14, 14, 16),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          // Header + Close
          Row(
            crossAxisAlignment: CrossAxisAlignment.center,
            children: [
              Icon(Icons.photo_library_outlined, color: palette.accent, size: 22),
              const SizedBox(width: 8),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      'NIHSS Bedside Stimuli',
                      style: theme.textTheme.titleMedium?.copyWith(
                        fontWeight: FontWeight.w800,
                        color: palette.onSurface,
                      ),
                    ),
                    Text(
                      _language.shortCitation,
                      maxLines: 2,
                      overflow: TextOverflow.ellipsis,
                      style: theme.textTheme.bodySmall?.copyWith(
                        color: palette.mutedText,
                      ),
                    ),
                  ],
                ),
              ),
              IconButton(
                tooltip: 'Close stimuli viewer',
                constraints: const BoxConstraints(minWidth: 44, minHeight: 44),
                icon: const Icon(Icons.close),
                onPressed: () => Navigator.pop(context),
              ),
            ],
          ),
          const SizedBox(height: 10),

          // Language Switcher + Offline TTS Stop
          Row(
            children: [
              Expanded(
                child: Text(
                  'Bedside Language',
                  style: theme.textTheme.labelMedium?.copyWith(
                    color: palette.mutedText,
                    fontWeight: FontWeight.w700,
                  ),
                ),
              ),
              _LanguageSelector(
                language: _language,
                onChanged: _setLanguage,
                keyPrefix: 'stimuli_lang',
              ),
              if (!isEnglish) ...[
                const SizedBox(width: 6),
                IconButton(
                  key: const Key('stimuli_dual_tts_stop_button'),
                  tooltip: 'Stop voice',
                  constraints: const BoxConstraints(minWidth: 44, minHeight: 44),
                  onPressed: _stopSpeech,
                  icon: Icon(
                    Icons.stop_circle_outlined,
                    color: _activeSpokenText != null
                        ? palette.accent
                        : palette.mutedText,
                  ),
                ),
              ],
            ],
          ),
          const SizedBox(height: 12),

          // 48pt Vertical Plate Selector Tiles
          Text(
            'Stimulus Plate',
            style: theme.textTheme.labelMedium?.copyWith(
              color: palette.mutedText,
              fontWeight: FontWeight.w700,
            ),
          ),
          const SizedBox(height: 6),
          for (final spec in _plateSpecs) ...[
            InkWell(
              key: Key('stimuli_dual_plate_${spec.label.toLowerCase()}'),
              borderRadius: BorderRadius.circular(10),
              onTap: () {
                setState(() {
                  _selectedTabIndex = spec.index;
                  _resetDualZoom();
                });
              },
              child: Container(
                constraints: const BoxConstraints(minHeight: 48),
                padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
                decoration: BoxDecoration(
                  color: _selectedTabIndex == spec.index
                      ? palette.accentSurface
                      : palette.cardSurface,
                  borderRadius: BorderRadius.circular(10),
                  border: Border.all(
                    color: _selectedTabIndex == spec.index
                        ? palette.accent
                        : (palette.isHighContrast
                            ? palette.strongBorder
                            : palette.border),
                    width: _selectedTabIndex == spec.index
                        ? 1.8
                        : palette.borderWidth,
                  ),
                ),
                child: Row(
                  children: [
                    Icon(
                      _selectedTabIndex == spec.index
                          ? Icons.radio_button_checked
                          : Icons.radio_button_unchecked,
                      size: 18,
                      color: _selectedTabIndex == spec.index
                          ? palette.accent
                          : palette.mutedText,
                    ),
                    const SizedBox(width: 10),
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        mainAxisSize: MainAxisSize.min,
                        children: [
                          Text(
                            spec.label,
                            style: TextStyle(
                              fontWeight: FontWeight.w800,
                              fontSize: 13.5,
                              color: _selectedTabIndex == spec.index
                                  ? palette.accent
                                  : palette.onSurface,
                            ),
                          ),
                          Text(
                            spec.subtitle,
                            style: theme.textTheme.labelSmall?.copyWith(
                              color: palette.mutedText,
                            ),
                          ),
                        ],
                      ),
                    ),
                  ],
                ),
              ),
            ),
            const SizedBox(height: 6),
          ],

          const SizedBox(height: 6),
          // Examiner Scoring Guide & Active Hint
          Container(
            padding: const EdgeInsets.all(10),
            decoration: BoxDecoration(
              color: palette.cardSurface,
              borderRadius: BorderRadius.circular(10),
              border: Border.all(
                color:
                    palette.isHighContrast ? palette.strongBorder : palette.border,
                width: palette.borderWidth,
              ),
            ),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  scoringGuideTitle,
                  style: theme.textTheme.labelMedium?.copyWith(
                    color: palette.accent,
                    fontWeight: FontWeight.w800,
                  ),
                ),
                const SizedBox(height: 4),
                Text(
                  activeHint,
                  style: theme.textTheme.bodySmall?.copyWith(
                    color: palette.onSurface,
                    fontWeight: FontWeight.w600,
                    height: 1.3,
                  ),
                ),
                const SizedBox(height: 6),
                for (final line in scoringGuideLines)
                  Padding(
                    padding: const EdgeInsets.only(bottom: 2),
                    child: Text(
                      '• $line',
                      style: theme.textTheme.bodySmall?.copyWith(
                        color: palette.mutedText,
                        height: 1.28,
                      ),
                    ),
                  ),
              ],
            ),
          ),

          if (activeTtsItems.isNotEmpty) ...[
            const SizedBox(height: 10),
            Text(
              'Offline TTS Controls (${_language.bannerName})',
              style: theme.textTheme.labelMedium?.copyWith(
                color: palette.accent,
                fontWeight: FontWeight.w800,
              ),
            ),
            const SizedBox(height: 6),
            Wrap(
              spacing: 6,
              runSpacing: 6,
              children: [
                for (final phrase in activeTtsItems)
                  ActionChip(
                    materialTapTargetSize: MaterialTapTargetSize.padded,
                    avatar: Icon(
                      _activeSpokenText == phrase
                          ? Icons.graphic_eq_rounded
                          : Icons.volume_up_rounded,
                      size: 16,
                      color: palette.accent,
                    ),
                    label: Text(
                      phrase,
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                    ),
                    onPressed: () => _speak(phrase),
                  ),
              ],
            ),
          ],

          const SizedBox(height: 10),
          if (activeHasCustom)
            Container(
              padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 6),
              decoration: BoxDecoration(
                color: palette.clearSurface,
                borderRadius: BorderRadius.circular(8),
                border: Border.all(
                  color: palette.clear,
                  width: palette.borderWidth,
                ),
              ),
              child: Text(
                'Using your local custom plate · Change in Settings',
                style: theme.textTheme.labelSmall?.copyWith(
                  color: palette.clear,
                  fontWeight: FontWeight.w700,
                ),
              ),
            )
          else ...[
            Text(
              activeAttribution,
              style: theme.textTheme.labelSmall?.copyWith(
                color: palette.mutedText,
                height: 1.25,
              ),
            ),
            if (isScene || isNaming) ...[
              const SizedBox(height: 8),
              Wrap(
                spacing: 8,
                runSpacing: 8,
                children: [
                  OutlinedButton.icon(
                    key: isScene
                        ? const Key('open_official_ninds_link_scene')
                        : const Key('open_official_ninds_link_naming'),
                    style: OutlinedButton.styleFrom(
                      minimumSize: const Size(0, 44),
                      padding: const EdgeInsets.symmetric(
                        horizontal: 12,
                        vertical: 8,
                      ),
                      foregroundColor: palette.onSurface,
                      side: BorderSide(
                        color: palette.isHighContrast
                            ? palette.strongBorder
                            : palette.border,
                        width: palette.borderWidth,
                      ),
                    ),
                    icon: Icon(
                      Icons.open_in_new_rounded,
                      size: 16,
                      color: palette.accent,
                    ),
                    label: Text(
                      'Open Official NINDS NIHSS',
                      style: TextStyle(
                        color: palette.onSurface,
                        fontWeight: FontWeight.w700,
                      ),
                    ),
                    onPressed: () =>
                        _openOfficialSourceUrl(kNihssOfficialNinds2025Url),
                  ),
                  OutlinedButton.icon(
                    key: isScene
                        ? const Key('use_custom_image_scene')
                        : const Key('use_custom_image_naming'),
                    style: OutlinedButton.styleFrom(
                      minimumSize: const Size(0, 44),
                      padding: const EdgeInsets.symmetric(
                        horizontal: 12,
                        vertical: 8,
                      ),
                      foregroundColor: palette.onSurface,
                      side: BorderSide(
                        color: palette.isHighContrast
                            ? palette.strongBorder
                            : palette.border,
                        width: palette.borderWidth,
                      ),
                    ),
                    icon: Icon(
                      Icons.add_photo_alternate_outlined,
                      size: 16,
                      color: palette.accent,
                    ),
                    label: Text(
                      'Use My Own Image',
                      style: TextStyle(
                        color: palette.onSurface,
                        fontWeight: FontWeight.w700,
                      ),
                    ),
                    onPressed: () => _pickCustomPlate(
                      isScene ? kCustomScenePlateSlot : kCustomNamingPlateSlot,
                    ),
                  ),
                ],
              ),
            ],
          ],

          if (_inlineNotice != null) ...[
            const SizedBox(height: 8),
            Container(
              padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 6),
              decoration: BoxDecoration(
                color: palette.accentSurface,
                borderRadius: BorderRadius.circular(8),
                border: Border.all(
                  color: palette.accent,
                  width: palette.borderWidth,
                ),
              ),
              child: Text(
                _inlineNotice!,
                style: theme.textTheme.bodySmall?.copyWith(
                  color: palette.accent,
                  fontWeight: FontWeight.w700,
                ),
              ),
            ),
          ],
        ],
      ),
    );

    final Widget patientCanvas;
    if (isScene) {
      patientCanvas = _buildPatientImageCanvas(
        assetPath: kNihssStwokeSceneAsset,
        customPath: customScenePath,
        cacheRevision: rev,
        semanticLabel:
            'NIHSS Item 9 bedside action scene illustration for language description',
      );
    } else if (isNaming) {
      patientCanvas = _buildPatientImageCanvas(
        assetPath: kNihssStwokeNamingAsset,
        customPath: customNamingPath,
        cacheRevision: rev,
        semanticLabel:
            'NIHSS Item 9 bedside object-naming illustration sheet',
      );
    } else if (isSentences) {
      if (isEnglish) {
        patientCanvas = _buildPatientImageCanvas(
          assetPath: kNihss2025SentencesAsset,
          customPath: null,
          cacheRevision: rev,
          semanticLabel:
              'March 2025 NIHSS Item 9 Standard Reading Sentences card',
        );
      } else if (sentences.isNotEmpty) {
        patientCanvas = _MultilingualStimulusListTab(
          language: _language,
          examinerHint: '',
          items: sentences,
          isWordList: false,
          activeSpokenText: _activeSpokenText,
          onSpeak: _speak,
          attribution: '',
          patientOnlyChrome: true,
        );
      } else {
        patientCanvas = _UnavailableStimulusTab(
          title: 'Item 9 Reading Sentences (${_language.bannerName})',
          note: _language.unavailableStimuliNote ??
              'Validated reading sentences for this language are not bundled offline.',
          attribution: _language.sentencesAttribution,
        );
      }
    } else {
      if (isEnglish) {
        patientCanvas = _buildPatientImageCanvas(
          assetPath: kNihss2025WordsAsset,
          customPath: null,
          cacheRevision: rev,
          semanticLabel:
              'March 2025 NIHSS Item 10 Dysarthria 7-word list including CATERPILLAR',
        );
      } else if (words.isNotEmpty) {
        patientCanvas = _MultilingualStimulusListTab(
          language: _language,
          examinerHint: '',
          items: words,
          isWordList: true,
          activeSpokenText: _activeSpokenText,
          onSpeak: _speak,
          attribution: '',
          patientOnlyChrome: true,
        );
      } else {
        patientCanvas = _UnavailableStimulusTab(
          title: 'Item 10 Dysarthria Words (${_language.bannerName})',
          note: _language.unavailableStimuliNote ??
              'Validated dysarthria words for this language are not bundled offline.',
          attribution: _language.wordsAttribution,
        );
      }
    }

    final rightPane = Padding(
      key: const Key('stimuli_dual_patient_pane'),
      padding: const EdgeInsets.all(14),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          // Large, pure high-contrast white patient-facing visual stimulus plate
          Expanded(
            child: RotatedBox(
              key: const Key('stimuli_patient_rotated_box'),
              quarterTurns: _flipPatientPane ? 2 : 0,
              child: Container(
                decoration: BoxDecoration(
                  color: Colors.white,
                  borderRadius: BorderRadius.circular(16),
                  border: Border.all(
                    color: palette.isHighContrast
                        ? palette.strongBorder
                        : palette.border,
                    width: palette.isHighContrast ? 2.0 : 1.2,
                  ),
                ),
                clipBehavior: Clip.antiAlias,
                child: patientCanvas,
              ),
            ),
          ),
          const SizedBox(height: 10),
          // 1-Tap Flip 180° + Reset Zoom controls for across-bed presentation
          Wrap(
            alignment: WrapAlignment.spaceBetween,
            crossAxisAlignment: WrapCrossAlignment.center,
            spacing: 8,
            runSpacing: 8,
            children: [
              FilledButton.tonalIcon(
                key: const Key('stimuli_flip_180_button'),
                style: FilledButton.styleFrom(
                  minimumSize: const Size(0, 44),
                  backgroundColor: _flipPatientPane
                      ? palette.accentSurface
                      : palette.cardSurface,
                  foregroundColor:
                      _flipPatientPane ? palette.accent : palette.onSurface,
                  side: BorderSide(
                    color: _flipPatientPane
                        ? palette.accent
                        : (palette.isHighContrast
                            ? palette.strongBorder
                            : palette.border),
                    width: palette.borderWidth,
                  ),
                ),
                onPressed: () =>
                    setState(() => _flipPatientPane = !_flipPatientPane),
                icon: const Icon(Icons.screen_rotation_alt_rounded, size: 18),
                label: Text(
                  _flipPatientPane ? 'Flipped 180° (Tap to Reset)' : 'Flip 180°',
                  style: const TextStyle(fontWeight: FontWeight.w800),
                ),
              ),
              if (_dualIsZoomed)
                OutlinedButton(
                  style: OutlinedButton.styleFrom(
                    minimumSize: const Size(0, 44),
                    foregroundColor: palette.accent,
                  ),
                  onPressed: _resetDualZoom,
                  child: const Text('Reset Zoom'),
                ),
              Text(
                'Patient Display · Pinch to zoom',
                style: theme.textTheme.labelSmall?.copyWith(
                  color: palette.mutedText,
                  fontWeight: FontWeight.w700,
                ),
              ),
            ],
          ),
        ],
      ),
    );

    final dividerColor =
        palette.isHighContrast ? palette.strongBorder : palette.border;
    final dividerThickness = palette.isHighContrast ? 1.5 : 1.0;

    return LayoutBuilder(
      builder: (context, constraints) {
        final maxW = constraints.maxWidth;
        double leftW;
        double gapW = dividerThickness;
        bool alignedToHinge = false;

        if (verticalHinge != null) {
          // Account for the 16pt Dialog inset on left edge
          final dialogInsetLeft = widget.isDualScreenDialog ? 16.0 : 0.0;
          final candidateLeft = math.max(0.0, verticalHinge.left - dialogInsetLeft);
          final candidateGap = math.max(verticalHinge.width, dividerThickness);
          final candidateRight = maxW - candidateLeft - candidateGap;
          if (candidateLeft >= 220 && candidateRight >= 240) {
            leftW = candidateLeft;
            gapW = candidateGap;
            alignedToHinge = true;
          } else {
            leftW = (maxW * 0.40).clamp(260.0, 380.0);
          }
        } else {
          leftW = (maxW * 0.40).clamp(260.0, 380.0);
        }

        return SizedBox(
          height: math.min(screenSize.height * 0.88, 760.0),
          child: Row(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              SizedBox(width: leftW, child: leftPane),
              if (alignedToHinge && gapW > 4.0)
                SizedBox(
                  width: gapW,
                  child: ColoredBox(color: palette.background),
                )
              else
                Container(width: gapW, color: dividerColor),
              Expanded(child: rightPane),
            ],
          ),
        );
      },
    );
  }

  Widget _buildPatientImageCanvas({
    required String assetPath,
    required String? customPath,
    required int cacheRevision,
    required String semanticLabel,
  }) {
    final hasCustom = !kIsWeb && customPath != null && customPath.trim().isNotEmpty;
    return InteractiveViewer(
      transformationController: _dualTransformController,
      minScale: 1.0,
      maxScale: 4.5,
      boundaryMargin: const EdgeInsets.all(24),
      child: Center(
        child: Padding(
          padding: const EdgeInsets.all(10),
          child: hasCustom
              ? Image.file(
                  File(customPath.trim()),
                  key: ValueKey('${customPath.trim()}_$cacheRevision'),
                  fit: BoxFit.contain,
                  filterQuality: FilterQuality.high,
                  semanticLabel: semanticLabel,
                  errorBuilder: (_, _, _) => Image.asset(
                    assetPath,
                    fit: BoxFit.contain,
                    filterQuality: FilterQuality.high,
                    semanticLabel: semanticLabel,
                  ),
                )
              : Image.asset(
                  assetPath,
                  fit: BoxFit.contain,
                  filterQuality: FilterQuality.high,
                  semanticLabel: semanticLabel,
                  errorBuilder: (_, _, _) => Padding(
                    padding: const EdgeInsets.all(20),
                    child: Text(
                      'Stimulus plate unavailable ($assetPath)',
                      textAlign: TextAlign.center,
                      style: const TextStyle(
                        color: Colors.black87,
                        fontWeight: FontWeight.w600,
                      ),
                    ),
                  ),
                ),
        ),
      ),
    );
  }

  Widget _buildCompactSheet({
    required BuildContext context,
    required ThemeData theme,
    required ClinicalPalette palette,
    required dynamic settings,
    required LocalPlateService plateService,
  }) {
    final safeInitial = _selectedTabIndex.clamp(0, 3);
    final isEnglish = _language == NihssBedsideLanguage.en;
    final sentences = _language.readingSentences;
    final words = _language.dysarthriaWords;
    final customScenePath =
        _sceneCustomExists ? settings.customSceneImagePath as String? : null;
    final customNamingPath =
        _namingCustomExists ? settings.customNamingImagePath as String? : null;

    return FractionallySizedBox(
      heightFactor: 0.90,
      child: DefaultTabController(
        length: 4,
        initialIndex: safeInitial,
        child: SafeArea(
          top: false,
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              const SizedBox(height: 10),
              Center(
                child: Container(
                  width: 40,
                  height: 4,
                  decoration: BoxDecoration(
                    color: palette.mutedText.withValues(alpha: 0.45),
                    borderRadius: BorderRadius.circular(4),
                  ),
                ),
              ),
              if (!_patientFullScreen) ...[
                Padding(
                  padding: const EdgeInsets.fromLTRB(16, 10, 8, 4),
                  child: Row(
                    crossAxisAlignment: CrossAxisAlignment.center,
                    children: [
                      Icon(
                        Icons.photo_library_outlined,
                        color: palette.accent,
                        size: 22,
                      ),
                      const SizedBox(width: 10),
                      Expanded(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Text(
                              'NIHSS Bedside Stimuli',
                              style: theme.textTheme.titleMedium?.copyWith(
                                fontWeight: FontWeight.w800,
                                color: palette.onSurface,
                              ),
                            ),
                            Text(
                              _language.shortCitation,
                              maxLines: 2,
                              overflow: TextOverflow.ellipsis,
                              style: theme.textTheme.bodySmall?.copyWith(
                                color: palette.mutedText,
                              ),
                            ),
                          ],
                        ),
                      ),
                      const SizedBox(width: 6),
                      _LanguageSelector(
                        language: _language,
                        onChanged: _setLanguage,
                        keyPrefix: 'stimuli_lang',
                      ),
                      IconButton(
                        tooltip: 'Patient Full-Screen',
                        constraints: const BoxConstraints(
                          minWidth: 44,
                          minHeight: 44,
                        ),
                        icon: const Icon(Icons.fullscreen_rounded),
                        onPressed: () =>
                            setState(() => _patientFullScreen = true),
                      ),
                      IconButton(
                        tooltip: 'Close stimuli viewer',
                        constraints: const BoxConstraints(
                          minWidth: 44,
                          minHeight: 44,
                        ),
                        icon: const Icon(Icons.close),
                        onPressed: () => Navigator.pop(context),
                      ),
                    ],
                  ),
                ),
                TabBar(
                  isScrollable: true,
                  tabAlignment: TabAlignment.center,
                  labelColor: palette.accent,
                  unselectedLabelColor: palette.mutedText,
                  indicatorColor: palette.accent,
                  dividerColor: palette.isHighContrast
                      ? palette.strongBorder
                      : palette.border,
                  labelStyle: const TextStyle(fontWeight: FontWeight.w700),
                  onTap: (i) => setState(() => _selectedTabIndex = i),
                  tabs: const [
                    Tab(text: 'Scene'),
                    Tab(text: 'Naming'),
                    Tab(text: 'Sentences'),
                    Tab(text: 'Words'),
                  ],
                ),
              ] else
                Padding(
                  padding: const EdgeInsets.fromLTRB(12, 6, 12, 4),
                  child: Row(
                    mainAxisAlignment: MainAxisAlignment.end,
                    children: [
                      OutlinedButton.icon(
                        style: OutlinedButton.styleFrom(
                          minimumSize: const Size(0, 44),
                        ),
                        onPressed: () =>
                            setState(() => _patientFullScreen = false),
                        icon: const Icon(Icons.fullscreen_exit_rounded, size: 18),
                        label: const Text('Exit Patient View'),
                      ),
                    ],
                  ),
                ),
              Expanded(
                child: TabBarView(
                  // Prevent horizontal tab swipes from fighting InteractiveViewer pan when zoomed
                  physics: const NeverScrollableScrollPhysics(),
                  children: [
                    _StimulusPlateTab(
                      assetPath: kNihssStwokeSceneAsset,
                      resolvedCustomImagePath: customScenePath,
                      cacheRevision: plateService.cacheRevision,
                      hideExaminerChrome: _patientFullScreen,
                      semanticLabel:
                          'NIHSS Item 9 bedside action scene illustration for language description',
                      examinerHint: isEnglish
                          ? 'Item 9 (Action Scene): Ask patient to describe what is happening in the picture.'
                          : 'Item 9 (Action Scene · ${_language.bannerName}): Ask patient to describe what is happening in the picture.',
                      attribution:
                          'Not verified or validated — original placeholder line art (built with AI assistance) used because official NIHSS visual plates carry third-party copyright and are not bundled.',
                      officialSourceUrl: kNihssOfficialNinds2025Url,
                      openOfficialButtonKey:
                          const Key('open_official_ninds_link_scene'),
                      useCustomImageButtonKey:
                          const Key('use_custom_image_scene'),
                      onPickCustomImage: () =>
                          _pickCustomPlate(kCustomScenePlateSlot),
                    ),
                    _StimulusPlateTab(
                      assetPath: kNihssStwokeNamingAsset,
                      resolvedCustomImagePath: customNamingPath,
                      cacheRevision: plateService.cacheRevision,
                      hideExaminerChrome: _patientFullScreen,
                      semanticLabel:
                          'NIHSS Item 9 bedside object-naming illustration sheet',
                      examinerHint: isEnglish
                          ? 'Item 9 (Object Naming): Ask patient to name each object shown.'
                          : 'Item 9 (Object Naming · ${_language.bannerName}): Ask patient to name each object shown.',
                      attribution:
                          'Not verified or validated — original placeholder line art (built with AI assistance) used because official NIHSS visual plates carry third-party copyright and are not bundled.',
                      officialSourceUrl: kNihssOfficialNinds2025Url,
                      openOfficialButtonKey:
                          const Key('open_official_ninds_link_naming'),
                      useCustomImageButtonKey:
                          const Key('use_custom_image_naming'),
                      onPickCustomImage: () =>
                          _pickCustomPlate(kCustomNamingPlateSlot),
                    ),
                    if (isEnglish)
                      _StimulusPlateTab(
                        assetPath: kNihss2025SentencesAsset,
                        hideExaminerChrome: _patientFullScreen,
                        semanticLabel:
                            'March 2025 NIHSS Item 9 Standard Reading Sentences card',
                        examinerHint:
                            'Item 9 (Reading): Ask patient to read all 5 standard sentences aloud.',
                        attribution:
                            'NINDS Know Stroke NIHSS (March 2025, p. 12) · NIH/NINDS Public Domain',
                      )
                    else if (sentences.isNotEmpty)
                      _MultilingualStimulusListTab(
                        language: _language,
                        examinerHint:
                            'Item 9 (Reading · ${_language.bannerName}): Ask patient to read all ${sentences.length} validated sentences aloud.',
                        items: sentences,
                        isWordList: false,
                        activeSpokenText: _activeSpokenText,
                        onSpeak: _speak,
                        attribution: _language.sentencesAttribution,
                        patientOnlyChrome: _patientFullScreen,
                      )
                    else
                      _UnavailableStimulusTab(
                        title: 'Item 9 Reading Sentences (${_language.bannerName})',
                        note: _language.unavailableStimuliNote ??
                            'Validated reading sentences for this language are not bundled offline.',
                        attribution: _language.sentencesAttribution,
                      ),
                    if (isEnglish)
                      _StimulusPlateTab(
                        assetPath: kNihss2025WordsAsset,
                        hideExaminerChrome: _patientFullScreen,
                        semanticLabel:
                            'March 2025 NIHSS Item 10 Dysarthria 7-word list including CATERPILLAR',
                        examinerHint:
                            'Item 10 (Dysarthria · 7 Words): MAMA · TIP-TOP · FIFTY-FIFTY · THANKS · HUCKLEBERRY · BASEBALL PLAYER · CATERPILLAR',
                        attribution:
                            'NINDS Know Stroke NIHSS (March 2025, p. 13) · NIH/NINDS Public Domain',
                      )
                    else if (words.isNotEmpty)
                      _MultilingualStimulusListTab(
                        language: _language,
                        examinerHint:
                            'Item 10 (Dysarthria · ${_language.bannerName}): Tap any word to play aloud so the patient can repeat it.',
                        items: words,
                        isWordList: true,
                        activeSpokenText: _activeSpokenText,
                        onSpeak: _speak,
                        attribution: _language.wordsAttribution,
                        patientOnlyChrome: _patientFullScreen,
                      )
                    else
                      _UnavailableStimulusTab(
                        title: 'Item 10 Dysarthria Words (${_language.bannerName})',
                        note: _language.unavailableStimuliNote ??
                            'Validated dysarthria words for this language are not bundled offline.',
                        attribution: _language.wordsAttribution,
                      ),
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

class _MultilingualStimulusListTab extends StatelessWidget {
  const _MultilingualStimulusListTab({
    required this.language,
    required this.examinerHint,
    required this.items,
    required this.isWordList,
    required this.activeSpokenText,
    required this.onSpeak,
    required this.attribution,
    this.patientOnlyChrome = false,
  });

  final NihssBedsideLanguage language;
  final String examinerHint;
  final List<String> items;
  final bool isWordList;
  final String? activeSpokenText;
  final ValueChanged<String> onSpeak;
  final String attribution;
  final bool patientOnlyChrome;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final palette = ClinicalPalette.of(context);
    // Resolve theme-adaptive Light palette for the pure-white patient card so
    // Color-Blind & High-Contrast AAA modes stay WCAG compliant (zero hardcoded #0B57D0).
    final lightCardPalette = ClinicalPalette.resolve(
      brightness: Brightness.light,
      highContrast: palette.isHighContrast,
      colorBlindMode: palette.colorBlindMode,
    );
    final activeAccent = lightCardPalette.accent;
    final activeSurface = lightCardPalette.accentSurface;
    final onActiveAccent =
        ThemeData.estimateBrightnessForColor(activeAccent) == Brightness.dark
            ? Colors.white
            : Colors.black;
    final textDir = language.isRtl ? TextDirection.rtl : TextDirection.ltr;

    final listContent = ListView.separated(
      padding: const EdgeInsets.all(14),
      itemCount: items.length,
      separatorBuilder: (_, _) => Divider(
        height: 14,
        color: lightCardPalette.border,
      ),
      itemBuilder: (context, index) {
        final text = items[index];
        final isActive = activeSpokenText == text;
        return InkWell(
          onTap: () => onSpeak(text),
          borderRadius: BorderRadius.circular(10),
          child: Container(
            constraints: const BoxConstraints(minHeight: 48),
            padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 10),
            decoration: BoxDecoration(
              color: isActive ? activeSurface : Colors.transparent,
              borderRadius: BorderRadius.circular(10),
            ),
            child: Row(
              crossAxisAlignment: CrossAxisAlignment.center,
              children: [
                Expanded(
                  child: Directionality(
                    textDirection: textDir,
                    child: Text(
                      text,
                      textDirection: textDir,
                      textAlign:
                          language.isRtl ? TextAlign.right : TextAlign.left,
                      style: TextStyle(
                        color: Colors.black,
                        fontSize: patientOnlyChrome
                            ? (isWordList ? 28 : 24)
                            : (isWordList ? 24 : 21),
                        fontWeight:
                            isWordList ? FontWeight.w900 : FontWeight.w700,
                        letterSpacing: isWordList ? 0.5 : 0.1,
                        height: 1.25,
                      ),
                    ),
                  ),
                ),
                const SizedBox(width: 10),
                Semantics(
                  button: true,
                  label: 'Speak ${language.englishName} stimulus: $text',
                  child: Tooltip(
                    message: 'Speak: $text',
                    child: Container(
                      constraints: const BoxConstraints(
                        minWidth: 44,
                        minHeight: 44,
                      ),
                      alignment: Alignment.center,
                      decoration: BoxDecoration(
                        color: isActive ? activeAccent : activeSurface,
                        borderRadius: BorderRadius.circular(10),
                      ),
                      child: Icon(
                        isActive
                            ? Icons.graphic_eq_rounded
                            : Icons.volume_up_rounded,
                        size: 20,
                        color: isActive ? onActiveAccent : activeAccent,
                      ),
                    ),
                  ),
                ),
              ],
            ),
          ),
        );
      },
    );

    if (patientOnlyChrome) {
      return listContent;
    }

    return Padding(
      padding: const EdgeInsets.fromLTRB(14, 10, 14, 12),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          if (examinerHint.isNotEmpty) ...[
            Text(
              examinerHint,
              style: theme.textTheme.bodySmall?.copyWith(
                color: palette.onSurface,
                fontWeight: FontWeight.w600,
                height: 1.3,
              ),
            ),
            const SizedBox(height: 8),
          ],
          // High-contrast white bedside reading/repeat card so dark mode never obscures patient stimuli
          Expanded(
            child: Container(
              decoration: BoxDecoration(
                color: Colors.white,
                borderRadius: BorderRadius.circular(14),
                border: Border.all(
                  color: palette.isHighContrast
                      ? palette.strongBorder
                      : palette.border,
                  width: palette.isHighContrast ? 2.0 : 1.2,
                ),
              ),
              child: listContent,
            ),
          ),
          if (attribution.isNotEmpty) ...[
            const SizedBox(height: 8),
            Text(
              attribution,
              style: theme.textTheme.labelSmall?.copyWith(
                color: palette.mutedText,
              ),
            ),
          ],
        ],
      ),
    );
  }
}

class _UnavailableStimulusTab extends StatelessWidget {
  const _UnavailableStimulusTab({
    required this.title,
    required this.note,
    required this.attribution,
  });

  final String title;
  final String note;
  final String attribution;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final palette = ClinicalPalette.of(context);

    return Padding(
      padding: const EdgeInsets.fromLTRB(16, 14, 16, 14),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Expanded(
            child: SingleChildScrollView(
              child: Container(
                padding: const EdgeInsets.all(16),
                decoration: BoxDecoration(
                  color: palette.surface,
                  borderRadius: BorderRadius.circular(14),
                  border: Border.all(
                    color: palette.isHighContrast ? palette.strongBorder : palette.border,
                    width: palette.borderWidth,
                  ),
                ),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Row(
                      crossAxisAlignment: CrossAxisAlignment.center,
                      children: [
                        Icon(
                          Icons.info_outline_rounded,
                          color: palette.accent,
                          size: 20,
                        ),
                        const SizedBox(width: 8),
                        Expanded(
                          child: Text(
                            title,
                            style: theme.textTheme.titleSmall?.copyWith(
                              fontWeight: FontWeight.w800,
                              color: palette.onSurface,
                            ),
                          ),
                        ),
                      ],
                    ),
                    const SizedBox(height: 10),
                    Text(
                      note,
                      style: theme.textTheme.bodyMedium?.copyWith(
                        color: palette.onSurface,
                        height: 1.4,
                      ),
                    ),
                  ],
                ),
              ),
            ),
          ),
          const SizedBox(height: 8),
          Text(
            attribution,
            style: theme.textTheme.labelSmall?.copyWith(
              color: palette.mutedText,
            ),
          ),
        ],
      ),
    );
  }
}

class _StimulusPlateTab extends ConsumerStatefulWidget {
  const _StimulusPlateTab({
    required this.assetPath,
    required this.semanticLabel,
    required this.examinerHint,
    required this.attribution,
    this.resolvedCustomImagePath,
    this.cacheRevision = 0,
    this.hideExaminerChrome = false,
    this.officialSourceUrl,
    this.openOfficialButtonKey,
    this.useCustomImageButtonKey,
    this.onPickCustomImage,
  });

  final String assetPath;
  final String semanticLabel;
  final String examinerHint;
  final String attribution;
  final String? resolvedCustomImagePath;
  final int cacheRevision;
  final bool hideExaminerChrome;
  final String? officialSourceUrl;
  final Key? openOfficialButtonKey;
  final Key? useCustomImageButtonKey;
  final VoidCallback? onPickCustomImage;

  @override
  ConsumerState<_StimulusPlateTab> createState() => _StimulusPlateTabState();
}

class _StimulusPlateTabState extends ConsumerState<_StimulusPlateTab> {
  final TransformationController _transformationController =
      TransformationController();
  bool _isZoomed = false;

  @override
  void initState() {
    super.initState();
    _transformationController.addListener(_onTransformChanged);
  }

  void _onTransformChanged() {
    final zoomed = _transformationController.value.getMaxScaleOnAxis() > 1.05;
    if (zoomed != _isZoomed && mounted) {
      setState(() => _isZoomed = zoomed);
    }
  }

  void _resetZoom() {
    _transformationController.value = Matrix4.identity();
  }

  Future<void> _openOfficialSourceUrl() async {
    final url = widget.officialSourceUrl;
    if (url == null) return;
    final launched =
        await ref.read(localPlateServiceProvider).openExternalUrl(url);
    if (launched || !mounted) return;
    await Clipboard.setData(ClipboardData(text: url));
    if (!mounted) return;
    ScaffoldMessenger.maybeOf(context)
      ?..hideCurrentSnackBar()
      ..showSnackBar(
        const SnackBar(
          content: Text(
            'Could not open browser — copied official NINDS link to clipboard',
          ),
          duration: Duration(seconds: 2),
        ),
      );
  }

  @override
  void dispose() {
    _transformationController
      ..removeListener(_onTransformChanged)
      ..dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final palette = ClinicalPalette.of(context);
    final customPath = widget.resolvedCustomImagePath?.trim();
    final hasCustomImage =
        !kIsWeb && customPath != null && customPath.isNotEmpty;

    return Padding(
      padding: const EdgeInsets.fromLTRB(14, 10, 14, 12),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          if (!widget.hideExaminerChrome) ...[
            // Examiner prompt strip + Reset Zoom button
            Row(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Expanded(
                  child: Text(
                    widget.examinerHint,
                    style: theme.textTheme.bodySmall?.copyWith(
                      color: palette.onSurface,
                      fontWeight: FontWeight.w600,
                      height: 1.3,
                    ),
                  ),
                ),
                if (_isZoomed) ...[
                  const SizedBox(width: 8),
                  OutlinedButton(
                    onPressed: _resetZoom,
                    style: OutlinedButton.styleFrom(
                      foregroundColor: palette.accent,
                      minimumSize: const Size(0, 44),
                      padding: const EdgeInsets.symmetric(
                        horizontal: 12,
                        vertical: 8,
                      ),
                    ),
                    child: const Text('Reset', style: TextStyle(fontSize: 12)),
                  ),
                ],
              ],
            ),
            const SizedBox(height: 8),
          ],
          // High-contrast white stimulus plate so dark mode never obscures illustrations
          Expanded(
            child: Container(
              decoration: BoxDecoration(
                color: Colors.white,
                borderRadius: BorderRadius.circular(14),
                border: Border.all(
                  color: palette.isHighContrast
                      ? palette.strongBorder
                      : palette.border,
                  width: palette.isHighContrast ? 2.0 : 1.2,
                ),
              ),
              child: ClipRRect(
                borderRadius: BorderRadius.circular(12),
                child: InteractiveViewer(
                  transformationController: _transformationController,
                  minScale: 1.0,
                  maxScale: 4.5,
                  boundaryMargin: const EdgeInsets.all(24),
                  child: Center(
                    child: Padding(
                      padding: const EdgeInsets.all(8),
                      child: hasCustomImage
                          ? Image.file(
                              File(customPath),
                              key: ValueKey(
                                '${customPath}_${widget.cacheRevision}',
                              ),
                              fit: BoxFit.contain,
                              filterQuality: FilterQuality.high,
                              semanticLabel: widget.semanticLabel,
                              errorBuilder: (_, _, _) => Image.asset(
                                widget.assetPath,
                                fit: BoxFit.contain,
                                filterQuality: FilterQuality.high,
                                semanticLabel: widget.semanticLabel,
                              ),
                            )
                          : Image.asset(
                              widget.assetPath,
                              fit: BoxFit.contain,
                              filterQuality: FilterQuality.high,
                              semanticLabel: widget.semanticLabel,
                              errorBuilder: (_, _, _) => Padding(
                                padding: const EdgeInsets.all(20),
                                child: Text(
                                  'Stimulus plate unavailable (${widget.assetPath})',
                                  textAlign: TextAlign.center,
                                  style: const TextStyle(
                                    color: Colors.black87,
                                    fontWeight: FontWeight.w600,
                                  ),
                                ),
                              ),
                            ),
                    ),
                  ),
                ),
              ),
            ),
          ),
          if (!widget.hideExaminerChrome) ...[
            const SizedBox(height: 8),
            if (hasCustomImage) ...[
              Wrap(
                spacing: 8,
                runSpacing: 4,
                alignment: WrapAlignment.spaceBetween,
                crossAxisAlignment: WrapCrossAlignment.center,
                children: [
                  Container(
                    padding: const EdgeInsets.symmetric(
                      horizontal: 10,
                      vertical: 5,
                    ),
                    decoration: BoxDecoration(
                      color: palette.clearSurface,
                      borderRadius: BorderRadius.circular(8),
                      border: Border.all(
                        color: palette.clear,
                        width: palette.borderWidth,
                      ),
                    ),
                    child: Row(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        Icon(
                          Icons.photo_library_outlined,
                          size: 15,
                          color: palette.clear,
                        ),
                        const SizedBox(width: 6),
                        Flexible(
                          child: Text(
                            'Using your local custom plate · Change in Settings',
                            style: theme.textTheme.labelSmall?.copyWith(
                              color: palette.clear,
                              fontWeight: FontWeight.w700,
                            ),
                          ),
                        ),
                      ],
                    ),
                  ),
                  Text(
                    'Pinch to zoom',
                    style: theme.textTheme.labelSmall?.copyWith(
                      color: palette.accent,
                      fontWeight: FontWeight.w700,
                    ),
                  ),
                ],
              ),
            ] else ...[
              // Pinch-to-zoom tip & attribution / non-validated notice footer
              Wrap(
                spacing: 8,
                runSpacing: 2,
                alignment: WrapAlignment.spaceBetween,
                children: [
                  Text(
                    widget.attribution,
                    style: theme.textTheme.labelSmall?.copyWith(
                      color: palette.mutedText,
                      height: 1.25,
                    ),
                  ),
                  Text(
                    'Pinch to zoom',
                    style: theme.textTheme.labelSmall?.copyWith(
                      color: palette.accent,
                      fontWeight: FontWeight.w700,
                    ),
                  ),
                ],
              ),
              if (widget.officialSourceUrl != null) ...[
                const SizedBox(height: 6),
                Wrap(
                  spacing: 8,
                  runSpacing: 8,
                  children: [
                    ActionChip(
                      key: widget.openOfficialButtonKey,
                      materialTapTargetSize: MaterialTapTargetSize.padded,
                      padding: const EdgeInsets.symmetric(
                        horizontal: 10,
                        vertical: 8,
                      ),
                      avatar: Icon(
                        Icons.open_in_new_rounded,
                        size: 16,
                        color: palette.accent,
                      ),
                      label: Text(
                        'Open Official NINDS NIHSS',
                        style: TextStyle(
                          color: palette.onSurface,
                          fontWeight: FontWeight.w700,
                        ),
                      ),
                      side: BorderSide(
                        color: palette.isHighContrast
                            ? palette.strongBorder
                            : palette.accent.withValues(alpha: 0.55),
                        width: palette.borderWidth,
                      ),
                      onPressed: _openOfficialSourceUrl,
                    ),
                    if (widget.onPickCustomImage != null)
                      ActionChip(
                        key: widget.useCustomImageButtonKey,
                        materialTapTargetSize: MaterialTapTargetSize.padded,
                        padding: const EdgeInsets.symmetric(
                          horizontal: 10,
                          vertical: 8,
                        ),
                        avatar: Icon(
                          Icons.add_photo_alternate_outlined,
                          size: 16,
                          color: palette.accent,
                        ),
                        label: Text(
                          'Use My Own Image',
                          style: TextStyle(
                            color: palette.onSurface,
                            fontWeight: FontWeight.w700,
                          ),
                        ),
                        side: BorderSide(
                          color: palette.isHighContrast
                              ? palette.strongBorder
                              : palette.border,
                          width: palette.borderWidth,
                        ),
                        onPressed: widget.onPickCustomImage,
                      ),
                  ],
                ),
              ],
            ],
          ],
        ],
      ),
    );
  }
}

class _BatheDisablingAssessmentSection extends StatelessWidget {
  const _BatheDisablingAssessmentSection({
    required this.totalScore,
    required this.completedItemCount,
    required this.isExamComplete,
    required this.isLatestExam,
    required this.examStageLabel,
    required this.isPediatric,
    required this.decisionState,
    required this.onSelectDisabling,
    required this.onToggleLandmark,
    this.onContinueToTree,
  });

  final int totalScore;
  final int completedItemCount;
  final bool isExamComplete;
  final bool isLatestExam;
  final String examStageLabel;
  final bool isPediatric;
  final CaseDecisionState decisionState;
  final ValueChanged<bool> onSelectDisabling;
  final ValueChanged<ClinicalLandmark> onToggleLandmark;
  final VoidCallback? onContinueToTree;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final palette = ClinicalPalette.of(context);
    final disabling = decisionState.disablingDeficit;
    final isMinorScore = totalScore <= 5;
    final scaleLabel = isPediatric ? 'PedNIHSS' : 'NIHSS';
    final statusBadgeColor = isExamComplete ? palette.clear : palette.caution;
    final statusBadgeSurface =
        isExamComplete ? palette.clearSurface : palette.cautionSurface;
    final statusBadgeText = isExamComplete
        ? '$scaleLabel 15-Item Exam Complete · Score $totalScore'
        : '$scaleLabel Partial Score $totalScore ($completedItemCount/${kNihssItems.length} scored)';

    final borderColor = disabling == true
        ? palette.caution
        : (disabling == false
            ? palette.accent
            : (isMinorScore
                ? palette.caution
                : (palette.isHighContrast
                    ? palette.strongBorder
                    : palette.border)));

    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        const SizedBox(height: 10),
        // Unmistakable visual step transition separating NIHSS Item 11 from BATHE
        Padding(
          key: const Key('nihss_exam_complete_divider'),
          padding: const EdgeInsets.symmetric(vertical: 6),
          child: Row(
            children: [
              Expanded(
                child: Divider(
                  color: palette.accent,
                  thickness: palette.isHighContrast ? 2.0 : 1.4,
                ),
              ),
              const SizedBox(width: 8),
              Flexible(
                flex: 4,
                child: Container(
                  padding: const EdgeInsets.symmetric(
                    horizontal: 10,
                    vertical: 6,
                  ),
                  decoration: BoxDecoration(
                    color: statusBadgeSurface,
                    borderRadius: BorderRadius.circular(20),
                    border: Border.all(
                      color: statusBadgeColor,
                      width: palette.borderWidth,
                    ),
                  ),
                  child: Row(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      Icon(
                        isExamComplete
                            ? Icons.check_circle_outline
                            : Icons.pending_outlined,
                        size: 15,
                        color: statusBadgeColor,
                      ),
                      const SizedBox(width: 6),
                      Flexible(
                        child: Text(
                          statusBadgeText,
                          textAlign: TextAlign.center,
                          style: TextStyle(
                            fontSize: 11.5,
                            fontWeight: FontWeight.w800,
                            color: statusBadgeColor,
                          ),
                        ),
                      ),
                    ],
                  ),
                ),
              ),
              const SizedBox(width: 8),
              Expanded(
                child: Divider(
                  color: palette.accent,
                  thickness: palette.isHighContrast ? 2.0 : 1.4,
                ),
              ),
            ],
          ),
        ),
        const SizedBox(height: 6),
        Container(
          key: const Key('nihss_next_step_bathe_header'),
          padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
          decoration: BoxDecoration(
            color: palette.cautionSurface,
            borderRadius: BorderRadius.circular(10),
            border: Border.all(
              color: palette.caution,
              width: palette.borderWidth,
            ),
          ),
          child: Row(
            children: [
              Icon(
                Icons.arrow_downward_rounded,
                size: 18,
                color: palette.caution,
              ),
              const SizedBox(width: 8),
              Expanded(
                child: Text(
                  'Next Step · Disabling Symptoms (2026 Table 4 BATHE)',
                  style: theme.textTheme.labelLarge?.copyWith(
                    fontWeight: FontWeight.w800,
                    color: palette.caution,
                  ),
                ),
              ),
            ],
          ),
        ),
        const SizedBox(height: 8),
        Card(
          key: const Key('nihss_bathe_card'),
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(14),
            side: BorderSide(
              color: borderColor,
              width: palette.isHighContrast ? 2.0 : 1.4,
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
                      child: Icon(
                        Icons.accessibility_new,
                        color: disabling == false
                            ? palette.accent
                            : palette.caution,
                        size: 20,
                      ),
                    ),
                    const SizedBox(width: 8),
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(
                            'Disabling Symptom Assessment (2026 AHA Table 4 BATHE)',
                            style: theme.textTheme.titleSmall?.copyWith(
                              fontWeight: FontWeight.w800,
                              color: palette.onSurface,
                            ),
                          ),
                          const SizedBox(height: 2),
                          Text(
                            !isLatestExam
                                ? '$scaleLabel $totalScore ($examStageLabel) · BATHE syncs with latest exam'
                                : (isMinorScore
                                    ? '$scaleLabel $totalScore (0–5) · Determines IVT vs DAPT in minor stroke'
                                    : '$scaleLabel $totalScore · Synced with Decision Tree'),
                            style: theme.textTheme.bodySmall?.copyWith(
                              color: isMinorScore
                                  ? palette.caution
                                  : palette.mutedText,
                              fontWeight: FontWeight.w700,
                            ),
                          ),
                        ],
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 10),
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
                      Text(
                        'If observed deficits persist, could the patient perform basic ADLs and/or return to work? Assess independent ambulation & swallowing with patient/family.',
                        style: theme.textTheme.bodySmall?.copyWith(
                          color: palette.onSurface,
                          fontWeight: FontWeight.w600,
                          height: 1.35,
                        ),
                      ),
                      const SizedBox(height: 6),
                      Text(
                        'BATHE ADLs: Bathing/dressing · Ambulating · Toileting · Hygiene · Eating',
                        style: theme.textTheme.bodySmall?.copyWith(
                          color: palette.accent,
                          fontWeight: FontWeight.w700,
                          height: 1.3,
                        ),
                      ),
                      const SizedBox(height: 6),
                      Text(
                        'Typically clearly disabling: complete hemianopsia (vision ≥2), severe aphasia (language ≥2), severe hemi-attention/extinction >1 modality (≥2), or weakness limiting sustained effort against gravity (motor ≥2).',
                        style: theme.textTheme.bodySmall?.copyWith(
                          color: palette.mutedText,
                          height: 1.32,
                        ),
                      ),
                      const SizedBox(height: 4),
                      Text(
                        'May not be clearly disabling: isolated facial droop, isolated mild aphasia (meaningful communication), mild cortical hand/hemimotor/hemisensory loss, or mild hemiataxia (can still ambulate).',
                        style: theme.textTheme.bodySmall?.copyWith(
                          color: palette.mutedText,
                          height: 1.32,
                        ),
                      ),
                    ],
                  ),
                ),
                const SizedBox(height: 12),
                LayoutBuilder(
                  builder: (context, constraints) {
                    final textScale = MediaQuery.textScalerOf(context).scale(1.0);
                    final stackButtons =
                        constraints.maxWidth < 360 || textScale >= 1.25;

                    final yesButton = FilledButton.tonalIcon(
                      key: const Key('nihss_bathe_yes_button'),
                      style: FilledButton.styleFrom(
                        backgroundColor: disabling == true
                            ? palette.cautionSurface
                            : palette.surface,
                        foregroundColor: disabling == true
                            ? palette.caution
                            : palette.onSurface,
                        side: BorderSide(
                          color: disabling == true
                              ? palette.caution
                              : (palette.isHighContrast
                                  ? palette.strongBorder
                                  : palette.border),
                          width: disabling == true
                              ? (palette.isHighContrast ? 2.2 : 1.5)
                              : palette.borderWidth,
                        ),
                        padding: const EdgeInsets.symmetric(
                          horizontal: 14,
                          vertical: 14,
                        ),
                      ),
                      onPressed: () => onSelectDisabling(true),
                      icon: const Icon(Icons.warning_amber_rounded, size: 18),
                      label: const Text(
                        'YES — Disabling',
                        textAlign: TextAlign.center,
                        style: TextStyle(fontWeight: FontWeight.w800),
                      ),
                    );

                    final noButton = FilledButton.tonalIcon(
                      key: const Key('nihss_bathe_no_button'),
                      style: FilledButton.styleFrom(
                        backgroundColor: disabling == false
                            ? palette.accentSurface
                            : palette.surface,
                        foregroundColor: disabling == false
                            ? palette.accent
                            : palette.onSurface,
                        side: BorderSide(
                          color: disabling == false
                              ? palette.accent
                              : (palette.isHighContrast
                                  ? palette.strongBorder
                                  : palette.border),
                          width: disabling == false
                              ? (palette.isHighContrast ? 2.2 : 1.5)
                              : palette.borderWidth,
                        ),
                        padding: const EdgeInsets.symmetric(
                          horizontal: 14,
                          vertical: 14,
                        ),
                      ),
                      onPressed: () => onSelectDisabling(false),
                      icon: const Icon(Icons.check_circle_outline, size: 18),
                      label: const Text(
                        'NO — Non-Disabling',
                        textAlign: TextAlign.center,
                        style: TextStyle(fontWeight: FontWeight.w800),
                      ),
                    );

                    if (stackButtons) {
                      return Column(
                        crossAxisAlignment: CrossAxisAlignment.stretch,
                        children: [
                          yesButton,
                          const SizedBox(height: 8),
                          noButton,
                        ],
                      );
                    }

                    return Row(
                      children: [
                        Expanded(child: yesButton),
                        const SizedBox(width: 10),
                        Expanded(child: noButton),
                      ],
                    );
                  },
                ),
                const SizedBox(height: 14),
                Text(
                  'Optional Coarse Clinical Landmarks (Zero-PHI)',
                  style: theme.textTheme.labelSmall?.copyWith(
                    color: palette.mutedText,
                    fontWeight: FontWeight.w700,
                  ),
                ),
                const SizedBox(height: 6),
                Wrap(
                  spacing: 6,
                  runSpacing: 6,
                  children: [
                    for (final lm in ClinicalLandmark.values)
                      FilterChip(
                        label: Text(lm.label),
                        selected: decisionState.selectedLandmarks.contains(lm),
                        onSelected: (_) => onToggleLandmark(lm),
                      ),
                  ],
                ),
              ],
            ),
          ),
        ),
        if (onContinueToTree != null) ...[
          const SizedBox(height: 12),
          FilledButton.icon(
            key: const Key('nihss_continue_to_tree_button'),
            onPressed: onContinueToTree,
            style: FilledButton.styleFrom(
              padding: const EdgeInsets.symmetric(vertical: 14, horizontal: 16),
              textStyle: const TextStyle(
                fontSize: 15.5,
                fontWeight: FontWeight.w800,
              ),
            ),
            icon: const Icon(Icons.arrow_forward_rounded),
            iconAlignment: IconAlignment.end,
            label: const Text(
              'Continue to Decision Tree',
              textAlign: TextAlign.center,
            ),
          ),
        ],
      ],
    );
  }
}
