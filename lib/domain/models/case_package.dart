import 'clinical_enums.dart';
import 'case_metrics.dart';
import 'nihss_models.dart';

enum AdvancedImagingResult {
  notDone('Not Performed'),
  ctpFavorable('CTP / PWI Salvageable Penumbra'),
  ctpUnfavorable('CTP / PWI No Salvageable Penumbra'),
  mriDwiFlairMismatch('MRI DWI (<1/3 MCA) + No FLAIR'),
  mriNoMismatch('MRI FLAIR+ (No Mismatch)');

  const AdvancedImagingResult(this.label);
  final String label;

  static AdvancedImagingResult fromStorage(String? value) {
    for (final item in AdvancedImagingResult.values) {
      if (item.name == value) return item;
    }
    return AdvancedImagingResult.notDone;
  }
}

enum VesselOcclusionType {
  pending('CTA / MRA Pending'),
  none('No Target Occlusion'),
  anteriorLvo('Anterior LVO (ICA / M1)'),
  dominantProxM2('Dominant Prox M2 (≥50% MCA)'),
  nondominantOrDistalMevo('Nondominant M2 / Distal MeVO'),
  basilarPosterior('Basilar Artery (Posterior)');

  const VesselOcclusionType(this.label);
  final String label;

  bool get isEvtTargetVessel =>
      this == VesselOcclusionType.anteriorLvo ||
      this == VesselOcclusionType.dominantProxM2 ||
      this == VesselOcclusionType.basilarPosterior;

  static VesselOcclusionType fromStorage(String? value) {
    if (value == 'mevo') return VesselOcclusionType.nondominantOrDistalMevo;
    for (final item in VesselOcclusionType.values) {
      if (item.name == value) return item;
    }
    return VesselOcclusionType.pending;
  }
}

enum AspectsBand {
  unknown('ASPECTS Pending'),
  high6To10('ASPECTS 6 – 10'),
  largeCore3To5('Large Core (ASPECTS 3 – 5)'),
  veryLarge0To2('Very Large Core (ASPECTS 0 – 2)');

  const AspectsBand(this.label);
  final String label;

  static AspectsBand fromScore(int score) {
    if (score >= 6) return AspectsBand.high6To10;
    if (score >= 3) return AspectsBand.largeCore3To5;
    return AspectsBand.veryLarge0To2;
  }

  static AspectsBand fromStorage(String? value) {
    for (final item in AspectsBand.values) {
      if (item.name == value) return item;
    }
    return AspectsBand.unknown;
  }
}

/// Canonical bilateral multi-vessel CTA/MRA occlusion catalog supporting
/// simultaneous bilateral and multi-territory clots.
class CtaVesselCatalog {
  static const List<String> canonicalOrder = [
    'R_ICA',
    'L_ICA',
    'R_M1',
    'L_M1',
    'R_M2',
    'L_M2',
    'R_M3',
    'L_M3',
    'R_ACA',
    'L_ACA',
    'BASILAR',
    'R_VERT',
    'L_VERT',
    'R_P1',
    'L_P1',
    'R_P2',
    'L_P2',
  ];

  static const Set<String> anteriorLvoKeys = {
    'R_ICA',
    'L_ICA',
    'R_M1',
    'L_M1',
  };

  static const Set<String> m2Keys = {'R_M2', 'L_M2'};

  static const Set<String> distalMevoKeys = {
    'R_M3',
    'L_M3',
    'R_ACA',
    'L_ACA',
    'R_P1',
    'L_P1',
    'R_P2',
    'L_P2',
  };

  static const Set<String> vertebralKeys = {'R_VERT', 'L_VERT'};

  static const String basilarKey = 'BASILAR';

  static String displayLabel(String key) => switch (key) {
        'R_ICA' => 'R ICA',
        'L_ICA' => 'L ICA',
        'R_M1' => 'R M1',
        'L_M1' => 'L M1',
        'R_M2' => 'R M2',
        'L_M2' => 'L M2',
        'R_M3' => 'R M3',
        'L_M3' => 'L M3',
        'R_ACA' => 'R ACA',
        'L_ACA' => 'L ACA',
        'BASILAR' => 'Basilar',
        'R_VERT' => 'R Vert',
        'L_VERT' => 'L Vert',
        'R_P1' => 'R P1',
        'L_P1' => 'L P1',
        'R_P2' => 'R P2',
        'L_P2' => 'L P2',
        _ => key,
      };

  static List<String> orderedKeys(Set<String> keys) {
    final result = <String>[];
    for (final k in canonicalOrder) {
      if (keys.contains(k)) result.add(k);
    }
    for (final k in keys) {
      if (!canonicalOrder.contains(k)) result.add(k);
    }
    return result;
  }

  /// Returns true when [key] is an established EVT target vessel.
  /// M2 requires explicit `m2IsDominant == true` (never silently defaults to true).
  static bool isEvtTargetKey(String key, {bool? m2IsDominant}) {
    if (anteriorLvoKeys.contains(key)) return true;
    if (key == basilarKey) return true;
    if (m2IsDominant == true && m2Keys.contains(key)) return true;
    return false;
  }

  /// Derives the backward-compatible primary [VesselOcclusionType] from a
  /// multi-vessel [occlusions] set. When only M2 is selected and [m2IsDominant]
  /// is null (unconfirmed), returns [VesselOcclusionType.pending] rather than
  /// assuming dominant proximal M2.
  static VesselOcclusionType primaryVesselType(
    Set<String> occlusions, {
    bool? m2IsDominant,
    VesselOcclusionType fallback = VesselOcclusionType.pending,
  }) {
    if (occlusions.isEmpty) return fallback;
    if (occlusions.any(anteriorLvoKeys.contains)) {
      return VesselOcclusionType.anteriorLvo;
    }
    if (occlusions.contains(basilarKey)) {
      return VesselOcclusionType.basilarPosterior;
    }
    if (occlusions.any(m2Keys.contains)) {
      if (m2IsDominant == true) return VesselOcclusionType.dominantProxM2;
      if (m2IsDominant == false) {
        return VesselOcclusionType.nondominantOrDistalMevo;
      }
      return VesselOcclusionType.pending;
    }
    return VesselOcclusionType.nondominantOrDistalMevo;
  }
}

/// Pre-stroke functional baseline bands matching 2026 AHA/ASA Figure 3 & Sec 4.7.2.
enum PreStrokeMrsBand {
  mrs0To1('mRS 0–1'),
  mrs2('mRS 2'),
  mrs3To4('mRS 3–4'),
  mrsOver4('mRS >4');

  const PreStrokeMrsBand(this.label);
  final String label;

  static PreStrokeMrsBand fromStorage(String? value) {
    for (final item in PreStrokeMrsBand.values) {
      if (item.name == value) return item;
    }
    return PreStrokeMrsBand.mrs0To1;
  }
}

/// Strictly categorical pediatric age bands matching 2026 AHA/ASA Figure 3.
/// Zero DOB or exact age is ever collected or stored.
class PediatricAgeBandIds {
  static const neonateLe28d = 'neonate_le28d';
  static const youngChild28dTo5y = 'young_child_28d_5y';
  static const child6To17y = 'child_6_17y';

  static const List<({String id, String label, String subtitle})> all = [
    (
      id: neonateLe28d,
      label: '≤ 28 d (Neonate)',
      subtitle: 'Excluded from IVT · EVT IDD',
    ),
    (
      id: youngChild28dTo5y,
      label: '28 d – 5 y',
      subtitle: 'IVT 2b (Alteplase) · EVT 2b (0–24h)',
    ),
    (
      id: child6To17y,
      label: '6 – 17 y',
      subtitle: 'IVT 2b (Alteplase) · EVT 2a (0–24h)',
    ),
  ];

  static String? normalizeLegacy(String? value) {
    if (value == null) return null;
    if (value == 'infant_child_lt2') return youngChild28dTo5y;
    if (value == 'child_2_17') return child6To17y;
    return value;
  }
}

/// Acute Peak SBP range observed in spontaneous ICH Stop-Gate (zero free-typing).
/// Drives tailored 2022 AHA/ASA ICH (§5.1) + 2025 AHA/ACC HTN (§5.3.9.1) BP targets.
enum IchPeakSbpRange {
  unknown('Not Selected'),
  under150('< 150'),
  range150To180('150–180'),
  range181To220('181–220'),
  over220('> 220');

  const IchPeakSbpRange(this.label);
  final String label;

  static IchPeakSbpRange fromStorage(String? value) {
    for (final item in IchPeakSbpRange.values) {
      if (item.name == value) return item;
    }
    return IchPeakSbpRange.unknown;
  }
}

class CaseDecisionState {
  const CaseDecisionState({
    this.glucoseChecked = false,
    this.hypoglycemiaMimicExcluded = true,
    this.ncctShowsIch,
    this.ichPeakSbpRange = IchPeakSbpRange.unknown,
    this.disablingDeficit,
    this.selectedLandmarks = const {},
    this.hitAbsoluteContraindications = const {},
    this.hitRelativeContraindications = const {},
    this.contraindicationsCleared = false,
    this.advancedImaging = AdvancedImagingResult.notDone,
    this.vesselOcclusion = VesselOcclusionType.pending,
    this.ctaOcclusions = const {},
    bool? m2IsDominant,
    this.aspectsBand = AspectsBand.unknown,
    this.hasAspectsLoss = false,
    this.aspectsSide = 'left',
    this.aspectsScore = 10,
    this.aspectsRegions = const {},
    this.onAnticoagulant,
    this.anticoagAgent,
    this.anticoagLastDose,
    this.labInr,
    this.labAptt,
    this.preStrokeMrs = PreStrokeMrsBand.mrs0To1,
    this.preStrokeIndependent,
    this.largeCoreEligibleProfile,
    this.pcAspectsGe6,
    this.evtAvailable = true,
    this.pediatricAgeBand,
    this.pediatricSickleCellAlert = false,
    this.pediatricSalvageableTissue,
    this.isHighRiskTiaAbcd2Ge4,
    this.atheroOver50Percent,
    this.lkn24To72Hours,
    this.cyp2c19LofCarrier,
  }) : m2Dominance = m2IsDominant;

  final bool glucoseChecked;
  final bool hypoglycemiaMimicExcluded;
  final bool? ncctShowsIch;
  final IchPeakSbpRange ichPeakSbpRange;
  final bool? disablingDeficit;
  final Set<ClinicalLandmark> selectedLandmarks;

  /// Tier 3 Absolute Contraindication & Objective Lab/Vital Instant-Exclusion IDs
  /// (e.g., `lab_plt_lt_100k`, `lab_inr_gt_1_7`, `lab_aptt_gt_40s`, `lab_pt_gt_15s`,
  /// `vital_bp_refractory`, Table 8 Tier 3 IDs, or legacy `severe_coagulopathy`).
  /// Any hit immediately short-circuits IVT while preserving EVT evaluation.
  final Set<String> hitAbsoluteContraindications;

  /// Optional Tier 2 Relative Contraindication IDs flagged for individualized review.
  final Set<String> hitRelativeContraindications;
  final bool contraindicationsCleared;

  final AdvancedImagingResult advancedImaging;
  final VesselOcclusionType vesselOcclusion;

  /// Bilateral multi-vessel CTA/MRA occlusions (e.g., 'R_ICA', 'L_M1', 'BASILAR', 'L_P1').
  /// Empty set preserves 100% backward compatibility with [vesselOcclusion].
  final Set<String> ctaOcclusions;

  /// Explicit tri-state M2 dominance selection when `R_M2` or `L_M2` is chosen:
  /// `true` = Dominant proximal M2 (≥50% MCA territory; COR 2a),
  /// `false` = Nondominant/codominant M2 (COR 3: No Benefit A),
  /// `null` = Unconfirmed (requires explicit clinician confirmation; never
  /// silently assumed dominant).
  final bool? m2Dominance;

  /// Backward-compatible non-nullable accessor (safe neutral `false` when
  /// [m2Dominance] is unset).
  bool get m2IsDominant => m2Dominance == true;

  final AspectsBand aspectsBand;

  /// Explicit NCCT ASPECTS loss toggle + hemisphere + 0-10 score + 10-region map.
  final bool hasAspectsLoss;
  final String aspectsSide; // 'left' | 'right'
  final int aspectsScore; // 0..10
  final Set<String> aspectsRegions; // 'C','L','IC','I','M1'..'M6'

  /// Anticoagulation context gate (strictly non-PHI lab/medication flags).
  final bool? onAnticoagulant;
  final String? anticoagAgent; // 'warfarin' | 'doac' | 'heparin_lmwh' | 'other'
  final String? anticoagLastDose; // 'lt_48h' | 'gte_48h' | 'unknown'
  final double? labInr;
  final double? labAptt;

  final PreStrokeMrsBand preStrokeMrs;
  final bool? preStrokeIndependent;

  /// Required by 2026 Recs 4.7.2.3 (6-24h ASPECTS 3-5) & 4.7.2.4 (0-6h ASPECTS 0-2):
  /// Patient is age < 80 years AND has no significant mass effect on imaging.
  final bool? largeCoreEligibleProfile;

  /// Required by 2026 Recs 4.7.3.1-2 for Basilar Artery Occlusion:
  /// 10-point PC-ASPECTS >= 6 (mild ischemic damage).
  final bool? pcAspectsGe6;

  /// Whether timely EVT is available (default true). When false for 4.5-24h LVO,
  /// surfaces 2026 Sec 4.6.3 Rec 3 (TRACE-III) extended IVT (COR 2b, LOE B-R).
  final bool evtAvailable;

  /// Pediatric-only categorical age band matching Figure 3 (zero DOB/exact age):
  /// 'neonate_le28d', 'young_child_28d_5y', or 'child_6_17y'.
  final String? pediatricAgeBand;
  final bool pediatricSickleCellAlert;

  /// Pediatric EVT tissue-selection check (Recs 4.7.5.2 & 4.7.5.3).
  final bool? pediatricSalvageableTissue;

  /// 2026 AHA/ASA Figure 4 (p. e379) Antiplatelet Flowchart branch selections:
  /// High-risk TIA (ABCD2 >= 4) alternative to NIHSS <= 3 / <= 5.
  final bool? isHighRiskTiaAbcd2Ge4;

  /// Presumed symptomatic intracranial/extracranial atherosclerosis (>50% stenosis).
  final bool? atheroOver50Percent;

  /// Whether LKN >= 24h falls within the 24–72 hr INSPIRES DAPT window.
  final bool? lkn24To72Hours;

  /// Optional CYP2C19 loss-of-function allele testing (CHANCE 2):
  /// null = not tested, false = non-carrier, true = LoF allele carrier.
  final bool? cyp2c19LofCarrier;

  /// Tier 3 absolute exclusions automatically derived from numeric lab inputs.
  Set<String> get autoWiredAbsoluteContraindications => {
        if (labInr != null && labInr! > 1.7) 'lab_inr_gt_1_7',
        if (labAptt != null && labAptt! > 40.0) 'lab_aptt_gt_40s',
      };

  /// Tier 2 relative exclusions automatically derived from anticoagulation gate.
  Set<String> get autoWiredRelativeContraindications => {
        if (onAnticoagulant == true &&
            anticoagAgent == 'doac' &&
            anticoagLastDose == 'lt_48h')
          'doac_exposure_lt48h',
      };

  bool get hasAutoWiredAbsoluteContraindication =>
      autoWiredAbsoluteContraindications.isNotEmpty;

  /// Human-readable reasons why auto-wired lab overrides still block IVT.
  List<String> get autoWiredExclusionBlockReasons => [
        if (labInr != null && labInr! > 1.7)
          'INR ${labInr!.toStringAsFixed(1)} (> 1.7) entered in Anticoagulation Gate',
        if (labAptt != null && labAptt! > 40.0)
          'aPTT ${labAptt!.toStringAsFixed(1)} s (> 40 s) entered in Anticoagulation Gate',
      ];

  /// Effective Tier 3 absolute exclusions merging manually toggled items with
  /// auto-wired numeric lab thresholds (INR > 1.7, aPTT > 40 s).
  Set<String> get effectiveAbsoluteContraindications => {
        ...hitAbsoluteContraindications,
        ...autoWiredAbsoluteContraindications,
      };

  /// Effective Tier 2 relative exclusions merging manually toggled items with
  /// auto-wired DOAC < 48 h exposure.
  Set<String> get effectiveRelativeContraindications => {
        ...hitRelativeContraindications,
        ...autoWiredRelativeContraindications,
      };

  /// Toggles an absolute exclusion [id], reconciling auto-wired `labInr` /
  /// `labAptt` fields when the clinician deselects those chips so chips are
  /// never trapped in an un-toggleable state.
  CaseDecisionState toggleAbsoluteContraindication(String id) {
    final isCurrentlyActive = effectiveAbsoluteContraindications.contains(id);
    final nextHits = Set<String>.from(hitAbsoluteContraindications);
    if (isCurrentlyActive) {
      nextHits.remove(id);
      return copyWith(
        hitAbsoluteContraindications: nextHits,
        clearLabInr: id == 'lab_inr_gt_1_7' && labInr != null && labInr! > 1.7,
        clearLabAptt:
            id == 'lab_aptt_gt_40s' && labAptt != null && labAptt! > 40.0,
      );
    }
    nextHits.add(id);
    return copyWith(
      hitAbsoluteContraindications: nextHits,
      contraindicationsCleared: false,
    );
  }

  /// Toggles a relative exclusion [id], reconciling auto-wired DOAC < 48 h
  /// timing when deselected so the chip can be turned off cleanly.
  CaseDecisionState toggleRelativeContraindication(String id) {
    final isCurrentlyActive = effectiveRelativeContraindications.contains(id);
    final nextHits = Set<String>.from(hitRelativeContraindications);
    if (isCurrentlyActive) {
      nextHits.remove(id);
      final clearDoacAutoWire = id == 'doac_exposure_lt48h' &&
          autoWiredRelativeContraindications.contains('doac_exposure_lt48h');
      return copyWith(
        hitRelativeContraindications: nextHits,
        anticoagLastDose: clearDoacAutoWire ? 'unknown' : null,
      );
    }
    nextHits.add(id);
    return copyWith(hitRelativeContraindications: nextHits);
  }

  /// Reconciles clearing the exclusion screen for IVT with any auto-wired
  /// elevated `labInr` (> 1.7) or `labAptt` (> 40 s).
  ///
  /// When [clearAutoWiredLabs] is `false` (default — clinically safest so an
  /// elevated lab value is never silently erased), `contraindicationsCleared`
  /// stays `false` if an auto-wired lab override is still present, avoiding a
  /// contradictory cleared + short-circuited state. Pass `clearAutoWiredLabs: true`
  /// only after explicit user confirmation to clear those lab values as well.
  CaseDecisionState clearExclusionsForIvt({bool clearAutoWiredLabs = false}) {
    if (hasAutoWiredAbsoluteContraindication && !clearAutoWiredLabs) {
      return copyWith(
        hitAbsoluteContraindications: const {},
        contraindicationsCleared: false,
      );
    }
    return copyWith(
      hitAbsoluteContraindications: const {},
      clearLabInr: clearAutoWiredLabs && labInr != null && labInr! > 1.7,
      clearLabAptt: clearAutoWiredLabs && labAptt != null && labAptt! > 40.0,
      contraindicationsCleared: true,
    );
  }

  /// Effective ASPECTS band auto-derived from numeric [aspectsScore] whenever
  /// ASPECTS loss is flagged or score < 10; preserves legacy [aspectsBand] otherwise.
  AspectsBand get effectiveAspectsBand {
    if (hasAspectsLoss || aspectsScore < 10) {
      return AspectsBand.fromScore(aspectsScore);
    }
    return aspectsBand;
  }

  /// True ONLY for anterior circulation LVO (ICA / M1) — required by
  /// 2026 AHA/ASA Figure 3 Pediatric EVT (`LVO* = Anterior circulation LVO`).
  bool get hasAnteriorLvoOcclusion {
    if (ctaOcclusions.isNotEmpty) {
      return ctaOcclusions.any(CtaVesselCatalog.anteriorLvoKeys.contains);
    }
    return vesselOcclusion == VesselOcclusionType.anteriorLvo;
  }

  /// True for anterior circulation LVO or dominant proximal M2 (ICA / M1 / M2)
  /// — required by 2026 AHA/ASA Sec 4.6.3 Rec 3 (TRACE-III 4.5–24h IVT without EVT).
  /// Explicitly excludes Basilar / posterior circulation occlusions.
  bool get hasAnteriorLvoOrM2Occlusion {
    if (ctaOcclusions.isNotEmpty) {
      return ctaOcclusions.any(CtaVesselCatalog.anteriorLvoKeys.contains) ||
          (m2Dominance == true &&
              ctaOcclusions.any(CtaVesselCatalog.m2Keys.contains));
    }
    return vesselOcclusion == VesselOcclusionType.anteriorLvo ||
        vesselOcclusion == VesselOcclusionType.dominantProxM2;
  }

  /// True if Basilar artery occlusion is selected (multi-vessel or legacy single-select).
  bool get hasBasilarOcclusion {
    if (ctaOcclusions.isNotEmpty) {
      return ctaOcclusions.contains(CtaVesselCatalog.basilarKey);
    }
    return vesselOcclusion == VesselOcclusionType.basilarPosterior;
  }

  /// True if any selected occlusion (multi-vessel or legacy single-select) is an EVT target.
  bool get hasAnyEvtTargetOcclusion {
    if (ctaOcclusions.isNotEmpty) {
      return ctaOcclusions.any(
        (k) => CtaVesselCatalog.isEvtTargetKey(k, m2IsDominant: m2Dominance),
      );
    }
    return vesselOcclusion.isEvtTargetVessel;
  }

  bool get hasAnyAbsoluteContraindication =>
      effectiveAbsoluteContraindications.isNotEmpty || ncctShowsIch == true;

  CaseDecisionState copyWith({
    bool? glucoseChecked,
    bool? hypoglycemiaMimicExcluded,
    bool? ncctShowsIch,
    bool clearNcctShowsIch = false,
    IchPeakSbpRange? ichPeakSbpRange,
    bool? disablingDeficit,
    bool clearDisablingDeficit = false,
    Set<ClinicalLandmark>? selectedLandmarks,
    Set<String>? hitAbsoluteContraindications,
    Set<String>? hitRelativeContraindications,
    bool? contraindicationsCleared,
    AdvancedImagingResult? advancedImaging,
    VesselOcclusionType? vesselOcclusion,
    Set<String>? ctaOcclusions,
    bool? m2IsDominant,
    bool clearM2Dominance = false,
    AspectsBand? aspectsBand,
    bool? hasAspectsLoss,
    String? aspectsSide,
    int? aspectsScore,
    Set<String>? aspectsRegions,
    bool? onAnticoagulant,
    bool clearOnAnticoagulant = false,
    String? anticoagAgent,
    bool clearAnticoagAgent = false,
    String? anticoagLastDose,
    bool clearAnticoagLastDose = false,
    double? labInr,
    bool clearLabInr = false,
    double? labAptt,
    bool clearLabAptt = false,
    PreStrokeMrsBand? preStrokeMrs,
    bool? preStrokeIndependent,
    bool clearPreStrokeIndependent = false,
    bool? largeCoreEligibleProfile,
    bool clearLargeCoreEligibleProfile = false,
    bool? pcAspectsGe6,
    bool clearPcAspectsGe6 = false,
    bool? evtAvailable,
    String? pediatricAgeBand,
    bool clearPediatricAgeBand = false,
    bool? pediatricSickleCellAlert,
    bool? pediatricSalvageableTissue,
    bool clearPediatricSalvageableTissue = false,
    bool? isHighRiskTiaAbcd2Ge4,
    bool clearIsHighRiskTiaAbcd2Ge4 = false,
    bool? atheroOver50Percent,
    bool clearAtheroOver50Percent = false,
    bool? lkn24To72Hours,
    bool clearLkn24To72Hours = false,
    bool? cyp2c19LofCarrier,
    bool clearCyp2c19LofCarrier = false,
  }) {
    return CaseDecisionState(
      glucoseChecked: glucoseChecked ?? this.glucoseChecked,
      hypoglycemiaMimicExcluded:
          hypoglycemiaMimicExcluded ?? this.hypoglycemiaMimicExcluded,
      ncctShowsIch: clearNcctShowsIch ? null : (ncctShowsIch ?? this.ncctShowsIch),
      ichPeakSbpRange: ichPeakSbpRange ?? this.ichPeakSbpRange,
      disablingDeficit:
          clearDisablingDeficit ? null : (disablingDeficit ?? this.disablingDeficit),
      selectedLandmarks: selectedLandmarks ?? this.selectedLandmarks,
      hitAbsoluteContraindications:
          hitAbsoluteContraindications ?? this.hitAbsoluteContraindications,
      hitRelativeContraindications:
          hitRelativeContraindications ?? this.hitRelativeContraindications,
      contraindicationsCleared:
          contraindicationsCleared ?? this.contraindicationsCleared,
      advancedImaging: advancedImaging ?? this.advancedImaging,
      vesselOcclusion: vesselOcclusion ?? this.vesselOcclusion,
      ctaOcclusions: ctaOcclusions ?? this.ctaOcclusions,
      m2IsDominant: clearM2Dominance ? null : (m2IsDominant ?? m2Dominance),
      aspectsBand: aspectsBand ?? this.aspectsBand,
      hasAspectsLoss: hasAspectsLoss ?? this.hasAspectsLoss,
      aspectsSide: aspectsSide ?? this.aspectsSide,
      aspectsScore: (aspectsScore ?? this.aspectsScore).clamp(0, 10),
      aspectsRegions: aspectsRegions ?? this.aspectsRegions,
      onAnticoagulant: clearOnAnticoagulant
          ? null
          : (onAnticoagulant ?? this.onAnticoagulant),
      anticoagAgent: clearAnticoagAgent
          ? null
          : (anticoagAgent ?? this.anticoagAgent),
      anticoagLastDose: clearAnticoagLastDose
          ? null
          : (anticoagLastDose ?? this.anticoagLastDose),
      labInr: clearLabInr ? null : (labInr ?? this.labInr),
      labAptt: clearLabAptt ? null : (labAptt ?? this.labAptt),
      preStrokeMrs: preStrokeMrs ?? this.preStrokeMrs,
      preStrokeIndependent: clearPreStrokeIndependent
          ? null
          : (preStrokeIndependent ?? this.preStrokeIndependent),
      largeCoreEligibleProfile: clearLargeCoreEligibleProfile
          ? null
          : (largeCoreEligibleProfile ?? this.largeCoreEligibleProfile),
      pcAspectsGe6: clearPcAspectsGe6 ? null : (pcAspectsGe6 ?? this.pcAspectsGe6),
      evtAvailable: evtAvailable ?? this.evtAvailable,
      pediatricAgeBand:
          clearPediatricAgeBand ? null : (pediatricAgeBand ?? this.pediatricAgeBand),
      pediatricSickleCellAlert:
          pediatricSickleCellAlert ?? this.pediatricSickleCellAlert,
      pediatricSalvageableTissue: clearPediatricSalvageableTissue
          ? null
          : (pediatricSalvageableTissue ?? this.pediatricSalvageableTissue),
      isHighRiskTiaAbcd2Ge4: clearIsHighRiskTiaAbcd2Ge4
          ? null
          : (isHighRiskTiaAbcd2Ge4 ?? this.isHighRiskTiaAbcd2Ge4),
      atheroOver50Percent: clearAtheroOver50Percent
          ? null
          : (atheroOver50Percent ?? this.atheroOver50Percent),
      lkn24To72Hours:
          clearLkn24To72Hours ? null : (lkn24To72Hours ?? this.lkn24To72Hours),
      cyp2c19LofCarrier: clearCyp2c19LofCarrier
          ? null
          : (cyp2c19LofCarrier ?? this.cyp2c19LofCarrier),
    );
  }

  Map<String, dynamic> toJson() => {
        'glucoseChecked': glucoseChecked,
        'hypoglycemiaMimicExcluded': hypoglycemiaMimicExcluded,
        'ncctShowsIch': ncctShowsIch,
        'ichPeakSbpRange': ichPeakSbpRange.name,
        'disablingDeficit': disablingDeficit,
        'selectedLandmarks': selectedLandmarks.map((e) => e.name).toList(),
        'hitAbsoluteContraindications': hitAbsoluteContraindications.toList(),
        'hitRelativeContraindications': hitRelativeContraindications.toList(),
        'contraindicationsCleared': contraindicationsCleared,
        'advancedImaging': advancedImaging.name,
        'vesselOcclusion': vesselOcclusion.name,
        'ctaOcclusions': ctaOcclusions.toList(),
        'm2IsDominant': m2Dominance,
        'aspectsBand': aspectsBand.name,
        'hasAspectsLoss': hasAspectsLoss,
        'aspectsSide': aspectsSide,
        'aspectsScore': aspectsScore,
        'aspectsRegions': aspectsRegions.toList(),
        'onAnticoagulant': onAnticoagulant,
        'anticoagAgent': anticoagAgent,
        'anticoagLastDose': anticoagLastDose,
        'labInr': labInr,
        'labAptt': labAptt,
        'preStrokeMrs': preStrokeMrs.name,
        'preStrokeIndependent': preStrokeIndependent,
        'largeCoreEligibleProfile': largeCoreEligibleProfile,
        'pcAspectsGe6': pcAspectsGe6,
        'evtAvailable': evtAvailable,
        'pediatricAgeBand': pediatricAgeBand,
        'pediatricSickleCellAlert': pediatricSickleCellAlert,
        'pediatricSalvageableTissue': pediatricSalvageableTissue,
        'isHighRiskTiaAbcd2Ge4': isHighRiskTiaAbcd2Ge4,
        'atheroOver50Percent': atheroOver50Percent,
        'lkn24To72Hours': lkn24To72Hours,
        'cyp2c19LofCarrier': cyp2c19LofCarrier,
      };

  factory CaseDecisionState.fromJson(Map<String, dynamic> json) {
    final landmarks = (json['selectedLandmarks'] as List<dynamic>? ?? [])
        .map((e) => ClinicalLandmark.fromStorage(e.toString()))
        .whereType<ClinicalLandmark>()
        .toSet();
    final hits = (json['hitAbsoluteContraindications'] as List<dynamic>? ?? [])
        .map((e) => e.toString())
        .toSet();
    final relHits = (json['hitRelativeContraindications'] as List<dynamic>? ?? [])
        .map((e) => e.toString())
        .toSet();
    final occlusions = (json['ctaOcclusions'] as List<dynamic>? ?? [])
        .map((e) => e.toString())
        .toSet();
    final regions = (json['aspectsRegions'] as List<dynamic>? ?? [])
        .map((e) => e.toString())
        .toSet();

    final legacyIndependent = json['preStrokeIndependent'] as bool?;
    final rawMrs = json['preStrokeMrs'] as String?;
    final resolvedMrs = rawMrs != null
        ? PreStrokeMrsBand.fromStorage(rawMrs)
        : (legacyIndependent == false
            ? PreStrokeMrsBand.mrs3To4
            : PreStrokeMrsBand.mrs0To1);

    return CaseDecisionState(
      glucoseChecked: json['glucoseChecked'] as bool? ?? false,
      hypoglycemiaMimicExcluded: json['hypoglycemiaMimicExcluded'] as bool? ?? true,
      ncctShowsIch: json['ncctShowsIch'] as bool?,
      ichPeakSbpRange:
          IchPeakSbpRange.fromStorage(json['ichPeakSbpRange'] as String?),
      disablingDeficit: json['disablingDeficit'] as bool?,
      selectedLandmarks: landmarks,
      hitAbsoluteContraindications: hits,
      hitRelativeContraindications: relHits,
      contraindicationsCleared: json['contraindicationsCleared'] as bool? ?? false,
      advancedImaging:
          AdvancedImagingResult.fromStorage(json['advancedImaging'] as String?),
      vesselOcclusion:
          VesselOcclusionType.fromStorage(json['vesselOcclusion'] as String?),
      ctaOcclusions: occlusions,
      m2IsDominant: json['m2IsDominant'] as bool?,
      aspectsBand: AspectsBand.fromStorage(json['aspectsBand'] as String?),
      hasAspectsLoss: json['hasAspectsLoss'] as bool? ?? false,
      aspectsSide: (json['aspectsSide'] as String?) == 'right' ? 'right' : 'left',
      aspectsScore: ((json['aspectsScore'] as num?)?.toInt() ?? 10).clamp(0, 10),
      aspectsRegions: regions,
      onAnticoagulant: json['onAnticoagulant'] as bool?,
      anticoagAgent: json['anticoagAgent'] as String?,
      anticoagLastDose: json['anticoagLastDose'] as String?,
      labInr: (json['labInr'] as num?)?.toDouble(),
      labAptt: (json['labAptt'] as num?)?.toDouble(),
      preStrokeMrs: resolvedMrs,
      preStrokeIndependent: legacyIndependent,
      largeCoreEligibleProfile: json['largeCoreEligibleProfile'] as bool?,
      pcAspectsGe6: json['pcAspectsGe6'] as bool?,
      evtAvailable: json['evtAvailable'] as bool? ?? true,
      pediatricAgeBand:
          PediatricAgeBandIds.normalizeLegacy(json['pediatricAgeBand'] as String?),
      pediatricSickleCellAlert: json['pediatricSickleCellAlert'] as bool? ?? false,
      pediatricSalvageableTissue: json['pediatricSalvageableTissue'] as bool?,
      isHighRiskTiaAbcd2Ge4: json['isHighRiskTiaAbcd2Ge4'] as bool?,
      atheroOver50Percent: json['atheroOver50Percent'] as bool?,
      lkn24To72Hours: json['lkn24To72Hours'] as bool?,
      cyp2c19LofCarrier: json['cyp2c19LofCarrier'] as bool?,
    );
  }
}

/// Strictly zero-PHI local Case Package bundling serial NIHSS, rapid timing metrics,
/// and 2026 AHA/ASA decision tree progress.
class CasePackage {
  const CasePackage({
    required this.id,
    required this.caseNumber,
    required this.pathwayMode,
    required this.createdAt,
    required this.updatedAt,
    this.isPinned = false,
    this.isArchived = false,
    this.metrics = const CaseMetrics(),
    this.nihssHistory = const [],
    this.decisionState = const CaseDecisionState(),
  });

  final String id;
  final int caseNumber;
  final PathwayMode pathwayMode;
  final DateTime createdAt;
  final DateTime updatedAt;
  final bool isPinned;
  final bool isArchived;
  final CaseMetrics metrics;
  final List<NihssAssessment> nihssHistory;
  final CaseDecisionState decisionState;

  String get displayTitle => 'Case #$caseNumber';

  NihssAssessment? get baselineNihss =>
      nihssHistory.isEmpty ? null : nihssHistory.first;

  NihssAssessment? get latestNihss =>
      nihssHistory.isEmpty ? null : nihssHistory.last;

  int? get latestNihssDelta {
    if (nihssHistory.length < 2) return null;
    return nihssHistory.last.totalScore - nihssHistory.first.totalScore;
  }

  CasePackage copyWith({
    String? id,
    int? caseNumber,
    PathwayMode? pathwayMode,
    DateTime? createdAt,
    DateTime? updatedAt,
    bool? isPinned,
    bool? isArchived,
    CaseMetrics? metrics,
    List<NihssAssessment>? nihssHistory,
    CaseDecisionState? decisionState,
  }) {
    return CasePackage(
      id: id ?? this.id,
      caseNumber: caseNumber ?? this.caseNumber,
      pathwayMode: pathwayMode ?? this.pathwayMode,
      createdAt: createdAt ?? this.createdAt,
      updatedAt: updatedAt ?? this.updatedAt,
      isPinned: isPinned ?? this.isPinned,
      isArchived: isArchived ?? this.isArchived,
      metrics: metrics ?? this.metrics,
      nihssHistory: nihssHistory ?? this.nihssHistory,
      decisionState: decisionState ?? this.decisionState,
    );
  }
}
