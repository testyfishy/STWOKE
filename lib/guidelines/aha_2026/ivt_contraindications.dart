import 'guideline_metadata.dart';

/// 2026 AHA/ASA Table 8 (pp. e364-e367) three-tier risk gradient for IVT decision-making.
enum ContraindicationTier {
  /// Tier 3 (Pinkish Red, p. e367): 10 Conditions Considered Absolute Contraindications.
  tier3Absolute,

  /// Tier 2 (Peach, pp. e365-e366): 18 Conditions That Are Relative Contraindications.
  tier2Relative,

  /// Tier 1 (Light Teal, p. e364): 9 Conditions Where IVT Benefits Generally > Risks of Bleeding.
  tier1BenefitOverRisk;

  String get label => switch (this) {
        ContraindicationTier.tier3Absolute => 'Absolute Contraindication (Tier 3)',
        ContraindicationTier.tier2Relative => 'Relative Contraindication (Tier 2)',
        ContraindicationTier.tier1BenefitOverRisk => 'Benefit Generally > Risk (Tier 1)',
      };
}

class ContraindicationItem {
  const ContraindicationItem({
    required this.id,
    required this.shortTitle,
    required this.detail,
    required this.group,
    required this.tier,
    required this.evidence,
    this.chipLabel,
    this.fdaLabelNote,
  });

  final String id;
  final String shortTitle;
  final String detail;
  final String group;
  final ContraindicationTier tier;
  final EvidenceTag evidence;

  /// Optional compact bedside chip label (used for 1-tap objective lab/vital chips).
  final String? chipLabel;

  /// Inline FDA divergence note from TNKase USPI (Rev 02/2025, Ref ID 5540622)
  /// attached ONLY where FDA labeling is stricter than 2026 AHA/ASA Table 8.
  final String? fdaLabelNote;
}

/// Compact quick-strip definition for the 5 highest-yield 2026 Table 8 Tier 2
/// Relative Exclusions surfaced immediately beneath the Absolute Exclusion Wall.
class HighYieldRelativeChipSpec {
  const HighYieldRelativeChipSpec({
    required this.keyId,
    required this.label,
    required this.relativeIds,
  });

  final String keyId;
  final String label;
  final List<String> relativeIds;
}

/// ============================================================================
/// TIER 3 (10 ITEMS): ABSOLUTE CONTRAINDICATIONS — RAPID-FIRE SHORT-CIRCUIT WALL
/// Source: 2026 AHA/ASA Table 8 (Pinkish Red), Stroke 2026;57:e367 (PDF p. 52).
/// ============================================================================
const List<ContraindicationItem> kIvtAbsoluteContraindications = [
  ContraindicationItem(
    id: 'ich_on_ncct',
    shortTitle: 'CT with hemorrhage (Acute ICH)',
    detail:
        'IV thrombolysis should not be administered to patients whose CT brain imaging reveals an acute intracranial hemorrhage.',
    group: 'Imaging & Hemorrhage',
    tier: ContraindicationTier.tier3Absolute,
    evidence: EvidenceTag(
      section: '2026 Table 8 (Tier 3 · e367)',
      cor: 'Absolute Contraindication',
      loe: 'Table 8',
    ),
  ),
  ContraindicationItem(
    id: 'extensive_hypodensity',
    shortTitle: 'CT with extensive hypodensity',
    detail:
        'IV thrombolysis should not be administered with extensive regions of clear hypodensity (greater than contralateral unaffected white matter) responsible for stroke symptoms.',
    group: 'Imaging & Hemorrhage',
    tier: ContraindicationTier.tier3Absolute,
    evidence: EvidenceTag(
      section: '2026 Table 8 (Tier 3 · e367)',
      cor: 'Absolute Contraindication',
      loe: 'Table 8',
    ),
  ),
  ContraindicationItem(
    id: 'severe_tbi_lt14d',
    shortTitle: 'Moderate-to-severe TBI <14 days',
    detail:
        'Likely contraindicated within 14 days if >30 min unconsciousness AND GCS <13, OR neuroimaging evidence of hemorrhage, contusion, or skull fracture.',
    group: 'Recent CNS Trauma / Surgery',
    tier: ContraindicationTier.tier3Absolute,
    evidence: EvidenceTag(
      section: '2026 Table 8 (Tier 3 · e367)',
      cor: 'Absolute Contraindication',
      loe: 'Table 8',
    ),
    fdaLabelNote:
        'FDA TNKase Sec 4 (Rev 02/2025): Contraindicates intracranial/intraspinal trauma within 2 months (stricter than 2026 AHA <14-day absolute cutoff).',
  ),
  ContraindicationItem(
    id: 'neurosurgery_lt14d',
    shortTitle: 'Neurosurgery <14 days (intracranial/spinal)',
    detail:
        'Potentially harmful and should not be administered in AIS patients with a history of intracranial or spinal surgery within 14 days.',
    group: 'Recent CNS Trauma / Surgery',
    tier: ContraindicationTier.tier3Absolute,
    evidence: EvidenceTag(
      section: '2026 Table 8 (Tier 3 · e367)',
      cor: 'Absolute Contraindication',
      loe: 'Table 8',
    ),
    fdaLabelNote:
        'FDA TNKase Sec 4 (Rev 02/2025): Contraindicates intracranial/intraspinal surgery within 2 months (stricter than 2026 AHA <14-day absolute cutoff).',
  ),
  ContraindicationItem(
    id: 'acute_spinal_cord_injury_3mo',
    shortTitle: 'Acute spinal cord injury within 3 months',
    detail:
        'IV thrombolysis is likely contraindicated in AIS patients with acute spinal cord injury within 3 months (remains 3 months, not <14 days).',
    group: 'Recent CNS Trauma / Surgery',
    tier: ContraindicationTier.tier3Absolute,
    evidence: EvidenceTag(
      section: '2026 Table 8 (Tier 3 · e367)',
      cor: 'Absolute Contraindication',
      loe: 'Table 8',
    ),
  ),
  ContraindicationItem(
    id: 'intra_axial_neoplasm',
    shortTitle: 'Intra-axial intracranial neoplasm',
    detail:
        'For patients with AIS who harbor an intra-axial intracranial neoplasm, IV thrombolysis is potentially harmful and should not be administered.',
    group: 'Intracranial / Structural',
    tier: ContraindicationTier.tier3Absolute,
    evidence: EvidenceTag(
      section: '2026 Table 8 (Tier 3 · e367)',
      cor: 'Absolute Contraindication',
      loe: 'Table 8',
    ),
  ),
  ContraindicationItem(
    id: 'infective_endocarditis',
    shortTitle: 'Infective endocarditis',
    detail:
        'For patients with AIS and symptoms consistent with infective endocarditis, IV thrombolysis should not be administered.',
    group: 'Vascular & Systemic',
    tier: ContraindicationTier.tier3Absolute,
    evidence: EvidenceTag(
      section: '2026 Table 8 (Tier 3 · e367)',
      cor: 'Absolute Contraindication',
      loe: 'Table 8',
    ),
  ),
  ContraindicationItem(
    id: 'coagulopathy_labs',
    shortTitle: 'Severe coagulopathy or thrombocytopenia',
    detail:
        'Platelets <100,000/mm³, INR >1.7, aPTT >40s, or PT >15s may substantially increase harm — do not administer. Without recent warfarin/heparin, IVT may start before lab results but discontinue if INR >1.7, PT, or PTT is abnormal.',
    group: 'Coagulation & Labs',
    tier: ContraindicationTier.tier3Absolute,
    evidence: EvidenceTag(
      section: '2026 Table 8 (Tier 3 · e367) · Sec 4.6.1 Rec 10',
      cor: 'Absolute Contraindication',
      loe: 'Table 8',
    ),
  ),
  ContraindicationItem(
    id: 'aortic_arch_dissection',
    shortTitle: 'Aortic arch dissection',
    detail:
        'For patients with AIS and known or suspected aortic arch dissection, IV thrombolysis is potentially harmful and should not be administered.',
    group: 'Vascular & Systemic',
    tier: ContraindicationTier.tier3Absolute,
    evidence: EvidenceTag(
      section: '2026 Table 8 (Tier 3 · e367)',
      cor: 'Absolute Contraindication',
      loe: 'Table 8',
    ),
  ),
  ContraindicationItem(
    id: 'aria_amyloid_immunotherapy',
    shortTitle: 'Amyloid-related imaging abnormalities (ARIA) / Anti-amyloid therapy',
    detail:
        'The risk of thrombolysis-related ICH in patients on amyloid immunotherapy or with ARIA is unknown and IV thrombolysis should be avoided in such patients.',
    group: 'Intracranial / Structural',
    tier: ContraindicationTier.tier3Absolute,
    evidence: EvidenceTag(
      section: '2026 Table 8 (Tier 3 · e367)',
      cor: 'Absolute Contraindication',
      loe: 'Table 8',
    ),
  ),
];

/// ============================================================================
/// TIER 2 (18 ITEMS): RELATIVE CONTRAINDICATIONS — INDIVIDUALIZED RISK-BENEFIT
/// Source: 2026 AHA/ASA Table 8 (Peach), Stroke 2026;57:e365-e366 (PDF pp. 50-51).
/// ============================================================================
const List<ContraindicationItem> kIvtRelativeContraindications = [
  ContraindicationItem(
    id: 'pre_existing_disability',
    shortTitle: 'Pre-existing disability / frailty',
    detail:
        'Benefits vs risks of IV thrombolysis in patients with pre-existing disability and/or frailty remain uncertain. Determine on an individual basis.',
    group: 'Baseline & Cerebrovascular',
    tier: ContraindicationTier.tier2Relative,
    evidence: EvidenceTag(
      section: '2026 Table 8 (Tier 2 · e365)',
      cor: 'Relative Contraindication',
      loe: 'Table 8',
    ),
  ),
  ContraindicationItem(
    id: 'doac_exposure_lt48h',
    shortTitle: 'DOAC exposure (<48 hours)',
    detail:
        'In disabling AIS with recent DOAC exposure (<48h), safety is unknown; emerging observational data suggest IVT may be considered after thorough individualized benefit-risk analysis (last DOAC timing, renal function, stroke severity, EVT availability, reversal agents, anti-Xa/thrombin time assays, acknowledging delay & thrombotic risk).',
    group: 'Anticoagulation',
    tier: ContraindicationTier.tier2Relative,
    evidence: EvidenceTag(
      section: '2026 Table 8 (Tier 2 · e365)',
      cor: 'Relative Contraindication',
      loe: 'Table 8',
    ),
  ),
  ContraindicationItem(
    id: 'prior_ischemic_stroke_3mo',
    shortTitle: 'Ischemic stroke within 3 months',
    detail:
        'Prior ischemic stroke within 3 months may increase ICH risk depending on timing and infarct size; weigh individualized benefit vs risk.',
    group: 'Baseline & Cerebrovascular',
    tier: ContraindicationTier.tier2Relative,
    evidence: EvidenceTag(
      section: '2026 Table 8 (Tier 2 · e365)',
      cor: 'Relative Contraindication',
      loe: 'Table 8',
    ),
  ),
  ContraindicationItem(
    id: 'prior_ich',
    shortTitle: 'Prior intracranial hemorrhage (ICH)',
    detail:
        'History of ICH may increase sICH risk. Known cerebral amyloid angiopathy (CAA) carries higher risk than ICH from modifiable causes (e.g., HTN, coagulopathy), where IVT benefit may exceed risk. Individualize.',
    group: 'Baseline & Cerebrovascular',
    tier: ContraindicationTier.tier2Relative,
    evidence: EvidenceTag(
      section: '2026 Table 8 (Tier 2 · e365)',
      cor: 'Relative Contraindication',
      loe: 'Table 8',
    ),
  ),
  ContraindicationItem(
    id: 'major_non_cns_trauma_14d',
    shortTitle: 'Recent major non-CNS trauma within 14 days',
    detail:
        'May carry increased risk of harm and serious systemic hemorrhage requiring transfusion. Individualize risk vs benefit, involved areas, and surgical consultation.',
    group: 'Recent Surgery, Trauma & Bleeding',
    tier: ContraindicationTier.tier2Relative,
    evidence: EvidenceTag(
      section: '2026 Table 8 (Tier 2 · e365)',
      cor: 'Relative Contraindication',
      loe: 'Table 8',
    ),
  ),
  ContraindicationItem(
    id: 'major_non_cns_surgery_10d',
    shortTitle: 'Recent major non-CNS surgery within 10 days',
    detail:
        'Recent major non-CNS surgery within 10 days may increase bleeding harm. Individualize risk vs benefit, surgical site, and consult surgical experts.',
    group: 'Recent Surgery, Trauma & Bleeding',
    tier: ContraindicationTier.tier2Relative,
    evidence: EvidenceTag(
      section: '2026 Table 8 (Tier 2 · e365)',
      cor: 'Relative Contraindication',
      loe: 'Table 8',
    ),
  ),
  ContraindicationItem(
    id: 'recent_gi_gu_bleed_21d',
    shortTitle: 'Recent GI/GU bleeding within 21 days',
    detail:
        'Recent GI or GU bleeding within 21 days may increase risk of harm. Individualize and consult GI/GU experts to confirm whether bleeding has been treated and risk modified.',
    group: 'Recent Surgery, Trauma & Bleeding',
    tier: ContraindicationTier.tier2Relative,
    evidence: EvidenceTag(
      section: '2026 Table 8 (Tier 2 · e365)',
      cor: 'Relative Contraindication',
      loe: 'Table 8',
    ),
  ),
  ContraindicationItem(
    id: 'intracranial_arterial_dissection',
    shortTitle: 'Intracranial arterial dissection',
    detail:
        'The safety of IV thrombolysis in patients with AIS due to intracranial arterial dissection is unknown.',
    group: 'Intracranial Vascular',
    tier: ContraindicationTier.tier2Relative,
    evidence: EvidenceTag(
      section: '2026 Table 8 (Tier 2 · e365)',
      cor: 'Relative Contraindication',
      loe: 'Table 8',
    ),
  ),
  ContraindicationItem(
    id: 'intracranial_vascular_malformations',
    shortTitle: 'Intracranial vascular malformations (unruptured/untreated)',
    detail:
        'The safety of IV thrombolysis in AIS patients known to harbor an unruptured and untreated intracranial vascular malformation (e.g., AVM) is unknown.',
    group: 'Intracranial Vascular',
    tier: ContraindicationTier.tier2Relative,
    evidence: EvidenceTag(
      section: '2026 Table 8 (Tier 2 · e366)',
      cor: 'Relative Contraindication',
      loe: 'Table 8',
    ),
    fdaLabelNote:
        'FDA TNKase Sec 4 (Rev 02/2025): Blanket Contraindication for intracranial arteriovenous malformation (stricter than 2026 AHA Relative tier).',
  ),
  ContraindicationItem(
    id: 'recent_stemi_3mo',
    shortTitle: 'Recent STEMI within 3 months',
    detail:
        'Individualize with emergent cardiology consult; weigh hemopericardium risk in very recent STEMI (past several days). For concurrent AIS + acute STEMI, use the cerebral ischemia IVT dose.',
    group: 'Cardiopulmonary & Systemic',
    tier: ContraindicationTier.tier2Relative,
    evidence: EvidenceTag(
      section: '2026 Table 8 (Tier 2 · e366)',
      cor: 'Relative Contraindication',
      loe: 'Table 8',
    ),
  ),
  ContraindicationItem(
    id: 'acute_pericarditis',
    shortTitle: 'Acute pericarditis',
    detail:
        'For major AIS likely to produce severe disability and acute pericarditis, IVT may be reasonable individually. Emergent cardiology consultation is warranted.',
    group: 'Cardiopulmonary & Systemic',
    tier: ContraindicationTier.tier2Relative,
    evidence: EvidenceTag(
      section: '2026 Table 8 (Tier 2 · e366)',
      cor: 'Relative Contraindication',
      loe: 'Table 8',
    ),
  ),
  ContraindicationItem(
    id: 'left_heart_thrombus',
    shortTitle: 'Left atrial or ventricular thrombus',
    detail:
        'For major AIS likely to produce severe disability with known LA or LV thrombus, IVT may be reasonable individually. Emergent cardiology consultation is warranted.',
    group: 'Cardiopulmonary & Systemic',
    tier: ContraindicationTier.tier2Relative,
    evidence: EvidenceTag(
      section: '2026 Table 8 (Tier 2 · e366)',
      cor: 'Relative Contraindication',
      loe: 'Table 8',
    ),
  ),
  ContraindicationItem(
    id: 'systemic_active_malignancy',
    shortTitle: 'Systemic active malignancy',
    detail:
        'Safety is unknown; emergent oncology consultation is warranted considering cancer type, stage, and active complications.',
    group: 'Cardiopulmonary & Systemic',
    tier: ContraindicationTier.tier2Relative,
    evidence: EvidenceTag(
      section: '2026 Table 8 (Tier 2 · e366)',
      cor: 'Relative Contraindication',
      loe: 'Table 8',
    ),
  ),
  ContraindicationItem(
    id: 'pregnancy_postpartum',
    shortTitle: 'Pregnancy and post-partum period',
    detail:
        'May be considered when benefits of treating moderate or severe stroke outweigh anticipated uterine bleeding risk; emergent OB consultation warranted. (FDA Sec 8.1 agrees: do not withhold life-sustaining AIS therapy for fetal concerns.)',
    group: 'Cardiopulmonary & Systemic',
    tier: ContraindicationTier.tier2Relative,
    evidence: EvidenceTag(
      section: '2026 Table 8 (Tier 2 · e366)',
      cor: 'Relative Contraindication',
      loe: 'Table 8',
    ),
  ),
  ContraindicationItem(
    id: 'dural_puncture_7d',
    shortTitle: 'Dural puncture within 7 days',
    detail:
        'IV thrombolysis post-dural puncture may be considered in individual cases even after lumbar dural puncture in the preceding 7 days.',
    group: 'Recent Procedures',
    tier: ContraindicationTier.tier2Relative,
    evidence: EvidenceTag(
      section: '2026 Table 8 (Tier 2 · e366)',
      cor: 'Relative Contraindication',
      loe: 'Table 8',
    ),
  ),
  ContraindicationItem(
    id: 'arterial_puncture_7d',
    shortTitle: 'Arterial puncture (noncompressible) within 7 days',
    detail:
        'The safety of IV thrombolysis after arterial puncture of a noncompressible vessel (e.g., subclavian artery line) in the preceding 7 days is unknown.',
    group: 'Recent Procedures',
    tier: ContraindicationTier.tier2Relative,
    evidence: EvidenceTag(
      section: '2026 Table 8 (Tier 2 · e366)',
      cor: 'Relative Contraindication',
      loe: 'Table 8',
    ),
  ),
  ContraindicationItem(
    id: 'moderate_severe_tbi_14d_3mo',
    shortTitle: 'Moderate-to-severe TBI (14 days to 3 months)',
    detail:
        'IV thrombolysis may be considered between 14 days and 3 months after moderate-to-severe TBI based on injury type/severity with neurosurgery & neurocritical care consultation.',
    group: 'Recent CNS Trauma / Surgery',
    tier: ContraindicationTier.tier2Relative,
    evidence: EvidenceTag(
      section: '2026 Table 8 (Tier 2 · e366)',
      cor: 'Relative Contraindication',
      loe: 'Table 8',
    ),
    fdaLabelNote:
        'FDA TNKase Sec 4 (Rev 02/2025) is STRICTER from 14 days to 2 months: contraindicates intracranial/intraspinal trauma within 2 months.',
  ),
  ContraindicationItem(
    id: 'neurosurgery_14d_3mo',
    shortTitle: 'Neurosurgery (14 days to 3 months)',
    detail:
        'For AIS with intracranial or spinal surgery between 14 days and 3 months, IV thrombolysis may be considered individually in consultation with neurosurgery.',
    group: 'Recent CNS Trauma / Surgery',
    tier: ContraindicationTier.tier2Relative,
    evidence: EvidenceTag(
      section: '2026 Table 8 (Tier 2 · e366)',
      cor: 'Relative Contraindication',
      loe: 'Table 8',
    ),
    fdaLabelNote:
        'FDA TNKase Sec 4 (Rev 02/2025) is STRICTER from 14 days to 2 months: contraindicates intracranial/intraspinal surgery within 2 months.',
  ),
];

/// ============================================================================
/// TIER 1 (9 ITEMS): BENEFITS GENERALLY GREATER THAN RISKS OF BLEEDING
/// Source: 2026 AHA/ASA Table 8 (Light Teal), Stroke 2026;57:e364 (PDF p. 49).
/// ============================================================================
const List<ContraindicationItem> kIvtBenefitGreaterThanRisk = [
  ContraindicationItem(
    id: 'extracranial_cervical_dissection',
    shortTitle: 'Extracranial cervical dissections (≤4.5 h)',
    detail:
        'IV thrombolysis in AIS known or suspected to be associated with extracranial cervical arterial dissection is reasonably safe within 4.5 h and probably recommended.',
    group: 'Benefit > Risk',
    tier: ContraindicationTier.tier1BenefitOverRisk,
    evidence: EvidenceTag(
      section: '2026 Table 8 (Tier 1 · e364)',
      cor: 'Benefit > Risk',
      loe: 'Table 8',
    ),
  ),
  ContraindicationItem(
    id: 'extra_axial_neoplasm',
    shortTitle: 'Extra-axial intracranial neoplasms',
    detail:
        'The risk of harm of IV thrombolysis with extra-axial intracranial neoplasm (e.g., meningioma) is likely low; benefit likely outweighs risk and IVT should be considered.',
    group: 'Benefit > Risk',
    tier: ContraindicationTier.tier1BenefitOverRisk,
    evidence: EvidenceTag(
      section: '2026 Table 8 (Tier 1 · e364)',
      cor: 'Benefit > Risk',
      loe: 'Table 8',
    ),
    fdaLabelNote:
        'FDA TNKase Sec 4 (Rev 02/2025): Blanket Contraindication for intracranial neoplasm without exempting extra-axial tumors (stricter than 2026 AHA).',
  ),
  ContraindicationItem(
    id: 'angiographic_procedural_stroke',
    shortTitle: 'Angiographic procedural stroke',
    detail:
        'IV thrombolysis in AIS during or immediately post-angiography should be considered as benefit likely outweighs risk.',
    group: 'Benefit > Risk',
    tier: ContraindicationTier.tier1BenefitOverRisk,
    evidence: EvidenceTag(
      section: '2026 Table 8 (Tier 1 · e364)',
      cor: 'Benefit > Risk',
      loe: 'Table 8',
    ),
  ),
  ContraindicationItem(
    id: 'unruptured_intracranial_aneurysm',
    shortTitle: 'Unruptured intracranial aneurysm',
    detail:
        'Risk of harm of IV thrombolysis with unruptured intracranial aneurysm is likely low (no <10 mm cutoff in 2026 AHA/ASA); benefit likely outweighs risk and IVT should be considered.',
    group: 'Benefit > Risk',
    tier: ContraindicationTier.tier1BenefitOverRisk,
    evidence: EvidenceTag(
      section: '2026 Table 8 (Tier 1 · e364)',
      cor: 'Benefit > Risk',
      loe: 'Table 8',
    ),
    fdaLabelNote:
        'FDA TNKase Sec 4 (Rev 02/2025): Blanket Contraindication for intracranial aneurysm (stricter than 2026 AHA).',
  ),
  ContraindicationItem(
    id: 'remote_gi_gu_bleeding',
    shortTitle: 'History of GI/GU bleeding (remote/stable)',
    detail:
        'Patients with previous remote, stable history of GI or GU bleeding may be IVT candidates; individualize in conjunction with GI/GU consultation.',
    group: 'Benefit > Risk',
    tier: ContraindicationTier.tier1BenefitOverRisk,
    evidence: EvidenceTag(
      section: '2026 Table 8 (Tier 1 · e364)',
      cor: 'Benefit > Risk',
      loe: 'Table 8',
    ),
  ),
  ContraindicationItem(
    id: 'remote_mi',
    shortTitle: 'History of MI (remote)',
    detail:
        'IV thrombolysis in AIS patients with remote history of myocardial infarction probably has greater benefit than risk.',
    group: 'Benefit > Risk',
    tier: ContraindicationTier.tier1BenefitOverRisk,
    evidence: EvidenceTag(
      section: '2026 Table 8 (Tier 1 · e364)',
      cor: 'Benefit > Risk',
      loe: 'Table 8',
    ),
  ),
  ContraindicationItem(
    id: 'recreational_drug_use',
    shortTitle: 'Recreational drug use',
    detail:
        'IV thrombolysis in AIS patients with known recreational drug use probably has greater benefit than risk in most patients and should be considered.',
    group: 'Benefit > Risk',
    tier: ContraindicationTier.tier1BenefitOverRisk,
    evidence: EvidenceTag(
      section: '2026 Table 8 (Tier 1 · e364)',
      cor: 'Benefit > Risk',
      loe: 'Table 8',
    ),
  ),
  ContraindicationItem(
    id: 'stroke_mimic_uncertainty',
    shortTitle: 'Uncertainty of stroke diagnosis / stroke mimics',
    detail:
        'Unless absolute contraindications exist, risk of harm with IVT in stroke mimics is low (~0.5%); benefit of IV thrombolysis likely outweighs risk.',
    group: 'Benefit > Risk',
    tier: ContraindicationTier.tier1BenefitOverRisk,
    evidence: EvidenceTag(
      section: '2026 Table 8 (Tier 1 · e364)',
      cor: 'Benefit > Risk',
      loe: 'Table 8',
    ),
  ),
  ContraindicationItem(
    id: 'moyamoya',
    shortTitle: 'Moya-Moya disease',
    detail:
        'IV thrombolysis in AIS patients with Moya-Moya disease does not appear to increase ICH risk and likely provides benefit that outweighs risk.',
    group: 'Benefit > Risk',
    tier: ContraindicationTier.tier1BenefitOverRisk,
    evidence: EvidenceTag(
      section: '2026 Table 8 (Tier 1 · e364)',
      cor: 'Benefit > Risk',
      loe: 'Table 8',
    ),
  ),
];

/// ============================================================================
/// ROW A (5 ITEMS): OBJECTIVE LAB & VITAL INSTANT-EXCLUSION CHIPS
/// Unpacks Table 8 Tier 3 severe coagulopathy/thrombocytopenia + Sec 4.3
/// refractory BP >185/110 mmHg into 1-tap high-contrast bedside chips while
/// preserving the exact 37-item Table 8 inventory below.
/// ============================================================================
const List<ContraindicationItem> kObjectiveInstantExclusions = [
  ContraindicationItem(
    id: 'lab_plt_lt_100k',
    chipLabel: 'Platelets < 100k',
    shortTitle: 'Platelets < 100,000/mm³ (2026 AHA Table 8)',
    detail:
        'Platelets <100,000/mm³ substantially increases hemorrhage risk — do not administer IV thrombolysis.',
    group: 'Objective Lab / Vital',
    tier: ContraindicationTier.tier3Absolute,
    evidence: EvidenceTag(
      section: '2026 Table 8 (Tier 3 · e367) · Sec 4.6.1 Rec 10',
      cor: 'Absolute Contraindication',
      loe: 'Table 8',
    ),
  ),
  ContraindicationItem(
    id: 'lab_inr_gt_1_7',
    chipLabel: 'INR > 1.7',
    shortTitle: 'INR > 1.7 (2026 AHA Table 8)',
    detail:
        'INR >1.7 substantially increases hemorrhage risk — do not administer IV thrombolysis (discontinue if already started).',
    group: 'Objective Lab / Vital',
    tier: ContraindicationTier.tier3Absolute,
    evidence: EvidenceTag(
      section: '2026 Table 8 (Tier 3 · e367) · Sec 4.6.1 Rec 10',
      cor: 'Absolute Contraindication',
      loe: 'Table 8',
    ),
  ),
  ContraindicationItem(
    id: 'lab_aptt_gt_40s',
    chipLabel: 'aPTT > 40 s',
    shortTitle: 'aPTT > 40 s (2026 AHA Table 8)',
    detail:
        'Elevated aPTT >40 s substantially increases hemorrhage risk — do not administer IV thrombolysis.',
    group: 'Objective Lab / Vital',
    tier: ContraindicationTier.tier3Absolute,
    evidence: EvidenceTag(
      section: '2026 Table 8 (Tier 3 · e367) · Sec 4.6.1 Rec 10',
      cor: 'Absolute Contraindication',
      loe: 'Table 8',
    ),
  ),
  ContraindicationItem(
    id: 'lab_pt_gt_15s',
    chipLabel: 'PT > 15 s',
    shortTitle: 'PT > 15 s (2026 AHA Table 8)',
    detail:
        'Elevated PT >15 s substantially increases hemorrhage risk — do not administer IV thrombolysis.',
    group: 'Objective Lab / Vital',
    tier: ContraindicationTier.tier3Absolute,
    evidence: EvidenceTag(
      section: '2026 Table 8 (Tier 3 · e367) · Sec 4.6.1 Rec 10',
      cor: 'Absolute Contraindication',
      loe: 'Table 8',
    ),
  ),
  ContraindicationItem(
    id: 'vital_bp_refractory',
    chipLabel: 'BP > 185/110 (Refractory)',
    shortTitle: 'Refractory BP > 185/110 mmHg (2026 AHA Sec 4.3)',
    detail:
        'BP must be lowered and safely maintained <185/110 mmHg before initiating IV thrombolysis (Sec 4.3 Rec 5, COR 1 B-NR). Do not administer IVT if BP remains refractory >185/110 mmHg.',
    group: 'Objective Lab / Vital',
    tier: ContraindicationTier.tier3Absolute,
    evidence: EvidenceTag(
      section: '2026 Sec 4.3 Rec 5 · Table 8',
      cor: 'Absolute Exclusion',
      loe: 'LOE B-NR',
    ),
    fdaLabelNote:
        'TNKase FDA Sec 5.1 (Rev 02/2025) also flags SBP >175 mmHg or DBP >110 mmHg as a bleeding precaution.',
  ),
];

/// ============================================================================
/// ROW B (8 ITEMS): REMAINING TABLE 8 ABSOLUTE CONTRAINDICATIONS
/// Excludes `ich_on_ncct` (handled by the dedicated binary CT Bleed gate) and
/// `coagulopathy_labs` (unpacked into the 4 objective lab chips in Row A).
/// ============================================================================
final List<ContraindicationItem> kRapidFireAbsoluteContraindications =
    List<ContraindicationItem>.unmodifiable(
  kIvtAbsoluteContraindications.where(
    (item) => item.id != 'ich_on_ncct' && item.id != 'coagulopathy_labs',
  ),
);

/// ============================================================================
/// ROW C (5 CHIPS): HIGH-YIELD 2026 RELATIVE EXCLUSIONS QUICK STRIP (AMBER)
/// Synced directly with `CaseDecisionState.hitRelativeContraindications`.
/// Does NOT auto-short-circuit IVT.
/// ============================================================================
const List<HighYieldRelativeChipSpec> kHighYieldRelativeChips = [
  HighYieldRelativeChipSpec(
    keyId: 'recent_gi_gu_bleed_21d',
    label: 'GI/GU Bleed ≤ 21d',
    relativeIds: ['recent_gi_gu_bleed_21d'],
  ),
  HighYieldRelativeChipSpec(
    keyId: 'prior_ich',
    label: 'Prior ICH',
    relativeIds: ['prior_ich'],
  ),
  HighYieldRelativeChipSpec(
    keyId: 'prior_ischemic_stroke_3mo',
    label: 'Ischemic Stroke ≤ 3 mo',
    relativeIds: ['prior_ischemic_stroke_3mo'],
  ),
  HighYieldRelativeChipSpec(
    keyId: 'doac_exposure_lt48h',
    label: 'DOAC < 48 h',
    relativeIds: ['doac_exposure_lt48h'],
  ),
  HighYieldRelativeChipSpec(
    keyId: 'tbi_ns_14d_3mo',
    label: 'TBI/Neurosurg 14d–3mo [FDA ≤2mo]',
    relativeIds: ['moderate_severe_tbi_14d_3mo', 'neurosurgery_14d_3mo'],
  ),
];

/// Complete 37-item 2026 AHA/ASA Table 8 list (10 Absolute + 18 Relative + 9 Benefit > Risk).
const List<ContraindicationItem> kAllIvtTable8Items = [
  ...kIvtAbsoluteContraindications,
  ...kIvtRelativeContraindications,
  ...kIvtBenefitGreaterThanRisk,
];

ContraindicationItem? findContraindicationById(String id) {
  final resolvedId =
      id == 'severe_coagulopathy' ? 'coagulopathy_labs' : id;
  for (final item in kAllIvtTable8Items) {
    if (item.id == resolvedId) return item;
  }
  for (final item in kObjectiveInstantExclusions) {
    if (item.id == resolvedId) return item;
  }
  return null;
}
