enum AuditStatus {
  draftPendingFullTextAudit,
  clinicallyVerified;

  String get badgeLabel => switch (this) {
        AuditStatus.draftPendingFullTextAudit => 'DRAFT · Pending 2026 PDF Audit',
        AuditStatus.clinicallyVerified => '2026 AHA/ASA Verified',
      };
}

class GuidelineMetadata {
  const GuidelineMetadata({
    required this.title,
    required this.citation,
    required this.journal,
    required this.publishedDate,
    required this.doi,
    required this.ruleSetVersion,
    required this.auditStatus,
  });

  final String title;
  final String citation;
  final String journal;
  final String publishedDate;
  final String doi;
  final String ruleSetVersion;
  final AuditStatus auditStatus;
}

class EvidenceTag {
  const EvidenceTag({
    required this.section,
    required this.cor,
    required this.loe,
    this.trials = '',
    this.rationaleSummary,
    this.fdaLabelNote,
    this.auditStatus = AuditStatus.clinicallyVerified,
  });

  final String section;
  final String cor;
  final String loe;
  final String trials;

  /// Concise clinical rationale displayed in the 1-tap expandable Guideline Basis drawer.
  final String? rationaleSummary;

  /// Optional inline regulatory divergence note from TNKase FDA USPI (Rev 02/2025,
  /// Ref ID 5540622) — populated ONLY where FDA labeling is stricter or off-label.
  final String? fdaLabelNote;

  final AuditStatus auditStatus;

  String get compactLabel => loe.isEmpty ? cor : '$cor · $loe';
}

const kAha2026Metadata = GuidelineMetadata(
  title: '2026 Guideline for the Early Management of Patients With Acute Ischemic Stroke',
  citation: 'Prabhakaran et al., Stroke 2026;57:e316-e436',
  journal: 'Stroke (AHA/ASA)',
  publishedDate: 'August 2026',
  doi: '10.1161/STR.0000000000000513',
  ruleSetVersion: '2026.1-verified',
  auditStatus: AuditStatus.clinicallyVerified,
);

const kIch2022Metadata = GuidelineMetadata(
  title: '2022 Guideline for the Management of Patients With Spontaneous Intracerebral Hemorrhage',
  citation: 'Greenberg et al., Stroke 2022;53:e282-e361',
  journal: 'Stroke (AHA/ASA)',
  publishedDate: 'July 2022',
  doi: '10.1161/STR.0000000000000407',
  ruleSetVersion: '2022.1-verified',
  auditStatus: AuditStatus.clinicallyVerified,
);
