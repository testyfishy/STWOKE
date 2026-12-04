class NihssScoreOption {
  const NihssScoreOption({
    required this.score,
    required this.shortLabel,
    required this.detail,
    this.pediatricDetail,
  });

  final int score;
  final String shortLabel;
  final String detail;
  final String? pediatricDetail;

  String descriptionFor({required bool isPediatric}) {
    if (isPediatric && pediatricDetail != null) return pediatricDetail!;
    return detail;
  }
}

class NihssSpanishPrompt {
  const NihssSpanishPrompt({
    required this.spanish,
    required this.englishGloss,
  });

  final String spanish;
  final String englishGloss;
}

class NihssItemDefinition {
  const NihssItemDefinition({
    required this.code,
    required this.title,
    required this.bedsideCue,
    this.pediatricCue,
    required this.options,
    this.allowUntestable = false,
    this.spanishPrompts = const [],
  });

  final String code;
  final String title;
  final String bedsideCue;
  final String? pediatricCue;
  final List<NihssScoreOption> options;
  final bool allowUntestable;
  final List<NihssSpanishPrompt> spanishPrompts;

  int get maxScore => options.last.score;

  String cueFor({required bool isPediatric}) {
    if (isPediatric && pediatricCue != null) return pediatricCue!;
    return bedsideCue;
  }
}

/// Original, non-validated STWOKE bedside line-art stimulus assets (created with AI assistance).
const String kNihssStwokeSceneAsset = 'assets/nihss/scene_stwoke.png';
const String kNihssStwokeNamingAsset = 'assets/nihss/naming_stwoke.png';

/// Official March 2025 NINDS Know Stroke NIHSS public-domain reading & dysarthria stimulus assets
/// (NIH/NINDS U.S. Government Public Domain).
const String kNihss2025SentencesAsset = 'assets/nihss/sentences_2025.png';
const String kNihss2025WordsAsset = 'assets/nihss/words_2025.png';

/// Verbatim March 2025 NINDS Item 9 Reading Sentences (p. 12; NIH/NINDS Public Domain).
const List<String> kNihss2025ReadingSentences = [
  'You know how.',
  'Down to earth.',
  'I got home from work.',
  'Near the table in the dining room.',
  'They heard him speak on the radio last night.',
];

/// Updated March 2025 NINDS Item 10 Dysarthria Word List (p. 13; 7 words incl. CATERPILLAR).
const List<String> kNihss2025DysarthriaWords = [
  'MAMA',
  'TIP-TOP',
  'FIFTY-FIFTY',
  'THANKS',
  'HUCKLEBERRY',
  'BASEBALL PLAYER',
  'CATERPILLAR',
];

/// Validated Spanish NIHSS Item 9 reading sentences
/// (Domínguez et al., Stroke 2006; Montaner & Álvarez-Sabín, Med Clin 2006).
const List<String> kNihssSpanishSentences = [
  'Usted sabe cómo.',
  'Con los pies sobre la tierra.',
  'Llegué del trabajo a mi casa.',
  'Cerca de la mesa en el comedor.',
  'Anoche lo escucharon hablar en la radio.',
];

/// Validated Spanish NIHSS Item 10 dysarthria words
/// (Domínguez et al., Stroke 2006; Montaner & Álvarez-Sabín, Med Clin 2006).
const List<String> kNihssSpanishWords = [
  'MAMÁ',
  'TA-TE-TI',
  'MITAD Y MITAD',
  'GRACIAS',
  'ÁRBOL',
  'FUTBOLISTA',
];

/// Standard 15-item NIHSS (NINDS Know Stroke, March 2025 edition) with PedNIHSS bedside cue adaptations.
const List<NihssItemDefinition> kNihssItems = [
  NihssItemDefinition(
    code: '1a',
    title: 'Level of Consciousness (LOC)',
    bedsideCue: 'Overall responsiveness; score even if intubated, aphasic, or language barrier.',
    pediatricCue: 'PedNIHSS: Score alertness relative to developmental baseline.',
    options: [
      NihssScoreOption(score: 0, shortLabel: 'Alert', detail: 'Alert; keenly responsive'),
      NihssScoreOption(score: 1, shortLabel: 'Drowsy', detail: 'Not alert; arousable by minor stimulation'),
      NihssScoreOption(score: 2, shortLabel: 'Stupor', detail: 'Not alert; requires repeated or painful stimulation'),
      NihssScoreOption(score: 3, shortLabel: 'Coma', detail: 'Reflex motor or autonomic effects, or totally unresponsive'),
    ],
  ),
  NihssItemDefinition(
    code: '1b',
    title: 'LOC Questions',
    bedsideCue: 'Ask current month and age. Score initial answer only (no partial credit).',
    pediatricCue: 'PedNIHSS: Ask child\'s age and name of parent/sibling (or age-appropriate 2 questions).',
    spanishPrompts: [
      NihssSpanishPrompt(
        spanish: '¿En qué mes estamos?',
        englishGloss: 'What month is it?',
      ),
      NihssSpanishPrompt(
        spanish: '¿Cuántos años tiene usted?',
        englishGloss: 'How old are you?',
      ),
    ],
    options: [
      NihssScoreOption(score: 0, shortLabel: 'Both right', detail: 'Answers both questions correctly'),
      NihssScoreOption(score: 1, shortLabel: 'One right', detail: 'Answers one correctly (or intubated/severe dysarthria)'),
      NihssScoreOption(score: 2, shortLabel: 'Neither', detail: 'Answers neither correctly (or aphasic/stuporous)'),
    ],
  ),
  NihssItemDefinition(
    code: '1c',
    title: 'LOC Commands',
    bedsideCue: 'Open/close eyes, then grip/release nonparetic hand (pantomime if needed).',
    pediatricCue: 'PedNIHSS: Age-adapted 2-step commands (e.g., show tongue/close eyes, squeeze hand/raise arm); mimic allowed.',
    spanishPrompts: [
      NihssSpanishPrompt(
        spanish: 'Abra y cierre los ojos.',
        englishGloss: 'Open and close your eyes.',
      ),
      NihssSpanishPrompt(
        spanish: 'Apriete y suelte la mano.',
        englishGloss: 'Squeeze and release your hand.',
      ),
      NihssSpanishPrompt(
        spanish: 'Levante el pulgar.',
        englishGloss: 'Raise your thumb.',
      ),
    ],
    options: [
      NihssScoreOption(score: 0, shortLabel: 'Both right', detail: 'Performs both tasks correctly'),
      NihssScoreOption(score: 1, shortLabel: 'One right', detail: 'Performs one task correctly'),
      NihssScoreOption(score: 2, shortLabel: 'Neither', detail: 'Performs neither task correctly'),
    ],
  ),
  NihssItemDefinition(
    code: '2',
    title: 'Best Gaze',
    bedsideCue: 'Horizontal eye movements only (voluntary or oculocephalic; CN III, IV, or VI).',
    pediatricCue: 'PedNIHSS: Use bright toy/face tracking horizontally.',
    spanishPrompts: [
      NihssSpanishPrompt(
        spanish: 'Sin mover la cabeza, siga mi dedo con los ojos.',
        englishGloss: 'Without moving your head, follow my finger with your eyes.',
      ),
    ],
    options: [
      NihssScoreOption(score: 0, shortLabel: 'Normal', detail: 'Normal horizontal gaze'),
      NihssScoreOption(score: 1, shortLabel: 'Partial', detail: 'Partial gaze palsy (overcome by oculocephalic or isolated CN palsy)'),
      NihssScoreOption(score: 2, shortLabel: 'Forced', detail: 'Forced deviation, or total gaze paresis is not overcome by oculocephalic maneuver'),
    ],
  ),
  NihssItemDefinition(
    code: '3',
    title: 'Visual Fields',
    bedsideCue: 'Test upper/lower quadrants by confrontation, finger counting, or visual threat.',
    pediatricCue: 'PedNIHSS: Visual threat / peripheral toy presentation in quadrants.',
    spanishPrompts: [
      NihssSpanishPrompt(
        spanish: 'Míreme a la nariz. ¿De qué lado muevo los dedos?',
        englishGloss: 'Look at my nose. Which side are my fingers moving?',
      ),
    ],
    options: [
      NihssScoreOption(score: 0, shortLabel: 'No loss', detail: 'No visual field loss'),
      NihssScoreOption(score: 1, shortLabel: 'Partial', detail: 'Partial hemianopia / quadrantanopia / visual extinction'),
      NihssScoreOption(score: 2, shortLabel: 'Complete', detail: 'Complete hemianopia'),
      NihssScoreOption(score: 3, shortLabel: 'Bilateral', detail: 'Bilateral hemianopia (blind including cortical blindness)'),
    ],
  ),
  NihssItemDefinition(
    code: '4',
    title: 'Facial Palsy',
    bedsideCue: 'Show teeth, raise eyebrows, close eyes tightly (or grimace to noxious stimulus).',
    pediatricCue: 'PedNIHSS: Observe spontaneous smile, cry symmetry, or mimic face.',
    spanishPrompts: [
      NihssSpanishPrompt(
        spanish: 'Muéstreme los dientes o sonría.',
        englishGloss: 'Show me your teeth or smile.',
      ),
      NihssSpanishPrompt(
        spanish: 'Levante las cejas y cierre los ojos con fuerza.',
        englishGloss: 'Raise your eyebrows and close your eyes tightly.',
      ),
    ],
    options: [
      NihssScoreOption(score: 0, shortLabel: 'Normal', detail: 'Normal symmetric movements'),
      NihssScoreOption(score: 1, shortLabel: 'Minor', detail: 'Flattened nasolabial fold, asymmetry on smiling'),
      NihssScoreOption(score: 2, shortLabel: 'Partial', detail: 'Total or near-total paralysis of lower face'),
      NihssScoreOption(score: 3, shortLabel: 'Complete', detail: 'Complete paralysis of upper and lower face (one or both sides)'),
    ],
  ),
  NihssItemDefinition(
    code: '5a',
    title: 'Motor — Left Arm',
    bedsideCue: 'Extend 90° (sitting) or 45° (supine), palms down, hold 10 sec.',
    pediatricCue: 'PedNIHSS: Hold 10 sec or observe reaching/antigravity play in young children.',
    allowUntestable: true,
    spanishPrompts: [
      NihssSpanishPrompt(
        spanish: 'Levante el brazo izquierdo con las palmas hacia abajo y sosténgalo.',
        englishGloss: 'Raise your left arm with palms down and hold it.',
      ),
    ],
    options: [
      NihssScoreOption(score: 0, shortLabel: 'No drift', detail: 'Holds 90°/45° for full 10 sec'),
      NihssScoreOption(score: 1, shortLabel: 'Drift', detail: 'Drifts before 10 sec; does not hit the bed'),
      NihssScoreOption(score: 2, shortLabel: 'Some effort', detail: 'Some effort against gravity; drifts down to bed'),
      NihssScoreOption(score: 3, shortLabel: 'No gravity', detail: 'No effort against gravity; limb falls'),
      NihssScoreOption(score: 4, shortLabel: 'No mvmt', detail: 'No movement'),
    ],
  ),
  NihssItemDefinition(
    code: '5b',
    title: 'Motor — Right Arm',
    bedsideCue: 'Extend 90° (sitting) or 45° (supine), palms down, hold 10 sec.',
    pediatricCue: 'PedNIHSS: Hold 10 sec or observe reaching/antigravity play in young children.',
    allowUntestable: true,
    spanishPrompts: [
      NihssSpanishPrompt(
        spanish: 'Levante el brazo derecho con las palmas hacia abajo y sosténgalo.',
        englishGloss: 'Raise your right arm with palms down and hold it.',
      ),
    ],
    options: [
      NihssScoreOption(score: 0, shortLabel: 'No drift', detail: 'Holds 90°/45° for full 10 sec'),
      NihssScoreOption(score: 1, shortLabel: 'Drift', detail: 'Drifts before 10 sec; does not hit the bed'),
      NihssScoreOption(score: 2, shortLabel: 'Some effort', detail: 'Some effort against gravity; drifts down to bed'),
      NihssScoreOption(score: 3, shortLabel: 'No gravity', detail: 'No effort against gravity; limb falls'),
      NihssScoreOption(score: 4, shortLabel: 'No mvmt', detail: 'No movement'),
    ],
  ),
  NihssItemDefinition(
    code: '6a',
    title: 'Motor — Left Leg',
    bedsideCue: 'Supine, elevate leg 30° and hold for 5 sec.',
    pediatricCue: 'PedNIHSS: Hold leg 30° for 5 sec or observe kicking/antigravity movement.',
    allowUntestable: true,
    spanishPrompts: [
      NihssSpanishPrompt(
        spanish: 'Levante la pierna izquierda y sosténgala.',
        englishGloss: 'Lift your left leg and hold it.',
      ),
    ],
    options: [
      NihssScoreOption(score: 0, shortLabel: 'No drift', detail: 'Holds 30° for full 5 sec'),
      NihssScoreOption(score: 1, shortLabel: 'Drift', detail: 'Drifts before 5 sec; does not hit the bed'),
      NihssScoreOption(score: 2, shortLabel: 'Some effort', detail: 'Falls to bed within 5 sec; some effort against gravity'),
      NihssScoreOption(score: 3, shortLabel: 'No gravity', detail: 'Falls to bed immediately; no effort against gravity'),
      NihssScoreOption(score: 4, shortLabel: 'No mvmt', detail: 'No movement'),
    ],
  ),
  NihssItemDefinition(
    code: '6b',
    title: 'Motor — Right Leg',
    bedsideCue: 'Supine, elevate leg 30° and hold for 5 sec.',
    pediatricCue: 'PedNIHSS: Hold leg 30° for 5 sec or observe kicking/antigravity movement.',
    allowUntestable: true,
    spanishPrompts: [
      NihssSpanishPrompt(
        spanish: 'Levante la pierna derecha y sosténgala.',
        englishGloss: 'Lift your right leg and hold it.',
      ),
    ],
    options: [
      NihssScoreOption(score: 0, shortLabel: 'No drift', detail: 'Holds 30° for full 5 sec'),
      NihssScoreOption(score: 1, shortLabel: 'Drift', detail: 'Drifts before 5 sec; does not hit the bed'),
      NihssScoreOption(score: 2, shortLabel: 'Some effort', detail: 'Falls to bed within 5 sec; some effort against gravity'),
      NihssScoreOption(score: 3, shortLabel: 'No gravity', detail: 'Falls to bed immediately; no effort against gravity'),
      NihssScoreOption(score: 4, shortLabel: 'No mvmt', detail: 'No movement'),
    ],
  ),
  NihssItemDefinition(
    code: '7',
    title: 'Limb Ataxia',
    bedsideCue: 'Finger-nose-finger & heel-knee-shin; score only if out of proportion to weakness.',
    pediatricCue: 'PedNIHSS: Reach for toy / finger-to-nose if developmentally able.',
    allowUntestable: true,
    spanishPrompts: [
      NihssSpanishPrompt(
        spanish: 'Con su dedo, toque mi dedo y luego su nariz.',
        englishGloss: 'With your finger, touch my finger and then your nose.',
      ),
      NihssSpanishPrompt(
        spanish: 'Deslice el talón por la espinilla.',
        englishGloss: 'Slide your heel down your shin.',
      ),
    ],
    options: [
      NihssScoreOption(score: 0, shortLabel: 'Absent', detail: 'Absent (or paralyzed / cannot understand)'),
      NihssScoreOption(score: 1, shortLabel: '1 limb', detail: 'Present in one limb'),
      NihssScoreOption(score: 2, shortLabel: '2+ limbs', detail: 'Present in two or more limbs'),
    ],
  ),
  NihssItemDefinition(
    code: '8',
    title: 'Sensory',
    bedsideCue: 'Pinprick asymmetry across face, arms, trunk, legs (or withdrawal in stupor).',
    pediatricCue: 'PedNIHSS: Light touch/pinprick asymmetry or withdrawal response.',
    spanishPrompts: [
      NihssSpanishPrompt(
        spanish: 'Cierre los ojos. ¿Siente igual en ambos lados?',
        englishGloss: 'Close your eyes. Does it feel the same on both sides?',
      ),
    ],
    options: [
      NihssScoreOption(score: 0, shortLabel: 'Normal', detail: 'No sensory loss'),
      NihssScoreOption(score: 1, shortLabel: 'Mild-Mod', detail: 'Less sharp/dull on affected side, aware of being touched'),
      NihssScoreOption(score: 2, shortLabel: 'Severe', detail: 'Severe or total sensory loss; unaware of being touched / bilateral / coma'),
    ],
  ),
  NihssItemDefinition(
    code: '9',
    title: 'Best Language',
    bedsideCue: 'Describe action scene, name objects, and read standard sentences.',
    pediatricCue: 'PedNIHSS: Use age-appropriate picture naming & simple verbal comprehension.',
    spanishPrompts: [
      NihssSpanishPrompt(
        spanish: 'Por favor, lea estas frases en voz alta.',
        englishGloss: 'Please read these sentences aloud.',
      ),
    ],
    options: [
      NihssScoreOption(score: 0, shortLabel: 'Normal', detail: 'No aphasia'),
      NihssScoreOption(score: 1, shortLabel: 'Mild-Mod', detail: 'Mild-moderate loss of fluency/comprehension; ideas identifiable'),
      NihssScoreOption(score: 2, shortLabel: 'Severe', detail: 'Fragmentary expression; listener carries burden of communication'),
      NihssScoreOption(score: 3, shortLabel: 'Mute/Global', detail: 'No usable speech or auditory comprehension (or coma)'),
    ],
  ),
  NihssItemDefinition(
    code: '10',
    title: 'Dysarthria',
    bedsideCue:
        'Read or repeat all 7 March 2025 NINDS words: MAMA, TIP-TOP, FIFTY-FIFTY, THANKS, HUCKLEBERRY, BASEBALL PLAYER, CATERPILLAR.',
    pediatricCue: 'PedNIHSS: Repeat simple age-appropriate words (e.g., Mama, Dada, Cookie, Baseball).',
    allowUntestable: true,
    spanishPrompts: [
      NihssSpanishPrompt(
        spanish: 'Repita estas palabras después de mí.',
        englishGloss: 'Repeat these words after me.',
      ),
    ],
    options: [
      NihssScoreOption(score: 0, shortLabel: 'Normal', detail: 'Normal articulation'),
      NihssScoreOption(score: 1, shortLabel: 'Mild-Mod', detail: 'Slurs at least some words, still understandable'),
      NihssScoreOption(score: 2, shortLabel: 'Severe', detail: 'Unintelligible speech or mute/anarthric (out of proportion to aphasia)'),
    ],
  ),
  NihssItemDefinition(
    code: '11',
    title: 'Extinction & Inattention',
    bedsideCue: 'Double simultaneous visual and tactile stimulation; neglect signs.',
    pediatricCue: 'PedNIHSS: Double simultaneous touch/visual tracking; score 0 if too young to test reliably.',
    spanishPrompts: [
      NihssSpanishPrompt(
        spanish: 'Cierre los ojos. ¿De qué lado lo toco: izquierdo, derecho o ambos?',
        englishGloss: 'Close your eyes. Which side am I touching: left, right, or both?',
      ),
    ],
    options: [
      NihssScoreOption(score: 0, shortLabel: 'Normal', detail: 'No abnormality'),
      NihssScoreOption(score: 1, shortLabel: '1 modality', detail: 'Visual, tactile, auditory, spatial, or personal inattention (1 modality)'),
      NihssScoreOption(score: 2, shortLabel: 'Profound', detail: 'Profound hemi-inattention or extinction to >1 modality'),
    ],
  ),
];

class NihssDiff {
  const NihssDiff({
    required this.totalDelta,
    required this.itemDeltas,
  });

  final int totalDelta;
  final Map<String, int> itemDeltas;
}

class NihssAssessment {
  const NihssAssessment({
    required this.id,
    required this.caseId,
    required this.stageLabel,
    required this.scores,
    this.untestableItems = const {},
    this.recordedAt,
    this.relativeMinutesFromStart = 0,
    this.isPediatric = false,
  });

  final String id;
  final String caseId;
  final String stageLabel;
  final Map<String, int> scores;
  final Set<String> untestableItems;
  final DateTime? recordedAt;
  final int relativeMinutesFromStart;
  final bool isPediatric;

  int get totalScore => scores.values.fold(0, (sum, v) => sum + v);

  int get completedItemCount =>
      kNihssItems.where((item) => scores.containsKey(item.code) || untestableItems.contains(item.code)).length;

  bool get isComplete => completedItemCount == kNihssItems.length;

  String get severityLabel {
    final s = totalScore;
    if (s == 0) return 'No symptoms';
    if (s <= 4) return 'Minor';
    if (s <= 15) return 'Moderate';
    if (s <= 20) return 'Mod-Severe';
    return 'Severe';
  }

  NihssDiff diffAgainst(NihssAssessment previous) {
    final deltas = <String, int>{};
    for (final item in kNihssItems) {
      final curr = scores[item.code] ?? 0;
      final prev = previous.scores[item.code] ?? 0;
      final d = curr - prev;
      if (d != 0) deltas[item.code] = d;
    }
    return NihssDiff(
      totalDelta: totalScore - previous.totalScore,
      itemDeltas: deltas,
    );
  }

  NihssAssessment copyWith({
    String? id,
    String? caseId,
    String? stageLabel,
    Map<String, int>? scores,
    Set<String>? untestableItems,
    DateTime? recordedAt,
    bool clearRecordedAt = false,
    int? relativeMinutesFromStart,
    bool? isPediatric,
  }) {
    return NihssAssessment(
      id: id ?? this.id,
      caseId: caseId ?? this.caseId,
      stageLabel: stageLabel ?? this.stageLabel,
      scores: scores ?? this.scores,
      untestableItems: untestableItems ?? this.untestableItems,
      recordedAt: clearRecordedAt ? null : (recordedAt ?? this.recordedAt),
      relativeMinutesFromStart: relativeMinutesFromStart ?? this.relativeMinutesFromStart,
      isPediatric: isPediatric ?? this.isPediatric,
    );
  }

  Map<String, dynamic> toJson() => {
        'id': id,
        'caseId': caseId,
        'stageLabel': stageLabel,
        'scores': scores,
        'untestableItems': untestableItems.toList(),
        'recordedAt': recordedAt?.toIso8601String(),
        'relativeMinutesFromStart': relativeMinutesFromStart,
        'isPediatric': isPediatric,
      };

  factory NihssAssessment.fromJson(Map<String, dynamic> json) {
    final rawScores = (json['scores'] as Map<String, dynamic>? ?? {});
    final rawUntestable = (json['untestableItems'] as List<dynamic>? ?? []);
    return NihssAssessment(
      id: json['id'] as String,
      caseId: json['caseId'] as String,
      stageLabel: json['stageLabel'] as String? ?? 'Baseline',
      scores: rawScores.map((k, v) => MapEntry(k, (v as num).toInt())),
      untestableItems: rawUntestable.map((e) => e.toString()).toSet(),
      recordedAt: json['recordedAt'] != null ? DateTime.tryParse(json['recordedAt'] as String) : null,
      relativeMinutesFromStart: (json['relativeMinutesFromStart'] as num?)?.toInt() ?? 0,
      isPediatric: json['isPediatric'] as bool? ?? false,
    );
  }
}
