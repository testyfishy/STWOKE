/// Explicit non-affiliation and non-endorsement disclaimer required for
/// independent medical reference software (Apple 1.4.1 / 5.2.1 compliance).
const String kGuidelineNonAffiliationDisclaimer =
    'Independent clinical guideline reference — not affiliated with, sponsored by, '
    'verified by, or endorsed by the AHA, ASA, ACC, NIH/NINDS, U.S. FDA, or Genentech, Inc.';

enum AuditStatus {
  draftPendingFullTextAudit,
  clinicallyVerified;

  String get badgeLabel => switch (this) {
        AuditStatus.draftPendingFullTextAudit => 'DRAFT · Pending 2026 PDF Review',
        AuditStatus.clinicallyVerified => '2026 AHA/ASA Guideline Reference',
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
    this.nonAffiliationDisclaimer = kGuidelineNonAffiliationDisclaimer,
  });

  final String title;
  final String citation;
  final String journal;
  final String publishedDate;
  final String doi;
  final String ruleSetVersion;
  final AuditStatus auditStatus;
  final String nonAffiliationDisclaimer;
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
  ruleSetVersion: '2026.1-reference',
  auditStatus: AuditStatus.clinicallyVerified,
);

const kIch2022Metadata = GuidelineMetadata(
  title: '2022 Guideline for the Management of Patients With Spontaneous Intracerebral Hemorrhage',
  citation: 'Greenberg et al., Stroke 2022;53:e282-e361',
  journal: 'Stroke (AHA/ASA)',
  publishedDate: 'July 2022',
  doi: '10.1161/STR.0000000000000407',
  ruleSetVersion: '2022.1-reference',
  auditStatus: AuditStatus.clinicallyVerified,
);

const kPediatricIchMetadata = GuidelineMetadata(
  title: 'Pediatric Hemorrhagic Stroke Transition · Specialist PICU / Neurosurgery Pathway',
  citation: 'Ferriero et al., Stroke 2019;50:e51-e96 (AHA Pediatric Stroke Statement)',
  journal: 'Stroke (AHA/ASA)',
  publishedDate: 'March 2019',
  doi: '10.1161/STR.0000000000000183',
  ruleSetVersion: '2019.1-reference',
  auditStatus: AuditStatus.clinicallyVerified,
);

const kSecPrev2021Metadata = GuidelineMetadata(
  title: '2021 Guideline for the Prevention of Stroke in Patients With Stroke and Transient Ischemic Attack',
  citation: 'Kleindorfer et al., Stroke 2021;52:e364-e467',
  journal: 'Stroke (AHA/ASA)',
  publishedDate: 'July 2021',
  doi: '10.1161/STR.0000000000000375',
  ruleSetVersion: '2021.2-reference',
  auditStatus: AuditStatus.clinicallyVerified,
);

const kPriPrev2024Metadata = GuidelineMetadata(
  title: '2024 Guideline for the Primary Prevention of Stroke',
  citation: 'Bushnell et al., Stroke 2024;55:e344-e424',
  journal: 'Stroke (AHA/ASA)',
  publishedDate: 'December 2024',
  doi: '10.1161/STR.0000000000000475',
  ruleSetVersion: '2024.2-reference',
  auditStatus: AuditStatus.clinicallyVerified,
);

const kHtn2025Metadata = GuidelineMetadata(
  title: '2025 AHA/ACC/Multisociety Guideline for the Prevention, Detection, Evaluation, and Management of High Blood Pressure in Adults',
  citation: 'AHA/ACC High Blood Pressure Guideline, Circulation 2025;152(11):e114-e218',
  journal: 'Circulation (AHA/ACC)',
  publishedDate: 'Late 2025',
  doi: '10.1161/CIR.0000000000001356',
  ruleSetVersion: '2025.1-reference',
  auditStatus: AuditStatus.clinicallyVerified,
);

const kDyslipidemia2026Metadata = GuidelineMetadata(
  title: '2026 ACC/AHA/Multisociety Guideline on the Management of Dyslipidemia',
  citation: 'ACC/AHA/Multisociety Dyslipidemia Guideline, Circulation / JACC (Mar 2026)',
  journal: 'Circulation / JACC (ACC/AHA)',
  publishedDate: 'March 2026',
  doi: '10.1161/CIR.0000000000001423 / 10.1016/j.jacc.2025.11.016',
  ruleSetVersion: '2026.1-reference',
  auditStatus: AuditStatus.clinicallyVerified,
);
