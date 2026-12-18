import 'package:flutter_test/flutter_test.dart';
import 'package:stwoke/core/speech/bedside_tts_service.dart';
import 'package:stwoke/domain/models/case_package.dart';
import 'package:stwoke/domain/models/clinical_enums.dart';
import 'package:stwoke/domain/models/nihss_models.dart';
import 'package:stwoke/features/decision_tree/aspects_map_widget.dart';
import 'package:stwoke/features/nihss/nihss_summary.dart';
import 'package:stwoke/guidelines/aha_2026/guideline_metadata.dart';
import 'package:stwoke/guidelines/aha_2026/ivt_contraindications.dart';
import 'package:stwoke/guidelines/engine/stroke_decision_engine.dart';

void main() {
  const engine = StrokeDecisionEngine();

  group('2026 AHA/ASA Table 8 — Exact 37-Item 3-Tier Inventory & FDA Divergences', () {
    test('Contains exactly 10 Absolute, 18 Relative, 9 Benefit > Risk (37 unique items)', () {
      expect(kIvtAbsoluteContraindications.length, 10);
      expect(kIvtRelativeContraindications.length, 18);
      expect(kIvtBenefitGreaterThanRisk.length, 9);
      expect(kAllIvtTable8Items.length, 37);

      final uniqueIds = kAllIvtTable8Items.map((e) => e.id).toSet();
      expect(uniqueIds.length, 37);

      expect(
        kIvtAbsoluteContraindications.every(
          (e) => e.tier == ContraindicationTier.tier3Absolute,
        ),
        isTrue,
      );
      expect(
        kIvtRelativeContraindications.every(
          (e) => e.tier == ContraindicationTier.tier2Relative,
        ),
        isTrue,
      );
      expect(
        kIvtBenefitGreaterThanRisk.every(
          (e) => e.tier == ContraindicationTier.tier1BenefitOverRisk,
        ),
        isTrue,
      );
    });

    test('Verifies critical 2026 Table 8 reclassifications and TNK FDA 02/2025 divergences', () {
      // Tier 3 Absolute: ARIA, <14d TBI/neurosurgery, 3mo acute SCI, coag labs
      final aria = findContraindicationById('aria_amyloid_immunotherapy');
      expect(aria, isNotNull);
      expect(aria!.tier, ContraindicationTier.tier3Absolute);

      final tbiLt14 = findContraindicationById('severe_tbi_lt14d');
      expect(tbiLt14!.tier, ContraindicationTier.tier3Absolute);
      expect(tbiLt14.fdaLabelNote, contains('2 months'));

      final nsLt14 = findContraindicationById('neurosurgery_lt14d');
      expect(nsLt14!.tier, ContraindicationTier.tier3Absolute);
      expect(nsLt14.fdaLabelNote, contains('2 months'));

      final sci3mo = findContraindicationById('acute_spinal_cord_injury_3mo');
      expect(sci3mo!.tier, ContraindicationTier.tier3Absolute);
      expect(sci3mo.detail, contains('3 months'));

      final coag = findContraindicationById('coagulopathy_labs');
      expect(coag!.tier, ContraindicationTier.tier3Absolute);
      expect(coag.detail, contains('100,000'));
      expect(coag.detail, contains('INR >1.7'));
      expect(coag.detail, contains('aPTT >40s'));
      expect(coag.detail, contains('PT >15s'));

      // Tier 2 Relative: DOAC <48h, prior stroke <=3mo, prior ICH, GI/GU <=21d, 14d-3mo TBI/NS
      for (final id in [
        'doac_exposure_lt48h',
        'prior_ischemic_stroke_3mo',
        'prior_ich',
        'recent_gi_gu_bleed_21d',
        'major_non_cns_surgery_10d',
        'major_non_cns_trauma_14d',
        'moderate_severe_tbi_14d_3mo',
        'neurosurgery_14d_3mo',
        'intracranial_vascular_malformations',
        'dural_puncture_7d',
        'arterial_puncture_7d',
      ]) {
        final item = findContraindicationById(id);
        expect(item, isNotNull, reason: 'Missing Tier 2 item: $id');
        expect(item!.tier, ContraindicationTier.tier2Relative);
      }
      expect(
        findContraindicationById('moderate_severe_tbi_14d_3mo')!.fdaLabelNote,
        contains('14 days to 2 months'),
      );
      expect(
        findContraindicationById('neurosurgery_14d_3mo')!.fdaLabelNote,
        contains('14 days to 2 months'),
      );
      expect(
        findContraindicationById('intracranial_vascular_malformations')!.fdaLabelNote,
        contains('Blanket Contraindication'),
      );

      // Tier 1 Benefit > Risk: unruptured aneurysm (no <10 mm cutoff) & extra-axial neoplasm
      final aneurysm = findContraindicationById('unruptured_intracranial_aneurysm');
      expect(aneurysm!.tier, ContraindicationTier.tier1BenefitOverRisk);
      expect(aneurysm.detail, contains('no <10 mm cutoff'));
      expect(aneurysm.fdaLabelNote, contains('Blanket Contraindication'));

      final extraAxial = findContraindicationById('extra_axial_neoplasm');
      expect(extraAxial!.tier, ContraindicationTier.tier1BenefitOverRisk);
      expect(extraAxial.fdaLabelNote, contains('Blanket Contraindication'));
    });
  });

  group('StrokeDecisionEngine — Adult 2026 AHA/ASA IVT, DAPT & BP Pathways', () {
    test('Unified 0-4.5h IVT (COR 1 A) surfaces TNK/Alteplase parity, FDA 0-3h note & Sec 4.3 BP', () {
      final eval = engine.evaluate(
        pathwayMode: PathwayMode.adult,
        latestNihss: 12,
        window: LkwWindowCategory.under4_5h,
        state: const CaseDecisionState(
          glucoseChecked: true,
          ncctShowsIch: false,
          contraindicationsCleared: true,
        ),
      );

      expect(eval.metadata.auditStatus, AuditStatus.clinicallyVerified);
      expect(eval.requiresDisablingGate, isFalse);
      expect(eval.ivtStatus, IvtDecisionStatus.eligibleAcuteWindow);
      expect(eval.ivtEvidence.cor, 'COR 1');
      expect(eval.ivtEvidence.loe, 'LOE A');
      expect(eval.ivtDetail, contains('Tenecteplase 0.25 mg/kg'));
      expect(eval.ivtDetail, contains('Alteplase 0.9 mg/kg'));
      expect(eval.ivtDetail, contains('0.4 mg/kg'));
      expect(eval.ivtEvidence.fdaLabelNote, contains('0–3h'));
      expect(eval.ivtEvidence.fdaLabelNote, contains('175/110'));
      expect(eval.ivtEvidence.fdaLabelNote, contains('0.9% NaCl'));

      final bpCard = eval.nextSteps.firstWhere((c) => c.title.contains('Pre- & Post-IVT'));
      expect(bpCard.detail, contains('<185/110'));
      expect(bpCard.detail, contains('<180/105'));
      expect(bpCard.detail, contains('COR 3: No Benefit'));
    });

    test('BATHE Minor Stroke (NIHSS 0-5): non-disabling -> COR 3: No Benefit + Table 9 DAPT', () {
      final pending = engine.evaluate(
        pathwayMode: PathwayMode.adult,
        latestNihss: 3,
        window: LkwWindowCategory.under4_5h,
        state: const CaseDecisionState(glucoseChecked: true, ncctShowsIch: false),
      );
      expect(pending.requiresDisablingGate, isTrue);
      expect(pending.ivtStatus, IvtDecisionStatus.pendingInputs);
      expect(pending.ivtDetail, contains('BATHE'));

      final nonDisablingNihss3 = engine.evaluate(
        pathwayMode: PathwayMode.adult,
        latestNihss: 3,
        window: LkwWindowCategory.under4_5h,
        state: const CaseDecisionState(
          glucoseChecked: true,
          ncctShowsIch: false,
          disablingDeficit: false,
        ),
      );
      expect(nonDisablingNihss3.ivtStatus, IvtDecisionStatus.minorNonDisablingNoIvt);
      expect(nonDisablingNihss3.ivtEvidence.cor, 'COR 3: No Benefit');
      expect(nonDisablingNihss3.ivtEvidence.loe, 'LOE B-R');
      final daptCard3 = nonDisablingNihss3.nextSteps.firstWhere((c) => c.title.contains('DAPT'));
      expect(daptCard3.detail, contains('21 days'));
      expect(daptCard3.evidence.cor, 'COR 1');

      final nonDisablingNihss4 = engine.evaluate(
        pathwayMode: PathwayMode.adult,
        latestNihss: 4,
        window: LkwWindowCategory.under4_5h,
        state: const CaseDecisionState(
          glucoseChecked: true,
          ncctShowsIch: false,
          disablingDeficit: false,
        ),
      );
      final daptCard4 = nonDisablingNihss4.nextSteps.firstWhere((c) => c.title.contains('DAPT'));
      expect(daptCard4.detail, contains('INSPIRES'));
      expect(daptCard4.detail, contains('THALES'));
      expect(daptCard4.evidence.cor, 'COR 2a');

      final disablingCleared = engine.evaluate(
        pathwayMode: PathwayMode.adult,
        latestNihss: 4,
        window: LkwWindowCategory.under4_5h,
        state: const CaseDecisionState(
          glucoseChecked: true,
          ncctShowsIch: false,
          disablingDeficit: true,
          contraindicationsCleared: true,
        ),
      );
      expect(disablingCleared.ivtStatus, IvtDecisionStatus.eligibleAcuteWindow);
    });

    test('Tier 3 Absolute short-circuits IVT while preserving EVT; Tier 2 Relative does NOT short-circuit', () {
      final absEval = engine.evaluate(
        pathwayMode: PathwayMode.adult,
        latestNihss: 16,
        window: LkwWindowCategory.under4_5h,
        state: const CaseDecisionState(
          glucoseChecked: true,
          ncctShowsIch: false,
          hitAbsoluteContraindications: {'aria_amyloid_immunotherapy'},
          vesselOcclusion: VesselOcclusionType.anteriorLvo,
          aspectsBand: AspectsBand.high6To10,
        ),
      );
      expect(absEval.isIvtShortCircuited, isTrue);
      expect(absEval.ivtStatus, IvtDecisionStatus.contraindicatedShortCircuit);
      expect(absEval.shortCircuitReasons.first, contains('ARIA'));
      expect(absEval.evtStatus, EvtDecisionStatus.candidateEarlyWindow);

      final relEval = engine.evaluate(
        pathwayMode: PathwayMode.adult,
        latestNihss: 14,
        window: LkwWindowCategory.under4_5h,
        state: const CaseDecisionState(
          glucoseChecked: true,
          ncctShowsIch: false,
          contraindicationsCleared: true,
          hitRelativeContraindications: {'doac_exposure_lt48h', 'prior_ich'},
        ),
      );
      expect(relEval.isIvtShortCircuited, isFalse);
      expect(relEval.ivtStatus, IvtDecisionStatus.eligibleAcuteWindow);
      expect(relEval.relativeCautionTitles.length, 2);
    });

    test('Objective Lab & Vital instant-exclusion IDs short-circuit IVT with exact cutoffs while preserving EVT and legacy severe_coagulopathy compatibility', () {
      expect(kObjectiveInstantExclusions.length, 5);
      expect(kRapidFireAbsoluteContraindications.length, 8);
      expect(kHighYieldRelativeChips.length, 5);

      final expectedCutoffs = <String, String>{
        'lab_plt_lt_100k': 'Platelets < 100,000/mm³ (2026 AHA Table 8)',
        'lab_inr_gt_1_7': 'INR > 1.7 (2026 AHA Table 8)',
        'lab_aptt_gt_40s': 'aPTT > 40 s (2026 AHA Table 8)',
        'lab_pt_gt_15s': 'PT > 15 s (2026 AHA Table 8)',
        'vital_bp_refractory': 'Refractory BP > 185/110 mmHg (2026 AHA Sec 4.3)',
      };

      for (final entry in expectedCutoffs.entries) {
        final eval = engine.evaluate(
          pathwayMode: PathwayMode.adult,
          latestNihss: 15,
          window: LkwWindowCategory.under4_5h,
          state: CaseDecisionState(
            glucoseChecked: true,
            ncctShowsIch: false,
            hitAbsoluteContraindications: {entry.key},
            vesselOcclusion: VesselOcclusionType.anteriorLvo,
            aspectsBand: AspectsBand.high6To10,
          ),
        );
        expect(eval.isIvtShortCircuited, isTrue, reason: entry.key);
        expect(
          eval.ivtStatus,
          IvtDecisionStatus.contraindicatedShortCircuit,
          reason: entry.key,
        );
        expect(eval.shortCircuitReasons, [entry.value]);
        expect(eval.ivtDetail, contains(entry.value));
        expect(eval.evtStatus, EvtDecisionStatus.candidateEarlyWindow);
        if (entry.key == 'vital_bp_refractory') {
          expect(eval.ivtEvidence.section, contains('Sec 4.3'));
          expect(eval.ivtEvidence.fdaLabelNote, contains('SBP >175'));
          expect(eval.ivtEvidence.fdaLabelNote, contains('DBP >110'));
        }
      }

      // Backwards compatibility with legacy 'severe_coagulopathy' ID
      final legacyItem = findContraindicationById('severe_coagulopathy');
      expect(legacyItem, isNotNull);
      expect(legacyItem!.id, 'coagulopathy_labs');
      final legacyEval = engine.evaluate(
        pathwayMode: PathwayMode.adult,
        latestNihss: 12,
        window: LkwWindowCategory.under4_5h,
        state: const CaseDecisionState(
          glucoseChecked: true,
          ncctShowsIch: false,
          hitAbsoluteContraindications: {'severe_coagulopathy'},
          vesselOcclusion: VesselOcclusionType.anteriorLvo,
          aspectsBand: AspectsBand.high6To10,
        ),
      );
      expect(legacyEval.isIvtShortCircuited, isTrue);
      expect(legacyEval.ivtStatus, IvtDecisionStatus.contraindicatedShortCircuit);
      expect(
        legacyEval.shortCircuitReasons,
        ['Severe coagulopathy or thrombocytopenia'],
      );
      expect(legacyEval.evtStatus, EvtDecisionStatus.candidateEarlyWindow);
    });

    test('Table 3 Extended IVT: WAKE-UP (COR 2a), EXTEND 4.5-9h non-EVT (COR 2a), TRACE-III 4.5-24h LVO no-EVT (COR 2b)', () {
      // 1. Wake-up MRI DWI-FLAIR mismatch (COR 2a B-R)
      final wakeUpNeedsImg = engine.evaluate(
        pathwayMode: PathwayMode.adult,
        latestNihss: 10,
        window: LkwWindowCategory.wakeUpUnknown,
        state: const CaseDecisionState(
          glucoseChecked: true,
          ncctShowsIch: false,
          contraindicationsCleared: true,
          advancedImaging: AdvancedImagingResult.notDone,
        ),
      );
      expect(wakeUpNeedsImg.ivtStatus, IvtDecisionStatus.needsAdvancedImaging);

      final wakeUpMismatch = engine.evaluate(
        pathwayMode: PathwayMode.adult,
        latestNihss: 10,
        window: LkwWindowCategory.wakeUpUnknown,
        state: const CaseDecisionState(
          glucoseChecked: true,
          ncctShowsIch: false,
          contraindicationsCleared: true,
          advancedImaging: AdvancedImagingResult.mriDwiFlairMismatch,
        ),
      );
      expect(wakeUpMismatch.ivtStatus, IvtDecisionStatus.eligibleExtendedOrWakeUp);
      expect(wakeUpMismatch.ivtEvidence.cor, 'COR 2a');
      expect(wakeUpMismatch.ivtEvidence.trials, contains('WAKE-UP'));

      // 2. 4.5-9h (6-9h) non-EVT perfusion mismatch -> EXTEND (COR 2a B-R)
      final extendEligible = engine.evaluate(
        pathwayMode: PathwayMode.adult,
        latestNihss: 9,
        window: LkwWindowCategory.h6To9,
        state: const CaseDecisionState(
          glucoseChecked: true,
          ncctShowsIch: false,
          contraindicationsCleared: true,
          vesselOcclusion: VesselOcclusionType.none,
          advancedImaging: AdvancedImagingResult.ctpFavorable,
        ),
      );
      expect(extendEligible.ivtStatus, IvtDecisionStatus.eligibleExtendedOrWakeUp);
      expect(extendEligible.ivtEvidence.cor, 'COR 2a');
      expect(extendEligible.ivtDetail, contains('ratio >1.2'));

      // 3. 9-24h LVO with rapid EVT available -> prioritize direct EVT (TIMELESS)
      final timelessDirectEvt = engine.evaluate(
        pathwayMode: PathwayMode.adult,
        latestNihss: 15,
        window: LkwWindowCategory.h9To24,
        state: const CaseDecisionState(
          glucoseChecked: true,
          ncctShowsIch: false,
          contraindicationsCleared: true,
          vesselOcclusion: VesselOcclusionType.anteriorLvo,
          aspectsBand: AspectsBand.high6To10,
          evtAvailable: true,
          advancedImaging: AdvancedImagingResult.ctpFavorable,
        ),
      );
      expect(timelessDirectEvt.ivtStatus, IvtDecisionStatus.outsideIvtWindow);
      expect(timelessDirectEvt.evtStatus, EvtDecisionStatus.candidateExtendedWindow);

      // 4. 9-24h LVO when EVT unavailable -> TRACE-III COR 2b B-R (mismatch volume >15 mL)
      final traceIii = engine.evaluate(
        pathwayMode: PathwayMode.adult,
        latestNihss: 15,
        window: LkwWindowCategory.h9To24,
        state: const CaseDecisionState(
          glucoseChecked: true,
          ncctShowsIch: false,
          contraindicationsCleared: true,
          vesselOcclusion: VesselOcclusionType.anteriorLvo,
          evtAvailable: false,
          advancedImaging: AdvancedImagingResult.ctpFavorable,
        ),
      );
      expect(traceIii.ivtStatus, IvtDecisionStatus.eligibleExtendedOrWakeUp);
      expect(traceIii.ivtEvidence.cor, 'COR 2b');
      expect(traceIii.ivtEvidence.loe, 'LOE B-R');
      expect(traceIii.ivtDetail, contains('mismatch volume'));
      expect(traceIii.ivtDetail, contains('>15 mL'));
    });

    test('Non-IVT / Non-EVT permissive HTN targets (<220/120 COR 3: No Benefit A)', () {
      final eval = engine.evaluate(
        pathwayMode: PathwayMode.adult,
        latestNihss: 8,
        window: LkwWindowCategory.over24h,
        state: const CaseDecisionState(
          glucoseChecked: true,
          ncctShowsIch: false,
          vesselOcclusion: VesselOcclusionType.none,
        ),
      );
      final bpCard = eval.nextSteps.firstWhere((c) => c.title.contains('Permissive HTN'));
      expect(bpCard.detail, contains('<220/120'));
      expect(bpCard.detail, contains('≥220/120'));
      expect(bpCard.evidence.cor, 'COR 3: No Benefit');
      expect(bpCard.evidence.loe, 'LOE A');
    });
  });

  group('StrokeDecisionEngine — Adult 2026 Figure 3 EVT Decision Matrix & Sec 4.3 Post-EVT BP', () {
    test('0-6h Anterior LVO: ASPECTS 3-5 COR 1 A; ASPECTS 0-2 enforces age <80 & no mass effect (COR 2a)', () {
      final aspects3To5 = engine.evaluate(
        pathwayMode: PathwayMode.adult,
        latestNihss: 19,
        window: LkwWindowCategory.h4_5To6,
        state: const CaseDecisionState(
          ncctShowsIch: false,
          vesselOcclusion: VesselOcclusionType.anteriorLvo,
          aspectsBand: AspectsBand.largeCore3To5,
          preStrokeMrs: PreStrokeMrsBand.mrs0To1,
        ),
      );
      expect(aspects3To5.evtStatus, EvtDecisionStatus.candidateLargeCore);
      expect(aspects3To5.evtEvidence.cor, 'COR 1');
      expect(aspects3To5.evtEvidence.loe, 'LOE A');

      // ASPECTS 0-2 (0-6h) pending until age <80 & no mass effect confirmed
      final aspects0To2Pending = engine.evaluate(
        pathwayMode: PathwayMode.adult,
        latestNihss: 20,
        window: LkwWindowCategory.under4_5h,
        state: const CaseDecisionState(
          ncctShowsIch: false,
          vesselOcclusion: VesselOcclusionType.anteriorLvo,
          aspectsBand: AspectsBand.veryLarge0To2,
          preStrokeMrs: PreStrokeMrsBand.mrs0To1,
        ),
      );
      expect(aspects0To2Pending.evtStatus, EvtDecisionStatus.pendingSelectionCriteria);

      // ASPECTS 0-2 (0-6h) age <80 & no mass effect == true -> COR 2a B-R (LASTE)
      final aspects0To2Met = engine.evaluate(
        pathwayMode: PathwayMode.adult,
        latestNihss: 20,
        window: LkwWindowCategory.under4_5h,
        state: const CaseDecisionState(
          ncctShowsIch: false,
          vesselOcclusion: VesselOcclusionType.anteriorLvo,
          aspectsBand: AspectsBand.veryLarge0To2,
          preStrokeMrs: PreStrokeMrsBand.mrs0To1,
          largeCoreEligibleProfile: true,
        ),
      );
      expect(aspects0To2Met.evtStatus, EvtDecisionStatus.candidateLargeCore);
      expect(aspects0To2Met.evtEvidence.cor, 'COR 2a');
      expect(aspects0To2Met.evtEvidence.loe, 'LOE B-R');
      expect(aspects0To2Met.evtEvidence.trials, contains('LASTE'));

      // ASPECTS 0-2 (0-6h) age >=80 or mass effect -> IDD
      final aspects0To2Excluded = engine.evaluate(
        pathwayMode: PathwayMode.adult,
        latestNihss: 20,
        window: LkwWindowCategory.under4_5h,
        state: const CaseDecisionState(
          ncctShowsIch: false,
          vesselOcclusion: VesselOcclusionType.anteriorLvo,
          aspectsBand: AspectsBand.veryLarge0To2,
          preStrokeMrs: PreStrokeMrsBand.mrs0To1,
          largeCoreEligibleProfile: false,
        ),
      );
      expect(aspects0To2Excluded.evtStatus, EvtDecisionStatus.insufficientDataIdd);
    });

    test('6-24h Anterior LVO: ASPECTS 3-5 enforces age <80 & no mass effect (COR 1 A); ASPECTS 0-2 is IDD', () {
      final late3To5Pending = engine.evaluate(
        pathwayMode: PathwayMode.adult,
        latestNihss: 17,
        window: LkwWindowCategory.h6To9,
        state: const CaseDecisionState(
          ncctShowsIch: false,
          vesselOcclusion: VesselOcclusionType.anteriorLvo,
          aspectsBand: AspectsBand.largeCore3To5,
        ),
      );
      expect(late3To5Pending.evtStatus, EvtDecisionStatus.pendingSelectionCriteria);

      final late3To5Met = engine.evaluate(
        pathwayMode: PathwayMode.adult,
        latestNihss: 17,
        window: LkwWindowCategory.h9To24,
        state: const CaseDecisionState(
          ncctShowsIch: false,
          vesselOcclusion: VesselOcclusionType.anteriorLvo,
          aspectsBand: AspectsBand.largeCore3To5,
          largeCoreEligibleProfile: true,
        ),
      );
      expect(late3To5Met.evtStatus, EvtDecisionStatus.candidateLargeCore);
      expect(late3To5Met.evtEvidence.cor, 'COR 1');
      expect(late3To5Met.evtEvidence.loe, 'LOE A');
      expect(late3To5Met.evtDetail, contains('26 mL'));

      final late0To2 = engine.evaluate(
        pathwayMode: PathwayMode.adult,
        latestNihss: 17,
        window: LkwWindowCategory.h9To24,
        state: const CaseDecisionState(
          ncctShowsIch: false,
          vesselOcclusion: VesselOcclusionType.anteriorLvo,
          aspectsBand: AspectsBand.veryLarge0To2,
          largeCoreEligibleProfile: true,
        ),
      );
      expect(late0To2.evtStatus, EvtDecisionStatus.insufficientDataIdd);
    });

    test('Prestroke disability: 0-6h mRS 2 -> COR 2a, mRS 3-4 -> COR 2b, mRS >4 or 6-24h mRS >=2 -> IDD', () {
      final mrs2 = engine.evaluate(
        pathwayMode: PathwayMode.adult,
        latestNihss: 14,
        window: LkwWindowCategory.under4_5h,
        state: const CaseDecisionState(
          ncctShowsIch: false,
          vesselOcclusion: VesselOcclusionType.anteriorLvo,
          aspectsBand: AspectsBand.high6To10,
          preStrokeMrs: PreStrokeMrsBand.mrs2,
        ),
      );
      expect(mrs2.evtStatus, EvtDecisionStatus.candidateEarlyWindow);
      expect(mrs2.evtEvidence.cor, 'COR 2a');

      final mrs3To4 = engine.evaluate(
        pathwayMode: PathwayMode.adult,
        latestNihss: 14,
        window: LkwWindowCategory.under4_5h,
        state: const CaseDecisionState(
          ncctShowsIch: false,
          vesselOcclusion: VesselOcclusionType.anteriorLvo,
          aspectsBand: AspectsBand.high6To10,
          preStrokeMrs: PreStrokeMrsBand.mrs3To4,
        ),
      );
      expect(mrs3To4.evtStatus, EvtDecisionStatus.candidateEarlyWindow);
      expect(mrs3To4.evtEvidence.cor, 'COR 2b');

      final mrsOver4 = engine.evaluate(
        pathwayMode: PathwayMode.adult,
        latestNihss: 14,
        window: LkwWindowCategory.under4_5h,
        state: const CaseDecisionState(
          ncctShowsIch: false,
          vesselOcclusion: VesselOcclusionType.anteriorLvo,
          aspectsBand: AspectsBand.high6To10,
          preStrokeMrs: PreStrokeMrsBand.mrsOver4,
        ),
      );
      expect(mrsOver4.evtStatus, EvtDecisionStatus.insufficientDataIdd);

      final lateMrs2 = engine.evaluate(
        pathwayMode: PathwayMode.adult,
        latestNihss: 14,
        window: LkwWindowCategory.h6To9,
        state: const CaseDecisionState(
          ncctShowsIch: false,
          vesselOcclusion: VesselOcclusionType.anteriorLvo,
          aspectsBand: AspectsBand.high6To10,
          preStrokeMrs: PreStrokeMrsBand.mrs2,
        ),
      );
      expect(lateMrs2.evtStatus, EvtDecisionStatus.insufficientDataIdd);
    });

    test('Dominant M2 (0-6h COR 2a, >6h IDD) vs Nondominant M2/MeVO (0-24h COR 3: No Benefit A)', () {
      final domM2Early = engine.evaluate(
        pathwayMode: PathwayMode.adult,
        latestNihss: 11,
        window: LkwWindowCategory.under4_5h,
        state: const CaseDecisionState(
          ncctShowsIch: false,
          vesselOcclusion: VesselOcclusionType.dominantProxM2,
          aspectsBand: AspectsBand.high6To10,
        ),
      );
      expect(domM2Early.evtStatus, EvtDecisionStatus.candidateDominantM2);
      expect(domM2Early.evtEvidence.cor, 'COR 2a');
      expect(domM2Early.evtEvidence.loe, 'LOE B-NR');

      final domM2Late = engine.evaluate(
        pathwayMode: PathwayMode.adult,
        latestNihss: 11,
        window: LkwWindowCategory.h6To9,
        state: const CaseDecisionState(
          ncctShowsIch: false,
          vesselOcclusion: VesselOcclusionType.dominantProxM2,
          aspectsBand: AspectsBand.high6To10,
        ),
      );
      expect(domM2Late.evtStatus, EvtDecisionStatus.insufficientDataIdd);

      final nondomMevo = engine.evaluate(
        pathwayMode: PathwayMode.adult,
        latestNihss: 8,
        window: LkwWindowCategory.h9To24,
        state: const CaseDecisionState(
          ncctShowsIch: false,
          vesselOcclusion: VesselOcclusionType.nondominantOrDistalMevo,
        ),
      );
      expect(nondomMevo.evtStatus, EvtDecisionStatus.notRecommendedNoBenefit);
      expect(nondomMevo.evtEvidence.cor, 'COR 3: No Benefit');
      expect(nondomMevo.evtEvidence.loe, 'LOE A');
      expect(nondomMevo.evtEvidence.trials, contains('ESCAPE-MeVO'));
    });

    test('Basilar Artery Occlusion (0-24h, PC-ASPECTS >=6): NIHSS >=10 COR 1 A vs NIHSS 6-9 COR 2b B-R', () {
      final basilarPending = engine.evaluate(
        pathwayMode: PathwayMode.adult,
        latestNihss: 22,
        window: LkwWindowCategory.h9To24,
        state: const CaseDecisionState(
          ncctShowsIch: false,
          vesselOcclusion: VesselOcclusionType.basilarPosterior,
        ),
      );
      expect(basilarPending.evtStatus, EvtDecisionStatus.pendingSelectionCriteria);

      final basilarSevere = engine.evaluate(
        pathwayMode: PathwayMode.adult,
        latestNihss: 22,
        window: LkwWindowCategory.h9To24,
        state: const CaseDecisionState(
          ncctShowsIch: false,
          vesselOcclusion: VesselOcclusionType.basilarPosterior,
          pcAspectsGe6: true,
        ),
      );
      expect(basilarSevere.evtStatus, EvtDecisionStatus.candidateBasilarPosterior);
      expect(basilarSevere.evtEvidence.cor, 'COR 1');
      expect(basilarSevere.evtEvidence.loe, 'LOE A');

      final basilarMod = engine.evaluate(
        pathwayMode: PathwayMode.adult,
        latestNihss: 8,
        window: LkwWindowCategory.h9To24,
        state: const CaseDecisionState(
          ncctShowsIch: false,
          vesselOcclusion: VesselOcclusionType.basilarPosterior,
          pcAspectsGe6: true,
        ),
      );
      expect(basilarMod.evtStatus, EvtDecisionStatus.candidateBasilarPosterior);
      expect(basilarMod.evtEvidence.cor, 'COR 2b');
      expect(basilarMod.evtEvidence.loe, 'LOE B-R');

      final basilarLowPc = engine.evaluate(
        pathwayMode: PathwayMode.adult,
        latestNihss: 22,
        window: LkwWindowCategory.h9To24,
        state: const CaseDecisionState(
          ncctShowsIch: false,
          vesselOcclusion: VesselOcclusionType.basilarPosterior,
          pcAspectsGe6: false,
        ),
      );
      expect(basilarLowPc.evtStatus, EvtDecisionStatus.insufficientDataIdd);
    });

    test('Bridging IVT + EVT (COR 1 A) and Post-EVT BP Harm Warning (SBP <140 COR 3: Harm A)', () {
      final eval = engine.evaluate(
        pathwayMode: PathwayMode.adult,
        latestNihss: 16,
        window: LkwWindowCategory.under4_5h,
        state: const CaseDecisionState(
          glucoseChecked: true,
          ncctShowsIch: false,
          contraindicationsCleared: true,
          vesselOcclusion: VesselOcclusionType.anteriorLvo,
          aspectsBand: AspectsBand.high6To10,
        ),
      );
      expect(eval.isIvtEligible, isTrue);
      expect(eval.isEvtCandidate, isTrue);

      final bridging = eval.nextSteps.firstWhere((c) => c.title.contains('Bridging IVT + EVT'));
      expect(bridging.evidence.cor, 'COR 1');
      expect(bridging.evidence.loe, 'LOE A');

      final evtBp = eval.nextSteps.firstWhere((c) => c.title.contains('Pre- & Post-EVT'));
      expect(evtBp.detail, contains('≤185/110'));
      expect(evtBp.detail, contains('≤180/105'));
      expect(evtBp.detail, contains('<140'));
      expect(evtBp.detail, contains('COR 3: Harm A'));
    });
  });

  group('StrokeDecisionEngine — 2022 AHA/ASA ICH Stop-Gate Bundle', () {
    test('ICH on NCCT halts IVT & EVT and surfaces full 2022 Greenberg ICH bundle', () {
      final eval = engine.evaluate(
        pathwayMode: PathwayMode.adult,
        latestNihss: 18,
        window: LkwWindowCategory.under4_5h,
        state: const CaseDecisionState(ncctShowsIch: true),
      );

      expect(eval.metadata, kIch2022Metadata);
      expect(eval.ivtStatus, IvtDecisionStatus.hemorrhageStop);
      expect(eval.evtStatus, EvtDecisionStatus.hemorrhageStop);
      expect(eval.isIvtShortCircuited, isTrue);

      final allText = [
        ...eval.imagingActions.map((e) => '${e.title} ${e.detail}'),
        ...eval.nextSteps.map((e) => '${e.title} ${e.detail}'),
      ].join(' ');

      expect(allText, contains('140'));
      expect(allText, contains('<130'));
      expect(allText, contains('COR 3: Harm'));
      expect(allText, contains('4-Factor PCC'));
      expect(allText, contains('Idarucizumab'));
      expect(allText, contains('Andexanet'));
      expect(allText, contains('Protamine'));
      expect(allText, contains('platelet transfusion'));
      expect(allText, contains('PATCH'));
      expect(allText, contains('CTA'));
      expect(allText, contains('≥15 mL'));
      expect(allText, contains('EVD'));
      expect(allText, contains('corticosteroids'));
      expect(allText, contains('prophylactic antiseizure'));
      expect(allText.toLowerCase(), isNot(contains('university of utah')));
    });

    test('IchPeakSbpRange persists safely in CaseDecisionState JSON with backward-compatible default', () {
      // Legacy payload omitting ichPeakSbpRange defaults cleanly to unknown
      final legacy = CaseDecisionState.fromJson({'ncctShowsIch': true});
      expect(legacy.ichPeakSbpRange, IchPeakSbpRange.unknown);

      // Invalid/unknown string falls back safely to unknown
      final invalid = CaseDecisionState.fromJson({
        'ncctShowsIch': true,
        'ichPeakSbpRange': 'legacy_invalid_value',
      });
      expect(invalid.ichPeakSbpRange, IchPeakSbpRange.unknown);

      // Round-trip every enum value
      for (final range in IchPeakSbpRange.values) {
        final state = CaseDecisionState(
          ncctShowsIch: true,
          ichPeakSbpRange: range,
        );
        final decoded = CaseDecisionState.fromJson(state.toJson());
        expect(decoded.ichPeakSbpRange, range);
        expect(decoded.ncctShowsIch, isTrue);
      }
    });

    test('evaluateIchPeakBp & adult ICH stop-gate tailor BP targets for all 4 Peak SBP bands + default', () {
      final unknown = engine.evaluateIchPeakBp(IchPeakSbpRange.unknown);
      expect(unknown.headline, contains('Tap Peak Observed SBP'));
      expect(unknown.detail, contains('130 to <140 mm Hg'));
      expect(unknown.detail, contains('COR 2a'));
      expect(unknown.detail, contains('<130 mm Hg'));

      final under150 = engine.evaluateIchPeakBp(IchPeakSbpRange.under150);
      expect(under150.headline, contains('Hold Further Acute BP Lowering'));
      expect(under150.detail, isNot(contains('Already at or below')));
      expect(under150.detail, contains('150–220 mm Hg'));
      expect(under150.detail, contains('<130 mm Hg'));
      expect(under150.detail, contains('COR 3: Harm'));

      final r150To180 = engine.evaluateIchPeakBp(IchPeakSbpRange.range150To180);
      expect(r150To180.headline, contains('130 to <140 mm Hg'));
      expect(r150To180.detail, contains('≤2 h'));
      expect(r150To180.detail, contains('≤1 h'));
      expect(r150To180.detail, contains('≥7 days'));
      expect(r150To180.detail, contains('COR 2a · LOE A'));
      expect(r150To180.detail, contains('nicardipine'));
      expect(r150To180.detail, contains('clevidipine'));
      expect(r150To180.detail, contains('<130 mm Hg'));

      final r181To220 = engine.evaluateIchPeakBp(IchPeakSbpRange.range181To220);
      expect(r181To220.headline, contains('>60 mm Hg/1 h'));
      expect(r181To220.detail, contains('130 to <140 mm Hg'));
      expect(r181To220.detail, contains('~20%'));
      expect(r181To220.detail, contains('arterial line'));
      expect(r181To220.detail, contains('<130 mm Hg'));

      final over220 = engine.evaluateIchPeakBp(IchPeakSbpRange.over220);
      expect(over220.headline, contains('Cautious, Gradual'));
      expect(over220.detail, contains('~20%'));
      expect(over220.detail, contains('~6 h'));
      expect(over220.detail, contains('COR 3: Harm · LOE B-NR'));
      expect(over220.detail, contains('<130 mm Hg'));

      // Verify engine.evaluate integrates the selected Peak SBP into the BP action card
      final eval220 = engine.evaluate(
        pathwayMode: PathwayMode.adult,
        latestNihss: 16,
        window: LkwWindowCategory.under4_5h,
        state: const CaseDecisionState(
          ncctShowsIch: true,
          ichPeakSbpRange: IchPeakSbpRange.over220,
        ),
      );
      expect(eval220.nextSteps.first.title, contains('Peak SBP > 220'));
      expect(eval220.nextSteps.first.detail, contains('COR 3: Harm · LOE B-NR'));
    });
  });

  group('StrokeDecisionEngine — 2026 Pediatric AIS Pathway', () {
    test('Neonate (<=28d) is excluded from IVT and IDD for EVT', () {
      final eval = engine.evaluate(
        pathwayMode: PathwayMode.pediatric,
        latestNihss: 10,
        window: LkwWindowCategory.under4_5h,
        state: const CaseDecisionState(
          ncctShowsIch: false,
          pediatricAgeBand: PediatricAgeBandIds.neonateLe28d,
          vesselOcclusion: VesselOcclusionType.anteriorLvo,
        ),
      );
      expect(eval.ivtStatus, IvtDecisionStatus.outsideIvtWindow);
      expect(eval.evtStatus, EvtDecisionStatus.insufficientDataIdd);
    });

    test('Ages 28d-5y: Alteplase-only IVT (COR 2b), EVT 0-24h + salvageable tissue (COR 2b), MRI/MRA preferred', () {
      final eval = engine.evaluate(
        pathwayMode: PathwayMode.pediatric,
        latestNihss: 10,
        window: LkwWindowCategory.under4_5h,
        state: const CaseDecisionState(
          glucoseChecked: true,
          ncctShowsIch: false,
          contraindicationsCleared: true,
          pediatricAgeBand: PediatricAgeBandIds.youngChild28dTo5y,
          vesselOcclusion: VesselOcclusionType.anteriorLvo,
          pediatricSalvageableTissue: true,
        ),
      );
      expect(eval.imagingActions.first.title, contains('MRI / MRA'));
      expect(eval.imagingActions[1].title, contains('25 min'));
      expect(eval.ivtStatus, IvtDecisionStatus.pediatricSpecialistReview);
      expect(eval.ivtHeadline, contains('Alteplase ONLY'));
      expect(eval.ivtEvidence.cor, 'COR 2b');
      expect(eval.ivtDetail, contains('Tenecteplase (TNK) is NOT recommended'));
      expect(eval.evtStatus, EvtDecisionStatus.pediatricEvtConsult);
      expect(eval.evtEvidence.cor, 'COR 2b');
    });

    test('Ages 6-17y: EVT 0-6h COR 2a, 6-24h requires salvageable tissue COR 2a, >24h IDD', () {
      final early = engine.evaluate(
        pathwayMode: PathwayMode.pediatric,
        latestNihss: 12,
        window: LkwWindowCategory.under4_5h,
        state: const CaseDecisionState(
          ncctShowsIch: false,
          pediatricAgeBand: PediatricAgeBandIds.child6To17y,
          vesselOcclusion: VesselOcclusionType.anteriorLvo,
        ),
      );
      expect(early.evtStatus, EvtDecisionStatus.pediatricEvtConsult);
      expect(early.evtEvidence.cor, 'COR 2a');

      final latePending = engine.evaluate(
        pathwayMode: PathwayMode.pediatric,
        latestNihss: 12,
        window: LkwWindowCategory.h9To24,
        state: const CaseDecisionState(
          ncctShowsIch: false,
          pediatricAgeBand: PediatricAgeBandIds.child6To17y,
          vesselOcclusion: VesselOcclusionType.anteriorLvo,
        ),
      );
      expect(latePending.evtStatus, EvtDecisionStatus.pendingSelectionCriteria);

      final lateConfirmed = engine.evaluate(
        pathwayMode: PathwayMode.pediatric,
        latestNihss: 12,
        window: LkwWindowCategory.h9To24,
        state: const CaseDecisionState(
          ncctShowsIch: false,
          pediatricAgeBand: PediatricAgeBandIds.child6To17y,
          vesselOcclusion: VesselOcclusionType.anteriorLvo,
          pediatricSalvageableTissue: true,
        ),
      );
      expect(lateConfirmed.evtStatus, EvtDecisionStatus.pediatricEvtConsult);
      expect(lateConfirmed.evtEvidence.cor, 'COR 2a');

      final over24 = engine.evaluate(
        pathwayMode: PathwayMode.pediatric,
        latestNihss: 12,
        window: LkwWindowCategory.over24h,
        state: const CaseDecisionState(
          ncctShowsIch: false,
          pediatricAgeBand: PediatricAgeBandIds.child6To17y,
          vesselOcclusion: VesselOcclusionType.anteriorLvo,
        ),
      );
      expect(over24.evtStatus, EvtDecisionStatus.unlikelyBeyond24h);
    });

    test('Pediatric SCD flags explicit 2026 Sec 4.6.5 Knowledge Gap & Urgent Hematology Consult', () {
      final eval = engine.evaluate(
        pathwayMode: PathwayMode.pediatric,
        latestNihss: 11,
        window: LkwWindowCategory.under4_5h,
        state: const CaseDecisionState(
          ncctShowsIch: false,
          pediatricAgeBand: PediatricAgeBandIds.child6To17y,
          pediatricSickleCellAlert: true,
          vesselOcclusion: VesselOcclusionType.anteriorLvo,
        ),
      );
      expect(eval.ivtStatus, IvtDecisionStatus.pediatricSpecialistReview);
      expect(eval.ivtEvidence.cor, 'Knowledge Gap');
      expect(eval.ivtDetail, contains('unknown'));
      expect(eval.nextSteps.first.title, contains('Sickle Cell'));
      expect(eval.nextSteps.first.detail, contains('exchange transfusion'));
    });
  });

  group('March 2025 NINDS NIHSS Models & Stimulus Definitions', () {
    test('Encodes 15 items (max 42), 5 public-domain reading sentences, 7 dysarthria words incl. CATERPILLAR, and original STWOKE + public-domain PNG assets', () {
      expect(kNihssItems.length, 15);
      final maxTotal = kNihssItems.fold<int>(0, (sum, item) => sum + item.maxScore);
      expect(maxTotal, 42);

      expect(kNihss2025ReadingSentences.length, 5);
      expect(kNihss2025DysarthriaWords.length, 7);
      expect(kNihss2025DysarthriaWords, contains('CATERPILLAR'));

      final item9 = kNihssItems.firstWhere((e) => e.code == '9');
      expect(
        item9.bedsideCue,
        'Describe action scene, name objects, and read standard sentences.',
      );

      final item10 = kNihssItems.firstWhere((e) => e.code == '10');
      expect(item10.bedsideCue, contains('CATERPILLAR'));

      expect(kNihssStwokeSceneAsset, 'assets/nihss/scene_stwoke.png');
      expect(kNihssStwokeNamingAsset, 'assets/nihss/naming_stwoke.png');
      expect(kNihss2025SentencesAsset, 'assets/nihss/sentences_2025.png');
      expect(kNihss2025WordsAsset, 'assets/nihss/words_2025.png');
    });

    test('Encodes all 6 bedside languages with verbatim PDF-verified stimuli, RTL metadata, and items 1b-11 bedside prompts', () {
      expect(
        NihssBedsideLanguage.values,
        const [
          NihssBedsideLanguage.en,
          NihssBedsideLanguage.es,
          NihssBedsideLanguage.hi,
          NihssBedsideLanguage.pl,
          NihssBedsideLanguage.no,
          NihssBedsideLanguage.ar,
        ],
      );

      // Locale candidates & RTL flag
      expect(NihssBedsideLanguage.en.ttsLocaleCandidates, ['en-US']);
      expect(NihssBedsideLanguage.es.ttsLocaleCandidates, ['es-US', 'es-MX', 'es-ES', 'es']);
      expect(NihssBedsideLanguage.hi.ttsLocaleCandidates, ['hi-IN', 'hi']);
      expect(NihssBedsideLanguage.pl.ttsLocaleCandidates, ['pl-PL', 'pl']);
      expect(NihssBedsideLanguage.no.ttsLocaleCandidates, ['nb-NO', 'no-NO', 'nb', 'no']);
      expect(NihssBedsideLanguage.ar.ttsLocaleCandidates, ['ar-SA', 'ar-EG', 'ar-001', 'ar']);
      expect(NihssBedsideLanguage.ar.isRtl, isTrue);
      for (final lang in NihssBedsideLanguage.values.where((l) => l != NihssBedsideLanguage.ar)) {
        expect(lang.isRtl, isFalse, reason: '${lang.code} should be LTR');
      }

      // Spanish verbatim Domínguez et al. (Mayo Clin Proc 2006)
      expect(kNihssSpanishSentences, const [
        'Usted sabe cómo',
        'Con los pies sobre la tierra',
        'Llegué del trabajo a mi casa',
        'Cerca de la mesa en el comedor',
        'Anoche lo escucharon hablar en la radio',
      ]);
      expect(kNihssSpanishWords, const [
        'Mamá',
        'Ta te ti',
        'Mitad y mitad',
        'Gracias',
        'Árbol',
        'Futbolista',
      ]);
      expect(NihssBedsideLanguage.es.readingSentences, kNihssSpanishSentences);
      expect(NihssBedsideLanguage.es.dysarthriaWords, kNihssSpanishWords);

      // Hindi verbatim Prasad et al. (Neurol India 2012)
      expect(NihssBedsideLanguage.hi.readingSentences, const [
        'तुम्हारा नाम क्या है ?',
        'मुझे घर जाना है ।',
        'उसने मुझे रात को देखा था ।',
        'मेज पर किताब है ।',
        'जमीन पर क्या रखा है ?',
      ]);
      expect(NihssBedsideLanguage.hi.dysarthriaWords, const [
        'मामा',
        'टमटम',
        'पच्चिस – छब्बिस',
        'नमस्कार',
        'कब्बडी – कब्बडी',
        'अस्पताल',
      ]);

      // Polish verbatim Wiśniewski et al. (PLoS ONE 2021)
      expect(NihssBedsideLanguage.pl.readingSentences, const [
        'WIESZ O TYM',
        'ZIARNKO DO ZIARNKA',
        'WRÓCIŁEM Z PRACY DO DOMU',
        'OBOK STOŁU W JADALNI',
        'SŁYSZELI JAK PRZEMAWIAŁ W RADIU ZESZŁEJ NOCY',
      ]);
      expect(NihssBedsideLanguage.pl.dysarthriaWords, const [
        'MAMA',
        'TIP-TOP',
        'PÓŁ NA PÓŁ',
        'DZIĘKUJĘ',
        'KOPCIUSZEK',
        'PRZECIWDESZCZOWY',
      ]);

      // Norwegian verbatim Kristensen et al. (Sykepleien Forskning 2020)
      expect(NihssBedsideLanguage.no.readingSentences, const [
        'DU VET HVORDAN',
        'JORDNÆR',
        'JEG KOM HJEM FRA JOBB',
        'I NÆRHETEN AV BORDET I SPISESTUEN',
        'DE HØRTE AT HAN SNAKKET PÅ RADIOEN I GÅR KVELD',
      ]);
      expect(NihssBedsideLanguage.no.dysarthriaWords, const [
        'MAMMA',
        'TIPP-TOPP',
        'FEMTI-FEMTI',
        'TUSEN TAKK',
        'STIKKELSBÆR',
        'BASKETBALLSPILLER',
      ]);

      // Arabic (Hussein et al. 2015): empty bundled lists + factual online-only supplementary note
      expect(NihssBedsideLanguage.ar.readingSentences, isEmpty);
      expect(NihssBedsideLanguage.ar.dysarthriaWords, isEmpty);
      expect(NihssBedsideLanguage.ar.unavailableStimuliNote, contains('Hussein et al.'));
      expect(NihssBedsideLanguage.ar.unavailableStimuliNote, contains('Supplementary Material'));

      // Item 1a has no bedside prompts; items 1b-11 have prompts for all 5 non-English languages
      final nonEnglish = NihssBedsideLanguage.values.where((l) => l != NihssBedsideLanguage.en);
      final item1a = kNihssItems.firstWhere((e) => e.code == '1a');
      for (final lang in nonEnglish) {
        expect(item1a.promptsFor(lang), isEmpty, reason: '1a should have no prompts for ${lang.code}');
      }
      for (final item in kNihssItems.where((e) => e.code != '1a')) {
        for (final lang in nonEnglish) {
          expect(
            item.promptsFor(lang),
            isNotEmpty,
            reason: 'Item ${item.code} missing bedside prompt for ${lang.code}',
          );
        }
        // Backwards-compatible spanishPrompts getter matches ES prompts
        expect(item.spanishPrompts, item.promptsFor(NihssBedsideLanguage.es));
      }
    });

    test('NoopBedsideTtsService records both spokenPhrases and spokenCalls for speak and speakSpanish', () async {
      final tts = NoopBedsideTtsService();
      await tts.speakSpanish('Abra y cierre los ojos.');
      await tts.speak('अपनी आँखें खोलिए और बंद कीजिए।', localeCandidates: NihssBedsideLanguage.hi.ttsLocaleCandidates);
      await tts.speak('افتح عينيك وأغلقهما.', localeCandidates: NihssBedsideLanguage.ar.ttsLocaleCandidates);

      expect(tts.spokenPhrases, const [
        'Abra y cierre los ojos.',
        'अपनी आँखें खोलिए और बंद कीजिए।',
        'افتح عينيك وأغلقهما.',
      ]);
      expect(tts.spokenCalls.length, 3);
      expect(tts.spokenCalls[0].locales, const ['es-US', 'es-MX', 'es-ES', 'es']);
      expect(tts.spokenCalls[1].locales, const ['hi-IN', 'hi']);
      expect(tts.spokenCalls[2].locales, const ['ar-SA', 'ar-EG', 'ar-001', 'ar']);

      await tts.stop();
      expect(tts.stopCount, 1);
      await tts.dispose();
      expect(tts.isDisposed, isTrue);
    });
  });

  group('2026 AHA/ASA Figure 4 — Interactive Antiplatelet Flowchart (p. e379)', () {
    test('CaseDecisionState persists Figure 4 fields with backwards-compatible JSON round-trip', () {
      // Legacy JSON without Figure 4 keys deserializes cleanly to null
      final legacy = CaseDecisionState.fromJson(const {
        'glucoseChecked': true,
        'ncctShowsIch': false,
      });
      expect(legacy.isHighRiskTiaAbcd2Ge4, isNull);
      expect(legacy.atheroOver50Percent, isNull);
      expect(legacy.lkn24To72Hours, isNull);
      expect(legacy.cyp2c19LofCarrier, isNull);

      // Populated Figure 4 state round-trips and supports clear* flags
      const state = CaseDecisionState(
        isHighRiskTiaAbcd2Ge4: true,
        atheroOver50Percent: true,
        lkn24To72Hours: false,
        cyp2c19LofCarrier: true,
      );
      final roundTrip = CaseDecisionState.fromJson(state.toJson());
      expect(roundTrip.isHighRiskTiaAbcd2Ge4, isTrue);
      expect(roundTrip.atheroOver50Percent, isTrue);
      expect(roundTrip.lkn24To72Hours, isFalse);
      expect(roundTrip.cyp2c19LofCarrier, isTrue);

      final cleared = roundTrip.copyWith(
        clearIsHighRiskTiaAbcd2Ge4: true,
        clearAtheroOver50Percent: true,
        clearLkn24To72Hours: true,
        clearCyp2c19LofCarrier: true,
      );
      expect(cleared.isHighRiskTiaAbcd2Ge4, isNull);
      expect(cleared.atheroOver50Percent, isNull);
      expect(cleared.lkn24To72Hours, isNull);
      expect(cleared.cyp2c19LofCarrier, isNull);
    });

    test('Path 1: Eligible for revascularization (IVT/EVT) -> Thrombolysis and MT section', () {
      final res = engine.evaluateAntiplateletFlowchart(
        eligibleForRevascularization: true,
        latestNihss: 3,
        window: LkwWindowCategory.under4_5h,
        state: const CaseDecisionState(),
      );
      expect(res.outcome, AntiplateletFlowchartOutcome.revascularizationSection);
      expect(res.therapyCategory, 'Thrombolysis & MT');
      expect(res.headline, contains('Thrombolysis and MT'));
      expect(
        res.activeNodes,
        const [
          AntiplateletFlowchartNode.entry,
          AntiplateletFlowchartNode.eligibleForRevascularization,
          AntiplateletFlowchartNode.revascularizationSection,
        ],
      );
    });

    test('Path 2: Non-revascularized, LKN <24h, NIHSS <=3 / ABCD2 >=4, CYP2C19 not tested or non-carrier -> CHANCE/POINT (COR 1, Rec 4.8.12 21d note) OR THALES (COR 2b)', () {
      final notTested = engine.evaluateAntiplateletFlowchart(
        eligibleForRevascularization: false,
        latestNihss: 2,
        window: LkwWindowCategory.under4_5h,
        state: const CaseDecisionState(cyp2c19LofCarrier: null),
      );
      expect(notTested.outcome, AntiplateletFlowchartOutcome.daptMinorEarlyStandard);
      expect(notTested.therapyCategory, 'DAPT');
      expect(notTested.regimens.length, 2);
      expect(notTested.regimens[0].regimen, contains('Clopidogrel + ASA × 21–90 days'));
      expect(notTested.regimens[0].cor, 'COR 1');
      expect(notTested.regimens[0].trials, contains('CHANCE'));
      expect(notTested.regimens[0].trials, contains('POINT'));
      expect(notTested.regimens[1].regimen, contains('Ticagrelor + ASA × 30 days'));
      expect(notTested.regimens[1].cor, 'COR 2b');
      expect(notTested.regimens[1].trials, 'THALES');
      expect(notTested.rec4812ClarificationNote, contains('Rec 4.8.12'));
      expect(notTested.rec4812ClarificationNote, contains('21 days'));
      expect(
        notTested.isNodeActive(AntiplateletFlowchartNode.cyp2c19AlleleTesting),
        isFalse,
      );

      // Non-carrier (false) via high-risk TIA (ABCD2 >= 4) also lands on CHANCE/POINT/THALES and marks allele testing active
      final nonCarrierTia = engine.evaluateAntiplateletFlowchart(
        eligibleForRevascularization: false,
        latestNihss: null,
        window: LkwWindowCategory.h9To24,
        state: const CaseDecisionState(
          isHighRiskTiaAbcd2Ge4: true,
          cyp2c19LofCarrier: false,
        ),
      );
      expect(
        nonCarrierTia.outcome,
        AntiplateletFlowchartOutcome.daptMinorEarlyStandard,
      );
      expect(
        nonCarrierTia.isNodeActive(AntiplateletFlowchartNode.cyp2c19AlleleTesting),
        isTrue,
      );
    });

    test('Path 3: Non-revascularized, LKN <24h, NIHSS <=3 / ABCD2 >=4, CYP2C19 LoF carrier == true -> Ticagrelor + ASA x 21d (COR 2b, CHANCE 2)', () {
      final res = engine.evaluateAntiplateletFlowchart(
        eligibleForRevascularization: false,
        latestNihss: 3,
        window: LkwWindowCategory.h4_5To6,
        state: const CaseDecisionState(cyp2c19LofCarrier: true),
      );
      expect(res.outcome, AntiplateletFlowchartOutcome.daptMinorEarlyCyp2c19Lof);
      expect(res.therapyCategory, 'DAPT');
      expect(res.regimens.length, 1);
      expect(res.regimens.first.regimen, 'Ticagrelor + ASA × 21 days');
      expect(res.regimens.first.cor, 'COR 2b');
      expect(res.regimens.first.loe, 'LOE B-R');
      expect(res.regimens.first.trials, 'CHANCE 2');
      expect(res.isNodeActive(AntiplateletFlowchartNode.cyp2c19AlleleTesting), isTrue);
      expect(res.isNodeActive(AntiplateletFlowchartNode.daptChance2), isTrue);
    });

    test('Path 4: Non-revascularized, LKN <24h, NIHSS 4-5 -> Clopidogrel + ASA x 21d (COR 2a, INSPIRES) OR Ticagrelor + ASA x 30d (COR 2b, THALES)', () {
      final res = engine.evaluateAntiplateletFlowchart(
        eligibleForRevascularization: false,
        latestNihss: 5,
        window: LkwWindowCategory.h6To9,
        state: const CaseDecisionState(),
      );
      expect(res.outcome, AntiplateletFlowchartOutcome.daptNihss4To5Early);
      expect(res.therapyCategory, 'DAPT');
      expect(res.regimens.length, 2);
      expect(res.regimens[0].regimen, 'Clopidogrel + ASA × 21 days');
      expect(res.regimens[0].cor, 'COR 2a');
      expect(res.regimens[0].trials, 'INSPIRES');
      expect(res.regimens[0].qualifier, contains('presumed athero'));
      expect(res.regimens[1].regimen, 'Ticagrelor + ASA × 30 days');
      expect(res.regimens[1].cor, 'COR 2b');
      expect(res.regimens[1].trials, 'THALES');
      expect(res.isNodeActive(AntiplateletFlowchartNode.nihss4To5), isTrue);
      expect(res.isNodeActive(AntiplateletFlowchartNode.daptInspiresThales), isTrue);
    });

    test('Path 5: Non-revascularized, LKN >=24h, Athero >50% == true, LKN 24-72h + (NIHSS <=5 or ABCD2 >=4) -> Clopidogrel + ASA x 21d (COR 2a, INSPIRES)', () {
      final res = engine.evaluateAntiplateletFlowchart(
        eligibleForRevascularization: false,
        latestNihss: 4,
        window: LkwWindowCategory.over24h,
        state: const CaseDecisionState(
          atheroOver50Percent: true,
          lkn24To72Hours: true,
        ),
      );
      expect(res.outcome, AntiplateletFlowchartOutcome.daptLate24To72hAthero);
      expect(res.therapyCategory, 'DAPT');
      expect(res.regimens.length, 1);
      expect(res.regimens.first.regimen, 'Clopidogrel + ASA × 21 days');
      expect(res.regimens.first.cor, 'COR 2a');
      expect(res.regimens.first.trials, 'INSPIRES');
      expect(res.isNodeActive(AntiplateletFlowchartNode.atheroOver50), isTrue);
      expect(res.isNodeActive(AntiplateletFlowchartNode.lkn24To72AndMinor), isTrue);
      expect(res.isNodeActive(AntiplateletFlowchartNode.daptLateInspires), isTrue);
    });

    test('Path 6: SAPT reached across all 3 Figure 4 SAPT branches (NIHSS >5 <24h, >=24h no athero, >=24h athero outside 24-72h or NIHSS >5)', () {
      // 6a: LKN <24h, NIHSS > 5
      final saptNihssGt5 = engine.evaluateAntiplateletFlowchart(
        eligibleForRevascularization: false,
        latestNihss: 8,
        window: LkwWindowCategory.under4_5h,
        state: const CaseDecisionState(),
      );
      expect(saptNihssGt5.outcome, AntiplateletFlowchartOutcome.sapt);
      expect(saptNihssGt5.therapyCategory, 'SAPT');
      expect(
        saptNihssGt5.isNodeActive(AntiplateletFlowchartNode.saptFromNihssGt5),
        isTrue,
      );

      // 6b: LKN >=24h, Athero (>50%) == false
      final saptNoAthero = engine.evaluateAntiplateletFlowchart(
        eligibleForRevascularization: false,
        latestNihss: 2,
        window: LkwWindowCategory.over24h,
        state: const CaseDecisionState(atheroOver50Percent: false),
      );
      expect(saptNoAthero.outcome, AntiplateletFlowchartOutcome.sapt);
      expect(
        saptNoAthero.isNodeActive(AntiplateletFlowchartNode.saptFromNoAthero),
        isTrue,
      );

      // 6c: LKN >=24h, Athero (>50%) == true, LKN >72h (lkn24To72Hours == false)
      final saptOver72h = engine.evaluateAntiplateletFlowchart(
        eligibleForRevascularization: false,
        latestNihss: 3,
        window: LkwWindowCategory.over24h,
        state: const CaseDecisionState(
          atheroOver50Percent: true,
          lkn24To72Hours: false,
        ),
      );
      expect(saptOver72h.outcome, AntiplateletFlowchartOutcome.sapt);
      expect(
        saptOver72h.isNodeActive(AntiplateletFlowchartNode.saptFromOutside24To72),
        isTrue,
      );

      // 6d: LKN >=24h, Athero (>50%) == true, LKN 24-72h but NIHSS >5
      final saptLateHighNihss = engine.evaluateAntiplateletFlowchart(
        eligibleForRevascularization: false,
        latestNihss: 9,
        window: LkwWindowCategory.over24h,
        state: const CaseDecisionState(
          atheroOver50Percent: true,
          lkn24To72Hours: true,
        ),
      );
      expect(saptLateHighNihss.outcome, AntiplateletFlowchartOutcome.sapt);
      expect(
        saptLateHighNihss.isNodeActive(
          AntiplateletFlowchartNode.saptFromOutside24To72,
        ),
        isTrue,
      );
    });
  });

  group('STWOKE v1.1 — Plain-English NIHSS Summary, Anticoag Auto-Wiring, ASPECTS & Bilateral Multi-Vessel CTA', () {
    test('summarizeNihssDeficits generates concise attending-ready plain-English summaries', () {
      const unstartedExam = NihssAssessment(
        id: 'e0',
        caseId: 'c1',
        stageLabel: 'Baseline',
        scores: {},
      );
      expect(summarizeNihssDeficits(unstartedExam), 'Exam not started');

      const normalScoredExam = NihssAssessment(
        id: 'e0b',
        caseId: 'c1',
        stageLabel: 'Baseline',
        scores: {'1a': 0, '4': 0},
      );
      expect(summarizeNihssDeficits(normalScoredExam), 'No focal deficit');

      const leftHemiExam = NihssAssessment(
        id: 'e1',
        caseId: 'c1',
        stageLabel: 'Baseline',
        scores: {'5a': 2, '6a': 2, '11': 2, '10': 1},
      );
      expect(
        summarizeNihssDeficits(leftHemiExam),
        'L hemibody weakness · profound neglect · dysarthria',
      );

      const rightArmAphasia = NihssAssessment(
        id: 'e2',
        caseId: 'c1',
        stageLabel: 'Baseline',
        scores: {'5b': 2, '9': 2},
      );
      expect(
        summarizeNihssDeficits(rightArmAphasia),
        'R arm weakness · severe aphasia',
      );

      const comaExam = NihssAssessment(
        id: 'e3',
        caseId: 'c1',
        stageLabel: 'Baseline',
        scores: {'1a': 3, '5a': 4, '5b': 4, '9': 3, '3': 2},
        untestableItems: {'10'},
      );
      expect(
        summarizeNihssDeficits(comaExam),
        'Comatose (LOC 3) · intubated/UN',
      );

      const isolatedFace = NihssAssessment(
        id: 'e4',
        caseId: 'c1',
        stageLabel: 'Baseline',
        scores: {'4': 1},
      );
      expect(summarizeNihssDeficits(isolatedFace), 'Facial droop');
    });

    test('Anticoagulation auto-wires INR > 1.7, aPTT > 40, and DOAC < 48 h into IVT engine', () {
      // INR > 1.7 -> auto-short-circuits IVT even without manually toggling Row A
      final highInr = engine.evaluate(
        pathwayMode: PathwayMode.adult,
        latestNihss: 12,
        window: LkwWindowCategory.under4_5h,
        state: const CaseDecisionState(
          glucoseChecked: true,
          ncctShowsIch: false,
          contraindicationsCleared: true,
          onAnticoagulant: true,
          anticoagAgent: 'warfarin',
          labInr: 1.9,
          ctaOcclusions: {'L_M1'},
          aspectsBand: AspectsBand.high6To10,
        ),
      );
      expect(highInr.isIvtShortCircuited, isTrue);
      expect(highInr.ivtStatus, IvtDecisionStatus.contraindicatedShortCircuit);
      expect(highInr.shortCircuitReasons, contains('INR > 1.7 (2026 AHA Table 8)'));
      expect(highInr.isEvtCandidate, isTrue);

      // INR == 1.7 (at boundary) does NOT short-circuit
      final borderInr = engine.evaluate(
        pathwayMode: PathwayMode.adult,
        latestNihss: 12,
        window: LkwWindowCategory.under4_5h,
        state: const CaseDecisionState(
          glucoseChecked: true,
          ncctShowsIch: false,
          contraindicationsCleared: true,
          onAnticoagulant: true,
          anticoagAgent: 'warfarin',
          labInr: 1.7,
        ),
      );
      expect(borderInr.isIvtShortCircuited, isFalse);
      expect(borderInr.ivtStatus, IvtDecisionStatus.eligibleAcuteWindow);

      // aPTT > 40 -> auto-short-circuits IVT
      final highAptt = engine.evaluate(
        pathwayMode: PathwayMode.adult,
        latestNihss: 10,
        window: LkwWindowCategory.under4_5h,
        state: const CaseDecisionState(
          glucoseChecked: true,
          ncctShowsIch: false,
          contraindicationsCleared: true,
          onAnticoagulant: true,
          anticoagAgent: 'heparin_lmwh',
          labAptt: 44.5,
        ),
      );
      expect(highAptt.isIvtShortCircuited, isTrue);
      expect(highAptt.shortCircuitReasons, contains('aPTT > 40 s (2026 AHA Table 8)'));

      // DOAC < 48 h -> auto-flags Tier 2 Relative caution WITHOUT auto-short-circuiting IVT
      final doacLt48 = engine.evaluate(
        pathwayMode: PathwayMode.adult,
        latestNihss: 11,
        window: LkwWindowCategory.under4_5h,
        state: const CaseDecisionState(
          glucoseChecked: true,
          ncctShowsIch: false,
          contraindicationsCleared: true,
          onAnticoagulant: true,
          anticoagAgent: 'doac',
          anticoagLastDose: 'lt_48h',
        ),
      );
      expect(doacLt48.isIvtShortCircuited, isFalse);
      expect(doacLt48.ivtStatus, IvtDecisionStatus.eligibleAcuteWindow);
      expect(doacLt48.relativeCautionTitles, contains('DOAC exposure (<48 hours)'));
    });

    test('ASPECTS 10-region math & readout auto-feed 2026 EVT Large-Core logic', () {
      const regions3 = {'M5', 'I', 'M2'};
      final score7 = computeAspectsScore(regions3);
      expect(score7, 7);
      expect(
        formatAspectsReadout(side: 'left', score: score7, regions: regions3),
        'Left ASPECTS 7 (I, M2, M5)',
      );
      expect(
        formatAspectsReadout(side: 'right', score: 10, regions: const {}),
        'Right ASPECTS 10',
      );

      // 6 regions infarcted -> ASPECTS 4 -> Large Core (3-5) COR 1 A in 0-6h
      const regions6 = {'C', 'L', 'I', 'M1', 'M2', 'M5'};
      expect(computeAspectsScore(regions6), 4);
      final earlyLargeCore = engine.evaluate(
        pathwayMode: PathwayMode.adult,
        latestNihss: 18,
        window: LkwWindowCategory.under4_5h,
        state: const CaseDecisionState(
          ncctShowsIch: false,
          hasAspectsLoss: true,
          aspectsSide: 'left',
          aspectsScore: 4,
          aspectsRegions: regions6,
          ctaOcclusions: {'L_M1'},
        ),
      );
      expect(earlyLargeCore.evtStatus, EvtDecisionStatus.candidateLargeCore);
      expect(earlyLargeCore.evtEvidence.cor, 'COR 1');

      // Same ASPECTS 4 in 6-24h requires Age <80 & No Mass Effect confirmation
      final lateLargeCorePending = engine.evaluate(
        pathwayMode: PathwayMode.adult,
        latestNihss: 18,
        window: LkwWindowCategory.h9To24,
        state: const CaseDecisionState(
          ncctShowsIch: false,
          hasAspectsLoss: true,
          aspectsSide: 'left',
          aspectsScore: 4,
          aspectsRegions: regions6,
          ctaOcclusions: {'L_M1'},
        ),
      );
      expect(
        lateLargeCorePending.evtStatus,
        EvtDecisionStatus.pendingSelectionCriteria,
      );
    });

    test('Bilateral multi-vessel CTA evaluates ALL selected occlusions (e.g., R ICA + L P1 and R M1 + Basilar)', () {
      final bilateral = engine.evaluate(
        pathwayMode: PathwayMode.adult,
        latestNihss: 16,
        window: LkwWindowCategory.under4_5h,
        state: const CaseDecisionState(
          glucoseChecked: true,
          ncctShowsIch: false,
          contraindicationsCleared: true,
          ctaOcclusions: {'R_ICA', 'L_P1'},
          aspectsBand: AspectsBand.high6To10,
        ),
      );
      expect(bilateral.isEvtCandidate, isTrue);
      expect(bilateral.evtStatus, EvtDecisionStatus.candidateEarlyWindow);
      expect(bilateral.evtHeadline, contains('R ICA'));
      expect(bilateral.evtHeadline, contains('L P1'));
      expect(bilateral.evtDetail, contains('R ICA'));
      expect(bilateral.evtDetail, contains('L P1'));
      expect(bilateral.evtDetail, contains('COR 3: No Benefit'));

      final multiTarget = engine.evaluate(
        pathwayMode: PathwayMode.adult,
        latestNihss: 20,
        window: LkwWindowCategory.h6To9,
        state: const CaseDecisionState(
          ncctShowsIch: false,
          ctaOcclusions: {'R_M1', 'BASILAR'},
          aspectsBand: AspectsBand.high6To10,
          pcAspectsGe6: true,
        ),
      );
      expect(multiTarget.isEvtCandidate, isTrue);
      expect(multiTarget.evtDetail, contains('R M1'));
      expect(multiTarget.evtDetail, contains('Basilar'));

      final nondominantM2 = engine.evaluate(
        pathwayMode: PathwayMode.adult,
        latestNihss: 10,
        window: LkwWindowCategory.under4_5h,
        state: const CaseDecisionState(
          ncctShowsIch: false,
          ctaOcclusions: {'L_M2'},
          m2IsDominant: false,
        ),
      );
      expect(nondominantM2.evtStatus, EvtDecisionStatus.notRecommendedNoBenefit);
    });
  });

  group('v1.3.0 Clinical Safety & Adversarial Audit Regression Suite (P0-1 through P1-15)', () {
    test('P0-1: Adult IVT NEVER declares eligible before NCCT excludes ICH AND POC glucose is checked', () {
      // Missing NCCT (null) even with glucoseChecked + contraindicationsCleared
      final noCt = engine.evaluate(
        pathwayMode: PathwayMode.adult,
        latestNihss: 12,
        window: LkwWindowCategory.under4_5h,
        state: const CaseDecisionState(
          ncctShowsIch: null,
          glucoseChecked: true,
          contraindicationsCleared: true,
        ),
      );
      expect(noCt.ivtStatus, IvtDecisionStatus.pendingInputs);
      expect(noCt.isIvtEligible, isFalse);
      expect(noCt.ivtHeadline, contains('Prerequisites Pending'));

      // Missing POC glucose even with ncctShowsIch == false + contraindicationsCleared
      final noGlucose = engine.evaluate(
        pathwayMode: PathwayMode.adult,
        latestNihss: 12,
        window: LkwWindowCategory.under4_5h,
        state: const CaseDecisionState(
          ncctShowsIch: false,
          glucoseChecked: false,
          contraindicationsCleared: true,
        ),
      );
      expect(noGlucose.ivtStatus, IvtDecisionStatus.pendingInputs);
      expect(noGlucose.isIvtEligible, isFalse);
      expect(noGlucose.ivtDetail, contains('glucose'));

      // Also enforced on wake-up DWI-FLAIR and extended perfusion windows
      final wakeUpNoGlucose = engine.evaluate(
        pathwayMode: PathwayMode.adult,
        latestNihss: 10,
        window: LkwWindowCategory.wakeUpUnknown,
        state: const CaseDecisionState(
          ncctShowsIch: false,
          glucoseChecked: false,
          contraindicationsCleared: true,
          advancedImaging: AdvancedImagingResult.mriDwiFlairMismatch,
        ),
      );
      expect(wakeUpNoGlucose.ivtStatus, IvtDecisionStatus.pendingInputs);
      expect(wakeUpNoGlucose.isIvtEligible, isFalse);

      final traceIiiNoCt = engine.evaluate(
        pathwayMode: PathwayMode.adult,
        latestNihss: 15,
        window: LkwWindowCategory.h9To24,
        state: const CaseDecisionState(
          ncctShowsIch: null,
          glucoseChecked: true,
          contraindicationsCleared: true,
          vesselOcclusion: VesselOcclusionType.anteriorLvo,
          evtAvailable: false,
          advancedImaging: AdvancedImagingResult.ctpFavorable,
        ),
      );
      expect(traceIiiNoCt.ivtStatus, IvtDecisionStatus.pendingInputs);
      expect(traceIiiNoCt.isIvtEligible, isFalse);
    });

    test('P0-2: Pediatric IVT enforces LKW window, imaging/glucose, disabling gate, and contraindications', () {
      // Blank 6-17y pediatric case (window == null) -> pendingInputs, NOT COR 2b!
      final blankPeds = engine.evaluate(
        pathwayMode: PathwayMode.pediatric,
        latestNihss: 8,
        window: null,
        state: const CaseDecisionState(
          pediatricAgeBand: PediatricAgeBandIds.child6To17y,
        ),
      );
      expect(blankPeds.ivtStatus, IvtDecisionStatus.pendingInputs);

      // Missing imaging or glucose -> pendingInputs
      final pedsNoImaging = engine.evaluate(
        pathwayMode: PathwayMode.pediatric,
        latestNihss: 8,
        window: LkwWindowCategory.under4_5h,
        state: const CaseDecisionState(
          pediatricAgeBand: PediatricAgeBandIds.child6To17y,
          ncctShowsIch: null,
          glucoseChecked: false,
          contraindicationsCleared: true,
        ),
      );
      expect(pedsNoImaging.ivtStatus, IvtDecisionStatus.pendingInputs);

      // PedNIHSS < 6 with disablingDeficit == null -> pendingInputs
      final pedsPendingDisabling = engine.evaluate(
        pathwayMode: PathwayMode.pediatric,
        latestNihss: 4,
        window: LkwWindowCategory.under4_5h,
        state: const CaseDecisionState(
          pediatricAgeBand: PediatricAgeBandIds.child6To17y,
          ncctShowsIch: false,
          glucoseChecked: true,
          contraindicationsCleared: true,
        ),
      );
      expect(pedsPendingDisabling.ivtStatus, IvtDecisionStatus.pendingInputs);
      expect(pedsPendingDisabling.ivtHeadline, contains('Disabling'));

      // Missing contraindicationsCleared -> pendingInputs
      final pedsNoContra = engine.evaluate(
        pathwayMode: PathwayMode.pediatric,
        latestNihss: 8,
        window: LkwWindowCategory.under4_5h,
        state: const CaseDecisionState(
          pediatricAgeBand: PediatricAgeBandIds.child6To17y,
          ncctShowsIch: false,
          glucoseChecked: true,
          contraindicationsCleared: false,
        ),
      );
      expect(pedsNoContra.ivtStatus, IvtDecisionStatus.pendingInputs);
      expect(pedsNoContra.ivtHeadline, contains('Contraindication'));
    });

    test('P0-3: Pediatric ICH stop-gate uses pediatric ICH metadata & PICU/Neurosurgery cards (never adult SBP 130-140 or AIS cards)', () {
      final pedsIch = engine.evaluate(
        pathwayMode: PathwayMode.pediatric,
        latestNihss: 12,
        window: LkwWindowCategory.under4_5h,
        state: const CaseDecisionState(
          ncctShowsIch: true,
          pediatricAgeBand: PediatricAgeBandIds.child6To17y,
        ),
      );
      expect(pedsIch.metadata, kPediatricIchMetadata);
      expect(pedsIch.metadata, isNot(kAha2026Metadata));
      expect(pedsIch.ivtStatus, IvtDecisionStatus.hemorrhageStop);
      expect(pedsIch.evtStatus, EvtDecisionStatus.hemorrhageStop);
      expect(pedsIch.ivtEvidence.cor, 'Absolute Contraindication');
      expect(pedsIch.ivtEvidence.loe, 'Table 8');
      expect(pedsIch.evtEvidence.cor, 'Clinical Transition');
      expect(pedsIch.evtEvidence.loe, 'Pediatric ICH');

      final combined = [
        ...pedsIch.imagingActions.map((e) => '${e.title} ${e.detail}'),
        ...pedsIch.nextSteps.map((e) => '${e.title} ${e.detail}'),
      ].join(' ');
      expect(combined, contains('AVM'));
      expect(combined, contains('PICU'));
      expect(combined, contains('do NOT apply to children'));
      expect(combined, isNot(contains('Dose-Reduced Cervical')));
    });

    test('P0-4: Basilar occlusion NEVER triggers Pediatric EVT COR 2a/2b or Adult TRACE-III COR 2b', () {
      // Pediatric Basilar (6-17y) -> IDD, NOT pediatricEvtConsult!
      final pedsBasilar = engine.evaluate(
        pathwayMode: PathwayMode.pediatric,
        latestNihss: 18,
        window: LkwWindowCategory.under4_5h,
        state: const CaseDecisionState(
          ncctShowsIch: false,
          pediatricAgeBand: PediatricAgeBandIds.child6To17y,
          ctaOcclusions: {'BASILAR'},
        ),
      );
      expect(pedsBasilar.evtStatus, EvtDecisionStatus.insufficientDataIdd);
      expect(pedsBasilar.isEvtCandidate, isFalse);
      expect(pedsBasilar.evtDetail, contains('anterior circulation LVO'));

      // Adult Basilar 9-24h with EVT unavailable + CTP favorable -> NOT TRACE-III!
      final adultBasilarNoEvt = engine.evaluate(
        pathwayMode: PathwayMode.adult,
        latestNihss: 18,
        window: LkwWindowCategory.h9To24,
        state: const CaseDecisionState(
          ncctShowsIch: false,
          glucoseChecked: true,
          contraindicationsCleared: true,
          ctaOcclusions: {'BASILAR'},
          evtAvailable: false,
          advancedImaging: AdvancedImagingResult.ctpFavorable,
          pcAspectsGe6: true,
        ),
      );
      expect(adultBasilarNoEvt.ivtStatus, IvtDecisionStatus.outsideIvtWindow);
      expect(adultBasilarNoEvt.isIvtEligible, isFalse);
      expect(adultBasilarNoEvt.ivtDetail, contains('does not apply to basilar'));
    });

    test('P0-5: Adult EVT NEVER declares COR 1 A when window, NIHSS, or ASPECTS is unset', () {
      // Basilar with window == null -> pendingSelectionCriteria
      final basilarNoWindow = engine.evaluate(
        pathwayMode: PathwayMode.adult,
        latestNihss: 20,
        window: null,
        state: const CaseDecisionState(
          ncctShowsIch: false,
          vesselOcclusion: VesselOcclusionType.basilarPosterior,
          pcAspectsGe6: true,
        ),
      );
      expect(basilarNoWindow.evtStatus, EvtDecisionStatus.pendingSelectionCriteria);
      expect(basilarNoWindow.isEvtCandidate, isFalse);

      // Basilar with latestNihss == null -> pendingSelectionCriteria
      final basilarNoNihss = engine.evaluate(
        pathwayMode: PathwayMode.adult,
        latestNihss: null,
        window: LkwWindowCategory.h6To9,
        state: const CaseDecisionState(
          ncctShowsIch: false,
          vesselOcclusion: VesselOcclusionType.basilarPosterior,
          pcAspectsGe6: true,
        ),
      );
      expect(basilarNoNihss.evtStatus, EvtDecisionStatus.pendingSelectionCriteria);

      // Anterior LVO 6-24h with AspectsBand.unknown -> pendingSelectionCriteria
      final lvoLateNoAspects = engine.evaluate(
        pathwayMode: PathwayMode.adult,
        latestNihss: 16,
        window: LkwWindowCategory.h9To24,
        state: const CaseDecisionState(
          ncctShowsIch: false,
          vesselOcclusion: VesselOcclusionType.anteriorLvo,
          aspectsBand: AspectsBand.unknown,
        ),
      );
      expect(lvoLateNoAspects.evtStatus, EvtDecisionStatus.pendingSelectionCriteria);
      expect(lvoLateNoAspects.isEvtCandidate, isFalse);

      // Anterior LVO 0-6h mRS 2 with AspectsBand.unknown -> pendingSelectionCriteria
      final lvoMrs2NoAspects = engine.evaluate(
        pathwayMode: PathwayMode.adult,
        latestNihss: 14,
        window: LkwWindowCategory.under4_5h,
        state: const CaseDecisionState(
          ncctShowsIch: false,
          vesselOcclusion: VesselOcclusionType.anteriorLvo,
          preStrokeMrs: PreStrokeMrsBand.mrs2,
          aspectsBand: AspectsBand.unknown,
        ),
      );
      expect(lvoMrs2NoAspects.evtStatus, EvtDecisionStatus.pendingSelectionCriteria);

      // Dominant M2 with AspectsBand.unknown -> pendingSelectionCriteria
      final domM2NoAspects = engine.evaluate(
        pathwayMode: PathwayMode.adult,
        latestNihss: 12,
        window: LkwWindowCategory.under4_5h,
        state: const CaseDecisionState(
          ncctShowsIch: false,
          vesselOcclusion: VesselOcclusionType.dominantProxM2,
          aspectsBand: AspectsBand.unknown,
        ),
      );
      expect(domM2NoAspects.evtStatus, EvtDecisionStatus.pendingSelectionCriteria);
    });

    test('P0-6: Zero fabricated COR/LOE tags on >24h, extended no-mismatch, Adult ICH, and Pediatric ICH', () {
      final over24 = engine.evaluate(
        pathwayMode: PathwayMode.adult,
        latestNihss: 10,
        window: LkwWindowCategory.over24h,
        state: const CaseDecisionState(ncctShowsIch: false),
      );
      expect(over24.ivtEvidence.cor, 'Outside IVT Window');
      expect(over24.ivtEvidence.loe, isNot(contains('C-EO')));

      final wakeUpNoMismatch = engine.evaluate(
        pathwayMode: PathwayMode.adult,
        latestNihss: 10,
        window: LkwWindowCategory.wakeUpUnknown,
        state: const CaseDecisionState(
          ncctShowsIch: false,
          advancedImaging: AdvancedImagingResult.mriNoMismatch,
        ),
      );
      expect(wakeUpNoMismatch.ivtEvidence.cor, 'Criteria Not Met');
      expect(wakeUpNoMismatch.ivtEvidence.cor, isNot(contains('COR 3')));

      final adultIch = engine.evaluate(
        pathwayMode: PathwayMode.adult,
        latestNihss: 16,
        window: LkwWindowCategory.under4_5h,
        state: const CaseDecisionState(ncctShowsIch: true),
      );
      expect(adultIch.ivtEvidence.cor, 'Absolute Contraindication');
      expect(adultIch.ivtEvidence.loe, 'Table 8');
    });

    test('P0-7: Stale ABCD2 >= 4 flag NEVER overrides NIHSS > 3 or NIHSS > 5 in Figure 4', () {
      // NIHSS 8 (<24h) with stale isHighRiskTiaAbcd2Ge4 == true -> MUST route to SAPT!
      final modStrokeEarly = engine.evaluateAntiplateletFlowchart(
        eligibleForRevascularization: false,
        latestNihss: 8,
        window: LkwWindowCategory.under4_5h,
        state: const CaseDecisionState(isHighRiskTiaAbcd2Ge4: true),
      );
      expect(modStrokeEarly.outcome, AntiplateletFlowchartOutcome.sapt);
      expect(modStrokeEarly.therapyCategory, 'SAPT');
      expect(modStrokeEarly.detail, contains('SAMMPRIS'));

      // NIHSS 4 (<24h) with stale isHighRiskTiaAbcd2Ge4 == true -> NIHSS 4-5 branch, NOT NIHSS <= 3!
      final nihss4Early = engine.evaluateAntiplateletFlowchart(
        eligibleForRevascularization: false,
        latestNihss: 4,
        window: LkwWindowCategory.under4_5h,
        state: const CaseDecisionState(isHighRiskTiaAbcd2Ge4: true),
      );
      expect(nihss4Early.outcome, AntiplateletFlowchartOutcome.daptNihss4To5Early);

      // NIHSS 8 (24-72h athero) with stale isHighRiskTiaAbcd2Ge4 == true -> MUST route to SAPT!
      final modStrokeLate = engine.evaluateAntiplateletFlowchart(
        eligibleForRevascularization: false,
        latestNihss: 8,
        window: LkwWindowCategory.over24h,
        state: const CaseDecisionState(
          isHighRiskTiaAbcd2Ge4: true,
          atheroOver50Percent: true,
          lkn24To72Hours: true,
        ),
      );
      expect(modStrokeLate.outcome, AntiplateletFlowchartOutcome.sapt);
      expect(modStrokeLate.detail, contains('SAMMPRIS'));
    });

    test('P0-9: Guideline metadata uses neutral Reference label & explicit non-affiliation disclaimer', () {
      expect(
        AuditStatus.clinicallyVerified.badgeLabel,
        '2026 AHA/ASA Guideline Reference',
      );
      expect(
        AuditStatus.clinicallyVerified.badgeLabel.toLowerCase(),
        isNot(contains('verified')),
      );
      expect(
        kGuidelineNonAffiliationDisclaimer,
        contains('not affiliated with'),
      );
      expect(
        kAha2026Metadata.nonAffiliationDisclaimer,
        contains('AHA'),
      );
    });

    test('P1-1 / P1-2: NIHSS totalScore & summary guard UN, sentinels (99/-1), coma, asymmetric weakness, Item 3 & 11', () {
      // UN-only exam
      const unOnly = NihssAssessment(
        id: 'u1',
        caseId: 'c1',
        stageLabel: 'Baseline',
        scores: {'1a': 0},
        untestableItems: {'10', '6a'},
      );
      expect(unOnly.totalScore, 0);
      expect(summarizeNihssDeficits(unOnly), 'No focal deficit (2 UN)');

      // Sentinel values 99 and -1 must NOT inflate totalScore or create phantom deficits
      const sentinels = NihssAssessment(
        id: 'u2',
        caseId: 'c1',
        stageLabel: 'Baseline',
        scores: {'5a': 99, '4': 1, '7': -1},
      );
      expect(sentinels.totalScore, 1);
      expect(summarizeNihssDeficits(sentinels), 'Facial droop');

      // Coma (1a == 3) never reports global aphasia
      const coma = NihssAssessment(
        id: 'u3',
        caseId: 'c1',
        stageLabel: 'Baseline',
        scores: {'1a': 3, '2': 2, '5a': 4, '5b': 4, '9': 3, '11': 2},
        untestableItems: {'10'},
      );
      expect(
        summarizeNihssDeficits(coma),
        'Comatose (LOC 3) · forced gaze deviation · intubated/UN',
      );
      expect(summarizeNihssDeficits(coma), isNot(contains('aphasia')));

      // Asymmetric bilateral weakness
      const asymBilateral = NihssAssessment(
        id: 'u4',
        caseId: 'c1',
        stageLabel: 'Baseline',
        scores: {'5a': 4, '6a': 4, '6b': 1},
      );
      expect(summarizeNihssDeficits(asymBilateral), 'Bilateral weakness (L > R)');

      // Item 3 = 3 -> bilateral blindness (not cortical blindness); Item 11 = 2 -> profound neglect
      const blindNeglect = NihssAssessment(
        id: 'u5',
        caseId: 'c1',
        stageLabel: 'Baseline',
        scores: {'3': 3, '11': 2},
      );
      expect(
        summarizeNihssDeficits(blindNeglect),
        'Profound neglect · bilateral blindness',
      );
    });

    test('P1-7: Safe m2Dominance default (null -> pending) + ACA support in CtaVesselCatalog', () {
      const defaultState = CaseDecisionState();
      expect(defaultState.m2Dominance, isNull);
      expect(defaultState.m2IsDominant, isFalse);

      // Selecting M2 without confirming dominance MUST NOT declare EVT candidate!
      final m2Pending = engine.evaluate(
        pathwayMode: PathwayMode.adult,
        latestNihss: 12,
        window: LkwWindowCategory.under4_5h,
        state: const CaseDecisionState(
          ncctShowsIch: false,
          ctaOcclusions: {'R_M2'},
          aspectsBand: AspectsBand.high6To10,
        ),
      );
      expect(m2Pending.evtStatus, EvtDecisionStatus.pendingSelectionCriteria);
      expect(m2Pending.isEvtCandidate, isFalse);
      expect(m2Pending.evtHeadline, contains('M2 Dominance'));

      // ACA supported in CtaVesselCatalog and maps to COR 3: No Benefit A
      expect(CtaVesselCatalog.displayLabel('R_ACA'), 'R ACA');
      expect(CtaVesselCatalog.displayLabel('L_ACA'), 'L ACA');
      expect(CtaVesselCatalog.distalMevoKeys, containsAll(['R_ACA', 'L_ACA']));
      final acaEval = engine.evaluate(
        pathwayMode: PathwayMode.adult,
        latestNihss: 10,
        window: LkwWindowCategory.under4_5h,
        state: const CaseDecisionState(
          ncctShowsIch: false,
          ctaOcclusions: {'L_ACA'},
        ),
      );
      expect(acaEval.evtStatus, EvtDecisionStatus.notRecommendedNoBenefit);
      expect(acaEval.evtEvidence.cor, 'COR 3: No Benefit');
    });

    test('P1-15: Arabic Item 10 prompt never tells patient to repeat empty word list; ES/HI/PL/NO Item 9 include picture prompt', () {
      final item10 = kNihssItems.firstWhere((i) => i.code == '10');
      final ar10 = item10.promptsFor(NihssBedsideLanguage.ar);
      expect(ar10, isNotEmpty);
      expect(ar10.first.text, isNot(contains('كرر هذه الكلمات')));
      expect(ar10.first.englishGloss, isNot(contains('Repeat these words')));

      final item9 = kNihssItems.firstWhere((i) => i.code == '9');
      for (final lang in const [
        NihssBedsideLanguage.es,
        NihssBedsideLanguage.hi,
        NihssBedsideLanguage.pl,
        NihssBedsideLanguage.no,
      ]) {
        expect(item9.promptsFor(lang).length, greaterThanOrEqualTo(2));
      }
    });

    test('Code P0-6: CaseDecisionState reconciles auto-wired INR/aPTT/DOAC chips and clearExclusionsForIvt cleanly', () {
      const state = CaseDecisionState(
        onAnticoagulant: true,
        anticoagAgent: 'doac',
        anticoagLastDose: 'lt_48h',
        labInr: 2.1,
        labAptt: 46.0,
      );
      expect(state.effectiveAbsoluteContraindications, containsAll(['lab_inr_gt_1_7', 'lab_aptt_gt_40s']));
      expect(state.effectiveRelativeContraindications, contains('doac_exposure_lt48h'));

      // Default clearExclusionsForIvt does NOT set contradictory contraindicationsCleared == true while INR/aPTT active
      final attemptedClear = state.clearExclusionsForIvt();
      expect(attemptedClear.contraindicationsCleared, isFalse);
      expect(attemptedClear.hasAutoWiredAbsoluteContraindication, isTrue);
      expect(attemptedClear.autoWiredExclusionBlockReasons.length, 2);

      // Toggling off INR and aPTT chips clears labInr / labAptt so chips can actually untoggle
      final clearedInr = state.toggleAbsoluteContraindication('lab_inr_gt_1_7');
      expect(clearedInr.labInr, isNull);
      expect(clearedInr.effectiveAbsoluteContraindications, isNot(contains('lab_inr_gt_1_7')));

      final clearedBoth = clearedInr.toggleAbsoluteContraindication('lab_aptt_gt_40s');
      expect(clearedBoth.labAptt, isNull);
      expect(clearedBoth.effectiveAbsoluteContraindications, isEmpty);

      // Toggling off DOAC < 48 h reconciles anticoagLastDose so chip untoggles cleanly
      final clearedDoac = clearedBoth.toggleRelativeContraindication('doac_exposure_lt48h');
      expect(clearedDoac.anticoagLastDose, 'unknown');
      expect(clearedDoac.effectiveRelativeContraindications, isNot(contains('doac_exposure_lt48h')));

      // Explicit clearAutoWiredLabs: true clears elevated labs and marks cleared
      final explicitClear = state.clearExclusionsForIvt(clearAutoWiredLabs: true);
      expect(explicitClear.contraindicationsCleared, isTrue);
      expect(explicitClear.labInr, isNull);
      expect(explicitClear.labAptt, isNull);
      expect(explicitClear.effectiveAbsoluteContraindications, isEmpty);
    });
  });
}
