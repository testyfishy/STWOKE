/// Supported NIHSS bedside prompt & stimulus languages.
///
/// Always defaults to [NihssBedsideLanguage.en]. Clinician-facing UI remains in English;
/// selecting a non-English language surfaces compact italicized bedside commands with
/// offline on-device TTS plus verified translated Item 9/10 stimuli where published in-article.
enum NihssBedsideLanguage {
  en(
    code: 'EN',
    nativeName: 'English',
    englishName: 'English',
    bannerName: 'English',
    menuLabel: 'English (Default)',
    ttsLocaleCandidates: ['en-US'],
    isRtl: false,
    shortCitation: 'STWOKE Plates · NINDS March 2025',
    sentencesAttribution:
        'NINDS Know Stroke NIHSS (March 2025, p. 12) · NIH/NINDS Public Domain',
    wordsAttribution:
        'NINDS Know Stroke NIHSS (March 2025, p. 13) · NIH/NINDS Public Domain',
  ),
  es(
    code: 'ES',
    nativeName: 'Español',
    englishName: 'Spanish',
    bannerName: 'Español',
    menuLabel: 'Español (Spanish)',
    ttsLocaleCandidates: ['es-US', 'es-MX', 'es-ES', 'es'],
    isRtl: false,
    shortCitation: 'Español NIHSS · Domínguez et al. (Mayo Clin Proc 2006)',
    sentencesAttribution:
        'Domínguez et al., Mayo Clin Proc. 2006;81(4):476–480 (Fig. 3 · PMID: 16610567)',
    wordsAttribution:
        'Domínguez et al., Mayo Clin Proc. 2006;81(4):476–480 (Fig. 1 · PMID: 16610567)',
  ),
  hi(
    code: 'HI',
    nativeName: 'हिन्दी',
    englishName: 'Hindi',
    bannerName: 'हिन्दी (Hindi)',
    menuLabel: 'हिन्दी (Hindi)',
    ttsLocaleCandidates: ['hi-IN', 'hi'],
    isRtl: false,
    shortCitation: 'हिन्दी (Hindi) HV-NIHSS · Prasad et al. (Neurol India 2012)',
    sentencesAttribution:
        'Prasad et al., Neurol India. 2012;60(1):40–44 (Fig. 2 · PMID: 22406778)',
    wordsAttribution:
        'Prasad et al., Neurol India. 2012;60(1):40–44 (Fig. 2 · PMID: 22406778)',
  ),
  pl(
    code: 'PL',
    nativeName: 'Polski',
    englishName: 'Polish',
    bannerName: 'Polski',
    menuLabel: 'Polski (Polish)',
    ttsLocaleCandidates: ['pl-PL', 'pl'],
    isRtl: false,
    shortCitation: 'Polski PL-NIHSS · Wiśniewski et al. (PLoS ONE 2021)',
    sentencesAttribution:
        'Wiśniewski et al., PLoS ONE. 2021;16(4):e0249211 (Fig. 1 · PMID: 33798218 · CC BY)',
    wordsAttribution:
        'Wiśniewski et al., PLoS ONE. 2021;16(4):e0249211 (Fig. 1 · PMID: 33798218 · CC BY)',
  ),
  no(
    code: 'NO',
    nativeName: 'Norsk',
    englishName: 'Norwegian',
    bannerName: 'Norsk',
    menuLabel: 'Norsk (Norwegian)',
    ttsLocaleCandidates: ['nb-NO', 'no-NO', 'nb', 'no'],
    isRtl: false,
    shortCitation: 'Norsk NIHSS · Kristensen et al. (Sykepleien Forskning 2020)',
    sentencesAttribution:
        'Kristensen et al., Sykepleien Forskning. 2020;15(82736):e-82736 (Table 2)',
    wordsAttribution:
        'Kristensen et al., Sykepleien Forskning. 2020;15(82736):e-82736 (Table 2)',
  ),
  ar(
    code: 'AR',
    nativeName: 'العربية',
    englishName: 'Arabic',
    bannerName: 'العربية (Arabic)',
    menuLabel: 'العربية (Arabic)',
    ttsLocaleCandidates: ['ar-SA', 'ar-EG', 'ar-001', 'ar'],
    isRtl: true,
    shortCitation: 'العربية (Arabic) arNIHSS · Hussein et al. (J Neurol Sci 2015)',
    sentencesAttribution:
        'Hussein et al., J Neurol Sci. 2015;357:152–156 (DOI: 10.1016/j.jns.2015.07.022 · PMID: 26210056)',
    wordsAttribution:
        'Hussein et al., J Neurol Sci. 2015;357:152–156 (DOI: 10.1016/j.jns.2015.07.022 · PMID: 26210056)',
    unavailableStimuliNote:
        'Validated Arabic NIHSS reading sentences and dysarthria words (Hussein et al., J Neurol Sci. 2015;357:152–156 · PMID: 26210056) are hosted exclusively in publisher online Supplementary Material and are not bundled offline. Scene and Naming plates and spoken bedside commands remain available.',
  );

  const NihssBedsideLanguage({
    required this.code,
    required this.nativeName,
    required this.englishName,
    required this.bannerName,
    required this.menuLabel,
    required this.ttsLocaleCandidates,
    required this.isRtl,
    required this.shortCitation,
    required this.sentencesAttribution,
    required this.wordsAttribution,
    this.unavailableStimuliNote,
  });

  final String code;
  final String nativeName;
  final String englishName;
  final String bannerName;
  final String menuLabel;
  final List<String> ttsLocaleCandidates;
  final bool isRtl;
  final String shortCitation;
  final String sentencesAttribution;
  final String wordsAttribution;
  final String? unavailableStimuliNote;

  List<String> get readingSentences => switch (this) {
        NihssBedsideLanguage.en => kNihss2025ReadingSentences,
        NihssBedsideLanguage.es => kNihssSpanishSentences,
        NihssBedsideLanguage.hi => kNihssHindiSentences,
        NihssBedsideLanguage.pl => kNihssPolishSentences,
        NihssBedsideLanguage.no => kNihssNorwegianSentences,
        NihssBedsideLanguage.ar => kNihssArabicSentences,
      };

  List<String> get dysarthriaWords => switch (this) {
        NihssBedsideLanguage.en => kNihss2025DysarthriaWords,
        NihssBedsideLanguage.es => kNihssSpanishWords,
        NihssBedsideLanguage.hi => kNihssHindiWords,
        NihssBedsideLanguage.pl => kNihssPolishWords,
        NihssBedsideLanguage.no => kNihssNorwegianWords,
        NihssBedsideLanguage.ar => kNihssArabicWords,
      };
}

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

/// Practical bedside command prompt for spoken on-device TTS assistance.
class NihssBedsidePrompt {
  const NihssBedsidePrompt({
    required this.text,
    required this.englishGloss,
  });

  final String text;
  final String englishGloss;

  /// Backwards-compatible alias for [text].
  String get spanish => text;
}

/// Backwards-compatible alias for [NihssBedsidePrompt].
typedef NihssSpanishPrompt = NihssBedsidePrompt;

class NihssItemDefinition {
  const NihssItemDefinition({
    required this.code,
    required this.title,
    required this.bedsideCue,
    this.pediatricCue,
    required this.options,
    this.allowUntestable = false,
    this.bedsidePrompts = const {},
  });

  final String code;
  final String title;
  final String bedsideCue;
  final String? pediatricCue;
  final List<NihssScoreOption> options;
  final bool allowUntestable;
  final Map<NihssBedsideLanguage, List<NihssBedsidePrompt>> bedsidePrompts;

  int get maxScore => options.last.score;

  List<NihssBedsidePrompt> promptsFor(NihssBedsideLanguage language) =>
      bedsidePrompts[language] ?? const [];

  /// Backwards-compatible getter for Spanish bedside prompts.
  List<NihssBedsidePrompt> get spanishPrompts =>
      promptsFor(NihssBedsideLanguage.es);

  String cueFor({required bool isPediatric}) {
    if (isPediatric && pediatricCue != null) return pediatricCue!;
    return bedsideCue;
  }
}

/// Original, non-validated STWOKE bedside line-art stimulus assets (created with AI assistance).
const String kNihssStwokeSceneAsset = 'assets/nihss/scene_stwoke.png';
const String kNihssStwokeNamingAsset = 'assets/nihss/naming_stwoke.png';

/// Official March 2025 NINDS Know Stroke NIHSS booklet PDF URL (NIH/NINDS Public Domain).
const String kNihssOfficialNinds2025Url =
    'https://www.ninds.nih.gov/sites/default/files/documents/KnowStroke_NIHStrokeScale_March2025_508c.pdf';

/// Citation for the updated NIHSS Precarious Painter / object-naming stimulus validation.
const String kNihssPrecariousPainterCitation =
    'Stockbridge et al., Stroke 2024;55:443–451';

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

/// Validated Spanish NIHSS Item 9 reading sentences (verbatim Figure 3, p. 477).
/// Domínguez R, Vila JF, Augustovski F, et al. Mayo Clin Proc. 2006;81(4):476–480
/// (DOI: 10.4065/81.4.476; PMID: 16610567; listed in AHA ASLS NIHSS Translations).
const List<String> kNihssSpanishSentences = [
  'Usted sabe cómo',
  'Con los pies sobre la tierra',
  'Llegué del trabajo a mi casa',
  'Cerca de la mesa en el comedor',
  'Anoche lo escucharon hablar en la radio',
];

/// Validated Spanish NIHSS Item 10 dysarthria words (verbatim Figure 1, p. 477).
/// Domínguez R, Vila JF, Augustovski F, et al. Mayo Clin Proc. 2006;81(4):476–480
/// (DOI: 10.4065/81.4.476; PMID: 16610567; listed in AHA ASLS NIHSS Translations).
const List<String> kNihssSpanishWords = [
  'Mamá',
  'Ta te ti',
  'Mitad y mitad',
  'Gracias',
  'Árbol',
  'Futbolista',
];

/// Validated Hindi NIHSS (HV-NIHSS) Item 9 reading sentences (verbatim Figure 2, p. 41).
/// Prasad K, Dash D, Kumar A. Neurol India. 2012;60(1):40–44
/// (DOI: 10.4103/0028-3886.93587; PMID: 22406778).
const List<String> kNihssHindiSentences = [
  'तुम्हारा नाम क्या है ?',
  'मुझे घर जाना है ।',
  'उसने मुझे रात को देखा था ।',
  'मेज पर किताब है ।',
  'जमीन पर क्या रखा है ?',
];

/// Validated Hindi NIHSS (HV-NIHSS) Item 10 dysarthria words (verbatim Figure 2, p. 41).
/// Prasad K, Dash D, Kumar A. Neurol India. 2012;60(1):40–44
/// (DOI: 10.4103/0028-3886.93587; PMID: 22406778).
const List<String> kNihssHindiWords = [
  'मामा',
  'टमटम',
  'पच्चिस – छब्बिस',
  'नमस्कार',
  'कब्बडी – कब्बडी',
  'अस्पताल',
];

/// Validated Polish NIHSS (PL-NIHSS) Item 9 reading sentences (verbatim Figure 1, p. 4; CC BY).
/// Wiśniewski A, Filipska K, Puchowska M, Piec K, Jaskólski F, Ślusarz R.
/// PLoS ONE. 2021;16(4):e0249211 (DOI: 10.1371/journal.pone.0249211; PMID: 33798218).
const List<String> kNihssPolishSentences = [
  'WIESZ O TYM',
  'ZIARNKO DO ZIARNKA',
  'WRÓCIŁEM Z PRACY DO DOMU',
  'OBOK STOŁU W JADALNI',
  'SŁYSZELI JAK PRZEMAWIAŁ W RADIU ZESZŁEJ NOCY',
];

/// Validated Polish NIHSS (PL-NIHSS) Item 10 dysarthria words (verbatim Figure 1, p. 4; CC BY).
/// Wiśniewski A, Filipska K, Puchowska M, Piec K, Jaskólski F, Ślusarz R.
/// PLoS ONE. 2021;16(4):e0249211 (DOI: 10.1371/journal.pone.0249211; PMID: 33798218).
const List<String> kNihssPolishWords = [
  'MAMA',
  'TIP-TOP',
  'PÓŁ NA PÓŁ',
  'DZIĘKUJĘ',
  'KOPCIUSZEK',
  'PRZECIWDESZCZOWY',
];

/// Validated Norwegian NIHSS Item 9 reading sentences (verbatim Table 2, p. 8).
/// Kristensen DV, Johnsen NT, Amthor KF, et al.
/// Sykepleien Forskning. 2020;15(82736):e-82736 (DOI: 10.4220/Sykepleienf.2020.82736en).
const List<String> kNihssNorwegianSentences = [
  'DU VET HVORDAN',
  'JORDNÆR',
  'JEG KOM HJEM FRA JOBB',
  'I NÆRHETEN AV BORDET I SPISESTUEN',
  'DE HØRTE AT HAN SNAKKET PÅ RADIOEN I GÅR KVELD',
];

/// Validated Norwegian NIHSS Item 10 dysarthria words (verbatim Table 2, p. 8).
/// Kristensen DV, Johnsen NT, Amthor KF, et al.
/// Sykepleien Forskning. 2020;15(82736):e-82736 (DOI: 10.4220/Sykepleienf.2020.82736en).
const List<String> kNihssNorwegianWords = [
  'MAMMA',
  'TIPP-TOPP',
  'FEMTI-FEMTI',
  'TUSEN TAKK',
  'STIKKELSBÆR',
  'BASKETBALLSPILLER',
];

/// Arabic NIHSS (arNIHSS) validated reading sentences and dysarthria words from
/// Hussein et al., J Neurol Sci. 2015;357:152–156 (DOI: 10.1016/j.jns.2015.07.022; PMID: 26210056)
/// are hosted exclusively in publisher online Supplementary Material and are intentionally not fabricated.
const List<String> kNihssArabicSentences = [];
const List<String> kNihssArabicWords = [];

/// Standard 15-item NIHSS (NINDS Know Stroke, March 2025 edition) with PedNIHSS bedside cue adaptations.
/// Note: Per-item [NihssItemDefinition.bedsidePrompts] are practical formal bedside command aids
/// (informed by Kristensen et al. 2020 Fig. 1 cues for Norwegian); Item 9 reading sentences and
/// Item 10 dysarthria words for ES/HI/PL/NO are verbatim from their respective published validation studies.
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
    bedsidePrompts: {
      NihssBedsideLanguage.es: [
        NihssBedsidePrompt(
          text: '¿En qué mes estamos?',
          englishGloss: 'What month is it?',
        ),
        NihssBedsidePrompt(
          text: '¿Cuántos años tiene usted?',
          englishGloss: 'How old are you?',
        ),
      ],
      NihssBedsideLanguage.hi: [
        NihssBedsidePrompt(
          text: 'अभी कौन सा महीना है?',
          englishGloss: 'What month is it?',
        ),
        NihssBedsidePrompt(
          text: 'आपकी उम्र क्या है?',
          englishGloss: 'How old are you?',
        ),
      ],
      NihssBedsideLanguage.pl: [
        NihssBedsidePrompt(
          text: 'Jaki mamy teraz miesiąc?',
          englishGloss: 'What month is it?',
        ),
        NihssBedsidePrompt(
          text: 'Proszę podać swój wiek.',
          englishGloss: 'Please state your age.',
        ),
      ],
      NihssBedsideLanguage.no: [
        NihssBedsidePrompt(
          text: 'Hvilken måned er det nå?',
          englishGloss: 'What month is it now?',
        ),
        NihssBedsidePrompt(
          text: 'Hvor gammel er du?',
          englishGloss: 'How old are you?',
        ),
      ],
      NihssBedsideLanguage.ar: [
        NihssBedsidePrompt(
          text: 'في أي شهر نحن الآن؟',
          englishGloss: 'What month are we in now?',
        ),
        NihssBedsidePrompt(
          text: 'كم عمرك؟',
          englishGloss: 'How old are you?',
        ),
      ],
    },
    options: [
      NihssScoreOption(
        score: 0,
        shortLabel: 'Both right',
        detail: 'Answers both questions correctly',
        pediatricDetail:
            'PedNIHSS (ages 2–18 y): Answers both age-appropriate questions correctly (e.g., age & parent/sibling name)',
      ),
      NihssScoreOption(
        score: 1,
        shortLabel: 'One right',
        detail: 'Answers one correctly (or intubated/severe dysarthria)',
        pediatricDetail:
            'PedNIHSS: Answers one age-appropriate question correctly (or intubated / severe dysarthria)',
      ),
      NihssScoreOption(
        score: 2,
        shortLabel: 'Neither',
        detail: 'Answers neither correctly (or aphasic/stuporous)',
        pediatricDetail:
            'PedNIHSS: Answers neither correctly (or aphasic / stuporous; limited reliability <2 y)',
      ),
    ],
  ),
  NihssItemDefinition(
    code: '1c',
    title: 'LOC Commands',
    bedsideCue: 'Open/close eyes, then grip/release nonparetic hand (pantomime if needed).',
    pediatricCue: 'PedNIHSS: Age-adapted 2-step commands (e.g., show tongue/close eyes, squeeze hand/raise arm); mimic allowed.',
    bedsidePrompts: {
      NihssBedsideLanguage.es: [
        NihssBedsidePrompt(
          text: 'Abra y cierre los ojos.',
          englishGloss: 'Open and close your eyes.',
        ),
        NihssBedsidePrompt(
          text: 'Apriete y suelte la mano.',
          englishGloss: 'Squeeze and release your hand.',
        ),
        NihssBedsidePrompt(
          text: 'Levante el pulgar.',
          englishGloss: 'Raise your thumb. (Alternative if hand cannot be used)',
        ),
      ],
      NihssBedsideLanguage.hi: [
        NihssBedsidePrompt(
          text: 'अपनी आँखें खोलिए और बंद कीजिए।',
          englishGloss: 'Open and close your eyes.',
        ),
        NihssBedsidePrompt(
          text: 'अपनी मुट्ठी बंद कीजिए और खोलिए।',
          englishGloss: 'Make a fist and open your hand.',
        ),
        NihssBedsidePrompt(
          text: 'अपना अंगूठा ऊपर उठाइए।',
          englishGloss: 'Raise your thumb. (Alternative if hand cannot be used)',
        ),
      ],
      NihssBedsideLanguage.pl: [
        NihssBedsidePrompt(
          text: 'Proszę otworzyć i zamknąć oczy.',
          englishGloss: 'Please open and close your eyes.',
        ),
        NihssBedsidePrompt(
          text: 'Proszę zacisnąć i otworzyć dłoń.',
          englishGloss: 'Please squeeze and open your hand.',
        ),
        NihssBedsidePrompt(
          text: 'Proszę podnieść kciuk.',
          englishGloss: 'Please raise your thumb. (Alternative if hand cannot be used)',
        ),
      ],
      NihssBedsideLanguage.no: [
        NihssBedsidePrompt(
          text: 'Lukk øynene og åpne dem igjen.',
          englishGloss: 'Close your eyes and open them again.',
        ),
        NihssBedsidePrompt(
          text: 'Knytt hånden og åpne den igjen.',
          englishGloss: 'Make a fist and open your hand again.',
        ),
      ],
      NihssBedsideLanguage.ar: [
        NihssBedsidePrompt(
          text: 'افتح عينيك وأغلقهما.',
          englishGloss: 'Open and close your eyes.',
        ),
        NihssBedsidePrompt(
          text: 'اقبض يدك ثم افتحها.',
          englishGloss: 'Squeeze your hand and then open it.',
        ),
      ],
    },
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
    bedsidePrompts: {
      NihssBedsideLanguage.es: [
        NihssBedsidePrompt(
          text: 'Sin mover la cabeza, siga mi dedo con los ojos.',
          englishGloss: 'Without moving your head, follow my finger with your eyes.',
        ),
      ],
      NihssBedsideLanguage.hi: [
        NihssBedsidePrompt(
          text: 'सिर हिलाए बिना, अपनी आँखों से मेरी उंगली का पीछा कीजिए।',
          englishGloss: 'Without moving your head, follow my finger with your eyes.',
        ),
      ],
      NihssBedsideLanguage.pl: [
        NihssBedsidePrompt(
          text: 'Nie ruszając głową, proszę śledzić wzrokiem mój palec.',
          englishGloss: 'Without moving your head, follow my finger with your eyes.',
        ),
      ],
      NihssBedsideLanguage.no: [
        NihssBedsidePrompt(
          text: 'Hold hodet stille og følg fingeren min med øynene.',
          englishGloss: 'Keep your head still and follow my finger with your eyes.',
        ),
      ],
      NihssBedsideLanguage.ar: [
        NihssBedsidePrompt(
          text: 'دون تحريك رأسك، تابع إصبعي بعينيك.',
          englishGloss: 'Without moving your head, follow my finger with your eyes.',
        ),
      ],
    },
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
    bedsidePrompts: {
      NihssBedsideLanguage.es: [
        NihssBedsidePrompt(
          text: 'Míreme a la nariz. ¿De qué lado muevo los dedos?',
          englishGloss: 'Look at my nose. Which side are my fingers moving?',
        ),
      ],
      NihssBedsideLanguage.hi: [
        NihssBedsidePrompt(
          text: 'मेरी नाक की तरफ देखिए। किस तरफ मेरी उंगलियाँ हिल रही हैं?',
          englishGloss: 'Look at my nose. Which side are my fingers moving?',
        ),
      ],
      NihssBedsideLanguage.pl: [
        NihssBedsidePrompt(
          text: 'Proszę patrzeć na mój nos. Po której stronie ruszam palcami?',
          englishGloss: 'Look at my nose. Which side are my fingers moving?',
        ),
      ],
      NihssBedsideLanguage.no: [
        NihssBedsidePrompt(
          text: 'Se rett på nesen min. På hvilken side beveger fingrene mine seg?',
          englishGloss: 'Look straight at my nose. Which side are my fingers moving?',
        ),
      ],
      NihssBedsideLanguage.ar: [
        NihssBedsidePrompt(
          text: 'انظر إلى أنفي. في أي جانب تتحرك أصابعي؟',
          englishGloss: 'Look at my nose. Which side are my fingers moving?',
        ),
      ],
    },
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
    bedsidePrompts: {
      NihssBedsideLanguage.es: [
        NihssBedsidePrompt(
          text: 'Muéstreme los dientes o sonría.',
          englishGloss: 'Show me your teeth or smile.',
        ),
        NihssBedsidePrompt(
          text: 'Levante las cejas y cierre los ojos con fuerza.',
          englishGloss: 'Raise your eyebrows and close your eyes tightly.',
        ),
      ],
      NihssBedsideLanguage.hi: [
        NihssBedsidePrompt(
          text: 'अपने दाँत दिखाइए या मुस्कुराइए।',
          englishGloss: 'Show me your teeth or smile.',
        ),
        NihssBedsidePrompt(
          text: 'अपनी भौंहें ऊपर उठाइए और आँखें कसकर बंद कीजिए।',
          englishGloss: 'Raise your eyebrows and close your eyes tightly.',
        ),
      ],
      NihssBedsideLanguage.pl: [
        NihssBedsidePrompt(
          text: 'Proszę pokazać zęby lub się uśmiechnąć.',
          englishGloss: 'Show me your teeth or smile.',
        ),
        NihssBedsidePrompt(
          text: 'Proszę unieść brwi i mocno zacisnąć oczy.',
          englishGloss: 'Raise your eyebrows and close your eyes tightly.',
        ),
      ],
      NihssBedsideLanguage.no: [
        NihssBedsidePrompt(
          text: 'Vis tennene eller smil.',
          englishGloss: 'Show your teeth or smile.',
        ),
        NihssBedsidePrompt(
          text: 'Løft øyenbrynene og knip øynene godt igjen.',
          englishGloss: 'Raise your eyebrows and close your eyes tightly.',
        ),
      ],
      NihssBedsideLanguage.ar: [
        NihssBedsidePrompt(
          text: 'أظهر أسنانك أو ابتسم.',
          englishGloss: 'Show your teeth or smile.',
        ),
        NihssBedsidePrompt(
          text: 'ارفع حاجبيك وأغلق عينيك بقوة.',
          englishGloss: 'Raise your eyebrows and close your eyes tightly.',
        ),
      ],
    },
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
    bedsidePrompts: {
      NihssBedsideLanguage.es: [
        NihssBedsidePrompt(
          text: 'Levante el brazo izquierdo con la palma hacia abajo y sosténgalo.',
          englishGloss: 'Raise your left arm with palm down and hold it.',
        ),
      ],
      NihssBedsideLanguage.hi: [
        NihssBedsidePrompt(
          text: 'अपना बायाँ हाथ हथेली नीचे करके ऊपर उठाइए और रोके रखिए।',
          englishGloss: 'Raise your left arm with palm down and hold it.',
        ),
      ],
      NihssBedsideLanguage.pl: [
        NihssBedsidePrompt(
          text: 'Proszę unieść lewą rękę dłonią w dół i utrzymać ją w górze.',
          englishGloss: 'Raise your left arm with palm down and hold it.',
        ),
      ],
      NihssBedsideLanguage.no: [
        NihssBedsidePrompt(
          text: 'Strekk ut venstre arm med håndflaten ned og hold den oppe.',
          englishGloss: 'Extend your left arm with palm down and hold it up.',
        ),
      ],
      NihssBedsideLanguage.ar: [
        NihssBedsidePrompt(
          text: 'ارفع ذراعك اليسرى وراحة يدك للأسفل وأبقها مرفوعة.',
          englishGloss: 'Raise your left arm with palm down and hold it up.',
        ),
      ],
    },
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
    bedsidePrompts: {
      NihssBedsideLanguage.es: [
        NihssBedsidePrompt(
          text: 'Levante el brazo derecho con la palma hacia abajo y sosténgalo.',
          englishGloss: 'Raise your right arm with palm down and hold it.',
        ),
      ],
      NihssBedsideLanguage.hi: [
        NihssBedsidePrompt(
          text: 'अपना दायाँ हाथ हथेली नीचे करके ऊपर उठाइए और रोके रखिए।',
          englishGloss: 'Raise your right arm with palm down and hold it.',
        ),
      ],
      NihssBedsideLanguage.pl: [
        NihssBedsidePrompt(
          text: 'Proszę unieść prawą rękę dłonią w dół i utrzymać ją w górze.',
          englishGloss: 'Raise your right arm with palm down and hold it.',
        ),
      ],
      NihssBedsideLanguage.no: [
        NihssBedsidePrompt(
          text: 'Strekk ut høyre arm med håndflaten ned og hold den oppe.',
          englishGloss: 'Extend your right arm with palm down and hold it up.',
        ),
      ],
      NihssBedsideLanguage.ar: [
        NihssBedsidePrompt(
          text: 'ارفع ذراعك اليمنى وراحة يدك للأسفل وأبقها مرفوعة.',
          englishGloss: 'Raise your right arm with palm down and hold it up.',
        ),
      ],
    },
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
    bedsidePrompts: {
      NihssBedsideLanguage.es: [
        NihssBedsidePrompt(
          text: 'Levante la pierna izquierda y sosténgala.',
          englishGloss: 'Lift your left leg and hold it.',
        ),
      ],
      NihssBedsideLanguage.hi: [
        NihssBedsidePrompt(
          text: 'अपना बायाँ पैर सीधा ऊपर उठाइए और रोके रखिए।',
          englishGloss: 'Lift your left leg straight up and hold it.',
        ),
      ],
      NihssBedsideLanguage.pl: [
        NihssBedsidePrompt(
          text: 'Proszę unieść lewą nogę i utrzymać ją w górze.',
          englishGloss: 'Lift your left leg and hold it up.',
        ),
      ],
      NihssBedsideLanguage.no: [
        NihssBedsidePrompt(
          text: 'Løft venstre ben rett opp og hold det oppe.',
          englishGloss: 'Lift your left leg straight up and hold it up.',
        ),
      ],
      NihssBedsideLanguage.ar: [
        NihssBedsidePrompt(
          text: 'ارفع ساقك اليسرى وأبقها مرفوعة.',
          englishGloss: 'Lift your left leg and hold it up.',
        ),
      ],
    },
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
    bedsidePrompts: {
      NihssBedsideLanguage.es: [
        NihssBedsidePrompt(
          text: 'Levante la pierna derecha y sosténgala.',
          englishGloss: 'Lift your right leg and hold it.',
        ),
      ],
      NihssBedsideLanguage.hi: [
        NihssBedsidePrompt(
          text: 'अपना दायाँ पैर सीधा ऊपर उठाइए और रोके रखिए।',
          englishGloss: 'Lift your right leg straight up and hold it.',
        ),
      ],
      NihssBedsideLanguage.pl: [
        NihssBedsidePrompt(
          text: 'Proszę unieść prawą nogę i utrzymać ją w górze.',
          englishGloss: 'Lift your right leg and hold it up.',
        ),
      ],
      NihssBedsideLanguage.no: [
        NihssBedsidePrompt(
          text: 'Løft høyre ben rett opp og hold det oppe.',
          englishGloss: 'Lift your right leg straight up and hold it up.',
        ),
      ],
      NihssBedsideLanguage.ar: [
        NihssBedsidePrompt(
          text: 'ارفع ساقك اليمنى وأبقها مرفوعة.',
          englishGloss: 'Lift your right leg and hold it up.',
        ),
      ],
    },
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
    bedsidePrompts: {
      NihssBedsideLanguage.es: [
        NihssBedsidePrompt(
          text: 'Con su dedo, toque mi dedo y luego su nariz.',
          englishGloss: 'With your finger, touch my finger and then your nose.',
        ),
        NihssBedsidePrompt(
          text: 'Deslice el talón por la espinilla.',
          englishGloss: 'Slide your heel down your shin.',
        ),
      ],
      NihssBedsideLanguage.hi: [
        NihssBedsidePrompt(
          text: 'अपनी उंगली से मेरी उंगली को छूइए और फिर अपनी नाक को छूइए।',
          englishGloss: 'With your finger, touch my finger and then your nose.',
        ),
        NihssBedsidePrompt(
          text: 'अपनी एड़ी को दूसरे पैर की पिंडली पर नीचे की ओर फिसलाइए।',
          englishGloss: 'Slide your heel down the shin of your other leg.',
        ),
      ],
      NihssBedsideLanguage.pl: [
        NihssBedsidePrompt(
          text: 'Proszę dotknąć palcem mojego palca, a następnie swojego nosa.',
          englishGloss: 'Touch my finger with your finger, and then your nose.',
        ),
        NihssBedsidePrompt(
          text: 'Proszę przesunąć piętę w dół po piszczeli drugiej nogi.',
          englishGloss: 'Slide your heel down the shin of your other leg.',
        ),
      ],
      NihssBedsideLanguage.no: [
        NihssBedsidePrompt(
          text: 'Ta fingeren din til fingeren min og så til nesen din.',
          englishGloss: 'Touch my finger with your finger and then your nose.',
        ),
        NihssBedsidePrompt(
          text: 'Før hælen ned langs leggen på det andre benet.',
          englishGloss: 'Run your heel down the shin of your other leg.',
        ),
      ],
      NihssBedsideLanguage.ar: [
        NihssBedsidePrompt(
          text: 'المس إصبعي بإصبعك ثم المس أنفك.',
          englishGloss: 'Touch my finger with your finger and then touch your nose.',
        ),
        NihssBedsidePrompt(
          text: 'مرر كعب قدمك على طول ساقك الأخرى.',
          englishGloss: 'Slide your heel down along your other shin.',
        ),
      ],
    },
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
    bedsidePrompts: {
      NihssBedsideLanguage.es: [
        NihssBedsidePrompt(
          text: 'Cierre los ojos. ¿Siente igual en ambos lados?',
          englishGloss: 'Close your eyes. Does it feel the same on both sides?',
        ),
      ],
      NihssBedsideLanguage.hi: [
        NihssBedsidePrompt(
          text: 'आँखें बंद कीजिए। क्या दोनों तरफ एक जैसा महसूस हो रहा है?',
          englishGloss: 'Close your eyes. Does it feel the same on both sides?',
        ),
      ],
      NihssBedsideLanguage.pl: [
        NihssBedsidePrompt(
          text: 'Proszę zamknąć oczy. Czy czucie jest takie samo po obu stronach?',
          englishGloss: 'Close your eyes. Does it feel the same on both sides?',
        ),
      ],
      NihssBedsideLanguage.no: [
        NihssBedsidePrompt(
          text: 'Lukk øynene. Kjenner du stikket likt på begge sider?',
          englishGloss: 'Close your eyes. Does the pinprick feel the same on both sides?',
        ),
      ],
      NihssBedsideLanguage.ar: [
        NihssBedsidePrompt(
          text: 'أغلق عينيك. هل تشعر بنفس الإحساس في كلا الجانبين؟',
          englishGloss: 'Close your eyes. Does it feel the same on both sides?',
        ),
      ],
    },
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
    bedsidePrompts: {
      NihssBedsideLanguage.es: [
        NihssBedsidePrompt(
          text: 'Describa lo que ve en esta imagen y nombre estos objetos.',
          englishGloss: 'Describe what you see in this picture and name these objects.',
        ),
        NihssBedsidePrompt(
          text: 'Por favor, lea estas frases en voz alta.',
          englishGloss: 'Please read these sentences aloud.',
        ),
      ],
      NihssBedsideLanguage.hi: [
        NihssBedsidePrompt(
          text: 'इस चित्र में आप क्या देख रहे हैं बताइए और इन वस्तुओं के नाम बताइए।',
          englishGloss: 'Describe what you see in this picture and name these objects.',
        ),
        NihssBedsidePrompt(
          text: 'कृपया इन वाक्यों को ज़ोर से पढ़िए।',
          englishGloss: 'Please read these sentences aloud.',
        ),
      ],
      NihssBedsideLanguage.pl: [
        NihssBedsidePrompt(
          text: 'Proszę opisać, co widać na tym obrazku i nazwać te przedmioty.',
          englishGloss: 'Please describe what you see in this picture and name these objects.',
        ),
        NihssBedsidePrompt(
          text: 'Proszę przeczytać te zdania na głos.',
          englishGloss: 'Please read these sentences aloud.',
        ),
      ],
      NihssBedsideLanguage.no: [
        NihssBedsidePrompt(
          text: 'Beskriv hva du ser på dette bildet og nevn disse gjenstandene.',
          englishGloss: 'Describe what you see in this picture and name these objects.',
        ),
        NihssBedsidePrompt(
          text: 'Vennligst les disse setningene høyt.',
          englishGloss: 'Please read these sentences aloud.',
        ),
      ],
      NihssBedsideLanguage.ar: [
        NihssBedsidePrompt(
          text: 'من فضلك صف ما تراه في هذه الصورة وسمّ هذه الأشياء.',
          englishGloss: 'Please describe what you see in this picture and name these objects.',
        ),
      ],
    },
    options: [
      NihssScoreOption(
        score: 0,
        shortLabel: 'Normal',
        detail: 'No aphasia',
        pediatricDetail:
            'PedNIHSS (2–18 y): Normal age-appropriate language; skip reading sentences without penalty in pre-literate children (2–5 y)',
      ),
      NihssScoreOption(
        score: 1,
        shortLabel: 'Mild-Mod',
        detail: 'Mild-moderate loss of fluency/comprehension; ideas identifiable',
        pediatricDetail:
            'PedNIHSS: Mild-moderate loss of fluency/comprehension for developmental age (use picture description & object naming if pre-literate)',
      ),
      NihssScoreOption(
        score: 2,
        shortLabel: 'Severe',
        detail: 'Fragmentary expression; listener carries burden of communication',
        pediatricDetail:
            'PedNIHSS: Fragmentary expression; examiner carries burden of communication',
      ),
      NihssScoreOption(
        score: 3,
        shortLabel: 'Mute/Global',
        detail: 'No usable speech or auditory comprehension (or coma)',
        pediatricDetail:
            'PedNIHSS: No usable speech or comprehension (or coma; limited validity <2 y)',
      ),
    ],
  ),
  NihssItemDefinition(
    code: '10',
    title: 'Dysarthria',
    bedsideCue:
        'Read or repeat all 7 March 2025 NINDS words: MAMA, TIP-TOP, FIFTY-FIFTY, THANKS, HUCKLEBERRY, BASEBALL PLAYER, CATERPILLAR.',
    pediatricCue: 'PedNIHSS: Repeat simple age-appropriate words (e.g., Mama, Dada, Cookie, Baseball).',
    allowUntestable: true,
    bedsidePrompts: {
      NihssBedsideLanguage.es: [
        NihssBedsidePrompt(
          text: 'Repita estas palabras después de mí.',
          englishGloss: 'Repeat these words after me.',
        ),
      ],
      NihssBedsideLanguage.hi: [
        NihssBedsidePrompt(
          text: 'मेरे बाद इन शब्दों को दोहराइए।',
          englishGloss: 'Repeat these words after me.',
        ),
      ],
      NihssBedsideLanguage.pl: [
        NihssBedsidePrompt(
          text: 'Proszę powtórzyć te słowa za mną.',
          englishGloss: 'Repeat these words after me.',
        ),
      ],
      NihssBedsideLanguage.no: [
        NihssBedsidePrompt(
          text: 'Gjenta disse ordene etter meg.',
          englishGloss: 'Repeat these words after me.',
        ),
      ],
      NihssBedsideLanguage.ar: [
        NihssBedsidePrompt(
          text: 'تحدث معي بوضوح أو اقرأ الجمل من بطاقة التقييم العربية المعتمدة.',
          englishGloss:
              'Speak clearly with me or read from the validated Arabic assessment card.',
        ),
      ],
    },
    options: [
      NihssScoreOption(
        score: 0,
        shortLabel: 'Normal',
        detail: 'Normal articulation',
        pediatricDetail: 'PedNIHSS: Normal articulation for developmental age',
      ),
      NihssScoreOption(
        score: 1,
        shortLabel: 'Mild-Mod',
        detail: 'Slurs at least some words, still understandable',
        pediatricDetail:
            'PedNIHSS: Slurs some age-appropriate words, still understandable',
      ),
      NihssScoreOption(
        score: 2,
        shortLabel: 'Severe',
        detail: 'Unintelligible speech or mute/anarthric (out of proportion to aphasia)',
        pediatricDetail:
            'PedNIHSS: Unintelligible speech or mute/anarthric (out of proportion to aphasia; mark UN if intubated)',
      ),
    ],
  ),
  NihssItemDefinition(
    code: '11',
    title: 'Extinction & Inattention',
    bedsideCue: 'Double simultaneous visual and tactile stimulation; neglect signs.',
    pediatricCue: 'PedNIHSS: Double simultaneous touch/visual tracking; score 0 if too young to test reliably.',
    bedsidePrompts: {
      NihssBedsideLanguage.es: [
        NihssBedsidePrompt(
          text: 'Cierre los ojos. ¿De qué lado lo toco: izquierdo, derecho o ambos?',
          englishGloss: 'Close your eyes. Which side am I touching: left, right, or both?',
        ),
      ],
      NihssBedsideLanguage.hi: [
        NihssBedsidePrompt(
          text: 'आँखें बंद कीजिए। मैं किस तरफ छू रहा हूँ: बाएँ, दाएँ, या दोनों तरफ?',
          englishGloss: 'Close your eyes. Which side am I touching: left, right, or both?',
        ),
      ],
      NihssBedsideLanguage.pl: [
        NihssBedsidePrompt(
          text: 'Proszę zamknąć oczy. Po której stronie dotykam: lewej, prawej czy obu?',
          englishGloss: 'Close your eyes. Which side am I touching: left, right, or both?',
        ),
      ],
      NihssBedsideLanguage.no: [
        NihssBedsidePrompt(
          text: 'Lukk øynene. Hvilken side berører jeg: venstre, høyre eller begge?',
          englishGloss: 'Close your eyes. Which side am I touching: left, right, or both?',
        ),
      ],
      NihssBedsideLanguage.ar: [
        NihssBedsidePrompt(
          text: 'أغلق عينيك. أي جانب ألمسه الآن: الأيسر أم الأيمن أم كلاهما؟',
          englishGloss: 'Close your eyes. Which side am I touching: left, right, or both?',
        ),
      ],
    },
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

  static int _sanitizeScore(int? raw, {required bool isUntestable}) {
    if (isUntestable || raw == null || raw <= 0 || raw >= 99) return 0;
    return raw;
  }

  /// Sum of valid numeric item scores, excluding untestable (`UN`) items and
  /// sentinel values (`< 0` or `>= 99`).
  int get totalScore => scores.entries
      .where((e) => !untestableItems.contains(e.key) && e.value > 0 && e.value < 99)
      .fold<int>(0, (sum, e) => sum + e.value);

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
      final curr = _sanitizeScore(
        scores[item.code],
        isUntestable: untestableItems.contains(item.code),
      );
      final prev = _sanitizeScore(
        previous.scores[item.code],
        isUntestable: previous.untestableItems.contains(item.code),
      );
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
