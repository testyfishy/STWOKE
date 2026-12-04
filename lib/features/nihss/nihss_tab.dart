import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:intl/intl.dart';
import 'package:material_ui/material_ui.dart';

import '../../app/theme/app_theme.dart';
import '../../core/speech/bedside_tts_service.dart';
import '../../domain/models/case_package.dart';
import '../../domain/models/clinical_enums.dart';
import '../../domain/models/nihss_models.dart';
import '../../state/app_providers.dart';

class NihssTab extends ConsumerStatefulWidget {
  const NihssTab({super.key, required this.casePackage});

  final CasePackage casePackage;

  @override
  ConsumerState<NihssTab> createState() => _NihssTabState();
}

class _NihssTabState extends ConsumerState<NihssTab> {
  int _selectedExamIndex = 0;
  bool _spanishMode = false;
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

  Future<void> _setSpanishMode(bool enabled) async {
    if (_spanishMode == enabled) return;
    if (!enabled) {
      await ref.read(bedsideTtsProvider).stop();
    }
    if (!mounted) return;
    setState(() {
      _spanishMode = enabled;
      if (!enabled) _activeSpokenPhrase = null;
    });
  }

  Future<void> _speakSpanishPrompt(String text) async {
    setState(() => _activeSpokenPhrase = text);
    await ref.read(bedsideTtsProvider).speakSpanish(text);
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
        initialSpanishMode: _spanishMode,
        onSpanishModeChanged: (enabled) {
          if (mounted) {
            setState(() {
              _spanishMode = enabled;
              if (!enabled) _activeSpokenPhrase = null;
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
        // Compact Serial NIHSS Strip + Score Summary + EN | ES Toggle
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
              // Serial exams horizontal bar + pinned compact EN | ES toggle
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
                  _LanguageToggle(
                    spanishMode: _spanishMode,
                    onChanged: _setSpanishMode,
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
                              exam.severityLabel,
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
              if (_spanishMode) ...[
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
                          'Español bedside command aid (offline on-device voice) — does not replace a qualified medical interpreter.',
                          style: Theme.of(context).textTheme.labelSmall?.copyWith(
                                color: palette.onSurface,
                                fontWeight: FontWeight.w600,
                                height: 1.25,
                              ),
                        ),
                      ),
                      if (_activeSpokenPhrase != null) ...[
                        const SizedBox(width: 6),
                        InkWell(
                          onTap: _stopSpeech,
                          borderRadius: BorderRadius.circular(6),
                          child: Tooltip(
                            message: 'Stop voice',
                            child: Padding(
                              padding: const EdgeInsets.all(4),
                              child: Icon(
                                Icons.stop_circle_outlined,
                                size: 18,
                                color: palette.accent,
                              ),
                            ),
                          ),
                        ),
                      ],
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

        // Rapid 1-tap NIHSS item list
        Expanded(
          child: ListView.separated(
            padding: const EdgeInsets.fromLTRB(12, 12, 12, 28),
            itemCount: kNihssItems.length,
            separatorBuilder: (_, _) => const SizedBox(height: 10),
            itemBuilder: (context, index) {
              final item = kNihssItems[index];
              final selectedScore = exam.scores[item.code];
              final isUntestable = exam.untestableItems.contains(item.code);
              final itemDelta = diff?.itemDeltas[item.code];

              VoidCallback? onOpenStimuli;
              String? stimuliButtonLabel;
              if (item.code == '9') {
                onOpenStimuli = () => _showBedsideStimuliSheet(initialTabIndex: 0);
                stimuliButtonLabel = _spanishMode ? 'Language Plates (ES)' : 'Language Plates';
              } else if (item.code == '10') {
                onOpenStimuli = () => _showBedsideStimuliSheet(initialTabIndex: 3);
                stimuliButtonLabel = _spanishMode ? 'Word List (ES)' : 'Word List';
              }

              return _NihssItemCard(
                item: item,
                isPediatric: isPediatric,
                spanishMode: _spanishMode,
                activeSpokenPhrase: _activeSpokenPhrase,
                onSpeakSpanish: _speakSpanishPrompt,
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

class _LanguageToggle extends StatelessWidget {
  const _LanguageToggle({
    required this.spanishMode,
    required this.onChanged,
    this.keyPrefix = 'nihss_lang',
  });

  final bool spanishMode;
  final ValueChanged<bool> onChanged;
  final String keyPrefix;

  @override
  Widget build(BuildContext context) {
    final palette = ClinicalPalette.of(context);
    return Container(
      decoration: BoxDecoration(
        color: palette.surface,
        borderRadius: BorderRadius.circular(10),
        border: Border.all(
          color: palette.isHighContrast ? palette.strongBorder : palette.border,
          width: palette.borderWidth,
        ),
      ),
      padding: const EdgeInsets.all(2),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          _LangPill(
            key: Key('${keyPrefix}_en'),
            label: 'EN',
            selected: !spanishMode,
            tooltip: 'English bedside cues only',
            onTap: () => onChanged(false),
          ),
          _LangPill(
            key: Key('${keyPrefix}_es'),
            label: 'ES',
            selected: spanishMode,
            tooltip: 'Show Español bedside prompts & offline voice',
            onTap: () => onChanged(true),
          ),
        ],
      ),
    );
  }
}

class _LangPill extends StatelessWidget {
  const _LangPill({
    super.key,
    required this.label,
    required this.selected,
    required this.tooltip,
    required this.onTap,
  });

  final String label;
  final bool selected;
  final String tooltip;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final palette = ClinicalPalette.of(context);
    return Tooltip(
      message: tooltip,
      child: InkWell(
        onTap: onTap,
        borderRadius: BorderRadius.circular(7),
        child: AnimatedContainer(
          duration: const Duration(milliseconds: 120),
          padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
          decoration: BoxDecoration(
            color: selected ? palette.accent : Colors.transparent,
            borderRadius: BorderRadius.circular(7),
          ),
          child: Text(
            label,
            style: TextStyle(
              fontSize: 11.5,
              fontWeight: FontWeight.w800,
              color: selected ? Theme.of(context).colorScheme.onPrimary : palette.mutedText,
            ),
          ),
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
    required this.spanishMode,
    required this.activeSpokenPhrase,
    required this.onSpeakSpanish,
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
  final bool spanishMode;
  final String? activeSpokenPhrase;
  final ValueChanged<String> onSpeakSpanish;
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
            if (spanishMode && item.spanishPrompts.isNotEmpty) ...[
              const SizedBox(height: 8),
              Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  for (var i = 0; i < item.spanishPrompts.length; i++) ...[
                    _SpanishPromptChip(
                      prompt: item.spanishPrompts[i],
                      isActive: activeSpokenPhrase == item.spanishPrompts[i].spanish,
                      onSpeak: () => onSpeakSpanish(item.spanishPrompts[i].spanish),
                    ),
                    if (i < item.spanishPrompts.length - 1) const SizedBox(height: 6),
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

class _SpanishPromptChip extends StatelessWidget {
  const _SpanishPromptChip({
    required this.prompt,
    required this.isActive,
    required this.onSpeak,
  });

  final NihssSpanishPrompt prompt;
  final bool isActive;
  final VoidCallback onSpeak;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final palette = ClinicalPalette.of(context);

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
                child: Text(
                  prompt.spanish,
                  style: theme.textTheme.bodySmall?.copyWith(
                    fontStyle: FontStyle.italic,
                    fontWeight: isActive ? FontWeight.w700 : FontWeight.w600,
                    color: palette.onSurface,
                    height: 1.3,
                  ),
                ),
              ),
              const SizedBox(width: 8),
              Semantics(
                button: true,
                label: 'Speak Spanish: ${prompt.spanish}',
                child: Tooltip(
                  message: 'Speak: ${prompt.spanish}',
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
    this.initialSpanishMode = false,
    this.onSpanishModeChanged,
  });

  final int initialTabIndex;
  final bool initialSpanishMode;
  final ValueChanged<bool>? onSpanishModeChanged;

  @override
  ConsumerState<_BedsideStimuliSheet> createState() => _BedsideStimuliSheetState();
}

class _BedsideStimuliSheetState extends ConsumerState<_BedsideStimuliSheet> {
  late bool _spanishMode;
  String? _activeSpokenText;
  BedsideTtsService? _ttsService;

  @override
  void initState() {
    super.initState();
    _spanishMode = widget.initialSpanishMode;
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

  Future<void> _setSpanishMode(bool enabled) async {
    if (_spanishMode == enabled) return;
    if (!enabled) {
      await ref.read(bedsideTtsProvider).stop();
    }
    if (!mounted) return;
    setState(() {
      _spanishMode = enabled;
      if (!enabled) _activeSpokenText = null;
    });
    widget.onSpanishModeChanged?.call(enabled);
  }

  Future<void> _speak(String text) async {
    setState(() => _activeSpokenText = text);
    await ref.read(bedsideTtsProvider).speakSpanish(text);
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final palette = ClinicalPalette.of(context);
    final safeInitial = widget.initialTabIndex.clamp(0, 3);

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
                            _spanishMode
                                ? 'Español NIHSS · Domínguez et al. (Stroke 2006)'
                                : 'STWOKE Plates · NINDS March 2025',
                            style: theme.textTheme.bodySmall?.copyWith(
                              color: palette.mutedText,
                            ),
                          ),
                        ],
                      ),
                    ),
                    const SizedBox(width: 6),
                    _LanguageToggle(
                      spanishMode: _spanishMode,
                      onChanged: _setSpanishMode,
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
                      semanticLabel:
                          'Original STWOKE bedside action scene illustration for language description',
                      examinerHint: _spanishMode
                          ? 'Item 9 (Escena · Español): Pida al paciente que describa lo que sucede en la imagen.'
                          : 'Item 9 (Action Scene): Ask patient to describe what is happening in the picture.',
                      attribution:
                          'Original, non-validated line art created with AI assistance for STWOKE.',
                    ),
                    _StimulusPlateTab(
                      assetPath: kNihssStwokeNamingAsset,
                      semanticLabel:
                          'Original STWOKE bedside object-naming illustration sheet',
                      examinerHint: _spanishMode
                          ? 'Item 9 (Objetos · Español): Pida al paciente que nombre cada objeto.'
                          : 'Item 9 (Object Naming): Ask patient to name each object shown.',
                      attribution:
                          'Original, non-validated line art created with AI assistance for STWOKE.',
                    ),
                    if (_spanishMode)
                      _SpanishStimulusListTab(
                        examinerHint:
                            'Item 9 (Reading · Español): Ask patient to read all 5 validated Spanish sentences aloud.',
                        items: kNihssSpanishSentences,
                        isWordList: false,
                        activeSpokenText: _activeSpokenText,
                        onSpeak: _speak,
                        attribution:
                            'Domínguez et al. (Stroke 2006) · Montaner & Álvarez-Sabín (Med Clin 2006)',
                      )
                    else
                      const _StimulusPlateTab(
                        assetPath: kNihss2025SentencesAsset,
                        semanticLabel:
                            'March 2025 NIHSS Item 9 Standard Reading Sentences card',
                        examinerHint:
                            'Item 9 (Reading): Ask patient to read all 5 standard sentences aloud.',
                        attribution:
                            'NINDS Know Stroke NIHSS (March 2025, p. 12) · NIH/NINDS Public Domain',
                      ),
                    if (_spanishMode)
                      _SpanishStimulusListTab(
                        examinerHint:
                            'Item 10 (Dysarthria · Español): Tap any word to play aloud so the patient can repeat it.',
                        items: kNihssSpanishWords,
                        isWordList: true,
                        activeSpokenText: _activeSpokenText,
                        onSpeak: _speak,
                        attribution:
                            'Domínguez et al. (Stroke 2006) · Montaner & Álvarez-Sabín (Med Clin 2006)',
                      )
                    else
                      const _StimulusPlateTab(
                        assetPath: kNihss2025WordsAsset,
                        semanticLabel:
                            'March 2025 NIHSS Item 10 Dysarthria 7-word list including CATERPILLAR',
                        examinerHint:
                            'Item 10 (Dysarthria · 7 Words): MAMA · TIP-TOP · FIFTY-FIFTY · THANKS · HUCKLEBERRY · BASEBALL PLAYER · CATERPILLAR',
                        attribution:
                            'NINDS Know Stroke NIHSS (March 2025, p. 13) · NIH/NINDS Public Domain',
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

class _SpanishStimulusListTab extends StatelessWidget {
  const _SpanishStimulusListTab({
    required this.examinerHint,
    required this.items,
    required this.isWordList,
    required this.activeSpokenText,
    required this.onSpeak,
    required this.attribution,
  });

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
                            child: Text(
                              text,
                              style: TextStyle(
                                color: Colors.black,
                                fontSize: isWordList ? 24 : 21,
                                fontWeight: isWordList ? FontWeight.w900 : FontWeight.w700,
                                letterSpacing: isWordList ? 0.8 : 0.1,
                                height: 1.25,
                              ),
                            ),
                          ),
                          const SizedBox(width: 10),
                          Semantics(
                            button: true,
                            label: 'Speak Spanish stimulus: $text',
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

class _StimulusPlateTab extends StatefulWidget {
  const _StimulusPlateTab({
    required this.assetPath,
    required this.semanticLabel,
    required this.examinerHint,
    required this.attribution,
  });

  final String assetPath;
  final String semanticLabel;
  final String examinerHint;
  final String attribution;

  @override
  State<_StimulusPlateTab> createState() => _StimulusPlateTabState();
}

class _StimulusPlateTabState extends State<_StimulusPlateTab> {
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
                      child: Image.asset(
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
          // Pinch-to-zoom tip & attribution footer
          Wrap(
            spacing: 8,
            runSpacing: 2,
            alignment: WrapAlignment.spaceBetween,
            children: [
              Text(
                widget.attribution,
                style: theme.textTheme.labelSmall?.copyWith(
                  color: palette.mutedText,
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
        ],
      ),
    );
  }
}
