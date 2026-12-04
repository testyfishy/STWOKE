import 'dart:io';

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
  });

  final CasePackage casePackage;
  final VoidCallback? onContinueToTree;

  @override
  ConsumerState<NihssTab> createState() => _NihssTabState();
}

class _NihssTabState extends ConsumerState<NihssTab> {
  int _selectedExamIndex = 0;
  NihssBedsideLanguage _language = NihssBedsideLanguage.en;
  String? _activeSpokenPhrase;
  BedsideTtsService? _ttsService;

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    _ttsService = ref.read(bedsideTtsProvider);
  }

  @override
  void dispose() {
    _ttsService?.stop();
    super.dispose();
  }

  @override
  void didUpdateWidget(covariant NihssTab oldWidget) {
    super.didUpdateWidget(oldWidget);
    final len = widget.casePackage.nihssHistory.length;
    if (len > 0 && _selectedExamIndex >= len) {
      _selectedExamIndex = len - 1;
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
    final nextScores = Map<String, int>.from(exam.scores);
    final nextUntestable = Set<String>.from(exam.untestableItems);

    if (untestable) {
      nextScores[code] = 0;
      nextUntestable.add(code);
    } else if (score != null) {
      nextScores[code] = score;
      nextUntestable.remove(code);
    }

    final updatedExam = exam.copyWith(
      scores: nextScores,
      untestableItems: nextUntestable,
    );
    final history = List<NihssAssessment>.from(widget.casePackage.nihssHistory);
    history[_selectedExamIndex] = updatedExam;

    await ref.read(casesProvider.notifier).updateCase(
          widget.casePackage.copyWith(nihssHistory: history),
        );
  }

  Future<void> _copyPreviousExamScores(
    NihssAssessment current,
    NihssAssessment previous,
  ) async {
    final updated = current.copyWith(
      scores: Map<String, int>.from(previous.scores),
      untestableItems: Set<String>.from(previous.untestableItems),
    );
    final history = List<NihssAssessment>.from(widget.casePackage.nihssHistory);
    history[_selectedExamIndex] = updated;
    await ref.read(casesProvider.notifier).updateCase(
          widget.casePackage.copyWith(nihssHistory: history),
        );
  }

  Future<void> _resetCurrentExam(NihssAssessment current) async {
    final updated = current.copyWith(scores: const {}, untestableItems: const {});
    final history = List<NihssAssessment>.from(widget.casePackage.nihssHistory);
    history[_selectedExamIndex] = updated;
    await ref.read(casesProvider.notifier).updateCase(
          widget.casePackage.copyWith(nihssHistory: history),
        );
  }

  Future<void> _setDisablingDeficit(bool disabling) async {
    final ds = widget.casePackage.decisionState;
    await ref.read(casesProvider.notifier).updateCase(
          widget.casePackage.copyWith(
            decisionState: ds.copyWith(disablingDeficit: disabling),
          ),
        );
  }

  Future<void> _toggleClinicalLandmark(ClinicalLandmark landmark) async {
    final ds = widget.casePackage.decisionState;
    final next = Set<ClinicalLandmark>.from(ds.selectedLandmarks);
    if (next.contains(landmark)) {
      next.remove(landmark);
    } else {
      next.add(landmark);
    }
    await ref.read(casesProvider.notifier).updateCase(
          widget.casePackage.copyWith(
            decisionState: ds.copyWith(selectedLandmarks: next),
          ),
        );
  }

  Future<void> _promptAddSerialExam() async {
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

    if (chosen != null) {
      await ref.read(casesProvider.notifier).addSerialNihss(widget.casePackage.id, chosen);
      if (mounted) {
        setState(() {
          _selectedExamIndex = widget.casePackage.nihssHistory.length;
        });
      }
    }
  }

  void _showBedsideStimuliSheet({int initialTabIndex = 0}) {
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

    final safeIdx = _selectedExamIndex.clamp(0, history.length - 1);
    final exam = history[safeIdx];
    final baseline = history.first;
    final diff = safeIdx > 0 ? exam.diffAgainst(baseline) : null;
    final previousExam = safeIdx > 0 ? history[safeIdx - 1] : null;

    return Column(
      children: [
        // Compact Serial NIHSS Strip + Score Summary + Language Selector
        Container(
          width: double.infinity,
          padding: const EdgeInsets.fromLTRB(12, 10, 12, 10),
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
              // Serial exams horizontal bar + pinned compact Language selector
              Row(
                crossAxisAlignment: CrossAxisAlignment.center,
                children: [
                  Expanded(
                    child: SingleChildScrollView(
                      scrollDirection: Axis.horizontal,
                      child: Row(
                        children: [
                          for (var i = 0; i < history.length; i++) ...[
                            ChoiceChip(
                              selected: i == safeIdx,
                              label: Text(
                                '${history[i].stageLabel}: ${history[i].totalScore}',
                                style: TextStyle(
                                  fontWeight: i == safeIdx ? FontWeight.w700 : FontWeight.w500,
                                ),
                              ),
                              onSelected: (_) => setState(() => _selectedExamIndex = i),
                            ),
                            const SizedBox(width: 8),
                          ],
                          ActionChip(
                            avatar: const Icon(Icons.add, size: 16),
                            label: const Text('Serial'),
                            onPressed: _promptAddSerialExam,
                          ),
                        ],
                      ),
                    ),
                  ),
                  const SizedBox(width: 8),
                  _LanguageSelector(
                    language: _language,
                    onChanged: _setLanguage,
                    keyPrefix: 'nihss_lang',
                  ),
                ],
              ),
              const SizedBox(height: 8),
              // Live Score + Completion + Actions (overflow-safe at 1.3x text scale)
              Row(
                crossAxisAlignment: CrossAxisAlignment.center,
                children: [
                  Container(
                    padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 6),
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
                          isPediatric ? 'PedNIHSS ' : 'NIHSS ',
                          style: TextStyle(
                            fontSize: 11,
                            fontWeight: FontWeight.w700,
                            color: modeColor,
                          ),
                        ),
                        Text(
                          '${exam.totalScore}',
                          style: TextStyle(
                            fontSize: 21,
                            fontWeight: FontWeight.w900,
                            color: modeColor,
                          ),
                        ),
                      ],
                    ),
                  ),
                  const SizedBox(width: 10),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Wrap(
                          spacing: 6,
                          runSpacing: 4,
                          crossAxisAlignment: WrapCrossAlignment.center,
                          children: [
                            Text(
                              summarizeNihssDeficits(exam),
                              key: const Key('nihss_deficit_summary'),
                              maxLines: 2,
                              overflow: TextOverflow.ellipsis,
                              style: TextStyle(
                                fontWeight: FontWeight.w700,
                                fontSize: 13,
                                color: palette.onSurface,
                              ),
                            ),
                            if (diff != null) _DeltaBadge(delta: diff.totalDelta),
                          ],
                        ),
                        const SizedBox(height: 2),
                        Text(
                          '${exam.completedItemCount}/${kNihssItems.length} scored · ${_formatExamStamp(exam, use24h)}',
                          style: Theme.of(context)
                              .textTheme
                              .bodySmall
                              ?.copyWith(color: palette.mutedText),
                        ),
                      ],
                    ),
                  ),
                  IconButton(
                    tooltip: 'Bedside Stimuli (March 2025 NINDS)',
                    visualDensity: VisualDensity.compact,
                    icon: Icon(Icons.photo_library_outlined, color: palette.accent),
                    onPressed: () => _showBedsideStimuliSheet(initialTabIndex: 0),
                  ),
                  PopupMenuButton<String>(
                    padding: EdgeInsets.zero,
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
                const SizedBox(height: 8),
                Container(
                  width: double.infinity,
                  padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 6),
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
                          style: Theme.of(context).textTheme.labelSmall?.copyWith(
                                color: palette.onSurface,
                                fontWeight: FontWeight.w600,
                                height: 1.25,
                              ),
                        ),
                      ),
                      const SizedBox(width: 6),
                      InkWell(
                        key: const Key('nihss_tts_stop_button'),
                        onTap: _stopSpeech,
                        borderRadius: BorderRadius.circular(6),
                        child: Tooltip(
                          message: 'Stop voice',
                          child: Padding(
                            padding: const EdgeInsets.all(4),
                            child: Icon(
                              Icons.stop_circle_outlined,
                              size: 18,
                              color: _activeSpokenPhrase != null
                                  ? palette.accent
                                  : palette.mutedText,
                            ),
                          ),
                        ),
                      ),
                    ],
                  ),
                ),
              ],
              if (diff != null && diff.itemDeltas.isNotEmpty) ...[
                const SizedBox(height: 6),
                Text(
                  'Changed vs ${baseline.stageLabel}: ${diff.itemDeltas.entries.map((e) => '${e.key} (${e.value > 0 ? '+${e.value}' : '${e.value}'})').join(', ')}',
                  style: Theme.of(context).textTheme.bodySmall?.copyWith(
                        color: diff.totalDelta <= 0 ? palette.clear : palette.caution,
                        fontWeight: FontWeight.w600,
                      ),
                ),
              ],
            ],
          ),
        ),

        // Rapid 1-tap NIHSS item list + unified 2026 AHA Table 4 BATHE footer
        Expanded(
          child: ListView.separated(
            key: const Key('nihss_items_list'),
            padding: const EdgeInsets.fromLTRB(12, 12, 12, 32),
            itemCount: kNihssItems.length + 1,
            separatorBuilder: (_, _) => const SizedBox(height: 10),
            itemBuilder: (context, index) {
              if (index == kNihssItems.length) {
                return _BatheDisablingAssessmentSection(
                  totalScore: exam.totalScore,
                  isPediatric: isPediatric,
                  decisionState: pkg.decisionState,
                  onSelectDisabling: _setDisablingDeficit,
                  onToggleLandmark: _toggleClinicalLandmark,
                  onContinueToTree: widget.onContinueToTree,
                );
              }

              final item = kNihssItems[index];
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
        padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 5),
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
              size: 14,
              color: isNonEnglish ? foreground : palette.accent,
            ),
            const SizedBox(width: 4),
            Text(
              language.code,
              style: TextStyle(
                fontSize: 11.5,
                fontWeight: FontWeight.w800,
                color: foreground,
              ),
            ),
            Icon(
              Icons.arrow_drop_down_rounded,
              size: 16,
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
                      visualDensity: VisualDensity.compact,
                      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 6),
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
                      style: const TextStyle(fontSize: 12, fontWeight: FontWeight.w700),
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
                final minPillWidth = textScale > 1.12 ? 66.0 : 52.0;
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
        padding: const EdgeInsets.symmetric(vertical: 8, horizontal: 4),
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
                fontSize: 9.5,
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
  });

  final int initialTabIndex;
  final NihssBedsideLanguage initialLanguage;
  final ValueChanged<NihssBedsideLanguage>? onLanguageChanged;

  @override
  ConsumerState<_BedsideStimuliSheet> createState() => _BedsideStimuliSheetState();
}

class _BedsideStimuliSheetState extends ConsumerState<_BedsideStimuliSheet> {
  late NihssBedsideLanguage _language;
  String? _activeSpokenText;
  BedsideTtsService? _ttsService;

  @override
  void initState() {
    super.initState();
    _language = widget.initialLanguage;
  }

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    _ttsService = ref.read(bedsideTtsProvider);
  }

  @override
  void dispose() {
    _ttsService?.stop();
    super.dispose();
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

  Future<void> _pickCustomPlate(String slotName) async {
    final savedPath = await ref
        .read(localPlateServiceProvider)
        .pickAndSavePlateImage(slotName);
    if (savedPath == null || savedPath.trim().isEmpty) return;

    final notifier = ref.read(privacySettingsProvider.notifier);
    if (slotName == kCustomScenePlateSlot) {
      await notifier.setCustomSceneImagePath(savedPath);
    } else if (slotName == kCustomNamingPlateSlot) {
      await notifier.setCustomNamingImagePath(savedPath);
    }
    if (!mounted) return;
    final label = slotName == kCustomScenePlateSlot ? 'Scene' : 'Naming';
    ScaffoldMessenger.maybeOf(context)
      ?..hideCurrentSnackBar()
      ..showSnackBar(
        SnackBar(
          content: Text('Saved local custom $label plate on this device.'),
          duration: const Duration(seconds: 2),
        ),
      );
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final palette = ClinicalPalette.of(context);
    final settings = ref.watch(privacySettingsProvider);
    final safeInitial = widget.initialTabIndex.clamp(0, 3);
    final isEnglish = _language == NihssBedsideLanguage.en;
    final sentences = _language.readingSentences;
    final words = _language.dysarthriaWords;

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
              Padding(
                padding: const EdgeInsets.fromLTRB(16, 10, 8, 4),
                child: Row(
                  crossAxisAlignment: CrossAxisAlignment.center,
                  children: [
                    Icon(Icons.photo_library_outlined, color: palette.accent, size: 22),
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
                      tooltip: 'Close stimuli viewer',
                      visualDensity: VisualDensity.compact,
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
                dividerColor: palette.isHighContrast ? palette.strongBorder : palette.border,
                labelStyle: const TextStyle(fontWeight: FontWeight.w700),
                tabs: const [
                  Tab(text: 'Scene'),
                  Tab(text: 'Naming'),
                  Tab(text: 'Sentences'),
                  Tab(text: 'Words'),
                ],
              ),
              Expanded(
                child: TabBarView(
                  // Prevent horizontal tab swipes from fighting InteractiveViewer pan when zoomed
                  physics: const NeverScrollableScrollPhysics(),
                  children: [
                    _StimulusPlateTab(
                      assetPath: kNihssStwokeSceneAsset,
                      customImagePath: settings.customSceneImagePath,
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
                      customImagePath: settings.customNamingImagePath,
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
                      const _StimulusPlateTab(
                        assetPath: kNihss2025SentencesAsset,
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
                      )
                    else
                      _UnavailableStimulusTab(
                        title: 'Item 9 Reading Sentences (${_language.bannerName})',
                        note: _language.unavailableStimuliNote ??
                            'Validated reading sentences for this language are not bundled offline.',
                        attribution: _language.sentencesAttribution,
                      ),
                    if (isEnglish)
                      const _StimulusPlateTab(
                        assetPath: kNihss2025WordsAsset,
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
  });

  final NihssBedsideLanguage language;
  final String examinerHint;
  final List<String> items;
  final bool isWordList;
  final String? activeSpokenText;
  final ValueChanged<String> onSpeak;
  final String attribution;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final palette = ClinicalPalette.of(context);
    final textDir = language.isRtl ? TextDirection.rtl : TextDirection.ltr;

    return Padding(
      padding: const EdgeInsets.fromLTRB(14, 10, 14, 12),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Text(
            examinerHint,
            style: theme.textTheme.bodySmall?.copyWith(
              color: palette.onSurface,
              fontWeight: FontWeight.w600,
              height: 1.3,
            ),
          ),
          const SizedBox(height: 8),
          // High-contrast white bedside reading/repeat card so dark mode never obscures patient stimuli
          Expanded(
            child: Container(
              decoration: BoxDecoration(
                color: Colors.white,
                borderRadius: BorderRadius.circular(14),
                border: Border.all(
                  color: palette.isHighContrast ? palette.strongBorder : palette.border,
                  width: palette.isHighContrast ? 2.0 : 1.2,
                ),
              ),
              child: ListView.separated(
                padding: const EdgeInsets.all(14),
                itemCount: items.length,
                separatorBuilder: (_, _) => const Divider(
                  height: 14,
                  color: Color(0xFFD6DCE5),
                ),
                itemBuilder: (context, index) {
                  final text = items[index];
                  final isActive = activeSpokenText == text;
                  return InkWell(
                    onTap: () => onSpeak(text),
                    borderRadius: BorderRadius.circular(10),
                    child: Container(
                      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 10),
                      decoration: BoxDecoration(
                        color: isActive ? const Color(0xFFE8F1FD) : Colors.transparent,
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
                                textAlign: language.isRtl ? TextAlign.right : TextAlign.left,
                                style: TextStyle(
                                  color: Colors.black,
                                  fontSize: isWordList ? 24 : 21,
                                  fontWeight: isWordList ? FontWeight.w900 : FontWeight.w700,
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
                                padding: const EdgeInsets.all(8),
                                decoration: BoxDecoration(
                                  color: isActive
                                      ? const Color(0xFF0B57D0)
                                      : const Color(0xFFE8F1FD),
                                  borderRadius: BorderRadius.circular(10),
                                ),
                                child: Icon(
                                  isActive
                                      ? Icons.graphic_eq_rounded
                                      : Icons.volume_up_rounded,
                                  size: 20,
                                  color: isActive
                                      ? Colors.white
                                      : const Color(0xFF0B57D0),
                                ),
                              ),
                            ),
                          ),
                        ],
                      ),
                    ),
                  );
                },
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
    this.customImagePath,
    this.officialSourceUrl,
    this.openOfficialButtonKey,
    this.useCustomImageButtonKey,
    this.onPickCustomImage,
  });

  final String assetPath;
  final String semanticLabel;
  final String examinerHint;
  final String attribution;
  final String? customImagePath;
  final String? officialSourceUrl;
  final Key? openOfficialButtonKey;
  final Key? useCustomImageButtonKey;
  final VoidCallback? onPickCustomImage;

  @override
  ConsumerState<_StimulusPlateTab> createState() => _StimulusPlateTabState();
}

class _StimulusPlateTabState extends ConsumerState<_StimulusPlateTab> {
  final TransformationController _transformationController = TransformationController();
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

  File? _resolveExistingCustomFile(String? path) {
    final trimmed = path?.trim();
    if (trimmed == null || trimmed.isEmpty) return null;
    final file = File(trimmed);
    return file.existsSync() ? file : null;
  }

  Future<void> _openOfficialSourceUrl() async {
    final url = widget.officialSourceUrl;
    if (url == null) return;
    final launched = await ref.read(localPlateServiceProvider).openExternalUrl(url);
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
    final customFile = _resolveExistingCustomFile(widget.customImagePath);
    final hasCustomImage = customFile != null;

    return Padding(
      padding: const EdgeInsets.fromLTRB(14, 10, 14, 12),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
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
                    visualDensity: VisualDensity.compact,
                    padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
                  ),
                  child: const Text('Reset', style: TextStyle(fontSize: 12)),
                ),
              ],
            ],
          ),
          const SizedBox(height: 8),
          // High-contrast white stimulus plate so dark mode never obscures illustrations
          Expanded(
            child: Container(
              decoration: BoxDecoration(
                color: Colors.white,
                borderRadius: BorderRadius.circular(14),
                border: Border.all(
                  color: palette.isHighContrast ? palette.strongBorder : palette.border,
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
                              customFile,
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
          const SizedBox(height: 8),
          if (hasCustomImage) ...[
            Wrap(
              spacing: 8,
              runSpacing: 4,
              alignment: WrapAlignment.spaceBetween,
              crossAxisAlignment: WrapCrossAlignment.center,
              children: [
                Container(
                  padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 5),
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
                runSpacing: 6,
                children: [
                  ActionChip(
                    key: widget.openOfficialButtonKey,
                    visualDensity: VisualDensity.compact,
                    materialTapTargetSize: MaterialTapTargetSize.shrinkWrap,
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
                      visualDensity: VisualDensity.compact,
                      materialTapTargetSize: MaterialTapTargetSize.shrinkWrap,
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
      ),
    );
  }
}

class _BatheDisablingAssessmentSection extends StatelessWidget {
  const _BatheDisablingAssessmentSection({
    required this.totalScore,
    required this.isPediatric,
    required this.decisionState,
    required this.onSelectDisabling,
    required this.onToggleLandmark,
    this.onContinueToTree,
  });

  final int totalScore;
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
                    vertical: 5,
                  ),
                  decoration: BoxDecoration(
                    color: palette.clearSurface,
                    borderRadius: BorderRadius.circular(20),
                    border: Border.all(
                      color: palette.clear,
                      width: palette.borderWidth,
                    ),
                  ),
                  child: Row(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      Icon(
                        Icons.check_circle_outline,
                        size: 15,
                        color: palette.clear,
                      ),
                      const SizedBox(width: 6),
                      Flexible(
                        child: Text(
                          '${isPediatric ? "PedNIHSS" : "NIHSS"} 15-Item Exam Complete · Score $totalScore',
                          textAlign: TextAlign.center,
                          style: TextStyle(
                            fontSize: 11.5,
                            fontWeight: FontWeight.w800,
                            color: palette.clear,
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
                            isMinorScore
                                ? '${isPediatric ? "PedNIHSS" : "NIHSS"} $totalScore (0–5) · Determines IVT vs DAPT in minor stroke'
                                : '${isPediatric ? "PedNIHSS" : "NIHSS"} $totalScore · Synced with Decision Tree',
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
