import 'package:flutter_test/flutter_test.dart';
import 'package:stwoke/core/speech/bedside_tts_service.dart';
import 'package:stwoke/domain/models/case_package.dart';
import 'package:stwoke/domain/models/clinical_enums.dart';
import 'package:stwoke/domain/models/nihss_models.dart';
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
          ncctShowsIch: false,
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
}
