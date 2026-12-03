enum PathwayMode {
  adult,
  pediatric;

  String get label => switch (this) {
        PathwayMode.adult => 'Adult',
        PathwayMode.pediatric => 'Pediatric',
      };

  static PathwayMode fromStorage(String? value) {
    return value == 'pediatric' ? PathwayMode.pediatric : PathwayMode.adult;
  }
}

/// Exact 6 categorical time windows locked to the 2026 AHA/ASA Acute Ischemic
/// Stroke Guideline (Prabhakaran et al., Stroke 2026;57:e316-e436).
///
/// Unified 0-4.5h adult IVT window (no 3h FDA split chip); distinct 4.5-6h and
/// 6-9h buckets align early EVT (0-6h) with extended perfusion IVT (4.5-9h).
enum LkwWindowCategory {
  under4_5h,
  h4_5To6,
  h6To9,
  h9To24,
  over24h,
  wakeUpUnknown;

  String get shortLabel => switch (this) {
        LkwWindowCategory.under4_5h => '< 4.5 h',
        LkwWindowCategory.h4_5To6 => '4.5 – 6 h',
        LkwWindowCategory.h6To9 => '6 – 9 h',
        LkwWindowCategory.h9To24 => '9 – 24 h',
        LkwWindowCategory.over24h => '> 24 h',
        LkwWindowCategory.wakeUpUnknown => 'Wake-Up / Unk',
      };

  String get fullLabel => switch (this) {
        LkwWindowCategory.under4_5h => 'Acute Window (< 4.5 hours)',
        LkwWindowCategory.h4_5To6 => 'Early EVT / Extended IVT (4.5 – 6 hours)',
        LkwWindowCategory.h6To9 => 'Extended IVT / Late EVT (6 – 9 hours)',
        LkwWindowCategory.h9To24 => 'Late Window (9 – 24 hours)',
        LkwWindowCategory.over24h => 'Beyond 24 hours',
        LkwWindowCategory.wakeUpUnknown => 'Wake-Up / Unknown Onset',
      };

  bool get isEarlyEvt0To6h =>
      this == LkwWindowCategory.under4_5h || this == LkwWindowCategory.h4_5To6;

  bool get isLateEvt6To24h =>
      this == LkwWindowCategory.h6To9 ||
      this == LkwWindowCategory.h9To24 ||
      this == LkwWindowCategory.wakeUpUnknown;

  bool get isExtendedIvt4_5To9h =>
      this == LkwWindowCategory.h4_5To6 || this == LkwWindowCategory.h6To9;

  static LkwWindowCategory fromElapsedMinutes(int minutes) {
    if (minutes < 0) return LkwWindowCategory.under4_5h;
    if (minutes <= 270) return LkwWindowCategory.under4_5h; // <= 4.5h
    if (minutes <= 360) return LkwWindowCategory.h4_5To6; // 4.5-6h
    if (minutes <= 540) return LkwWindowCategory.h6To9; // 6-9h
    if (minutes <= 1440) return LkwWindowCategory.h9To24; // 9-24h
    return LkwWindowCategory.over24h;
  }

  static LkwWindowCategory? fromStorage(String? value) {
    if (value == null) return null;
    // Resilient migration for legacy saved cases from pre-audit 5-bucket enum.
    if (value == 'h4_5To9') return LkwWindowCategory.h4_5To6;
    for (final item in LkwWindowCategory.values) {
      if (item.name == value) return item;
    }
    return null;
  }
}

/// Coarse, non-identifying clinical landmarks to characterize disabling symptoms
/// without capturing patient-identifying narrative text.
enum ClinicalLandmark {
  leftUeWeakness('L UE weakness'),
  rightUeWeakness('R UE weakness'),
  leftLeWeakness('L LE weakness'),
  rightLeWeakness('R LE weakness'),
  facialDroop('Facial droop'),
  aphasia('Aphasia'),
  dysarthria('Severe dysarthria'),
  hemianopsia('Hemianopsia / Visual loss'),
  gazeDeviation('Gaze deviation'),
  ataxiaGait('Ataxia / Unable to ambulate'),
  hemineglect('Hemineglect / Extinction'),
  isolatedSensory('Isolated sensory'),
  posteriorSymptoms('Vertigo / Diplopia / Brainstem');

  const ClinicalLandmark(this.label);
  final String label;

  static ClinicalLandmark? fromStorage(String value) {
    for (final item in ClinicalLandmark.values) {
      if (item.name == value) return item;
    }
    return null;
  }
}
