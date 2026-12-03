import 'clinical_enums.dart';

class CaseMetrics {
  const CaseMetrics({
    this.lkwTime,
    this.lkwUnknownWakeUp = false,
    this.firstKnownSickTime,
    this.pagedTime,
    this.bedsideArrivalTime,
    this.ctTime,
    this.ivtBolusTime,
    this.groinPunctureTime,
    this.manualWindowOverride,
    this.isTimeScrubbed = false,
    this.scrubbedLkwWindow,
    this.scrubbedElapsedLkwMinutes,
    this.scrubbedPagedToBedsideMinutes,
    this.scrubbedPagedToCtMinutes,
    this.scrubbedPagedToIvtMinutes,
    this.scrubbedLkwToIvtMinutes,
    this.scrubbedPagedToGroinMinutes,
  });

  final DateTime? lkwTime;
  final bool lkwUnknownWakeUp;
  final DateTime? firstKnownSickTime;
  final DateTime? pagedTime;
  final DateTime? bedsideArrivalTime;
  final DateTime? ctTime;
  final DateTime? ivtBolusTime;
  final DateTime? groinPunctureTime;

  final LkwWindowCategory? manualWindowOverride;

  /// When true, exact clock timestamps were scrubbed to protect zero-PHI hygiene,
  /// while preserving derived relative durations and categorical window.
  final bool isTimeScrubbed;
  final LkwWindowCategory? scrubbedLkwWindow;
  final int? scrubbedElapsedLkwMinutes;
  final int? scrubbedPagedToBedsideMinutes;
  final int? scrubbedPagedToCtMinutes;
  final int? scrubbedPagedToIvtMinutes;
  final int? scrubbedLkwToIvtMinutes;
  final int? scrubbedPagedToGroinMinutes;

  int? elapsedSinceLkwMinutes([DateTime? reference]) {
    if (isTimeScrubbed) return scrubbedElapsedLkwMinutes;
    if (lkwUnknownWakeUp || lkwTime == null) return null;
    final ref = reference ?? DateTime.now();
    return ref.difference(lkwTime!).inMinutes;
  }

  LkwWindowCategory? effectiveWindow([DateTime? reference]) {
    if (manualWindowOverride != null) return manualWindowOverride;
    if (isTimeScrubbed) return scrubbedLkwWindow;
    if (lkwUnknownWakeUp) return LkwWindowCategory.wakeUpUnknown;
    final mins = elapsedSinceLkwMinutes(reference);
    if (mins == null) return null;
    return LkwWindowCategory.fromElapsedMinutes(mins);
  }

  int? get pagedToBedsideMinutes {
    if (isTimeScrubbed) return scrubbedPagedToBedsideMinutes;
    if (pagedTime == null || bedsideArrivalTime == null) return null;
    return bedsideArrivalTime!.difference(pagedTime!).inMinutes;
  }

  int? get pagedToCtMinutes {
    if (isTimeScrubbed) return scrubbedPagedToCtMinutes;
    if (pagedTime == null || ctTime == null) return null;
    return ctTime!.difference(pagedTime!).inMinutes;
  }

  int? get pagedToIvtMinutes {
    if (isTimeScrubbed) return scrubbedPagedToIvtMinutes;
    if (pagedTime == null || ivtBolusTime == null) return null;
    return ivtBolusTime!.difference(pagedTime!).inMinutes;
  }

  int? get lkwToIvtMinutes {
    if (isTimeScrubbed) return scrubbedLkwToIvtMinutes;
    if (lkwTime == null || ivtBolusTime == null) return null;
    return ivtBolusTime!.difference(lkwTime!).inMinutes;
  }

  int? get pagedToGroinMinutes {
    if (isTimeScrubbed) return scrubbedPagedToGroinMinutes;
    if (pagedTime == null || groinPunctureTime == null) return null;
    return groinPunctureTime!.difference(pagedTime!).inMinutes;
  }

  /// Strips exact calendar/clock timestamps into purely relative elapsed metrics
  /// and categorical windows for zero-PHI archival.
  CaseMetrics scrubExactTimestamps([DateTime? reference]) {
    if (isTimeScrubbed) return this;
    return CaseMetrics(
      lkwUnknownWakeUp: lkwUnknownWakeUp,
      manualWindowOverride: manualWindowOverride,
      isTimeScrubbed: true,
      scrubbedLkwWindow: effectiveWindow(reference),
      scrubbedElapsedLkwMinutes: elapsedSinceLkwMinutes(reference),
      scrubbedPagedToBedsideMinutes: pagedToBedsideMinutes,
      scrubbedPagedToCtMinutes: pagedToCtMinutes,
      scrubbedPagedToIvtMinutes: pagedToIvtMinutes,
      scrubbedLkwToIvtMinutes: lkwToIvtMinutes,
      scrubbedPagedToGroinMinutes: pagedToGroinMinutes,
    );
  }

  CaseMetrics copyWith({
    DateTime? lkwTime,
    bool clearLkwTime = false,
    bool? lkwUnknownWakeUp,
    DateTime? firstKnownSickTime,
    bool clearFirstKnownSickTime = false,
    DateTime? pagedTime,
    bool clearPagedTime = false,
    DateTime? bedsideArrivalTime,
    bool clearBedsideArrivalTime = false,
    DateTime? ctTime,
    bool clearCtTime = false,
    DateTime? ivtBolusTime,
    bool clearIvtBolusTime = false,
    DateTime? groinPunctureTime,
    bool clearGroinPunctureTime = false,
    LkwWindowCategory? manualWindowOverride,
    bool clearManualWindowOverride = false,
    bool? isTimeScrubbed,
    LkwWindowCategory? scrubbedLkwWindow,
    int? scrubbedElapsedLkwMinutes,
    int? scrubbedPagedToBedsideMinutes,
    int? scrubbedPagedToCtMinutes,
    int? scrubbedPagedToIvtMinutes,
    int? scrubbedLkwToIvtMinutes,
    int? scrubbedPagedToGroinMinutes,
  }) {
    return CaseMetrics(
      lkwTime: clearLkwTime ? null : (lkwTime ?? this.lkwTime),
      lkwUnknownWakeUp: lkwUnknownWakeUp ?? this.lkwUnknownWakeUp,
      firstKnownSickTime: clearFirstKnownSickTime ? null : (firstKnownSickTime ?? this.firstKnownSickTime),
      pagedTime: clearPagedTime ? null : (pagedTime ?? this.pagedTime),
      bedsideArrivalTime: clearBedsideArrivalTime ? null : (bedsideArrivalTime ?? this.bedsideArrivalTime),
      ctTime: clearCtTime ? null : (ctTime ?? this.ctTime),
      ivtBolusTime: clearIvtBolusTime ? null : (ivtBolusTime ?? this.ivtBolusTime),
      groinPunctureTime: clearGroinPunctureTime ? null : (groinPunctureTime ?? this.groinPunctureTime),
      manualWindowOverride:
          clearManualWindowOverride ? null : (manualWindowOverride ?? this.manualWindowOverride),
      isTimeScrubbed: isTimeScrubbed ?? this.isTimeScrubbed,
      scrubbedLkwWindow: scrubbedLkwWindow ?? this.scrubbedLkwWindow,
      scrubbedElapsedLkwMinutes: scrubbedElapsedLkwMinutes ?? this.scrubbedElapsedLkwMinutes,
      scrubbedPagedToBedsideMinutes: scrubbedPagedToBedsideMinutes ?? this.scrubbedPagedToBedsideMinutes,
      scrubbedPagedToCtMinutes: scrubbedPagedToCtMinutes ?? this.scrubbedPagedToCtMinutes,
      scrubbedPagedToIvtMinutes: scrubbedPagedToIvtMinutes ?? this.scrubbedPagedToIvtMinutes,
      scrubbedLkwToIvtMinutes: scrubbedLkwToIvtMinutes ?? this.scrubbedLkwToIvtMinutes,
      scrubbedPagedToGroinMinutes: scrubbedPagedToGroinMinutes ?? this.scrubbedPagedToGroinMinutes,
    );
  }

  Map<String, dynamic> toJson() => {
        'lkwTime': lkwTime?.toIso8601String(),
        'lkwUnknownWakeUp': lkwUnknownWakeUp,
        'firstKnownSickTime': firstKnownSickTime?.toIso8601String(),
        'pagedTime': pagedTime?.toIso8601String(),
        'bedsideArrivalTime': bedsideArrivalTime?.toIso8601String(),
        'ctTime': ctTime?.toIso8601String(),
        'ivtBolusTime': ivtBolusTime?.toIso8601String(),
        'groinPunctureTime': groinPunctureTime?.toIso8601String(),
        'manualWindowOverride': manualWindowOverride?.name,
        'isTimeScrubbed': isTimeScrubbed,
        'scrubbedLkwWindow': scrubbedLkwWindow?.name,
        'scrubbedElapsedLkwMinutes': scrubbedElapsedLkwMinutes,
        'scrubbedPagedToBedsideMinutes': scrubbedPagedToBedsideMinutes,
        'scrubbedPagedToCtMinutes': scrubbedPagedToCtMinutes,
        'scrubbedPagedToIvtMinutes': scrubbedPagedToIvtMinutes,
        'scrubbedLkwToIvtMinutes': scrubbedLkwToIvtMinutes,
        'scrubbedPagedToGroinMinutes': scrubbedPagedToGroinMinutes,
      };

  factory CaseMetrics.fromJson(Map<String, dynamic> json) {
    DateTime? parseDt(String key) => json[key] != null ? DateTime.tryParse(json[key] as String) : null;
    int? parseInt(String key) => (json[key] as num?)?.toInt();

    return CaseMetrics(
      lkwTime: parseDt('lkwTime'),
      lkwUnknownWakeUp: json['lkwUnknownWakeUp'] as bool? ?? false,
      firstKnownSickTime: parseDt('firstKnownSickTime'),
      pagedTime: parseDt('pagedTime'),
      bedsideArrivalTime: parseDt('bedsideArrivalTime'),
      ctTime: parseDt('ctTime'),
      ivtBolusTime: parseDt('ivtBolusTime'),
      groinPunctureTime: parseDt('groinPunctureTime'),
      manualWindowOverride: LkwWindowCategory.fromStorage(json['manualWindowOverride'] as String?),
      isTimeScrubbed: json['isTimeScrubbed'] as bool? ?? false,
      scrubbedLkwWindow: LkwWindowCategory.fromStorage(json['scrubbedLkwWindow'] as String?),
      scrubbedElapsedLkwMinutes: parseInt('scrubbedElapsedLkwMinutes'),
      scrubbedPagedToBedsideMinutes: parseInt('scrubbedPagedToBedsideMinutes'),
      scrubbedPagedToCtMinutes: parseInt('scrubbedPagedToCtMinutes'),
      scrubbedPagedToIvtMinutes: parseInt('scrubbedPagedToIvtMinutes'),
      scrubbedLkwToIvtMinutes: parseInt('scrubbedLkwToIvtMinutes'),
      scrubbedPagedToGroinMinutes: parseInt('scrubbedPagedToGroinMinutes'),
    );
  }
}
