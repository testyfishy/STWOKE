import '../../domain/models/case_package.dart';
import '../../domain/models/clinical_enums.dart';
import '../aha_2026/guideline_metadata.dart';
import '../aha_2026/ivt_contraindications.dart';

enum ActionUrgency {
  critical,
  recommended,
  caution,
  info,
}

class ClinicalActionCard {
  const ClinicalActionCard({
    required this.title,
    required this.detail,
    required this.urgency,
    required this.evidence,
  });

  final String title;
  final String detail;
  final ActionUrgency urgency;
  final EvidenceTag evidence;
}

enum IvtDecisionStatus {
  hemorrhageStop,
  pendingInputs,
  minorNonDisablingNoIvt,
  contraindicatedShortCircuit,
  needsAdvancedImaging,
  eligibleAcuteWindow,
  eligibleExtendedOrWakeUp,
  outsideIvtWindow,
  pediatricSpecialistReview,
}

enum EvtDecisionStatus {
  hemorrhageStop,
  pendingCta,
  pendingSelectionCriteria,
  noTargetOcclusion,
  candidateEarlyWindow,
  candidateExtendedWindow,
  candidateLargeCore,
  candidateBasilarPosterior,
  candidateDominantM2,
  notRecommendedNoBenefit,
  insufficientDataIdd,
  pediatricEvtConsult,
  unlikelyBeyond24h,
}

class DecisionEvaluation {
  const DecisionEvaluation({
    required this.metadata,
    required this.pathwayMode,
    required this.requiresDisablingGate,
    required this.ivtStatus,
    required this.ivtHeadline,
    required this.ivtDetail,
    required this.ivtEvidence,
    required this.shortCircuitReasons,
    this.relativeCautionTitles = const [],
    required this.evtStatus,
    required this.evtHeadline,
    required this.evtDetail,
    required this.evtEvidence,
    required this.imagingActions,
    required this.nextSteps,
  });

  final GuidelineMetadata metadata;
  final PathwayMode pathwayMode;
  final bool requiresDisablingGate;

  final IvtDecisionStatus ivtStatus;
  final String ivtHeadline;
  final String ivtDetail;
  final EvidenceTag ivtEvidence;
  final List<String> shortCircuitReasons;
  final List<String> relativeCautionTitles;

  final EvtDecisionStatus evtStatus;
  final String evtHeadline;
  final String evtDetail;
  final EvidenceTag evtEvidence;

  final List<ClinicalActionCard> imagingActions;
  final List<ClinicalActionCard> nextSteps;

  bool get isIvtShortCircuited =>
      ivtStatus == IvtDecisionStatus.contraindicatedShortCircuit ||
      ivtStatus == IvtDecisionStatus.hemorrhageStop;

  bool get isIvtEligible =>
      ivtStatus == IvtDecisionStatus.eligibleAcuteWindow ||
      ivtStatus == IvtDecisionStatus.eligibleExtendedOrWakeUp;

  bool get isEvtCandidate =>
      evtStatus == EvtDecisionStatus.candidateEarlyWindow ||
      evtStatus == EvtDecisionStatus.candidateExtendedWindow ||
      evtStatus == EvtDecisionStatus.candidateLargeCore ||
      evtStatus == EvtDecisionStatus.candidateBasilarPosterior ||
      evtStatus == EvtDecisionStatus.candidateDominantM2 ||
      evtStatus == EvtDecisionStatus.pediatricEvtConsult;
}

/// Exact nodes of 2026 AHA/ASA Figure 4 (p. e379):
/// "DAPT for minor noncardioembolic AIS and TIA."
enum AntiplateletFlowchartNode {
  entry,
  eligibleForRevascularization,
  revascularizationSection,
  lknUnder24Hr,
  nihssLe3OrAbcd2Ge4,
  cyp2c19AlleleTesting,
  daptChancePointThales,
  daptChance2,
  nihss4To5,
  daptInspiresThales,
  saptFromNihssGt5,
  atheroOver50,
  saptFromNoAthero,
  lkn24To72AndMinor,
  daptLateInspires,
  saptFromOutside24To72,
}

/// Terminal / pending outcomes of 2026 AHA/ASA Figure 4.
enum AntiplateletFlowchartOutcome {
  revascularizationSection,
  daptMinorEarlyStandard,
  daptMinorEarlyCyp2c19Lof,
  daptNihss4To5Early,
  daptLate24To72hAthero,
  sapt,
  pendingInputs,
}

/// Structured antiplatelet regimen option inside a Figure 4 terminal box.
class AntiplateletRegimenOption {
  const AntiplateletRegimenOption({
    required this.regimen,
    required this.cor,
    required this.loe,
    required this.trials,
    this.qualifier,
  });

  final String regimen;
  final String cor;
  final String loe;
  final String trials;
  final String? qualifier;
}

/// Pure-Dart evaluation result for 2026 AHA/ASA Figure 4 (p. e379).
class AntiplateletFlowchartResult {
  const AntiplateletFlowchartResult({
    required this.outcome,
    required this.activeNodes,
    required this.therapyCategory,
    required this.headline,
    required this.detail,
    required this.regimens,
    required this.evidence,
    required this.eligibleForRevascularization,
    required this.resolvedLknUnder24Hr,
    required this.resolvedNihssLe3OrAbcd2Ge4,
    required this.resolvedNihss4To5,
    required this.resolvedAtheroOver50,
    required this.resolvedLkn24To72AndMinor,
    required this.resolvedCyp2c19LofCarrier,
    this.rec4812ClarificationNote,
  });

  final AntiplateletFlowchartOutcome outcome;
  final List<AntiplateletFlowchartNode> activeNodes;

  /// High-level terminal label: 'DAPT', 'SAPT', 'Thrombolysis & MT', or 'Pending'.
  final String therapyCategory;
  final String headline;
  final String detail;
  final List<AntiplateletRegimenOption> regimens;
  final EvidenceTag evidence;

  final bool eligibleForRevascularization;
  final bool? resolvedLknUnder24Hr;
  final bool? resolvedNihssLe3OrAbcd2Ge4;
  final bool? resolvedNihss4To5;
  final bool? resolvedAtheroOver50;
  final bool? resolvedLkn24To72AndMinor;
  final bool? resolvedCyp2c19LofCarrier;

  /// Explicit Rec 4.8.12 21-day clarification for the CHANCE/POINT 21-90d Figure 4 box.
  final String? rec4812ClarificationNote;

  bool isNodeActive(AntiplateletFlowchartNode node) =>
      activeNodes.contains(node);
}

/// Structured acute ICH BP target guidance keyed by [IchPeakSbpRange].
/// Grounded in 2022 AHA/ASA Spontaneous ICH (§5.1) + 2025 AHA/ACC HTN (§5.3.9.1).
class IchPeakBpGuidance {
  const IchPeakBpGuidance({
    required this.range,
    required this.badgeLabel,
    required this.headline,
    required this.detail,
    required this.urgency,
    required this.evidence,
  });

  final IchPeakSbpRange range;
  final String badgeLabel;
  final String headline;
  final String detail;
  final ActionUrgency urgency;
  final EvidenceTag evidence;
}

/// Pure-Dart, UI-independent clinical decision engine verified against:
/// 1. 2026 AHA/ASA Acute Ischemic Stroke Guideline (Prabhakaran et al., Stroke 2026;57:e316-e436)
/// 2. 2022 AHA/ASA Spontaneous ICH Guideline (Greenberg et al., Stroke 2022;53:e282-e361)
/// 3. 2025 AHA/ACC High Blood Pressure Guideline (Circulation 2025;152(11):e114-e218)
/// 4. TNKase (tenecteplase) FDA USPI (Rev 02/2025, Ref ID 5540622)
class StrokeDecisionEngine {
  const StrokeDecisionEngine();

  /// Returns tailored acute ICH BP target guidance for the selected [IchPeakSbpRange].
  IchPeakBpGuidance evaluateIchPeakBp(IchPeakSbpRange range) {
    return switch (range) {
      IchPeakSbpRange.under150 => const IchPeakBpGuidance(
          range: IchPeakSbpRange.under150,
          badgeLabel: 'AT TARGET · AVOID <130 (COR 3: Harm)',
          headline: 'Peak SBP < 150 mm Hg — Hold Further Acute BP Lowering',
          detail:
              'Already at or below acute target (130–140 mm Hg). Hold further acute BP lowering, prevent hypotension (<130 mm Hg is potentially harmful — COR 3: Harm · LOE B-R) and avoid wide SBP variability (COR 2a · LOE B-NR). Monitor BP and neurologic exam closely.',
          urgency: ActionUrgency.recommended,
          evidence: EvidenceTag(
            section: '2022 ICH §5.1 Recs 1, 5 · 2025 HTN §5.3.9.1',
            cor: 'COR 3: Harm (<130)',
            loe: 'LOE B-R',
            trials: 'INTERACT2 / ATACH-2',
          ),
        ),
      IchPeakSbpRange.range150To180 => const IchPeakBpGuidance(
          range: IchPeakSbpRange.range150To180,
          badgeLabel: '2025 HTN COR 2a · LOE A',
          headline: 'Target SBP 130–140 mm Hg — Smooth IV Lowering Immediately',
          detail:
              'Lower smoothly to target SBP 130–140 mm Hg immediately: start ≤2 h, reach target ≤1 h, and maintain ≥7 days (2025 AHA/ACC HTN COR 2a · LOE A; 2022 ICH target 140 / 130–150). Start titratable IV infusion (e.g., nicardipine or clevidipine; avoid nitroglycerin). Withhold/stop lowering if SBP drops <130 mm Hg (COR 3: Harm · LOE B-R).',
          urgency: ActionUrgency.caution,
          evidence: EvidenceTag(
            section: '2025 HTN §5.3.9.1 · 2022 ICH §5.1 Recs 1–3, 5',
            cor: 'COR 2a / 3: Harm (<130)',
            loe: 'LOE A',
            trials: 'INTERACT2 / ATACH-2 / INTERACT3 / RIGHT-2',
          ),
        ),
      IchPeakSbpRange.range181To220 => const IchPeakBpGuidance(
          range: IchPeakSbpRange.range181To220,
          badgeLabel: '2025 HTN COR 2a · A · AVOID >60/1h DROP',
          headline: 'Target SBP 130–140 mm Hg Smoothly — Avoid >60 mm Hg/1 h Drop',
          detail:
              'Lower smoothly to SBP 130–140 mm Hg (2025 HTN COR 2a · LOE A; 2022 ICH §5.1) using continuous titratable IV nicardipine or clevidipine + arterial line. Avoid rapid drops >60 mm Hg in 1 h and NEVER drop <130 mm Hg (COR 3: Harm · LOE B-R). Local protocol note: Many hospital Code ICH pathways step down gradually (e.g., ~20% over the first several hours when SBP >180) before approaching 130–140 mm Hg.',
          urgency: ActionUrgency.critical,
          evidence: EvidenceTag(
            section: '2025 HTN §5.3.9.1 · 2022 ICH §5.1 Recs 1–3, 5',
            cor: 'COR 2a / 3: Harm (<130)',
            loe: 'LOE A',
            trials: 'INTERACT2 / ATACH-2 / IPD Variability',
          ),
        ),
      IchPeakSbpRange.over220 => const IchPeakBpGuidance(
          range: IchPeakSbpRange.over220,
          badgeLabel: 'SEVERE HTN · AVOID <130 (COR 3: Harm · B-NR)',
          headline: 'Peak SBP > 220 mm Hg — Cautious, Gradual IV Lowering Only',
          detail:
              'Severe hypertension: lower cautiously and gradually with continuous titratable IV infusion (nicardipine or clevidipine) + arterial line. Avoid precipitous drops (>60 mm Hg/1 h or excessive rapid lowering — e.g., many institutional pathways stage a gradual ~20% reduction over ~6 h before approaching 140; ATACH-2 post-hoc showed higher 24-h deterioration & AKI) and AVOID <130 mm Hg (COR 3: Harm · LOE B-NR).',
          urgency: ActionUrgency.critical,
          evidence: EvidenceTag(
            section: '2025 HTN §5.3.9.1 · 2022 ICH §5.1 Rec 5 & Supportive Text',
            cor: 'COR 3: Harm (<130)',
            loe: 'LOE B-NR',
            trials: 'ATACH-2 (SBP ≥220 Post-Hoc)',
          ),
        ),
      IchPeakSbpRange.unknown => const IchPeakBpGuidance(
          range: IchPeakSbpRange.unknown,
          badgeLabel: '2025 HTN COR 2a · A · 2022 ICH §5.1',
          headline: 'Tap Peak Observed SBP Above for Tailored Acute BP Target',
          detail:
              'General acute ICH guidance (SBP 150–220): lower smoothly to target SBP 130–140 mm Hg (start ≤2 h, reach ≤1 h, maintain ≥7 d; 2025 AHA/ACC HTN COR 2a · LOE A; 2022 ICH 140 / 130–150). Avoid rapid >60 mm Hg/1 h drops, avoid nitroglycerin, and NEVER lower <130 mm Hg (COR 3: Harm).',
          urgency: ActionUrgency.info,
          evidence: EvidenceTag(
            section: '2025 HTN §5.3.9.1 · 2022 ICH §5.1 Recs 1–5',
            cor: 'COR 2a / 3: Harm (<130)',
            loe: 'LOE A',
            trials: 'INTERACT2 / ATACH-2 / RIGHT-2',
          ),
        ),
    };
  }

  DecisionEvaluation evaluate({
    required PathwayMode pathwayMode,
    required int? latestNihss,
    required LkwWindowCategory? window,
    required CaseDecisionState state,
  }) {
    if (pathwayMode == PathwayMode.pediatric) {
      return _evaluatePediatric(
        latestNihss: latestNihss,
        window: window,
        state: state,
      );
    }
    return _evaluateAdult(
      latestNihss: latestNihss,
      window: window,
      state: state,
    );
  }

  // ===========================================================================
  // 2026 AHA/ASA FIGURE 4 — INTERACTIVE ANTIPLATELET FLOWCHART (p. e379)
  // ===========================================================================
  /// Evaluates 2026 AHA/ASA Figure 4 ("DAPT for minor noncardioembolic AIS and
  /// TIA", Prabhakaran et al., Stroke 2026;57:e316–e436, p. e379; Sec 4.8 Recs
  /// 1, 5, 10, 12–16).
  AntiplateletFlowchartResult evaluateAntiplateletFlowchart({
    required bool eligibleForRevascularization,
    required int? latestNihss,
    required LkwWindowCategory? window,
    required CaseDecisionState state,
    bool? lknUnder24HrOverride,
  }) {
    const rec4812Note =
        'Rec 4.8.12 Clarification: Figure 4 lists 21–90 days (CHANCE 21d / '
        'POINT 90d), whereas verbatim Rec 4.8.12 recommends 21 days of '
        'clopidogrel + aspirin followed by SAPT (POINT 21-day change-point '
        'maximizes stroke prevention while minimizing bleeding).';

    final trail = <AntiplateletFlowchartNode>[
      AntiplateletFlowchartNode.entry,
      AntiplateletFlowchartNode.eligibleForRevascularization,
    ];

    // Derive LKN < 24 hr from Case Package window unless explicitly overridden.
    final bool? lknUnder24Hr = lknUnder24HrOverride ??
        switch (window) {
          LkwWindowCategory.under4_5h ||
          LkwWindowCategory.h4_5To6 ||
          LkwWindowCategory.h6To9 ||
          LkwWindowCategory.h9To24 =>
            true,
          LkwWindowCategory.over24h => false,
          LkwWindowCategory.wakeUpUnknown || null => null,
        };

    // 1. Eligible for revascularization? YES -> Thrombolysis and MT section
    if (eligibleForRevascularization) {
      trail.add(AntiplateletFlowchartNode.revascularizationSection);
      return AntiplateletFlowchartResult(
        outcome: AntiplateletFlowchartOutcome.revascularizationSection,
        activeNodes: trail,
        therapyCategory: 'Thrombolysis & MT',
        headline: 'Thrombolysis and MT Section — Defer Early DAPT',
        detail:
            'Patient is currently eligible for acute revascularization (IVT and/or EVT). '
            'Aspirin/DAPT is NOT a substitute for IVT or mechanical thrombectomy (Sec 4.8 Rec 16). '
            'Hold routine antiplatelet therapy for 24 hours after IVT until follow-up neuroimaging excludes ICH (Sec 4.8 Recs 2, 17–18; avoid IV aspirin ≤90 min, COR 3: Harm, ARTIS).',
        regimens: const [
          AntiplateletRegimenOption(
            regimen: 'Proceed to Thrombolysis & Mechanical Thrombectomy Protocol',
            cor: 'COR 1',
            loe: 'LOE A',
            trials: 'Sec 4.6–4.7 · Sec 4.8 Recs 2, 16–18',
            qualifier: 'Reassess antiplatelet therapy after 24h post-IVT imaging',
          ),
        ],
        evidence: const EvidenceTag(
          section: 'Figure 4 (p. e379) · Sec 4.8 Recs 2, 16–18',
          cor: 'COR 1 / 3: Harm (IV ASA)',
          loe: 'LOE A',
          trials: 'ARTIS / MOST',
          rationaleSummary:
              'Early revascularization (IVT/EVT) takes priority over antiplatelet initiation; defer routine antiplatelets 24h post-IVT until ICH is excluded.',
        ),
        eligibleForRevascularization: true,
        resolvedLknUnder24Hr: lknUnder24Hr,
        resolvedNihssLe3OrAbcd2Ge4: null,
        resolvedNihss4To5: null,
        resolvedAtheroOver50: state.atheroOver50Percent,
        resolvedLkn24To72AndMinor: null,
        resolvedCyp2c19LofCarrier: state.cyp2c19LofCarrier,
      );
    }

    // 2. Not eligible for revascularization -> LKN < 24 hr node
    trail.add(AntiplateletFlowchartNode.lknUnder24Hr);

    if (lknUnder24Hr == null) {
      return AntiplateletFlowchartResult(
        outcome: AntiplateletFlowchartOutcome.pendingInputs,
        activeNodes: trail,
        therapyCategory: 'Pending',
        headline: 'Confirm LKN < 24 hr to Complete Figure 4 Pathway',
        detail:
            'Select whether Last Known Normal (LKN) is < 24 hours (YES) or ≥ 24 hours (NO) below, or set an LKW window in the Clock / Baseline section.',
        regimens: const [],
        evidence: const EvidenceTag(
          section: 'Figure 4 (p. e379) · Sec 4.8 Recs 12–15',
          cor: 'COR 1',
          loe: 'LOE A',
        ),
        eligibleForRevascularization: false,
        resolvedLknUnder24Hr: null,
        resolvedNihssLe3OrAbcd2Ge4: null,
        resolvedNihss4To5: null,
        resolvedAtheroOver50: state.atheroOver50Percent,
        resolvedLkn24To72AndMinor: null,
        resolvedCyp2c19LofCarrier: state.cyp2c19LofCarrier,
      );
    }

    // =========================================================================
    // BRANCH A: LKN < 24 hr == YES
    // =========================================================================
    if (lknUnder24Hr) {
      trail.add(AntiplateletFlowchartNode.nihssLe3OrAbcd2Ge4);

      final bool? meetsNihssLe3OrAbcd2Ge4;
      if ((latestNihss != null && latestNihss <= 3) ||
          state.isHighRiskTiaAbcd2Ge4 == true) {
        meetsNihssLe3OrAbcd2Ge4 = true;
      } else if (latestNihss != null && latestNihss > 3) {
        meetsNihssLe3OrAbcd2Ge4 = false;
      } else if (state.isHighRiskTiaAbcd2Ge4 == false) {
        // Explicit NO for ABCD2 >= 4 without NIHSS entered yet: wait for NIHSS
        meetsNihssLe3OrAbcd2Ge4 = null;
      } else {
        meetsNihssLe3OrAbcd2Ge4 = null;
      }

      if (meetsNihssLe3OrAbcd2Ge4 == null) {
        return AntiplateletFlowchartResult(
          outcome: AntiplateletFlowchartOutcome.pendingInputs,
          activeNodes: trail,
          therapyCategory: 'Pending',
          headline: 'Confirm NIHSS ≤ 3 or High-Risk TIA (ABCD2 ≥ 4)',
          detail:
              'Score NIHSS in the NIHSS tab or tap YES/NO for High-Risk TIA (ABCD2 ≥ 4) to route between CHANCE/POINT/CHANCE 2, INSPIRES/THALES, or SAPT.',
          regimens: const [],
          evidence: const EvidenceTag(
            section: 'Figure 4 (p. e379) · Sec 4.8 Recs 12–15',
            cor: 'COR 1',
            loe: 'LOE A',
            trials: 'CHANCE / POINT / THALES / INSPIRES / CHANCE 2',
          ),
          eligibleForRevascularization: false,
          resolvedLknUnder24Hr: true,
          resolvedNihssLe3OrAbcd2Ge4: null,
          resolvedNihss4To5: null,
          resolvedAtheroOver50: state.atheroOver50Percent,
          resolvedLkn24To72AndMinor: null,
          resolvedCyp2c19LofCarrier: state.cyp2c19LofCarrier,
        );
      }

      // A1. NIHSS <= 3 or ABCD2 >= 4 == YES
      if (meetsNihssLe3OrAbcd2Ge4) {
        if (state.cyp2c19LofCarrier == true) {
          trail.add(AntiplateletFlowchartNode.cyp2c19AlleleTesting);
          trail.add(AntiplateletFlowchartNode.daptChance2);
          return AntiplateletFlowchartResult(
            outcome: AntiplateletFlowchartOutcome.daptMinorEarlyCyp2c19Lof,
            activeNodes: trail,
            therapyCategory: 'DAPT',
            headline: 'DAPT: Ticagrelor + Aspirin × 21 Days (CYP2C19 LoF Carrier)',
            detail:
                'Minor noncardioembolic AIS (NIHSS ≤3) or high-risk TIA (ABCD2 ≥4) <24h with CYP2C19 loss-of-function allele: '
                'Ticagrelor (180 mg load, then 90 mg BID) + Aspirin × 21 days (followed by ticagrelor monotherapy) may be reasonable over clopidogrel + aspirin (CHANCE 2: 6.0% vs 7.6% recurrent stroke at 90d, HR 0.77). '
                'Avoid triple antiplatelet therapy (COR 3: Harm, TARDIS).',
            regimens: const [
              AntiplateletRegimenOption(
                regimen: 'Ticagrelor + ASA × 21 days',
                cor: 'COR 2b',
                loe: 'LOE B-R',
                trials: 'CHANCE 2',
                qualifier: 'Followed by ticagrelor monotherapy (Sec 4.8 Rec 15)',
              ),
            ],
            evidence: const EvidenceTag(
              section: 'Figure 4 (p. e379) · Sec 4.8 Rec 15',
              cor: 'COR 2b',
              loe: 'LOE B-R',
              trials: 'CHANCE 2',
              rationaleSummary:
                  'In CYP2C19 LoF carriers (<24h, NIHSS ≤3 or ABCD2 ≥4), ticagrelor + ASA × 21d reduced 90-day stroke vs clopidogrel + ASA (HR 0.77, P=0.008) without higher moderate-severe bleeding.',
            ),
            eligibleForRevascularization: false,
            resolvedLknUnder24Hr: true,
            resolvedNihssLe3OrAbcd2Ge4: true,
            resolvedNihss4To5: null,
            resolvedAtheroOver50: state.atheroOver50Percent,
            resolvedLkn24To72AndMinor: null,
            resolvedCyp2c19LofCarrier: true,
          );
        }

        // CYP2C19 not tested (null) or non-carrier (false)
        if (state.cyp2c19LofCarrier == false) {
          trail.add(AntiplateletFlowchartNode.cyp2c19AlleleTesting);
        }
        trail.add(AntiplateletFlowchartNode.daptChancePointThales);
        return AntiplateletFlowchartResult(
          outcome: AntiplateletFlowchartOutcome.daptMinorEarlyStandard,
          activeNodes: trail,
          therapyCategory: 'DAPT',
          headline:
              'DAPT: Clopidogrel + Aspirin × 21–90 Days (Rec 4.8.12: 21d) or Ticagrelor + ASA × 30d',
          detail:
              'Primary (COR 1, LOE A): Clopidogrel (300–600 mg load, then 75 mg/d) + Aspirin started <24h for 21 days followed by SAPT (CHANCE / POINT). '
              'Alternative (COR 2b, LOE B-R): Ticagrelor (180 mg load, then 90 mg BID) + Aspirin × 30 days (THALES). '
              'Avoid triple antiplatelet therapy (COR 3: Harm, TARDIS).',
          regimens: const [
            AntiplateletRegimenOption(
              regimen: 'Clopidogrel + ASA × 21–90 days',
              cor: 'COR 1',
              loe: 'LOE A',
              trials: 'CHANCE / POINT',
              qualifier: 'Rec 4.8.12 recommends 21 days followed by SAPT',
            ),
            AntiplateletRegimenOption(
              regimen: 'Ticagrelor + ASA × 30 days',
              cor: 'COR 2b',
              loe: 'LOE B-R',
              trials: 'THALES',
              qualifier: 'Alternative (<24h, NIHSS ≤5 or ABCD2 ≥6 / ≥50% stenosis)',
            ),
          ],
          evidence: const EvidenceTag(
            section: 'Figure 4 (p. e379) · Sec 4.8 Recs 12–13',
            cor: 'COR 1 / COR 2b',
            loe: 'LOE A / B-R',
            trials: 'CHANCE / POINT / THALES',
            rationaleSummary:
                'Early clopidogrel + aspirin within 24h reduces 90-day recurrent stroke (COR 1 A); Rec 4.8.12 recommends 21 days followed by SAPT based on POINT 21-day change-point analysis.',
          ),
          eligibleForRevascularization: false,
          resolvedLknUnder24Hr: true,
          resolvedNihssLe3OrAbcd2Ge4: true,
          resolvedNihss4To5: null,
          resolvedAtheroOver50: state.atheroOver50Percent,
          resolvedLkn24To72AndMinor: null,
          resolvedCyp2c19LofCarrier: state.cyp2c19LofCarrier,
          rec4812ClarificationNote: rec4812Note,
        );
      }

      // A2. NIHSS <= 3 or ABCD2 >= 4 == NO -> NIHSS 4–5 node
      trail.add(AntiplateletFlowchartNode.nihss4To5);
      final isNihss4To5 = latestNihss != null && latestNihss >= 4 && latestNihss <= 5;
      if (isNihss4To5) {
        trail.add(AntiplateletFlowchartNode.daptInspiresThales);
        return AntiplateletFlowchartResult(
          outcome: AntiplateletFlowchartOutcome.daptNihss4To5Early,
          activeNodes: trail,
          therapyCategory: 'DAPT',
          headline:
              'DAPT (NIHSS 4–5, <24h): Clopidogrel + ASA × 21d (INSPIRES) or Ticagrelor + ASA × 30d (THALES)',
          detail:
              'NIHSS 4–5 within 24h (non-revascularized): '
              '• Clopidogrel (300 mg load, then 75 mg/d) + Aspirin × 21 days followed by SAPT is reasonable in patients with presumed atherosclerotic cause (≥50% stenosis or presumed LAA; COR 2a, LOE B-R, INSPIRES). '
              '• OR Ticagrelor (180 mg load, then 90 mg BID) + Aspirin × 30 days may be considered (COR 2b, LOE B-R, THALES). '
              'Avoid triple antiplatelet therapy (COR 3: Harm, TARDIS).',
          regimens: const [
            AntiplateletRegimenOption(
              regimen: 'Clopidogrel + ASA × 21 days',
              cor: 'COR 2a',
              loe: 'LOE B-R',
              trials: 'INSPIRES',
              qualifier: 'Patients with presumed athero (followed by SAPT)',
            ),
            AntiplateletRegimenOption(
              regimen: 'Ticagrelor + ASA × 30 days',
              cor: 'COR 2b',
              loe: 'LOE B-R',
              trials: 'THALES',
              qualifier: 'Alternative (Sec 4.8 Rec 13)',
            ),
          ],
          evidence: const EvidenceTag(
            section: 'Figure 4 (p. e379) · Sec 4.8 Recs 13–14',
            cor: 'COR 2a / COR 2b',
            loe: 'LOE B-R',
            trials: 'INSPIRES / THALES',
            rationaleSummary:
                'INSPIRES demonstrated lower 90-day recurrent stroke with clopidogrel + ASA × 21d in NIHSS 4–5 (<24h) with presumed atherosclerosis (HR 0.79); THALES supports ticagrelor + ASA × 30d (COR 2b).',
          ),
          eligibleForRevascularization: false,
          resolvedLknUnder24Hr: true,
          resolvedNihssLe3OrAbcd2Ge4: false,
          resolvedNihss4To5: true,
          resolvedAtheroOver50: state.atheroOver50Percent,
          resolvedLkn24To72AndMinor: null,
          resolvedCyp2c19LofCarrier: state.cyp2c19LofCarrier,
        );
      }

      // A3. NIHSS > 5 (< 24h) -> SAPT
      trail.add(AntiplateletFlowchartNode.saptFromNihssGt5);
      return AntiplateletFlowchartResult(
        outcome: AntiplateletFlowchartOutcome.sapt,
        activeNodes: trail,
        therapyCategory: 'SAPT',
        headline: 'SAPT — Single Antiplatelet Therapy (NIHSS > 5)',
        detail:
            'Patient has NIHSS > 5 (outside minor stroke DAPT trials CHANCE, POINT, INSPIRES, and THALES). '
            'Initiate Single Antiplatelet Therapy (e.g., oral Aspirin within 24–48h once ICH is excluded, COR 1 LOE A, IST/CAST; individualize per Sec 4.8 Recs 5–6). '
            'Avoid triple antiplatelet therapy (COR 3: Harm, TARDIS).',
        regimens: const [
          AntiplateletRegimenOption(
            regimen: 'SAPT (Single Antiplatelet Therapy — e.g., Aspirin)',
            cor: 'COR 1',
            loe: 'LOE A',
            trials: 'IST / CAST',
            qualifier: 'Initiate within 24–48h after ICH excluded (Sec 4.8 Recs 1, 5)',
          ),
        ],
        evidence: const EvidenceTag(
          section: 'Figure 4 (p. e379) · Sec 4.8 Recs 1, 5, 6',
          cor: 'COR 1',
          loe: 'LOE A',
          trials: 'IST / CAST',
          rationaleSummary:
              'Moderate-to-severe strokes (NIHSS >5) lack trial evidence for early DAPT and carry higher hemorrhagic transformation risk; use SAPT.',
        ),
        eligibleForRevascularization: false,
        resolvedLknUnder24Hr: true,
        resolvedNihssLe3OrAbcd2Ge4: false,
        resolvedNihss4To5: false,
        resolvedAtheroOver50: state.atheroOver50Percent,
        resolvedLkn24To72AndMinor: null,
        resolvedCyp2c19LofCarrier: state.cyp2c19LofCarrier,
      );
    }

    // =========================================================================
    // BRANCH B: LKN >= 24 hr (LKN < 24 hr == NO)
    // =========================================================================
    trail.add(AntiplateletFlowchartNode.atheroOver50);

    if (state.atheroOver50Percent == null) {
      return AntiplateletFlowchartResult(
        outcome: AntiplateletFlowchartOutcome.pendingInputs,
        activeNodes: trail,
        therapyCategory: 'Pending',
        headline: 'Confirm Presumed Atherosclerosis (>50% Stenosis)',
        detail:
            'For LKN ≥ 24 hr, tap YES if symptomatic intracranial/extracranial atherosclerosis (>50% stenosis) is present to evaluate late 24–72h INSPIRES DAPT, or NO for SAPT.',
        regimens: const [],
        evidence: const EvidenceTag(
          section: 'Figure 4 (p. e379) · Sec 4.8 Rec 14',
          cor: 'COR 2a (if met)',
          loe: 'LOE B-R',
          trials: 'INSPIRES',
        ),
        eligibleForRevascularization: false,
        resolvedLknUnder24Hr: false,
        resolvedNihssLe3OrAbcd2Ge4: null,
        resolvedNihss4To5: null,
        resolvedAtheroOver50: null,
        resolvedLkn24To72AndMinor: null,
        resolvedCyp2c19LofCarrier: state.cyp2c19LofCarrier,
      );
    }

    // B1. Athero (>50%) == NO -> SAPT
    if (state.atheroOver50Percent == false) {
      trail.add(AntiplateletFlowchartNode.saptFromNoAthero);
      return AntiplateletFlowchartResult(
        outcome: AntiplateletFlowchartOutcome.sapt,
        activeNodes: trail,
        therapyCategory: 'SAPT',
        headline: 'SAPT — Single Antiplatelet Therapy (LKN ≥ 24h, No >50% Athero)',
        detail:
            'Beyond 24 hours without presumed symptomatic atherosclerosis (>50% stenosis), initiate Single Antiplatelet Therapy (SAPT; e.g., Aspirin within 48h, COR 1 LOE A, IST/CAST). '
            'Individualize long-term antiplatelet choice per Sec 4.8 Recs 5–6.',
        regimens: const [
          AntiplateletRegimenOption(
            regimen: 'SAPT (Single Antiplatelet Therapy — e.g., Aspirin)',
            cor: 'COR 1',
            loe: 'LOE A',
            trials: 'IST / CAST',
            qualifier: 'No >50% atherosclerotic stenosis beyond 24h (Figure 4)',
          ),
        ],
        evidence: const EvidenceTag(
          section: 'Figure 4 (p. e379) · Sec 4.8 Recs 1, 5, 6',
          cor: 'COR 1',
          loe: 'LOE A',
          trials: 'IST / CAST',
        ),
        eligibleForRevascularization: false,
        resolvedLknUnder24Hr: false,
        resolvedNihssLe3OrAbcd2Ge4: null,
        resolvedNihss4To5: null,
        resolvedAtheroOver50: false,
        resolvedLkn24To72AndMinor: null,
        resolvedCyp2c19LofCarrier: state.cyp2c19LofCarrier,
      );
    }

    // B2. Athero (>50%) == YES -> LKN 24–72 hr + (NIHSS <= 5 or ABCD2 >= 4)
    trail.add(AntiplateletFlowchartNode.lkn24To72AndMinor);

    final bool? meetsSeverityLe5OrAbcd2;
    if ((latestNihss != null && latestNihss <= 5) ||
        state.isHighRiskTiaAbcd2Ge4 == true) {
      meetsSeverityLe5OrAbcd2 = true;
    } else if (latestNihss != null && latestNihss > 5) {
      meetsSeverityLe5OrAbcd2 = false;
    } else if (state.isHighRiskTiaAbcd2Ge4 == false) {
      meetsSeverityLe5OrAbcd2 = null;
    } else {
      meetsSeverityLe5OrAbcd2 = null;
    }

    final bool? meetsLate24To72AndMinor;
    if (state.lkn24To72Hours == false || meetsSeverityLe5OrAbcd2 == false) {
      meetsLate24To72AndMinor = false;
    } else if (state.lkn24To72Hours == true && meetsSeverityLe5OrAbcd2 == true) {
      meetsLate24To72AndMinor = true;
    } else {
      meetsLate24To72AndMinor = null;
    }

    if (meetsLate24To72AndMinor == null) {
      return AntiplateletFlowchartResult(
        outcome: AntiplateletFlowchartOutcome.pendingInputs,
        activeNodes: trail,
        therapyCategory: 'Pending',
        headline: 'Confirm LKN 24–72 hr & NIHSS ≤ 5 (or ABCD2 ≥ 4)',
        detail:
            'Symptomatic atherosclerosis (>50%) is present beyond 24h. Confirm whether LKN is within 24–72 hours AND NIHSS ≤ 5 (or high-risk TIA ABCD2 ≥ 4) for INSPIRES DAPT.',
        regimens: const [],
        evidence: const EvidenceTag(
          section: 'Figure 4 (p. e379) · Sec 4.8 Rec 14',
          cor: 'COR 2a (if met)',
          loe: 'LOE B-R',
          trials: 'INSPIRES',
        ),
        eligibleForRevascularization: false,
        resolvedLknUnder24Hr: false,
        resolvedNihssLe3OrAbcd2Ge4: null,
        resolvedNihss4To5: null,
        resolvedAtheroOver50: true,
        resolvedLkn24To72AndMinor: null,
        resolvedCyp2c19LofCarrier: state.cyp2c19LofCarrier,
      );
    }

    if (meetsLate24To72AndMinor) {
      trail.add(AntiplateletFlowchartNode.daptLateInspires);
      return AntiplateletFlowchartResult(
        outcome: AntiplateletFlowchartOutcome.daptLate24To72hAthero,
        activeNodes: trail,
        therapyCategory: 'DAPT',
        headline: 'DAPT (24–72h + Athero >50%): Clopidogrel + Aspirin × 21 Days',
        detail:
            'Presumed atherosclerotic cause (>50% stenosis) with LKN 24–72 hr and NIHSS ≤5 or high-risk TIA (ABCD2 ≥4): '
            'Clopidogrel (300 mg load, then 75 mg/d) + Aspirin × 21 days followed by SAPT is reasonable to reduce 90-day recurrent stroke (INSPIRES: 7.3% vs 9.2%, HR 0.79, P=0.008). '
            'Avoid triple antiplatelet therapy (COR 3: Harm, TARDIS).',
        regimens: const [
          AntiplateletRegimenOption(
            regimen: 'Clopidogrel + ASA × 21 days',
            cor: 'COR 2a',
            loe: 'LOE B-R',
            trials: 'INSPIRES',
            qualifier: 'Followed by SAPT (Sec 4.8 Rec 14)',
          ),
        ],
        evidence: const EvidenceTag(
          section: 'Figure 4 (p. e379) · Sec 4.8 Rec 14',
          cor: 'COR 2a',
          loe: 'LOE B-R',
          trials: 'INSPIRES',
          rationaleSummary:
              'INSPIRES established benefit of 21-day clopidogrel + aspirin up to 72 hours after onset in minor AIS (NIHSS ≤5) or high-risk TIA (ABCD2 ≥4) with presumed symptomatic atherosclerosis (>50%).',
        ),
        eligibleForRevascularization: false,
        resolvedLknUnder24Hr: false,
        resolvedNihssLe3OrAbcd2Ge4: null,
        resolvedNihss4To5: null,
        resolvedAtheroOver50: true,
        resolvedLkn24To72AndMinor: true,
        resolvedCyp2c19LofCarrier: state.cyp2c19LofCarrier,
      );
    }

    // B3. Athero (>50%) == YES, but outside 24–72 hr OR NIHSS > 5 -> SAPT
    trail.add(AntiplateletFlowchartNode.saptFromOutside24To72);
    return AntiplateletFlowchartResult(
      outcome: AntiplateletFlowchartOutcome.sapt,
      activeNodes: trail,
      therapyCategory: 'SAPT',
      headline:
          'SAPT — Single Antiplatelet Therapy (Outside 24–72h / NIHSS ≤ 5 Criteria)',
      detail:
          'Does not meet INSPIRES 24–72h minor stroke/TIA criteria (either LKN > 72h or NIHSS > 5 without high-risk TIA). '
          'Use Single Antiplatelet Therapy (SAPT) and optimize secondary vascular risk-factor management (Sec 4.8 Recs 1, 5–6).',
      regimens: const [
        AntiplateletRegimenOption(
          regimen: 'SAPT (Single Antiplatelet Therapy — e.g., Aspirin)',
          cor: 'COR 1',
          loe: 'LOE A',
          trials: 'IST / CAST',
          qualifier: 'Outside INSPIRES 24–72h / NIHSS ≤5 criteria (Figure 4)',
        ),
      ],
      evidence: const EvidenceTag(
        section: 'Figure 4 (p. e379) · Sec 4.8 Recs 1, 5, 6',
        cor: 'COR 1',
        loe: 'LOE A',
        trials: 'IST / CAST',
      ),
      eligibleForRevascularization: false,
      resolvedLknUnder24Hr: false,
      resolvedNihssLe3OrAbcd2Ge4: null,
      resolvedNihss4To5: null,
      resolvedAtheroOver50: true,
      resolvedLkn24To72AndMinor: false,
      resolvedCyp2c19LofCarrier: state.cyp2c19LofCarrier,
    );
  }

  // ===========================================================================
  // ADULT PATHWAY (2026 AHA/ASA AIS + 2022 AHA/ASA ICH STOP-GATE)
  // ===========================================================================
  DecisionEvaluation _evaluateAdult({
    required int? latestNihss,
    required LkwWindowCategory? window,
    required CaseDecisionState state,
  }) {
    final imaging = <ClinicalActionCard>[];
    final nextSteps = <ClinicalActionCard>[];

    // 1. IMMEDIATE ICH STOP-GATE (2022 AHA/ASA ICH Guideline — Greenberg et al.)
    final effectiveAbsolute = state.effectiveAbsoluteContraindications;
    final effectiveRelative = state.effectiveRelativeContraindications;
    if (state.ncctShowsIch == true ||
        effectiveAbsolute.contains('ich_on_ncct')) {
      return _buildAdultIchStopGate(state);
    }

    // Collect Tier 3 Absolute & Tier 2 Relative Contraindications
    // (including auto-wired INR > 1.7, aPTT > 40 s, and DOAC < 48 h)
    final hitReasons = effectiveAbsolute
        .map((id) => findContraindicationById(id)?.shortTitle ?? id)
        .toList();
    final relativeReasons = effectiveRelative
        .map((id) => findContraindicationById(id)?.shortTitle ?? id)
        .toList();

    // Baseline Mandatory Checks (Sec 4.6.1 Recs 5-6, 10; Sec 3.2 Recs 1-3)
    if (!state.glucoseChecked) {
      nextSteps.add(
        const ClinicalActionCard(
          title: 'Obtain STAT Point-of-Care Blood Glucose',
          detail:
              'Mandatory before IVT: urgently treat severe hypoglycemia (<50 mg/dL) or severe hyperglycemia (>400 mg/dL) and reassess; administer IVT if disabling deficits persist. Do NOT delay IVT for CBC/coags if no suspicion of abnormality (COR 2a B-NR), and do NOT delay CTA/CTP for creatinine (COR 1 B-NR).',
          urgency: ActionUrgency.critical,
          evidence: EvidenceTag(
            section: 'Sec 4.6.1 Recs 5–6, 10 · Sec 4.5 Recs 1–3 · Sec 3.2 Rec 3',
            cor: 'COR 1',
            loe: 'LOE B-NR',
            rationaleSummary:
                'Glucose is the only mandatory pre-IVT lab; in-hospital hypoglycemia (<60 mg/dL) must be treated (§4.5.1, COR 1 C-LD), persistent hyperglycemia target 140–180 mg/dL (§4.5.2, COR 2a C-LD), and intensive IV insulin 80–130 mg/dL is COR 3: No Benefit A (§4.5.3, SHINE).',
          ),
        ),
      );
    }

    if (state.ncctShowsIch == null) {
      imaging.add(
        const ClinicalActionCard(
          title: 'STAT Non-Contrast Head CT or Rapid MRI (Target ≤25 min)',
          detail:
              'Rule out ICH and assess ASPECTS immediately. Within 0–4.5h, initiate IVT as quickly as possible after NCCT/MRI without waiting for CTA/MRA or CTP.',
          urgency: ActionUrgency.critical,
          evidence: EvidenceTag(
            section: 'Sec 3.2 Recs 1–2 · Sec 4.6.1 Rec 2',
            cor: 'COR 1',
            loe: 'LOE A',
            rationaleSummary:
                'Door-to-imaging target is ≤25 min (COR 1 B-NR). Mild-to-moderate early ischemic change does not preclude IVT (COR 1 A).',
          ),
        ),
      );
    }

    // Disabling Deficit Gate for Minor Stroke (NIHSS 0-5; Table 4 BATHE)
    final requiresDisablingGate = latestNihss != null && latestNihss <= 5;
    final hasLvoTarget = state.hasAnyEvtTargetOcclusion;

    // -------------------------------------------------------------------------
    // 2. IV THROMBOLYSIS (IVT) EVALUATION (Sec 4.6.1–4.6.3, Table 3, 4, 7, 8, 9)
    // -------------------------------------------------------------------------
    late final IvtDecisionStatus ivtStatus;
    late final String ivtHeadline;
    late final String ivtDetail;
    late final EvidenceTag ivtEvidence;

    if (hitReasons.isNotEmpty) {
      final hasBpRefractory =
          effectiveAbsolute.contains('vital_bp_refractory');
      final bpOnly = hasBpRefractory && effectiveAbsolute.length == 1;
      ivtStatus = IvtDecisionStatus.contraindicatedShortCircuit;
      ivtHeadline = 'IVT CONTRAINDICATED — Short-Circuit to EVT / Medical';
      ivtDetail = bpOnly
          ? 'Objective Vital Exclusion present (${hitReasons.join(", ")}). BP must be safely lowered and maintained <185/110 mmHg before IVT — do NOT administer Tenecteplase or Alteplase. Proceed immediately to EVT evaluation below.'
          : 'Absolute IVT Exclusion present (${hitReasons.join(", ")}). Do NOT administer Tenecteplase or Alteplase. Proceed immediately to EVT evaluation below.';
      ivtEvidence = EvidenceTag(
        section: bpOnly
            ? '2026 Sec 4.3 Rec 5 · Table 8'
            : (hasBpRefractory
                ? '2026 Table 8 (Tier 3 · e367) · Sec 4.3 Rec 5'
                : '2026 Table 8 (Tier 3 Absolute · e367)'),
        cor: bpOnly ? 'Absolute Exclusion' : 'Absolute Contraindication',
        loe: bpOnly ? 'LOE B-NR' : 'Table 8',
        rationaleSummary: bpOnly
            ? 'Pre-IVT BP must be <185/110 mmHg (COR 1 B-NR); refractory hypertension short-circuits IVT so EVT mobilization is not delayed.'
            : 'Objective coagulopathy/BP cutoffs and Table 8 Tier 3 items carry high hemorrhagic risk and short-circuit IV thrombolysis immediately so EVT mobilization is not delayed.',
        fdaLabelNote: hasBpRefractory
            ? 'TNKase FDA Sec 5.1 (Rev 02/2025) also flags SBP >175 mmHg or DBP >110 mmHg as a bleeding precaution.'
            : null,
      );
    } else if (requiresDisablingGate && state.disablingDeficit == false) {
      ivtStatus = IvtDecisionStatus.minorNonDisablingNoIvt;
      ivtHeadline = 'Minor Non-Disabling Stroke (NIHSS $latestNihss) — IVT Not Recommended';
      ivtDetail =
          'For mild non-disabling AIS (NIHSS 0–5, BATHE ADLs intact) within 4.5h, IVT has not shown superiority over Dual Antiplatelet Therapy (DAPT) and increases bleeding. Prioritize early DAPT once ICH is excluded.';
      ivtEvidence = const EvidenceTag(
        section: 'Sec 4.6.1 Rec 8 · Table 4 (BATHE)',
        cor: 'COR 3: No Benefit',
        loe: 'LOE B-R',
        trials: 'PRISMS / ARAMIS / TEMPO-2 / PUMICE',
        rationaleSummary:
            'ARAMIS showed DAPT is noninferior to IVT in minor non-disabling AIS with fewer bleeding events; TEMPO-2 showed no benefit of TNK even with occlusion in non-disabling minor stroke.',
      );
      nextSteps.add(_buildMinorStrokeDaptCard(latestNihss: latestNihss, window: window));
    } else if (requiresDisablingGate && state.disablingDeficit == null) {
      ivtStatus = IvtDecisionStatus.pendingInputs;
      ivtHeadline = 'Assess Disabling Deficit — BATHE Criteria (NIHSS $latestNihss)';
      ivtDetail =
          'NIHSS is 0–5. Determine whether deficits prevent basic ADLs (BATHE: Bathing/dressing, Ambulating, Toileting, Hygiene, Eating) or return to work. Clearly disabling (Table 4): complete hemianopsia (≥2), severe aphasia (≥2), severe neglect/extinction (≥2), or motor weakness limiting effort against gravity (≥2).';
      ivtEvidence = const EvidenceTag(
        section: 'Sec 4.6.1 Recs 1 & 8 · Table 4',
        cor: 'COR 1 / 3: No Benefit',
        loe: 'LOE A / B-R',
        trials: 'PRISMS / ARAMIS',
        rationaleSummary:
            'Disabling deficits remain eligible for IVT regardless of low NIHSS score (COR 1 A); non-disabling deficits receive DAPT instead of IVT (COR 3: No Benefit B-R).',
      );
    } else if (window == null) {
      ivtStatus = IvtDecisionStatus.pendingInputs;
      ivtHeadline = 'Set LKW Time or Categorical Window';
      ivtDetail =
          'Set Last Known Well (or manual time window) in the Clock tab to evaluate IVT and EVT candidacy.';
      ivtEvidence = const EvidenceTag(
        section: 'Sec 4.6.1–4.6.3',
        cor: 'COR 1',
        loe: 'LOE A',
      );
    } else if (window == LkwWindowCategory.over24h) {
      ivtStatus = IvtDecisionStatus.outsideIvtWindow;
      ivtHeadline = 'Outside IV Thrombolysis Window (> 24h)';
      ivtDetail =
          'Beyond standard (0–4.5h) and extended (4.5–24h) IVT windows. Focus on secondary prevention, etiology workup, and supportive care.';
      ivtEvidence = const EvidenceTag(
        section: 'Sec 4.6.3',
        cor: 'COR 3: No Benefit',
        loe: 'LOE C-EO',
        rationaleSummary: 'No graded IVT pathway exists beyond 24 hours from LKW.',
      );
    } else if (window == LkwWindowCategory.under4_5h) {
      if (!state.contraindicationsCleared) {
        ivtStatus = IvtDecisionStatus.pendingInputs;
        ivtHeadline = 'Screen Rapid-Fire Table 8 Contraindications (< 4.5h)';
        ivtDetail =
            'Patient is within the unified 0–4.5h adult IVT window. Tap any Tier 3 Absolute Contraindication below to short-circuit, or tap "NONE PRESENT — CLEAR FOR IVT".';
        ivtEvidence = const EvidenceTag(
          section: 'Sec 4.6.1 Recs 1–2 · Table 8',
          cor: 'COR 1',
          loe: 'LOE A',
          trials: 'NINDS / ECASS III / AcT',
          rationaleSummary:
              '2026 AHA/ASA unified 0–4.5h adult IVT (removing legacy 3–4.5h ECASS III exclusion tiers).',
        );
      } else {
        ivtStatus = IvtDecisionStatus.eligibleAcuteWindow;
        ivtHeadline = 'IVT ELIGIBLE — Unified 0–4.5h Window (TNK or Alteplase)';
        ivtDetail =
            'Tenecteplase 0.25 mg/kg single IV bolus over 5s (max 25 mg; Table 7 weight tiers) OR Alteplase 0.9 mg/kg (max 90 mg; 10% bolus over 1m, 90% over 60m) recommended with COR 1 A parity. Do NOT use Tenecteplase 0.4 mg/kg (COR 3: No Benefit A). Do NOT delay IVT for CTA/CTP.';
        ivtEvidence = const EvidenceTag(
          section: 'Sec 4.6.1 Recs 1–2 · Sec 4.6.2 Recs 1–2 · Table 7',
          cor: 'COR 1',
          loe: 'LOE A',
          trials: 'AcT / ATTEST-2 / TRACE-2 / TASTE / ORIGINAL',
          rationaleSummary:
              'Unified 0–4.5h adult window (legacy 3–4.5h ECASS III exclusions removed). Tenecteplase 0.25 mg/kg and Alteplase 0.9 mg/kg have full parity. Never use the ambiguous term "tPA"; verify AIS 25 mg stroke vial (not 50 mg STEMI dose). Flush dextrose lines with 0.9% NaCl before AND after Tenecteplase bolus.',
          fdaLabelNote:
              'TNKase FDA Label (Rev 02/2025): Sec 2.1 approves 0–3h (3–4.5h is guideline-supported off-label). Sec 5.1 flags BP >175/110 mmHg as bleeding precaution. Sec 2.4–2.5: flush dextrose IV lines with 0.9% NaCl before & after 5s bolus; max AIS dose 25 mg (never use 50 mg STEMI dose).',
        );
      }
    } else if (window == LkwWindowCategory.wakeUpUnknown) {
      imaging.add(
        const ClinicalActionCard(
          title: 'STAT Rapid MRI (DWI/FLAIR) or Automated CTP / MRI-PWI',
          detail:
              'Wake-up/unknown onset requires MRI DWI (<1/3 MCA) + no marked FLAIR change if ≤4.5h from recognition (COR 2a B-R, WAKE-UP) OR automated perfusion mismatch if ≤9h from sleep midpoint & non-EVT (COR 2a B-R, EXTEND). NCCT alone is NOT recommended (TWIST neutral).',
          urgency: ActionUrgency.critical,
          evidence: EvidenceTag(
            section: 'Sec 3.2 Recs 6–7 · Sec 4.6.3 Recs 1–2 · Table 3',
            cor: 'COR 2a',
            loe: 'LOE B-R',
            trials: 'WAKE-UP / THAWS / EXTEND / TWIST',
          ),
        ),
      );
      if (state.advancedImaging == AdvancedImagingResult.notDone) {
        ivtStatus = IvtDecisionStatus.needsAdvancedImaging;
        ivtHeadline = 'Advanced Imaging Required — Wake-Up / Unknown Onset';
        ivtDetail =
            'Obtain Rapid Brain MRI (DWI <1/3 MCA + no FLAIR within ≤4.5h recognition) or automated CTP/MRI-PWI (salvageable penumbra within ≤9h sleep midpoint). NCCT alone is NOT recommended (TWIST).';
        ivtEvidence = const EvidenceTag(
          section: 'Sec 4.6.3 Recs 1–2 · Table 3',
          cor: 'COR 2a',
          loe: 'LOE B-R',
          trials: 'WAKE-UP / THAWS / EXTEND',
          rationaleSummary:
              'NCCT-only wake-up IVT (TWIST) was neutral and is explicitly not recommended by 2026 AHA/ASA.',
          fdaLabelNote:
              'Wake-up / unknown onset IVT is off-label per TNKase FDA Label (Rev 02/2025; approved 0–3h known onset).',
        );
      } else if (state.advancedImaging == AdvancedImagingResult.mriDwiFlairMismatch) {
        if (!state.contraindicationsCleared) {
          ivtStatus = IvtDecisionStatus.pendingInputs;
          ivtHeadline = 'DWI-FLAIR Mismatch Present — Clear Table 8 Contraindications';
          ivtDetail =
              'MRI DWI (<1/3 MCA) without marked FLAIR change within ≤4.5h of recognition supports wake-up IVT (COR 2a B-R). Clear Tier 3 absolute contraindications below.';
          ivtEvidence = const EvidenceTag(
            section: 'Sec 4.6.3 Rec 1 · Table 3',
            cor: 'COR 2a',
            loe: 'LOE B-R',
            trials: 'WAKE-UP / THAWS',
            fdaLabelNote:
                'Off-label per TNKase FDA Label (Rev 02/2025; approved 0–3h known onset).',
          );
        } else {
          ivtStatus = IvtDecisionStatus.eligibleExtendedOrWakeUp;
          ivtHeadline = 'IVT CANDIDATE — Wake-Up / Unknown Onset (MRI DWI-FLAIR Mismatch)';
          ivtDetail =
              'MRI DWI lesion <1/3 MCA territory with no marked FLAIR hyperintensity (SIR <1.2) within ≤4.5h of symptom recognition supports IVT.';
          ivtEvidence = const EvidenceTag(
            section: 'Sec 4.6.3 Rec 1 · Table 3',
            cor: 'COR 2a',
            loe: 'LOE B-R',
            trials: 'WAKE-UP / THAWS',
            rationaleSummary:
                'WAKE-UP demonstrated higher 90-day mRS 0–1 (53.3% vs 41.8%, P=0.02) using MRI DWI-FLAIR mismatch within 4.5h of symptom recognition.',
            fdaLabelNote:
                'Off-label per TNKase FDA Label (Rev 02/2025; approved 0–3h known onset). Flush dextrose lines with 0.9% NaCl before & after bolus.',
          );
        }
      } else if (state.advancedImaging == AdvancedImagingResult.ctpFavorable) {
        if (hasLvoTarget && state.evtAvailable) {
          ivtStatus = IvtDecisionStatus.outsideIvtWindow;
          ivtHeadline = 'Wake-Up LVO With Rapid EVT Available — Prioritize Direct EVT';
          ivtDetail =
              'Sec 4.6.3 Rec 2 (EXTEND, COR 2a B-R) applies to non-EVT patients, and TIMELESS/CHABLIS-T II showed no functional benefit for 4.5–24h IVT before rapid EVT. Toggle "EVT Unavailable / Delayed" below if EVT cannot be performed promptly (TRACE-III COR 2b), or check MRI DWI-FLAIR if ≤4.5h from recognition.';
          ivtEvidence = const EvidenceTag(
            section: 'Sec 4.6.3 Recs 2–3 · Table 3',
            cor: 'Prioritize EVT',
            loe: 'LOE B-R',
            trials: 'TIMELESS / CHABLIS-T II / TRACE-III',
            rationaleSummary:
                'In 4.5–24h LVO with rapid EVT available, bridging IVT did not improve 90-day mRS in TIMELESS; reserve 4.5–24h LVO IVT (TRACE-III, COR 2b) for unavailable/delayed EVT.',
          );
        } else if (!state.contraindicationsCleared) {
          ivtStatus = IvtDecisionStatus.pendingInputs;
          ivtHeadline = 'Salvageable Penumbra Present — Clear Table 8 Contraindications';
          ivtDetail =
              'Automated perfusion shows salvageable penumbra. Clear Tier 3 absolute contraindications below to finalize extended IVT candidacy.';
          ivtEvidence = EvidenceTag(
            section: hasLvoTarget ? 'Sec 4.6.3 Rec 3 · Table 3' : 'Sec 4.6.3 Rec 2 · Table 3',
            cor: hasLvoTarget ? 'COR 2b' : 'COR 2a',
            loe: 'LOE B-R',
            trials: hasLvoTarget ? 'TRACE-III' : 'EXTEND / ECASS-4 / EPITHET',
            fdaLabelNote:
                'Off-label per TNKase FDA Label (Rev 02/2025; approved 0–3h known onset).',
          );
        } else if (hasLvoTarget && !state.evtAvailable) {
          ivtStatus = IvtDecisionStatus.eligibleExtendedOrWakeUp;
          ivtHeadline = 'IVT MAY BE CONSIDERED — LVO + Penumbra Without EVT (TRACE-III)';
          ivtDetail =
              'LVO with salvageable penumbra (mismatch volume [penumbra − core] >15 mL, ratio >1.8, core <70 mL) when EVT is unavailable or delayed; administer IVT directed by thrombolysis experts.';
          ivtEvidence = const EvidenceTag(
            section: 'Sec 4.6.3 Rec 3 · Table 3',
            cor: 'COR 2b',
            loe: 'LOE B-R',
            trials: 'TRACE-III (vs neutral TIMELESS / CHABLIS-T II)',
            rationaleSummary:
                'TRACE-III showed improved 90-day mRS 0–1 (33.0% vs 24.2%, RR 1.37) with TNK in 4.5–24h LVO when EVT was unavailable. Uses mismatch volume (penumbra − core) >15 mL per supportive text p. e344.',
            fdaLabelNote:
                'Off-label per TNKase FDA Label (Rev 02/2025; approved 0–3h). Flush dextrose lines with 0.9% NaCl before & after bolus.',
          );
        } else {
          ivtStatus = IvtDecisionStatus.eligibleExtendedOrWakeUp;
          ivtHeadline = 'IVT CANDIDATE — Wake-Up ≤9h Sleep Midpoint (Perfusion Mismatch)';
          ivtDetail =
              'Not EVT-eligible, within ≤9h of midpoint of sleep, with salvageable penumbra on automated perfusion (EXTEND: ratio >1.2, penumbra − core >10 mL, core <70 mL; Tmax >6s, rCBF <30%).';
          ivtEvidence = const EvidenceTag(
            section: 'Sec 4.6.3 Rec 2 · Table 3',
            cor: 'COR 2a',
            loe: 'LOE B-R',
            trials: 'EXTEND / ECASS-4 / EPITHET',
            rationaleSummary:
                'IPD meta-analysis of EXTEND + EPITHET + ECASS-4 showed aOR 1.86 for 90-day mRS 0–1 in perfusion-selected non-EVT patients within 4.5–9h or ≤9h from midpoint of sleep.',
            fdaLabelNote:
                'Off-label per TNKase FDA Label (Rev 02/2025; approved 0–3h).',
          );
        }
      } else {
        ivtStatus = IvtDecisionStatus.outsideIvtWindow;
        ivtHeadline = 'Not Eligible for Wake-Up / Extended IVT (No Favorable Mismatch)';
        ivtDetail =
            'Advanced imaging (${state.advancedImaging.label}) does not satisfy Table 3 DWI-FLAIR or automated perfusion mismatch criteria. Evaluate EVT below.';
        ivtEvidence = const EvidenceTag(
          section: 'Sec 4.6.3 · Table 3',
          cor: 'COR 3: No Benefit',
          loe: 'LOE B-R',
          trials: 'WAKE-UP / EXTEND',
        );
      }
    } else if (window.isExtendedIvt4_5To9h) {
      // 4.5–6h AND 6–9h (both inside 4.5–9h extended perfusion IVT window)
      if (hasLvoTarget && state.evtAvailable) {
        ivtStatus = IvtDecisionStatus.outsideIvtWindow;
        ivtHeadline = '${window.shortLabel} LVO + Rapid EVT Available — Prioritize Direct EVT';
        ivtDetail =
            'Sec 4.6.3 Rec 2 (EXTEND, COR 2a B-R) applies when NOT EVT-eligible; TIMELESS & CHABLIS-T II showed no functional benefit for 4.5–24h IVT before rapid EVT. If EVT is unavailable/delayed, toggle "EVT Unavailable" below to evaluate TRACE-III IVT (COR 2b B-R).';
        ivtEvidence = const EvidenceTag(
          section: 'Sec 4.6.3 Recs 2–3 · Sec 4.7.1',
          cor: 'Prioritize EVT',
          loe: 'LOE B-R',
          trials: 'TIMELESS / CHABLIS-T II / TRACE-III',
          rationaleSummary:
              'Beyond 4.5h, rapid EVT is prioritized over bridging IVT; TRACE-III (COR 2b) applies when EVT cannot be delivered.',
        );
      } else {
        imaging.add(
          ClinicalActionCard(
            title: 'STAT Automated Perfusion Imaging (CTP or MRI-PWI)',
            detail: hasLvoTarget
                ? 'Evaluate TRACE-III mismatch (ratio >1.8, mismatch volume [penumbra − core] >15 mL, core <70 mL) for 4.5–24h LVO IVT when EVT is unavailable (COR 2b B-R).'
                : 'Required in 4.5–9h (non-EVT) to confirm salvageable penumbra (EXTEND: ratio >1.2, penumbra − core >10 mL, core <70 mL; Tmax >6s, rCBF <30%).',
            urgency: ActionUrgency.critical,
            evidence: EvidenceTag(
              section: 'Sec 3.2 Rec 7 · Sec 4.6.3 · Table 3',
              cor: hasLvoTarget ? 'COR 2b' : 'COR 2a',
              loe: 'LOE B-R',
              trials: hasLvoTarget ? 'TRACE-III' : 'EXTEND / ECASS-4 / EPITHET',
            ),
          ),
        );
        if (state.advancedImaging == AdvancedImagingResult.notDone) {
          ivtStatus = IvtDecisionStatus.needsAdvancedImaging;
          ivtHeadline = 'Automated Perfusion Required for ${window.shortLabel} IVT';
          ivtDetail = hasLvoTarget
              ? 'EVT marked unavailable/delayed: obtain automated CTP/MRI-PWI to evaluate TRACE-III LVO mismatch (>15 mL, ratio >1.8, core <70 mL; COR 2b B-R).'
              : 'Obtain automated CTP or MRI-PWI to evaluate 4.5–9h non-EVT salvageable penumbra (EXTEND: ratio >1.2, penumbra − core >10 mL, core <70 mL; COR 2a B-R).';
          ivtEvidence = EvidenceTag(
            section: hasLvoTarget ? 'Sec 4.6.3 Rec 3 · Table 3' : 'Sec 4.6.3 Rec 2 · Table 3',
            cor: hasLvoTarget ? 'COR 2b' : 'COR 2a',
            loe: 'LOE B-R',
            trials: hasLvoTarget ? 'TRACE-III' : 'EXTEND / ECASS-4 / EPITHET',
            fdaLabelNote:
                'Off-label per TNKase FDA Label (Rev 02/2025; approved 0–3h).',
          );
        } else if (state.advancedImaging == AdvancedImagingResult.ctpFavorable) {
          if (!state.contraindicationsCleared) {
            ivtStatus = IvtDecisionStatus.pendingInputs;
            ivtHeadline = 'Perfusion Mismatch Positive — Clear Table 8 Contraindications';
            ivtDetail =
                'Salvageable penumbra confirmed in ${window.shortLabel}. Clear Tier 3 absolute contraindications below.';
            ivtEvidence = EvidenceTag(
              section: hasLvoTarget ? 'Sec 4.6.3 Rec 3' : 'Sec 4.6.3 Rec 2',
              cor: hasLvoTarget ? 'COR 2b' : 'COR 2a',
              loe: 'LOE B-R',
              trials: hasLvoTarget ? 'TRACE-III' : 'EXTEND',
            );
          } else if (hasLvoTarget && !state.evtAvailable) {
            ivtStatus = IvtDecisionStatus.eligibleExtendedOrWakeUp;
            ivtHeadline = 'IVT MAY BE CONSIDERED — ${window.shortLabel} LVO Without EVT (TRACE-III)';
            ivtDetail =
                'LVO + salvageable penumbra (mismatch volume [penumbra − core] >15 mL, ratio >1.8, core <70 mL) when EVT is unavailable/delayed; administer IVT directed by thrombolysis experts.';
            ivtEvidence = const EvidenceTag(
              section: 'Sec 4.6.3 Rec 3 · Table 3',
              cor: 'COR 2b',
              loe: 'LOE B-R',
              trials: 'TRACE-III',
              rationaleSummary:
                  'TRACE-III (4.5–24h LVO without EVT) improved 90-day mRS 0–1 (33.0% vs 24.2%, RR 1.37). Uses mismatch volume (penumbra − core) >15 mL per supportive text p. e344.',
              fdaLabelNote:
                  'Off-label per TNKase FDA Label (Rev 02/2025; approved 0–3h). Flush dextrose lines with 0.9% NaCl before & after bolus.',
            );
          } else {
            ivtStatus = IvtDecisionStatus.eligibleExtendedOrWakeUp;
            ivtHeadline = 'IVT CANDIDATE — ${window.shortLabel} Perfusion Mismatch (Non-EVT)';
            ivtDetail =
                'Automated perfusion confirms salvageable penumbra (EXTEND: ratio >1.2, penumbra − core >10 mL, core <70 mL) in a non-EVT patient within 4.5–9h.';
            ivtEvidence = const EvidenceTag(
              section: 'Sec 4.6.3 Rec 2 · Table 3',
              cor: 'COR 2a',
              loe: 'LOE B-R',
              trials: 'EXTEND / ECASS-4 / EPITHET',
              rationaleSummary:
                  'Perfusion-selected IVT in 4.5–9h non-EVT patients significantly increases 90-day functional independence (aOR 1.86 in IPD meta-analysis).',
              fdaLabelNote:
                  'Off-label per TNKase FDA Label (Rev 02/2025; approved 0–3h). Flush dextrose lines with 0.9% NaCl before & after bolus.',
            );
          }
        } else {
          ivtStatus = IvtDecisionStatus.outsideIvtWindow;
          ivtHeadline = 'Not Eligible for ${window.shortLabel} IVT (No Perfusion Mismatch)';
          ivtDetail = state.advancedImaging == AdvancedImagingResult.mriDwiFlairMismatch
              ? 'MRI DWI-FLAIR mismatch (Sec 4.6.3 Rec 1) applies to unknown time of onset ≤4.5h from recognition; known 4.5–9h LKW requires automated perfusion mismatch (Sec 4.6.3 Rec 2).'
              : 'No salvageable penumbra on automated perfusion (${state.advancedImaging.label}). Evaluate EVT below.';
          ivtEvidence = const EvidenceTag(
            section: 'Sec 4.6.3 Rec 2 · Table 3',
            cor: 'COR 3: No Benefit',
            loe: 'LOE B-R',
            trials: 'EXTEND',
          );
        }
      }
    } else {
      // 9–24h window (LkwWindowCategory.h9To24)
      if (hasLvoTarget && !state.evtAvailable) {
        imaging.add(
          const ClinicalActionCard(
            title: 'STAT Automated Perfusion (CTP / MRI-PWI) — TRACE-III Protocol',
            detail:
                'LVO in 9–24h when EVT is unavailable/delayed: verify mismatch volume (penumbra − core) >15 mL, ratio >1.8, core <70 mL (Tmax >6s, rCBF <30%).',
            urgency: ActionUrgency.critical,
            evidence: EvidenceTag(
              section: 'Sec 3.2 Rec 7 · Sec 4.6.3 Rec 3 · Table 3',
              cor: 'COR 2b',
              loe: 'LOE B-R',
              trials: 'TRACE-III',
            ),
          ),
        );
        if (state.advancedImaging == AdvancedImagingResult.notDone) {
          ivtStatus = IvtDecisionStatus.needsAdvancedImaging;
          ivtHeadline = 'Perfusion Imaging Needed — 9–24h LVO Without EVT (TRACE-III)';
          ivtDetail =
              'EVT is unavailable/delayed. Obtain automated CTP or MRI-PWI to evaluate 4.5–24h LVO IVT (mismatch volume >15 mL, ratio >1.8, core <70 mL; COR 2b B-R).';
          ivtEvidence = const EvidenceTag(
            section: 'Sec 4.6.3 Rec 3 · Table 3',
            cor: 'COR 2b',
            loe: 'LOE B-R',
            trials: 'TRACE-III',
            fdaLabelNote:
                'Off-label per TNKase FDA Label (Rev 02/2025; approved 0–3h).',
          );
        } else if (state.advancedImaging == AdvancedImagingResult.ctpFavorable) {
          if (!state.contraindicationsCleared) {
            ivtStatus = IvtDecisionStatus.pendingInputs;
            ivtHeadline = 'TRACE-III Mismatch Positive — Clear Table 8 Contraindications';
            ivtDetail =
                'LVO + salvageable penumbra without EVT in 9–24h. Clear Tier 3 absolute contraindications below.';
            ivtEvidence = const EvidenceTag(
              section: 'Sec 4.6.3 Rec 3 · Table 3',
              cor: 'COR 2b',
              loe: 'LOE B-R',
              trials: 'TRACE-III',
            );
          } else {
            ivtStatus = IvtDecisionStatus.eligibleExtendedOrWakeUp;
            ivtHeadline = 'IVT MAY BE CONSIDERED — 9–24h LVO Without EVT (TRACE-III)';
            ivtDetail =
                'LVO + salvageable penumbra (mismatch volume [penumbra − core] >15 mL, ratio >1.8, core <70 mL) when EVT cannot be performed (or is delayed), directed by thrombolysis experts.';
            ivtEvidence = const EvidenceTag(
              section: 'Sec 4.6.3 Rec 3 · Table 3',
              cor: 'COR 2b',
              loe: 'LOE B-R',
              trials: 'TRACE-III (vs neutral TIMELESS / CHABLIS-T II)',
              rationaleSummary:
                  'TRACE-III showed 33.0% vs 24.2% 90-day mRS 0–1 (RR 1.37) with TNK in 4.5–24h LVO when EVT was unavailable. Uses mismatch volume (penumbra − core) >15 mL per supportive text p. e344.',
              fdaLabelNote:
                  'Off-label per TNKase FDA Label (Rev 02/2025; approved 0–3h). Flush dextrose lines with 0.9% NaCl before & after bolus.',
            );
          }
        } else {
          ivtStatus = IvtDecisionStatus.outsideIvtWindow;
          ivtHeadline = 'Not Eligible for 9–24h IVT (No Salvageable Penumbra)';
          ivtDetail =
              'Automated perfusion does not meet TRACE-III mismatch criteria. Focus on transfer/medical optimization.';
          ivtEvidence = const EvidenceTag(
            section: 'Sec 4.6.3 Rec 3',
            cor: 'COR 3: No Benefit',
            loe: 'LOE B-R',
            trials: 'TRACE-III',
          );
        }
      } else {
        ivtStatus = IvtDecisionStatus.outsideIvtWindow;
        ivtHeadline = 'Late Window (9–24h) — Standard / 9h IVT Window Elapsed';
        ivtDetail =
            'Prioritize EVT evaluation if LVO is present. If LVO is confirmed and EVT is unavailable or delayed, toggle "EVT Unavailable" below to evaluate TRACE-III 4.5–24h IVT (COR 2b B-R).';
        ivtEvidence = const EvidenceTag(
          section: 'Sec 4.6.3 Rec 3 · Sec 4.7.2',
          cor: 'Prioritize EVT',
          loe: 'LOE A',
          trials: 'DAWN / DEFUSE-3 / TRACE-III',
          rationaleSummary:
              'Beyond 9h, IVT is only considered (COR 2b B-R) for LVO with salvageable penumbra when EVT cannot be delivered (TRACE-III).',
        );
      }
    }

    // Vascular Imaging Action Card (Sec 3.2 Recs 3, 8, 9)
    if (state.ctaOcclusions.isEmpty &&
        state.vesselOcclusion == VesselOcclusionType.pending &&
        window != LkwWindowCategory.over24h) {
      imaging.add(
        ClinicalActionCard(
          title: 'STAT CTA / MRA Cervical & Intracranial Vessels (Arch to Vertex)',
          detail: window != null && window.isLateEvt6To24h
              ? 'Emergent CTA/MRA within 24h for EVT selection (COR 1 A); do NOT wait for serum creatinine (COR 1 B-NR). Adjunctive CTP/MRI-PWI in 6–24h can be useful if immediately available (COR 2a A) but is no longer strictly required for ASPECTS ≥6.'
              : 'Emergent CTA/MRA within 24h to identify LVO, dominant M2, or basilar occlusion without delaying IVT or waiting for creatinine (COR 1 B-NR). Perfusion imaging is NOT required in 0–6h.',
          urgency: ActionUrgency.recommended,
          evidence: const EvidenceTag(
            section: 'Sec 3.2 Recs 3, 8, 9',
            cor: 'COR 1',
            loe: 'LOE A',
            trials: 'HERMES / AURORA / CLEAR',
          ),
        ),
      );
    }

    // -------------------------------------------------------------------------
    // 3. ENDOVASCULAR THROMBECTOMY (EVT) EVALUATION (Sec 4.7.1–4.7.4 & Fig 3)
    // -------------------------------------------------------------------------
    final evtResult = _evaluateAdultEvt(
      latestNihss: latestNihss,
      window: window,
      state: state,
    );

    // Bridging IVT + EVT Action Card (Sec 4.7.1 Recs 1–2, COR 1 A)
    final isIvtNowEligible = ivtStatus == IvtDecisionStatus.eligibleAcuteWindow ||
        ivtStatus == IvtDecisionStatus.eligibleExtendedOrWakeUp;
    final isEvtNowCandidate = evtResult.status == EvtDecisionStatus.candidateEarlyWindow ||
        evtResult.status == EvtDecisionStatus.candidateExtendedWindow ||
        evtResult.status == EvtDecisionStatus.candidateLargeCore ||
        evtResult.status == EvtDecisionStatus.candidateBasilarPosterior ||
        evtResult.status == EvtDecisionStatus.candidateDominantM2;

    if (isIvtNowEligible && isEvtNowCandidate) {
      nextSteps.add(
        const ClinicalActionCard(
          title: 'Bridging IVT + EVT — Give IVT & Proceed Directly to Angio',
          detail:
              'Do NOT skip IVT when eligible for both IVT and EVT (IRIS: significant benefit ≤2h 20m), and do NOT delay EVT to observe clinical response after IVT (HERMES).',
          urgency: ActionUrgency.critical,
          evidence: EvidenceTag(
            section: 'Sec 4.7.1 Recs 1–2',
            cor: 'COR 1',
            loe: 'LOE A',
            trials: 'IRIS / HERMES / SWIFT DIRECT / MR CLEAN–NO IV',
          ),
        ),
      );
    } else if (isEvtNowCandidate) {
      nextSteps.add(
        ClinicalActionCard(
          title: state.evtAvailable
              ? 'Activate Neurointerventional Team STAT'
              : 'EVT Unavailable / Delayed — Arrange Urgent Interfacility Transfer',
          detail: state.evtAvailable
              ? 'Target eTICI 2b/2c/3 as early as possible (Sec 4.7.4 Rec 2, COR 1 A). Either GA or procedural sedation is recommended (COR 1 B-R); stent retriever, aspiration, or combined techniques are equivalent (COR 1 A). Avoid preoperative tirofiban (COR 3: No Benefit B-R, RESCUE-BT).'
              : 'Initiate urgent transfer to thrombectomy-capable center (DTAS without repeat imaging if no clinical change or transfer delay: Sec 3.2 Rec 11, COR 2b B-NR). Evaluate TRACE-III IVT (4.5–24h LVO + mismatch >15 mL) if eligible.',
          urgency: ActionUrgency.critical,
          evidence: EvidenceTag(
            section: state.evtAvailable ? 'Sec 4.7.4 Recs 1–3, 9' : 'Sec 3.2 Rec 11 · Sec 4.6.3 Rec 3',
            cor: state.evtAvailable ? 'COR 1' : 'COR 2b',
            loe: state.evtAvailable ? 'LOE A' : 'LOE B-NR',
            trials: state.evtAvailable ? 'ASTER / COMPASS / HERMES / RESCUE-BT' : 'ANGIOCAT / TRACE-III',
          ),
        ),
      );
    }

    // -------------------------------------------------------------------------
    // 4. EXACT SECTION 4.3 BLOOD PRESSURE TARGETS (Always surfaced contextually)
    // -------------------------------------------------------------------------
    if (isIvtNowEligible) {
      nextSteps.add(
        const ClinicalActionCard(
          title: 'BP Targets — Pre- & Post-IVT (Sec 4.3)',
          detail:
              '• Pre-IVT: Lower BP to <185/110 mmHg before IVT (COR 1 B-NR).\n'
              '• Post-IVT: Maintain <180/105 mmHg for ≥24h (COR 1 B-R; target SBP 140–180 mmHg).\n'
              '• Avoid Intensive Lowering: SBP <140 mmHg post-IVT in mild-to-moderate AIS is COR 3: No Benefit B-R (ENCHANTED).',
          urgency: ActionUrgency.critical,
          evidence: EvidenceTag(
            section: 'Sec 4.3 Recs 5, 7, 8',
            cor: 'COR 1 / 3: No Benefit',
            loe: 'LOE B-R',
            trials: 'NINDS / ECASS III / AcT / TRUTH / ENCHANTED',
            fdaLabelNote:
                'TNKase FDA Sec 5.1 (Rev 02/2025) lists SBP >175 mmHg or DBP >110 mmHg as a bleeding precaution (stricter than AHA <185/110).',
          ),
        ),
      );
    }

    if (isEvtNowCandidate) {
      nextSteps.add(
        const ClinicalActionCard(
          title: 'BP Targets — Pre- & Post-EVT (Sec 4.3)',
          detail:
              '• Pre-EVT (no IVT): Maintain BP ≤185/110 mmHg (COR 2a B-NR).\n'
              '• During & 24h Post-EVT: Maintain BP ≤180/105 mmHg (COR 2a B-NR; BP-TARGET, BEST-II).\n'
              '• HARM WARNING: After successful anterior LVO recanalization (mTICI 2b/2c/3) without another BP indication, intensive SBP <140 mmHg for first 72h is HARMFUL (COR 3: Harm A; ENCHANTED2/MT, OPTIMAL-BP).',
          urgency: ActionUrgency.caution,
          evidence: EvidenceTag(
            section: 'Sec 4.3 Recs 6, 9, 10',
            cor: 'COR 2a / 3: Harm',
            loe: 'LOE A',
            trials: 'BP-TARGET / BEST-II / ENCHANTED2/MT / OPTIMAL-BP',
          ),
        ),
      );
    }

    if (!isIvtNowEligible && !isEvtNowCandidate) {
      nextSteps.add(
        const ClinicalActionCard(
          title: 'BP Targets — Non-IVT / Non-EVT Permissive HTN (Sec 4.3)',
          detail:
              '• BP <220/120 mmHg (without urgent comorbid condition): Do NOT start or restart antihypertensives in the first 48–72h (COR 3: No Benefit A).\n'
              '• BP ≥220/120 mmHg: Benefit of early lowering is uncertain (COR 2b C-EO; if treated or urgent comorbidity per Rec 2, target ~15% initial reduction). Correct hypotension/hypovolemia (COR 1 C-LD).',
          urgency: ActionUrgency.info,
          evidence: EvidenceTag(
            section: 'Sec 4.3 Recs 1–4',
            cor: 'COR 3: No Benefit',
            loe: 'LOE A',
            trials: 'ENOS / CATIS / COSSACS',
          ),
        ),
      );
    }

    // Post-IVT Antithrombotic Guardrail (Sec 4.8 Recs 17–18, Sec 4.9 Rec 5)
    if (isIvtNowEligible) {
      nextSteps.add(
        const ClinicalActionCard(
          title: 'Post-IVT Monitoring & 24h Antithrombotic Guardrails',
          detail:
              'Hold aspirin/anticoagulants for 24h until follow-up CT/MRI excludes ICH (Table 7; IV aspirin ≤90m is COR 3: Harm, ARTIS; adjunctive eptifibatide/argatroban COR 3: No Benefit, MOST). Monitor BP & neuro exam q15m ×2h, q30m ×6h, q1h ×16h. Keep angioedema & sICH protocols (Tables 5–6) immediately ready (COR 1 B-NR).',
          urgency: ActionUrgency.recommended,
          evidence: EvidenceTag(
            section: 'Table 5–7 · Sec 4.6.1 Rec 3 · Sec 4.8 Recs 2, 17–18',
            cor: 'COR 1 / 3: Harm',
            loe: 'LOE B-R',
            trials: 'ARTIS / MOST / ARAIS',
          ),
        ),
      );
    }

    return DecisionEvaluation(
      metadata: kAha2026Metadata,
      pathwayMode: PathwayMode.adult,
      requiresDisablingGate: requiresDisablingGate,
      ivtStatus: ivtStatus,
      ivtHeadline: ivtHeadline,
      ivtDetail: ivtDetail,
      ivtEvidence: ivtEvidence,
      shortCircuitReasons: hitReasons,
      relativeCautionTitles: relativeReasons,
      evtStatus: evtResult.status,
      evtHeadline: evtResult.headline,
      evtDetail: evtResult.detail,
      evtEvidence: evtResult.evidence,
      imagingActions: imaging,
      nextSteps: nextSteps,
    );
  }

  ({
    EvtDecisionStatus status,
    String headline,
    String detail,
    EvidenceTag evidence,
  }) _evaluateAdultEvt({
    required int? latestNihss,
    required LkwWindowCategory? window,
    required CaseDecisionState state,
  }) {
    if (window == LkwWindowCategory.over24h) {
      return (
        status: EvtDecisionStatus.unlikelyBeyond24h,
        headline: 'Beyond 24h — Insufficient Data to Determine (IDD)',
        detail:
            'Outside established 0–24h EVT trial windows (Figure 3: >24h = IDD). Individualized neurointerventional review only for exceptional fluctuating/penumbral presentations.',
        evidence: const EvidenceTag(
          section: 'Sec 4.7.2 · Figure 3',
          cor: 'IDD',
          loe: 'Knowledge Gap',
        ),
      );
    }

    // Bilateral / Multi-Vessel CTA Occlusion Evaluation (supports simultaneous
    // bilateral & multi-territory clots such as R ICA + L P1 or R M1 + Basilar).
    if (state.ctaOcclusions.isNotEmpty) {
      return _evaluateMultiVesselAdultEvt(
        latestNihss: latestNihss,
        window: window,
        state: state,
      );
    }

    return _evaluateSingleAdultEvtTerritory(
      latestNihss: latestNihss,
      window: window,
      state: state,
      occlusion: state.vesselOcclusion,
    );
  }

  static int _evtPriorityRank(EvtDecisionStatus status) => switch (status) {
        EvtDecisionStatus.candidateEarlyWindow ||
        EvtDecisionStatus.candidateExtendedWindow ||
        EvtDecisionStatus.candidateLargeCore ||
        EvtDecisionStatus.candidateBasilarPosterior ||
        EvtDecisionStatus.candidateDominantM2 =>
          5,
        EvtDecisionStatus.pendingSelectionCriteria => 4,
        EvtDecisionStatus.insufficientDataIdd => 3,
        EvtDecisionStatus.notRecommendedNoBenefit => 2,
        EvtDecisionStatus.noTargetOcclusion => 1,
        _ => 0,
      };

  ({
    EvtDecisionStatus status,
    String headline,
    String detail,
    EvidenceTag evidence,
  }) _evaluateMultiVesselAdultEvt({
    required int? latestNihss,
    required LkwWindowCategory? window,
    required CaseDecisionState state,
  }) {
    final ordered = CtaVesselCatalog.orderedKeys(state.ctaOcclusions);
    final allLabels = ordered.map(CtaVesselCatalog.displayLabel).toList();

    final antLvo = ordered.where(CtaVesselCatalog.anteriorLvoKeys.contains).toList();
    final basilar = ordered.where((k) => k == CtaVesselCatalog.basilarKey).toList();
    final m2 = ordered.where(CtaVesselCatalog.m2Keys.contains).toList();
    final distalMevo = ordered.where(CtaVesselCatalog.distalMevoKeys.contains).toList();
    final vertebral = ordered.where(CtaVesselCatalog.vertebralKeys.contains).toList();

    final territoryResults = <({
      String territoryLabel,
      EvtDecisionStatus status,
      String headline,
      String detail,
      EvidenceTag evidence,
    })>[];

    if (antLvo.isNotEmpty) {
      final res = _evaluateSingleAdultEvtTerritory(
        latestNihss: latestNihss,
        window: window,
        state: state,
        occlusion: VesselOcclusionType.anteriorLvo,
      );
      territoryResults.add((
        territoryLabel: antLvo.map(CtaVesselCatalog.displayLabel).join(', '),
        status: res.status,
        headline: res.headline,
        detail: res.detail,
        evidence: res.evidence,
      ));
    }
    if (basilar.isNotEmpty) {
      final res = _evaluateSingleAdultEvtTerritory(
        latestNihss: latestNihss,
        window: window,
        state: state,
        occlusion: VesselOcclusionType.basilarPosterior,
      );
      territoryResults.add((
        territoryLabel: 'Basilar',
        status: res.status,
        headline: res.headline,
        detail: res.detail,
        evidence: res.evidence,
      ));
    }
    if (m2.isNotEmpty) {
      final res = _evaluateSingleAdultEvtTerritory(
        latestNihss: latestNihss,
        window: window,
        state: state,
        occlusion: state.m2IsDominant
            ? VesselOcclusionType.dominantProxM2
            : VesselOcclusionType.nondominantOrDistalMevo,
      );
      territoryResults.add((
        territoryLabel: m2.map(CtaVesselCatalog.displayLabel).join(', '),
        status: res.status,
        headline: res.headline,
        detail: res.detail,
        evidence: res.evidence,
      ));
    }
    if (distalMevo.isNotEmpty) {
      final res = _evaluateSingleAdultEvtTerritory(
        latestNihss: latestNihss,
        window: window,
        state: state,
        occlusion: VesselOcclusionType.nondominantOrDistalMevo,
      );
      territoryResults.add((
        territoryLabel: distalMevo.map(CtaVesselCatalog.displayLabel).join(', '),
        status: res.status,
        headline: res.headline,
        detail: res.detail,
        evidence: res.evidence,
      ));
    }
    if (vertebral.isNotEmpty) {
      final labels = vertebral.map(CtaVesselCatalog.displayLabel).join(', ');
      territoryResults.add((
        territoryLabel: labels,
        status: EvtDecisionStatus.insufficientDataIdd,
        headline: 'Vertebral Artery Occlusion ($labels) — IDD / Neurointervention Review',
        detail:
            'Isolated vertebral artery occlusion ($labels) without basilar involvement lacks dedicated graded 2026 Figure 3 criteria (IDD); evaluate for tandem basilar threat, collaterals, or progressive brainstem deficits with neurointervention.',
        evidence: const EvidenceTag(
          section: 'Sec 4.7.3 · Figure 3',
          cor: 'IDD',
          loe: 'Knowledge Gap',
        ),
      ));
    }

    if (territoryResults.length == 1) {
      final single = territoryResults.first;
      final prefix = allLabels.join(', ');
      return (
        status: single.status,
        headline: '${single.headline} [$prefix]',
        detail: single.detail,
        evidence: single.evidence,
      );
    }

    // Multiple territories selected — rank highest priority territory first,
    // while surfacing EVERY selected vessel/territory in detail.
    territoryResults.sort(
      (a, b) => _evtPriorityRank(b.status).compareTo(_evtPriorityRank(a.status)),
    );
    final primary = territoryResults.first;
    final hasAnyCandidate = territoryResults.any(
      (r) => _evtPriorityRank(r.status) == 5,
    );
    final vesselListStr = allLabels.join(' + ');
    final summaryHeadline = hasAnyCandidate
        ? 'Multi-Vessel EVT Evaluation ($vesselListStr) — ${primary.headline}'
        : 'Multi-Vessel Occlusions ($vesselListStr) — ${primary.headline}';
    final breakdown = territoryResults
        .map((r) => '• ${r.territoryLabel}: ${r.headline} (${r.evidence.compactLabel}) — ${r.detail}')
        .join('\n');

    return (
      status: primary.status,
      headline: summaryHeadline,
      detail: breakdown,
      evidence: primary.evidence,
    );
  }

  ({
    EvtDecisionStatus status,
    String headline,
    String detail,
    EvidenceTag evidence,
  }) _evaluateSingleAdultEvtTerritory({
    required int? latestNihss,
    required LkwWindowCategory? window,
    required CaseDecisionState state,
    required VesselOcclusionType occlusion,
  }) {
    final aspectsBand = state.effectiveAspectsBand;

    if (occlusion == VesselOcclusionType.pending) {
      return (
        status: EvtDecisionStatus.pendingCta,
        headline: 'EVT Status Pending CTA / MRA Head & Neck',
        detail:
            'Select CTA/MRA vessel finding above once available. Do NOT wait for serum creatinine before CTA (COR 1 B-NR) and do NOT wait for IVT response before mobilizing EVT (COR 1 A).',
        evidence: const EvidenceTag(
          section: 'Sec 3.2 Rec 8 · Sec 4.7.1 Rec 2',
          cor: 'COR 1',
          loe: 'LOE A',
        ),
      );
    }

    if (occlusion == VesselOcclusionType.none) {
      return (
        status: EvtDecisionStatus.noTargetOcclusion,
        headline: 'No Target Occlusion — EVT Not Indicated',
        detail:
            'No intracranial LVO, dominant proximal M2, or basilar occlusion detected. Manage medically with post-IVT or early antiplatelet/secondary prevention protocol.',
        evidence: const EvidenceTag(
          section: 'Sec 4.7.2',
          cor: 'No EVT Target',
          loe: 'LOE A',
        ),
      );
    }

    // Nondominant/Codominant M2 or Distal MeVO (M3, ACA, PCA) — 0-24h COR 3: No Benefit A!
    if (occlusion == VesselOcclusionType.nondominantOrDistalMevo) {
      return (
        status: EvtDecisionStatus.notRecommendedNoBenefit,
        headline: 'EVT NOT RECOMMENDED — Nondominant M2 / Distal MeVO (0–24h)',
        detail:
            'In occlusion of nondominant/codominant proximal M2, distal MCA (M3), ACA, or PCA across 0–24h, EVT (especially stent retrievers) is NOT recommended to improve functional outcomes.',
        evidence: const EvidenceTag(
          section: 'Sec 4.7.2 Rec 8 · Sec 4.7.4 Rec 5 · Figure 3',
          cor: 'COR 3: No Benefit',
          loe: 'LOE A',
          trials: 'ESCAPE-MeVO / DISTAL',
          rationaleSummary:
              'ESCAPE-MeVO (0–12h) and DISTAL (0–24h) showed no 90-day functional benefit of EVT over medical care in medium/distal occlusions, with higher mortality (HR 1.82) and hemorrhage with stent retrievers.',
        ),
      );
    }

    final isLowNihss = latestNihss != null && latestNihss < 6;

    // Basilar Artery Occlusion (Sec 4.7.3 Recs 1–2 & Figure 2/3)
    if (occlusion == VesselOcclusionType.basilarPosterior) {
      if (state.preStrokeMrs != PreStrokeMrsBand.mrs0To1) {
        return (
          status: EvtDecisionStatus.insufficientDataIdd,
          headline: 'Basilar Occlusion With Baseline mRS ≥2 — IDD',
          detail:
              'Figure 3 classifies basilar artery occlusion with baseline mRS ≥2 as Insufficient Data to Determine (IDD). Individualize with neurointervention.',
          evidence: const EvidenceTag(
            section: 'Sec 4.7.3 · Figure 3',
            cor: 'IDD',
            loe: 'Knowledge Gap',
            trials: 'ATTENTION / BAOCHE',
          ),
        );
      }
      if (isLowNihss) {
        return (
          status: EvtDecisionStatus.insufficientDataIdd,
          headline: 'Basilar Occlusion With NIHSS <6 — IDD / Knowledge Gap',
          detail:
              '2026 graded recommendations cover basilar occlusion with NIHSS ≥10 (COR 1 A) and NIHSS 6–9 (COR 2b B-R). NIHSS <6 remains a Knowledge Gap; individualize if fluctuating/brainstem deficits.',
          evidence: const EvidenceTag(
            section: 'Sec 4.7.3 Knowledge Gaps',
            cor: 'IDD',
            loe: 'Knowledge Gap',
          ),
        );
      }
      if (state.pcAspectsGe6 == false) {
        return (
          status: EvtDecisionStatus.insufficientDataIdd,
          headline: 'Basilar Occlusion With PC-ASPECTS <6 — IDD / Knowledge Gap',
          detail:
              'PC-ASPECTS <6 (or extensive brainstem infarction / pons-midbrain index ≥3 in BAOCHE) falls outside COR 1 / 2b criteria. Individualize with neurointervention.',
          evidence: const EvidenceTag(
            section: 'Sec 4.7.3 · Figure 2',
            cor: 'IDD',
            loe: 'Knowledge Gap',
            trials: 'ATTENTION / BAOCHE',
          ),
        );
      }
      if (state.pcAspectsGe6 == null) {
        return (
          status: EvtDecisionStatus.pendingSelectionCriteria,
          headline: 'Confirm PC-ASPECTS ≥6 for Basilar EVT (0–24h)',
          detail:
              '10-pt PC-ASPECTS (Figure 2): start at 10; deduct Pons (−2), Midbrain (−2), Thalami (−1 each), Occipital lobes (−1 each), Cerebellar hemispheres (−1 each). Select PC-ASPECTS ≥6 or <6 above.',
          evidence: const EvidenceTag(
            section: 'Sec 4.7.3 Recs 1–2 · Figure 2',
            cor: 'COR 1 (≥10) / 2b (6–9)',
            loe: 'LOE A / B-R',
            trials: 'ATTENTION / BAOCHE',
          ),
        );
      }
      if (latestNihss != null && latestNihss >= 6 && latestNihss <= 9) {
        return (
          status: EvtDecisionStatus.candidateBasilarPosterior,
          headline: 'Basilar EVT (NIHSS 6–9, 0–24h) — Effectiveness Not Well Established',
          detail:
              'Basilar artery occlusion (0–24h), baseline mRS 0–1, PC-ASPECTS ≥6, NIHSS 6–9: effectiveness of EVT is not well established (only 17 patients randomized in BAOCHE subgroup). Engage neurointervention for individualized decision.',
          evidence: const EvidenceTag(
            section: 'Sec 4.7.3 Rec 2 · Figure 3',
            cor: 'COR 2b',
            loe: 'LOE B-R',
            trials: 'BAOCHE (NIHSS 6–9 subgroup)',
            rationaleSummary:
                'BAOCHE expanded to NIHSS ≥6 mid-trial (17 patients with NIHSS 6–9); evidence is promising but limited compared with NIHSS ≥10.',
          ),
        );
      }
      return (
        status: EvtDecisionStatus.candidateBasilarPosterior,
        headline: 'EVT RECOMMENDED — Basilar Artery Occlusion (0–24h, NIHSS ≥10)',
        detail:
            'Basilar artery occlusion within 0–24h, baseline mRS 0–1, PC-ASPECTS ≥6, and NIHSS ≥10${latestNihss == null ? " (confirm NIHSS ≥10)" : ""}: EVT is strongly recommended to improve functional outcome and reduce mortality.',
        evidence: const EvidenceTag(
          section: 'Sec 4.7.3 Rec 1 · Figure 2 & 3',
          cor: 'COR 1',
          loe: 'LOE A',
          trials: 'ATTENTION / BAOCHE',
          rationaleSummary:
              'ATTENTION (0–12h) and BAOCHE (6–24h) both doubled 90-day good functional outcome (mRS 0–3: 46% vs 23–24%) and lowered mortality in basilar artery occlusion.',
        ),
      );
    }

    // Dominant Proximal M2 (Sec 4.7.2 Rec 7 & Figure 3)
    if (occlusion == VesselOcclusionType.dominantProxM2) {
      if (isLowNihss) {
        return (
          status: EvtDecisionStatus.insufficientDataIdd,
          headline: 'Dominant Proximal M2 With NIHSS <6 — IDD',
          detail:
              'Rec 4.7.2.7 requires NIHSS ≥6. Low-NIHSS M2 occlusion remains a Knowledge Gap; individualize with neurointervention.',
          evidence: const EvidenceTag(
            section: 'Sec 4.7.2 Rec 7 · Knowledge Gaps',
            cor: 'IDD',
            loe: 'Knowledge Gap',
          ),
        );
      }
      if (window == null) {
        return (
          status: EvtDecisionStatus.pendingSelectionCriteria,
          headline: 'Set Time Window for Dominant Proximal M2 Evaluation',
          detail:
              'Dominant proximal M2 (supplying ≥50% of MCA territory) is COR 2a B-NR within 0–6h and IDD beyond 6h.',
          evidence: const EvidenceTag(
            section: 'Sec 4.7.2 Rec 7 · Figure 3',
            cor: 'COR 2a (0–6h)',
            loe: 'LOE B-NR',
          ),
        );
      }
      if (!window.isEarlyEvt0To6h) {
        return (
          status: EvtDecisionStatus.insufficientDataIdd,
          headline: 'Dominant Proximal M2 (> 6h) — IDD',
          detail:
              'Figure 3 classifies dominant proximal M2 occlusion beyond 6 hours (or unknown >6h) as Insufficient Data to Determine (IDD).',
          evidence: const EvidenceTag(
            section: 'Sec 4.7.2 Rec 7 · Figure 3',
            cor: 'IDD',
            loe: 'Knowledge Gap',
          ),
        );
      }
      if (state.preStrokeMrs != PreStrokeMrsBand.mrs0To1 ||
          aspectsBand == AspectsBand.largeCore3To5 ||
          aspectsBand == AspectsBand.veryLarge0To2) {
        return (
          status: EvtDecisionStatus.insufficientDataIdd,
          headline: 'Dominant Proximal M2 Outside Rec 4.7.2.7 Criteria — IDD',
          detail:
              'Rec 4.7.2.7 (COR 2a B-NR) requires 0–6h, prestroke mRS 0–1, NIHSS ≥6, and ASPECTS ≥6.',
          evidence: const EvidenceTag(
            section: 'Sec 4.7.2 Rec 7 · Figure 3',
            cor: 'IDD',
            loe: 'Knowledge Gap',
          ),
        );
      }
      return (
        status: EvtDecisionStatus.candidateDominantM2,
        headline: 'EVT REASONABLE — Dominant Proximal M2 (0–6h, COR 2a)',
        detail:
            'Dominant proximal M2 (supplying ≥50% of MCA territory — not left/right hemisphere dominance), 0–6h, mRS 0–1, NIHSS ≥6, ASPECTS ≥6${aspectsBand == AspectsBand.unknown ? " (confirm ASPECTS ≥6)" : ""}: EVT is reasonable, though benefits are uncertain.',
        evidence: const EvidenceTag(
          section: 'Sec 4.7.2 Rec 7 · Figure 3',
          cor: 'COR 2a',
          loe: 'LOE B-NR',
          trials: 'HERMES M2 / MR CLEAN Registry (caveat: ESCAPE-MeVO)',
          rationaleSummary:
              'HERMES M2 analysis showed benefit (aOR 2.39), strongest in dominant proximal M2 supplying ≥50% of MCA territory.',
        ),
      );
    }

    // Anterior LVO (ICA / M1) — Sec 4.7.2 Recs 1–6 & Figure 3
    if (isLowNihss) {
      return (
        status: EvtDecisionStatus.insufficientDataIdd,
        headline: 'Low-NIHSS Anterior LVO (NIHSS <6) — Knowledge Gap / IDD',
        detail:
            'All graded adult anterior-LVO EVT recommendations (Sec 4.7.2.1–4.7.2.6; Fig 3†) require NIHSS ≥6. Discuss with neurointervention if deficits are clearly disabling or fluctuating.',
        evidence: const EvidenceTag(
          section: 'Sec 4.7.2 Knowledge Gaps · Figure 3†',
          cor: 'IDD',
          loe: 'Knowledge Gap',
          rationaleSummary:
              'Role of EVT in low-NIHSS LVO requires future RCT evidence; monitor closely for early neurological deterioration.',
        ),
      );
    }

    if (window == null) {
      return (
        status: EvtDecisionStatus.pendingSelectionCriteria,
        headline: 'Set Time Window to Finalize Anterior LVO EVT Eligibility',
        detail:
            'Set Last Known Well or manual time window in the Clock tab (0–6h vs 6–24h) to apply exact 2026 Figure 3 ASPECTS and pre-stroke mRS rules.',
        evidence: const EvidenceTag(
          section: 'Sec 4.7.2 Recs 1–6',
          cor: 'COR 1',
          loe: 'LOE A',
        ),
      );
    }

    if (window.isEarlyEvt0To6h) {
      // 0–6h Anterior LVO
      switch (state.preStrokeMrs) {
        case PreStrokeMrsBand.mrsOver4:
          return (
            status: EvtDecisionStatus.insufficientDataIdd,
            headline: 'Anterior LVO (0–6h, Prestroke mRS >4) — IDD',
            detail:
                'Figure 3 classifies prestroke mRS >4 as Insufficient Data to Determine (IDD) even in 0–6h with ASPECTS 6–10.',
            evidence: const EvidenceTag(
              section: 'Sec 4.7.2 · Figure 3',
              cor: 'IDD',
              loe: 'Knowledge Gap',
            ),
          );
        case PreStrokeMrsBand.mrs2:
          if (aspectsBand == AspectsBand.largeCore3To5 ||
              aspectsBand == AspectsBand.veryLarge0To2) {
            return (
              status: EvtDecisionStatus.insufficientDataIdd,
              headline: 'Anterior LVO (0–6h, mRS 2, ASPECTS <6) — IDD',
              detail:
                  'Figure 3 classifies prestroke mRS ≥2 with ASPECTS <6 as IDD. Rec 4.7.2.5 (COR 2a B-NR) requires ASPECTS ≥6.',
              evidence: const EvidenceTag(
                section: 'Sec 4.7.2 Rec 5 · Figure 3',
                cor: 'IDD',
                loe: 'Knowledge Gap',
              ),
            );
          }
          return (
            status: EvtDecisionStatus.candidateEarlyWindow,
            headline: 'EVT REASONABLE — Anterior LVO (0–6h, Prestroke mRS 2, ASPECTS ≥6)',
            detail:
                'ICA/M1 occlusion within 0–6h, NIHSS ≥6, ASPECTS ≥6${aspectsBand == AspectsBand.unknown ? " (confirm ASPECTS ≥6)" : ""}, prestroke mRS 2: EVT is reasonable to improve functional outcomes and reduce accumulated disability.',
            evidence: const EvidenceTag(
              section: 'Sec 4.7.2 Rec 5 · Figure 3',
              cor: 'COR 2a',
              loe: 'LOE B-NR',
              trials: 'HERMES substudy / MR CLEAN',
              rationaleSummary:
                  'HERMES 7-RCT substudy (cOR 2.08) showed clear benefit in prestroke mRS 2 without increased sICH.',
            ),
          );
        case PreStrokeMrsBand.mrs3To4:
          if (aspectsBand == AspectsBand.largeCore3To5 ||
              aspectsBand == AspectsBand.veryLarge0To2) {
            return (
              status: EvtDecisionStatus.insufficientDataIdd,
              headline: 'Anterior LVO (0–6h, mRS 3–4, ASPECTS <6) — IDD',
              detail:
                  'Figure 3 classifies prestroke mRS ≥2 with ASPECTS <6 as IDD. Rec 4.7.2.6 (COR 2b B-NR) requires ASPECTS ≥6.',
              evidence: const EvidenceTag(
                section: 'Sec 4.7.2 Rec 6 · Figure 3',
                cor: 'IDD',
                loe: 'Knowledge Gap',
              ),
            );
          }
          return (
            status: EvtDecisionStatus.candidateEarlyWindow,
            headline: 'EVT MIGHT BE REASONABLE — Anterior LVO (0–6h, mRS 3–4, ASPECTS ≥6)',
            detail:
                'ICA/M1 occlusion within 0–6h, NIHSS ≥6, ASPECTS ≥6${aspectsBand == AspectsBand.unknown ? " (confirm ASPECTS ≥6)" : ""}, prestroke mRS 3–4: EVT might be reasonable to reduce accumulated disability (shared decision-making advised).',
            evidence: const EvidenceTag(
              section: 'Sec 4.7.2 Rec 6 · Figure 3',
              cor: 'COR 2b',
              loe: 'LOE B-NR',
              trials: 'MR CLEAN Registry / Czech National Registry',
              rationaleSummary:
                  'Registry cohorts showed 20–32% of mRS 3–4 patients returned to premorbid functional baseline after EVT.',
            ),
          );
        case PreStrokeMrsBand.mrs0To1:
          if (aspectsBand == AspectsBand.veryLarge0To2) {
            // ENFORCE Rec 4.7.2.4: age <80 & no significant mass effect!
            if (state.largeCoreEligibleProfile == null) {
              return (
                status: EvtDecisionStatus.pendingSelectionCriteria,
                headline: 'Confirm Large-Core Criteria (Age <80 & No Significant Mass Effect)',
                detail:
                    'Rec 4.7.2.4 (0–6h, ASPECTS 0–2, COR 2a B-R) STRICTLY requires age <80 years AND no significant mass effect on imaging (omitted visually in Figure 3 but mandatory in verbatim Rec 4.7.2.4 / LASTE). Confirm above.',
                evidence: const EvidenceTag(
                  section: 'Sec 4.7.2 Rec 4 · Footnote †',
                  cor: 'COR 2a (if met)',
                  loe: 'LOE B-R',
                  trials: 'LASTE',
                ),
              );
            }
            if (state.largeCoreEligibleProfile == false) {
              return (
                status: EvtDecisionStatus.insufficientDataIdd,
                headline: 'ASPECTS 0–2 (0–6h) Outside Rec 4.7.2.4 Criteria — IDD',
                detail:
                    'Age ≥80 years or significant mass effect on imaging falls outside LASTE / Rec 4.7.2.4 eligibility (Footnote † also notes vessel tortuosity, suspected ICAS, onset seizure hindering NIHSS, or life expectancy <6 mo).',
                evidence: const EvidenceTag(
                  section: 'Sec 4.7.2 Rec 4 · Footnote †',
                  cor: 'IDD',
                  loe: 'LOE B-R',
                  trials: 'LASTE',
                ),
              );
            }
            return (
              status: EvtDecisionStatus.candidateLargeCore,
              headline: 'EVT REASONABLE — Very Large Core 0–6h (ASPECTS 0–2, Age <80)',
              detail:
                  'ICA/M1 occlusion 0–6h, mRS 0–1, NIHSS ≥6, ASPECTS 0–2, age <80 & no significant mass effect: EVT is reasonable (LASTE: 13.3% vs 7.5% mRS 0–2; shared decision-making essential).',
              evidence: const EvidenceTag(
                section: 'Sec 4.7.2 Rec 4 · Footnote † · Figure 3',
                cor: 'COR 2a',
                loe: 'LOE B-R',
                trials: 'LASTE',
                rationaleSummary:
                    'LASTE enrolled primarily via MRI-DWI ≤6.5h and excluded age ≥80, significant mass effect, vessel tortuosity, suspected ICAS, or life expectancy <6 months.',
              ),
            );
          }
          if (aspectsBand == AspectsBand.largeCore3To5) {
            return (
              status: EvtDecisionStatus.candidateLargeCore,
              headline: 'EVT RECOMMENDED — Large Core Anterior LVO (0–6h, ASPECTS 3–5)',
              detail:
                  'Major 2026 upgrade: 0–6h ICA/M1 with NIHSS ≥6, mRS 0–1, and ASPECTS 3–5 is COR 1 A (NNT = 8; mRS 0–2 doubled: 19.5% vs 7.5%). Engage patient/family in shared decision-making.',
              evidence: const EvidenceTag(
                section: 'Sec 4.7.2 Rec 1 · Figure 3',
                cor: 'COR 1',
                loe: 'LOE A',
                trials: 'SELECT2 / ANGEL-ASPECT / LASTE / TENSION / RESCUE-Japan LIMIT',
                rationaleSummary:
                    'Rec 4.7.2.1 expands early-window COR 1 A to ASPECTS 3–10 without an age <80 cutoff for 0–6h ASPECTS 3–5.',
              ),
            );
          }
          return (
            status: EvtDecisionStatus.candidateEarlyWindow,
            headline: 'EVT RECOMMENDED — Early Window Anterior LVO (0–6h, ASPECTS 6–10)',
            detail:
                'ICA/M1 occlusion within 0–6h, mRS 0–1, NIHSS ≥6, ASPECTS 3–10${aspectsBand == AspectsBand.unknown ? " (confirm ASPECTS)" : ""}: EVT strongly recommended to improve functional outcomes and reduce mortality. Perfusion imaging is NOT required in <6h.',
            evidence: const EvidenceTag(
              section: 'Sec 4.7.2 Rec 1 · Figure 3',
              cor: 'COR 1',
              loe: 'LOE A',
              trials: 'HERMES (MR CLEAN / ESCAPE / REVASCAT / SWIFT PRIME / EXTEND-IA)',
              rationaleSummary:
                  'Strong benefit across all ages including ≥80 years (HERMES cOR 3.68). Do not delay groin puncture for CTP.',
            ),
          );
      }
    }

    // 6–24h (or Wake-Up/Unknown) Anterior LVO
    if (state.preStrokeMrs != PreStrokeMrsBand.mrs0To1) {
      return (
        status: EvtDecisionStatus.insufficientDataIdd,
        headline: 'Anterior LVO (6–24h, Prestroke mRS ≥2) — IDD',
        detail:
            'Figure 3 classifies 6–24h anterior LVO with prestroke mRS ≥2 across all ASPECTS bands as Insufficient Data to Determine (IDD).',
        evidence: const EvidenceTag(
          section: 'Sec 4.7.2 · Figure 3',
          cor: 'IDD',
          loe: 'Knowledge Gap',
        ),
      );
    }

    if (aspectsBand == AspectsBand.veryLarge0To2) {
      return (
        status: EvtDecisionStatus.insufficientDataIdd,
        headline: 'Anterior LVO (6–24h, ASPECTS 0–2) — IDD',
        detail:
            'Very large core (ASPECTS 0–2) beyond 6 hours is omitted from Figure 3 and has no graded recommendation (LASTE enrolled within early window only).',
        evidence: const EvidenceTag(
          section: 'Sec 4.7.2 · Figure 3',
          cor: 'IDD',
          loe: 'Knowledge Gap',
        ),
      );
    }

    if (aspectsBand == AspectsBand.largeCore3To5) {
      // ENFORCE Rec 4.7.2.3: age <80 & no significant mass effect!
      if (state.largeCoreEligibleProfile == null) {
        return (
          status: EvtDecisionStatus.pendingSelectionCriteria,
          headline: 'Confirm Large-Core Criteria (Age <80 & No Significant Mass Effect)',
          detail:
              'Rec 4.7.2.3 (6–24h, ASPECTS 3–5, COR 1 A) STRICTLY requires age <80 years AND no significant mass effect on imaging (omitted visually in Figure 3 but mandatory in verbatim Rec 4.7.2.3 / SELECT2 & ANGEL-ASPECT). Confirm above.',
          evidence: const EvidenceTag(
            section: 'Sec 4.7.2 Rec 3 · Footnote *',
            cor: 'COR 1 (if met)',
            loe: 'LOE A',
            trials: 'SELECT2 / ANGEL-ASPECT',
          ),
        );
      }
      if (state.largeCoreEligibleProfile == false) {
        return (
          status: EvtDecisionStatus.insufficientDataIdd,
          headline: 'ASPECTS 3–5 (6–24h) Outside Rec 4.7.2.3 Criteria — IDD',
          detail:
              'Age ≥80 years or significant mass effect falls outside SELECT2 / ANGEL-ASPECT / Rec 4.7.2.3 criteria. Footnote * also flags renal failure, refractory HTN ≥185/110, life expectancy <3 mo, and SELECT2 severe CT hypodensity ≥26 mL at ≤26 HU (no benefit, higher hemicraniectomy risk).',
          evidence: const EvidenceTag(
            section: 'Sec 4.7.2 Rec 3 · Footnote *',
            cor: 'IDD',
            loe: 'LOE A',
            trials: 'SELECT2 / ANGEL-ASPECT',
          ),
        );
      }
      return (
        status: EvtDecisionStatus.candidateLargeCore,
        headline: 'EVT RECOMMENDED — Large Core Anterior LVO (6–24h, ASPECTS 3–5, Age <80)',
        detail:
            'ICA/M1 occlusion 6–24h, age <80, NIHSS ≥6, mRS 0–1, ASPECTS 3–5, no significant mass effect: EVT is recommended (COR 1 A). Watch Footnote * exclusions (severe CT hypodensity ≥26 mL at ≤26 HU predicted no benefit/edema in SELECT2); shared decision-making essential.',
        evidence: const EvidenceTag(
          section: 'Sec 4.7.2 Rec 3 · Footnote * · Figure 3',
          cor: 'COR 1',
          loe: 'LOE A',
          trials: 'SELECT2 / ANGEL-ASPECT / TESLA',
          rationaleSummary:
              'SELECT2 and ANGEL-ASPECT established COR 1 A benefit for 6–24h ASPECTS 3–5 in selected patients <80y without mass effect.',
        ),
      );
    }

    // 6–24h ASPECTS 6–10 (or unknown)
    return (
      status: EvtDecisionStatus.candidateExtendedWindow,
      headline: 'EVT RECOMMENDED — Late Window Anterior LVO (6–24h, ASPECTS 6–10)',
      detail:
          'ICA/M1 occlusion 6–24h${window == LkwWindowCategory.wakeUpUnknown ? " (wake-up/unknown)" : ""}, mRS 0–1, NIHSS ≥6, ASPECTS ≥6${aspectsBand == AspectsBand.unknown ? " (confirm ASPECTS ≥6)" : ""}: EVT is strongly recommended (COR 1 A). Perfusion imaging (CTP/MRI-PWI) is adjunctive (COR 2a A, Sec 3.2.9) and no longer strictly required.',
      evidence: const EvidenceTag(
        section: 'Sec 4.7.2 Rec 2 · Sec 3.2 Rec 9 · Figure 3',
        cor: 'COR 1',
        loe: 'LOE A',
        trials: 'DAWN / DEFUSE-3 / AURORA / CLEAR',
        rationaleSummary:
            'AURORA meta-analysis (cOR 2.54) and CLEAR registry confirmed NCCT ASPECTS ≥6 suffices for 6–24h ICA/M1 EVT without mandatory CTP delay.',
      ),
    );
  }

  ClinicalActionCard _buildMinorStrokeDaptCard({
    required int latestNihss,
    required LkwWindowCategory? window,
  }) {
    final isNihssLe3 = latestNihss <= 3;
    final isWithin24h = window == null || window != LkwWindowCategory.over24h;

    if (isNihssLe3 && isWithin24h) {
      return const ClinicalActionCard(
        title: 'Early DAPT Pathway — Minor Non-Disabling AIS (Table 9)',
        detail:
            '• Primary (NIHSS ≤3, <24h, noncardioembolic): Clopidogrel (300–600 mg load then 75 mg/d) + Aspirin × 21 days followed by SAPT (COR 1 A; CHANCE / POINT).\n'
            '• Alternative (<24h, NIHSS ≤5): Ticagrelor (180 mg load then 90 mg BID) + Aspirin × 30 days (COR 2b B-R; THALES), or × 21d if CYP2C19 LoF allele (COR 2b B-R; CHANCE 2).\n'
            '• Avoid triple antiplatelet therapy (COR 3: Harm B-R; TARDIS).',
        urgency: ActionUrgency.recommended,
        evidence: EvidenceTag(
          section: 'Sec 4.8 Recs 10, 12, 13, 15 · Table 9',
          cor: 'COR 1',
          loe: 'LOE A',
          trials: 'CHANCE / POINT / THALES / CHANCE 2',
          rationaleSummary:
              'Rec 4.8.12 recommends 21 days of clopidogrel + aspirin (POINT 21-day change-point analysis balances efficacy vs bleeding) followed by SAPT.',
        ),
      );
    }

    return const ClinicalActionCard(
      title: 'Early DAPT Pathway — NIHSS 4–5 or 24–72h Athero (Table 9)',
      detail:
          '• NIHSS 4–5 (<24h) OR NIHSS ≤5 (24–72h) with presumed atherosclerosis (≥50% stenosis): Clopidogrel (300 mg load then 75 mg/d) + Aspirin × 21 days followed by SAPT (COR 2a B-R; INSPIRES).\n'
          '• Alternative (<24h, NIHSS ≤5): Ticagrelor (180 mg load then 90 mg BID) + Aspirin × 30 days (COR 2b B-R; THALES).\n'
          '• Without athero/criteria: Aspirin within 48h (COR 1 A; IST/CAST). Avoid triple antiplatelets (COR 3: Harm).',
      urgency: ActionUrgency.recommended,
      evidence: EvidenceTag(
        section: 'Sec 4.8 Recs 1, 10, 13, 14 · Table 9',
        cor: 'COR 2a',
        loe: 'LOE B-R',
        trials: 'INSPIRES / THALES',
      ),
    );
  }

  DecisionEvaluation _buildAdultIchStopGate(CaseDecisionState state) {
    final bpGuidance = evaluateIchPeakBp(state.ichPeakSbpRange);
    final bpTitle = state.ichPeakSbpRange == IchPeakSbpRange.unknown
        ? 'Acute BP Target: 130–140 mm Hg (2025 HTN COR 2a A) — AVOID <130 mm Hg'
        : bpGuidance.headline;
    final bpDetail = state.ichPeakSbpRange == IchPeakSbpRange.unknown
        ? 'Mild-to-moderate ICH (SBP 150–220): lower SBP smoothly to target 130–140 mm Hg (2025 AHA/ACC HTN COR 2a LOE A; 2022 ICH target 140 / 130–150 mm Hg), starting ≤2 h, reaching target ≤1 h, and maintaining ≥7 days. Avoid peaks/variability (COR 2a B-NR), venous vasodilators (nitroglycerin), and >60 mm Hg/1 h drops. HARD FLOOR: acute SBP <130 mm Hg is HARMFUL (COR 3: Harm B-R).'
        : bpGuidance.detail;

    return DecisionEvaluation(
      metadata: kIch2022Metadata,
      pathwayMode: PathwayMode.adult,
      requiresDisablingGate: false,
      ivtStatus: IvtDecisionStatus.hemorrhageStop,
      ivtHeadline: 'STOP — Acute Intracranial Hemorrhage (ICH) Detected',
      ivtDetail:
          'ABORT IV thrombolysis and ischemic EVT immediately. Transition to the 2022 AHA/ASA Spontaneous ICH & 2025 AHA/ACC HTN Acute ICH Protocol below.',
      ivtEvidence: const EvidenceTag(
        section: '2026 Table 8 · 2022 AHA/ASA ICH · 2025 AHA/ACC HTN §5.3.9.1',
        cor: 'COR 3: Harm (IVT)',
        loe: 'LOE B-NR',
        trials: 'INTERACT2 / ATACH-2 / INCH / PATCH',
        rationaleSummary:
            'Acute ICH is an absolute IVT exclusion. Immediate stabilization focuses on smooth BP control (target 130–140, avoid <130 & >60/1h drops), rapid anticoagulation reversal, CTA±CTV, and neurosurgery/EVD triggers.',
      ),
      shortCircuitReasons: const ['CT with hemorrhage (Acute ICH)'],
      evtStatus: EvtDecisionStatus.hemorrhageStop,
      evtHeadline: 'AIS Thrombectomy Aborted — Acute ICH Protocol Active',
      evtDetail:
          'Obtain urgent CTA ± CTV for spot sign & macrovascular etiology (AVM, aneurysm, dAVF, CVST) and consult Neurosurgery STAT for cerebellar ICH >3 cm / ≥15 mL, hydrocephalus/EVD, or surgical/MIS evacuation.',
      evtEvidence: const EvidenceTag(
        section: '2022 AHA/ASA ICH Sec 4.2 & 6.1',
        cor: 'COR 1',
        loe: 'LOE B-NR',
        trials: 'DIAGRAM / CLEAR III / MISTIE III',
      ),
      imagingActions: const [
        ClinicalActionCard(
          title: 'Acute CTA ± CT Venography (CTV) & Serial Head CT',
          detail:
              'Acute CTA ± CTV is RECOMMENDED (COR 1 B-NR) for lobar ICH <70y, deep/posterior fossa ICH <45y, or deep/posterior fossa 45–70y without HTN history (COR 2a C-LD unselected ICH) to assess spot sign & exclude AVM, aneurysm, dAVF, or CVST. Catheter DSA for isolated IVH or positive CTA (COR 1). Serial CT within 24h (~6h & 24h) for hematoma expansion (COR 2a B-NR).',
          urgency: ActionUrgency.critical,
          evidence: EvidenceTag(
            section: '2022 ICH Sec 4.1.2 & 4.2 Recs 1–3, 6',
            cor: 'COR 1',
            loe: 'LOE B-NR',
            trials: 'DIAGRAM',
          ),
        ),
      ],
      nextSteps: [
        ClinicalActionCard(
          title: bpTitle,
          detail: bpDetail,
          urgency: bpGuidance.urgency == ActionUrgency.info
              ? ActionUrgency.critical
              : bpGuidance.urgency,
          evidence: bpGuidance.evidence,
        ),
        const ClinicalActionCard(
          title: 'Immediate Anticoagulation Reversal (Do NOT Wait for Labs)',
          detail:
              'Stop anticoagulant & reverse STAT (COR 1 C-LD):\n'
              '• VKA (INR ≥2.0): 4-Factor PCC over FFP (COR 1 B-R) + IV Vitamin K 5–10 mg (COR 1 C-LD); INR 1.3–1.9: 4F-PCC (COR 2b) + IV Vit K.\n'
              '• Dabigatran: Idarucizumab 5g IV (COR 2a B-NR; aPCC/PCC or RRT if unavailable, COR 2b).\n'
              '• Factor Xa (apixaban/rivaroxaban): Andexanet alfa (COR 2a B-NR) or 4F-PCC/aPCC (COR 2b B-NR).\n'
              '• UFH: IV Protamine (COR 2a; LMWH partial reversal COR 2b). Recent DOAC (<2–8h): activated charcoal (COR 2b).\n'
              '• ASPIRIN HARM WARNING: Do NOT give routine platelet transfusion for aspirin ICH unless emergency craniotomy (COR 3: Harm B-R; PATCH).',
          urgency: ActionUrgency.critical,
          evidence: EvidenceTag(
            section: '2022 ICH Sec 5.2.1 & 5.2.2 · Figure 2',
            cor: 'COR 1 / 3: Harm',
            loe: 'LOE B-R',
            trials: 'INCH / RE-VERSE AD / ANNEXA-4 / PATCH',
          ),
        ),
        const ClinicalActionCard(
          title: 'Neurosurgery, Cerebellar >3 cm (≥15 mL) Evacuation & EVD Triggers',
          detail:
              '• Cerebellar ICH: Immediate surgical evacuation ± EVD if >3 cm / volume ≥15 mL, brainstem compression, hydrocephalus, or deterioration (COR 1 B-NR; avoid EVD alone if cisterns compressed).\n'
              '• Hydrocephalus / Large IVH + impaired LOC: Immediate EVD (COR 1 B-NR; transfer if EVD unavailable; EVD + thrombolytic COR 2a B-R, CLEAR III).\n'
              '• Supratentorial ICH >20–30 mL (GCS 5–12): Consider MIS to reduce mortality (COR 2a B-R, MISTIE III).',
          urgency: ActionUrgency.critical,
          evidence: EvidenceTag(
            section: '2022 ICH Sec 5.3.1, 5.5, 6.1.1–6.1.4',
            cor: 'COR 1',
            loe: 'LOE B-NR',
            trials: 'MISTIE III / CLEAR III / STICH',
          ),
        ),
        const ClinicalActionCard(
          title: 'Neuro-ICU Care & Harm Avoidance (NO Steroids / NO Prophylactic ASM)',
          detail:
              'Admit to stroke unit (COR 1 A) / Neuro-ICU (COR 2a B-NR); stabilize airway (GCS ≤8) before transport (COR 1 C-EO). Monitor glucose (<40–60 COR 1; >180–200 COR 2a); treat fever (normothermia, COR 2b). DO NOT give corticosteroids for elevated ICP (COR 3: No Benefit B-R). DO NOT give prophylactic antiseizure medications without seizures (COR 3: No Benefit B-NR; cEEG ≥24h for unexplained/fluctuating mental status, COR 2a).',
          urgency: ActionUrgency.caution,
          evidence: EvidenceTag(
            section: '2022 ICH Sec 5.3–5.5',
            cor: 'COR 3: No Benefit',
            loe: 'LOE B-R',
          ),
        ),
      ],
    );
  }

  // ===========================================================================
  // PEDIATRIC PATHWAY (2026 AHA/ASA Sec 2.7, 3.2.4–3.2.5, 4.6.1.14, 4.6.5, 4.7.5)
  // ===========================================================================
  DecisionEvaluation _evaluatePediatric({
    required int? latestNihss,
    required LkwWindowCategory? window,
    required CaseDecisionState state,
  }) {
    final ageBand = PediatricAgeBandIds.normalizeLegacy(state.pediatricAgeBand);

    final imaging = <ClinicalActionCard>[
      const ClinicalActionCard(
        title: 'Emergent Cervical + Intracranial MRI / MRA (Preferred First-Line)',
        detail:
            'Preferred modality in pediatric suspected AIS to confirm arterial ischemic stroke, rule out high-frequency pediatric mimics, detect LVO/dissection, and avoid ionizing radiation.',
        urgency: ActionUrgency.critical,
        evidence: EvidenceTag(
          section: 'Sec 3.2 Rec 4',
          cor: 'COR 2a',
          loe: 'LOE C-LD',
          rationaleSummary:
              'Pediatric IVT requires imaging-confirmed AIS (Sec 4.6.1.14); MRI/MRA reliably distinguishes true AIS from pediatric mimics without radiation.',
        ),
      ),
      const ClinicalActionCard(
        title: 'Dose-Reduced Cervical + Intracranial CT / CTA Fallback if MRI >25 min',
        detail:
            'If rapid MRI/MRA is NOT available within 25 minutes (or contraindicated), proceed immediately to pediatric dose-reduced CT/CTA of cervical and intracranial vessels to detect LVO.',
        urgency: ActionUrgency.caution,
        evidence: EvidenceTag(
          section: 'Sec 3.2 Rec 5',
          cor: 'COR 2a',
          loe: 'LOE C-LD',
          rationaleSummary:
              'Must use pediatric-specific radiation dose-reduction protocols while avoiding diagnostic delay >25 minutes.',
        ),
      ),
    ];

    final nextSteps = <ClinicalActionCard>[
      const ClinicalActionCard(
        title: 'Organized Pediatric Stroke Protocol & Joint Neurology/Stroke Evaluation',
        detail:
            'Suspect acute stroke with sudden ongoing focal neurological deficits including FIRST-TIME SEIZURE (COR 1 C-EO). Use PedNIHSS (adult FAST/CPSS perform poorly in children, COR 2b B-NR). Check POC glucose immediately. Note: optimal pediatric BP targets remain a Knowledge Gap (Sec 4.3).',
        urgency: ActionUrgency.critical,
        evidence: EvidenceTag(
          section: 'Sec 2.3.7 · Sec 2.7 Recs 1–2 · Sec 3.1',
          cor: 'COR 1',
          loe: 'LOE B-NR',
          trials: 'TIPS / PedNIHSS',
        ),
      ),
    ];

    if (state.pediatricSickleCellAlert) {
      nextSteps.insert(
        0,
        const ClinicalActionCard(
          title: 'Pediatric Sickle Cell Disease (SCD) — Urgent Pediatric Hematology Consult',
          detail:
              '2026 AHA/ASA Sec 4.6.5 Knowledge Gap: Risk and benefit of IVT in children (<18 y) with SCD and AIS is explicitly UNKNOWN (unlike adults where SCD IVT is COR 2a B-NR). Consult Pediatric Hematology immediately for urgent exchange transfusion / hydration protocol (2019 AHA Pediatric Stroke Statement).',
          urgency: ActionUrgency.critical,
          evidence: EvidenceTag(
            section: 'Sec 4.6.5 Knowledge Gap (p. e363)',
            cor: 'Knowledge Gap',
            loe: 'Pediatric SCD',
            rationaleSummary:
                'Do not extrapolate adult SCD IVT (COR 2a B-NR) directly to children; prioritize urgent pediatric hematology & exchange transfusion.',
          ),
        ),
      );
    }

    // Pediatric ICH Stop-Gate
    final effectiveAbsolute = state.effectiveAbsoluteContraindications;
    final effectiveRelative = state.effectiveRelativeContraindications;
    if (state.ncctShowsIch == true ||
        effectiveAbsolute.contains('ich_on_ncct')) {
      return DecisionEvaluation(
        metadata: kAha2026Metadata,
        pathwayMode: PathwayMode.pediatric,
        requiresDisablingGate: false,
        ivtStatus: IvtDecisionStatus.hemorrhageStop,
        ivtHeadline: 'STOP — Pediatric Intracranial Hemorrhage Detected',
        ivtDetail:
            'ABORT ischemic reperfusion immediately. Engage Pediatric Neurosurgery & PICU STAT; evaluate urgently for AVM, cavernoma, aneurysm, or coagulopathy.',
        ivtEvidence: const EvidenceTag(
          section: '2026 Table 8 · Pediatric Hemorrhage',
          cor: 'COR 3: Harm',
          loe: 'LOE C-EO',
        ),
        shortCircuitReasons: const ['CT/MRI with hemorrhage (Acute ICH)'],
        evtStatus: EvtDecisionStatus.hemorrhageStop,
        evtHeadline: 'Pediatric Ischemic EVT Aborted (ICH)',
        evtDetail:
            'Transition immediately to pediatric hemorrhagic stroke care and vascular imaging (MRA/CTA/DSA).',
        evtEvidence: const EvidenceTag(
          section: 'Pediatric ICH Transition',
          cor: 'COR 1',
          loe: 'LOE C-EO',
        ),
        imagingActions: imaging,
        nextSteps: nextSteps,
      );
    }

    final hitReasons = effectiveAbsolute
        .map((id) => findContraindicationById(id)?.shortTitle ?? id)
        .toList();
    final relativeReasons = effectiveRelative
        .map((id) => findContraindicationById(id)?.shortTitle ?? id)
        .toList();

    // Pediatric IVT Evaluation (Sec 4.6.1 Rec 14; Table 7*)
    final requiresDisablingGate = latestNihss != null && latestNihss < 6;
    late final IvtDecisionStatus ivtStatus;
    late final String ivtHeadline;
    late final String ivtDetail;
    late final EvidenceTag ivtEvidence;

    if (hitReasons.isNotEmpty) {
      final hasBpRefractory =
          effectiveAbsolute.contains('vital_bp_refractory');
      final bpOnly = hasBpRefractory && effectiveAbsolute.length == 1;
      ivtStatus = IvtDecisionStatus.contraindicatedShortCircuit;
      ivtHeadline = 'Pediatric IVT Contraindicated — Short-Circuit to EVT / Medical';
      ivtDetail =
          'Absolute exclusion present (${hitReasons.join(", ")}). Evaluate Pediatric EVT candidacy below.';
      ivtEvidence = EvidenceTag(
        section: bpOnly
            ? '2026 Sec 4.3 · Table 8'
            : (hasBpRefractory
                ? '2026 Table 8 (Tier 3 Absolute) · Sec 4.3'
                : '2026 Table 8 (Tier 3 Absolute)'),
        cor: bpOnly ? 'Absolute Exclusion' : 'Absolute Contraindication',
        loe: bpOnly ? 'LOE B-NR' : 'Table 8',
      );
    } else if (ageBand == PediatricAgeBandIds.neonateLe28d) {
      ivtStatus = IvtDecisionStatus.outsideIvtWindow;
      ivtHeadline = 'Neonate (≤28 days) — Excluded from Pediatric IVT';
      ivtDetail =
          'Neonates ≤28 days are excluded from 2026 AHA/ASA pediatric IVT recommendations (Sec 4.6.1 Rec 14 starts at 28 days). Manage with Neonatology & Pediatric Stroke Neurology.';
      ivtEvidence = const EvidenceTag(
        section: 'Sec 4.6.1 Rec 14',
        cor: 'Excluded / IDD',
        loe: 'Knowledge Gap',
        fdaLabelNote:
            'TNKase FDA Sec 8.4 (Rev 02/2025): Safety & effectiveness in pediatric patients NOT established.',
      );
    } else if (state.pediatricSickleCellAlert) {
      ivtStatus = IvtDecisionStatus.pediatricSpecialistReview;
      ivtHeadline = 'Pediatric SCD + AIS — IVT Risk/Benefit UNKNOWN (Knowledge Gap)';
      ivtDetail =
          'Per 2026 AHA/ASA Sec 4.6.5, risk and benefit of IVT in children (<18y) with Sickle Cell Disease is unknown. Prioritize urgent Pediatric Hematology consult & exchange transfusion evaluation.';
      ivtEvidence = const EvidenceTag(
        section: 'Sec 4.6.5 Knowledge Gap (p. e363)',
        cor: 'Knowledge Gap',
        loe: 'Pediatric SCD',
        rationaleSummary:
            'Adult SCD IVT is COR 2a B-NR (4.6.5.1), but pediatric SCD (<18y) has no graded IVT recommendation.',
      );
    } else if (window != null && window != LkwWindowCategory.under4_5h) {
      ivtStatus = IvtDecisionStatus.outsideIvtWindow;
      ivtHeadline = 'Outside Pediatric IVT Window (> 4.5h / Unknown)';
      ivtDetail =
          '2026 AHA/ASA pediatric IVT (Sec 4.6.1 Rec 14) applies strictly within ≤4.5 hours of symptom onset with confirmed AIS. Evaluate Pediatric EVT (0–24h) below.';
      ivtEvidence = const EvidenceTag(
        section: 'Sec 4.6.1 Rec 14',
        cor: 'Outside 4.5h Window',
        loe: 'LOE C-LD',
      );
    } else if (requiresDisablingGate && state.disablingDeficit == false) {
      ivtStatus = IvtDecisionStatus.minorNonDisablingNoIvt;
      ivtHeadline = 'Non-Disabling Pediatric Presentation — IVT Not Indicated';
      ivtDetail =
          'Sec 4.6.1 Rec 14 requires disabling deficits (PedNIHSS ≥4 in TIPS/TIPSTERS) and confirmed AIS on neuroimaging.';
      ivtEvidence = const EvidenceTag(
        section: 'Sec 4.6.1 Rec 14',
        cor: 'Not Indicated',
        loe: 'LOE C-LD',
        trials: 'TIPS / TIPSTERS',
      );
    } else if (ageBand == null) {
      ivtStatus = IvtDecisionStatus.pendingInputs;
      ivtHeadline = 'Select Pediatric Age Band (≤28d, 28d–5y, or 6–17y)';
      ivtDetail =
          'Choose a categorical Figure 3 age band above (zero DOB stored) to apply exact 2026 pediatric IVT & EVT rules.';
      ivtEvidence = const EvidenceTag(
        section: 'Sec 4.6.1 Rec 14 · Figure 3',
        cor: 'COR 2b (28d–17y)',
        loe: 'LOE C-LD',
      );
    } else {
      final youngChildCaution = ageBand == PediatricAgeBandIds.youngChild28dTo5y
          ? ' Evidence is substantially thinner in infants 28d–<2y (youngest in TIPSTERS was 1.1y); require specialist benefit-risk review.'
          : '';
      ivtStatus = IvtDecisionStatus.pediatricSpecialistReview;
      ivtHeadline = 'Pediatric IVT (Alteplase ONLY) May Be Considered — COR 2b';
      ivtDetail =
          'Ages 28d–17y with CONFIRMED AIS (MRI/CT) ≤4.5h & disabling deficits (PedNIHSS ≥4 in TIPS/TIPSTERS): IV Alteplase may be considered (safe, efficacy uncertain). Tenecteplase (TNK) is NOT recommended in pediatrics (only 11 children in surveillance data; Table 7*: pediatric dosing not determined).$youngChildCaution';
      ivtEvidence = const EvidenceTag(
        section: 'Sec 4.6.1 Rec 14 · Table 7*',
        cor: 'COR 2b',
        loe: 'LOE C-LD',
        trials: 'TIPS / TIPSTERS / KidClot',
        rationaleSummary:
            'First-ever AHA/ASA pediatric IVT recommendation: Alteplase ONLY (0.9 mg/kg in TIPS/TIPSTERS; pediatric dosing not formally determined in Table 7*). Neuroimaging-confirmed AIS required before IVT.',
        fdaLabelNote:
            'TNKase FDA Sec 8.4 (Rev 02/2025): Safety & effectiveness of Tenecteplase in pediatric patients NOT established. Do NOT use Tenecteplase in children.',
      );
    }

    // Pediatric EVT Evaluation (Sec 4.7.5 Recs 1–3 & Figure 3)
    late final EvtDecisionStatus evtStatus;
    late final String evtHeadline;
    late final String evtDetail;
    late final EvidenceTag evtEvidence;

    final hasPedLvo = state.hasAnyEvtTargetOcclusion;
    final hasAnyOcclusion = state.ctaOcclusions.isNotEmpty ||
        (state.vesselOcclusion != VesselOcclusionType.pending &&
            state.vesselOcclusion != VesselOcclusionType.none);

    if (window == LkwWindowCategory.over24h) {
      evtStatus = EvtDecisionStatus.unlikelyBeyond24h;
      evtHeadline = 'Pediatric EVT (> 24h) — IDD';
      evtDetail =
          'Figure 3 classifies pediatric LVO beyond 24 hours as Insufficient Data to Determine (IDD).';
      evtEvidence = const EvidenceTag(
        section: 'Sec 4.7.5 · Figure 3',
        cor: 'IDD',
        loe: 'Knowledge Gap',
      );
    } else if (!hasAnyOcclusion &&
        state.vesselOcclusion == VesselOcclusionType.pending) {
      evtStatus = EvtDecisionStatus.pendingCta;
      evtHeadline = 'Pediatric Vascular Imaging (MRA / Dose-Reduced CTA) Pending';
      evtDetail =
          'Obtain cervical + intracranial MRA (preferred, COR 2a) or dose-reduced CTA (if MRI >25 min, COR 2a) to evaluate LVO or arteriopathy.';
      evtEvidence = const EvidenceTag(
        section: 'Sec 3.2 Recs 4–5 · Sec 4.7.5',
        cor: 'COR 2a',
        loe: 'LOE C-LD',
      );
    } else if (!hasAnyOcclusion &&
        state.vesselOcclusion == VesselOcclusionType.none) {
      evtStatus = EvtDecisionStatus.noTargetOcclusion;
      evtHeadline = 'No Pediatric LVO Identified';
      evtDetail =
          'Focus on neuroprotection, normoglycemia, fever control, and pediatric etiology workup (focal cerebral arteriopathy, cardiac, prothrombotic, dissection).';
      evtEvidence = const EvidenceTag(
        section: 'Sec 4.7.5',
        cor: 'No EVT Target',
        loe: 'LOE B-NR',
      );
    } else if (!hasPedLvo) {
      evtStatus = EvtDecisionStatus.insufficientDataIdd;
      evtHeadline = 'Pediatric Distal / Non-LVO — IDD';
      evtDetail =
          '2026 pediatric EVT recommendations (Sec 4.7.5) apply to Large Vessel Occlusion (LVO) at experienced pediatric stroke centers.';
      evtEvidence = const EvidenceTag(
        section: 'Sec 4.7.5 · Figure 3',
        cor: 'IDD',
        loe: 'Knowledge Gap',
      );
    } else if (ageBand == PediatricAgeBandIds.neonateLe28d) {
      evtStatus = EvtDecisionStatus.insufficientDataIdd;
      evtHeadline = 'Neonate (≤28d) Pediatric LVO — IDD';
      evtDetail =
          'Figure 3 classifies neonates ≤28 days (0–24h LVO) as Insufficient Data to Determine (IDD — case reports only; no systematic evidence).';
      evtEvidence = const EvidenceTag(
        section: 'Sec 4.7.5 · Figure 3',
        cor: 'IDD',
        loe: 'Knowledge Gap',
      );
    } else if (ageBand == null) {
      evtStatus = EvtDecisionStatus.pendingSelectionCriteria;
      evtHeadline = 'Select Pediatric Age Band to Determine EVT Class (2a vs 2b vs IDD)';
      evtDetail =
          'Choose ≤28d (IDD), 28d–5y (COR 2b B-NR), or 6–17y (COR 2a B-NR) above.';
      evtEvidence = const EvidenceTag(
        section: 'Sec 4.7.5 Recs 1–3 · Figure 3',
        cor: 'COR 2a / 2b / IDD',
        loe: 'LOE B-NR',
      );
    } else if (ageBand == PediatricAgeBandIds.child6To17y) {
      final isLate6To24h = window != null && window.isLateEvt6To24h;
      if (isLate6To24h && state.pediatricSalvageableTissue == false) {
        evtStatus = EvtDecisionStatus.insufficientDataIdd;
        evtHeadline = 'Ages 6–17y (6–24h) Without Salvageable Tissue — IDD';
        evtDetail =
            'Rec 4.7.5.2 (6–24h, ages 6–17y, COR 2a B-NR) requires potentially salvageable brain tissue (clinical–infarct mismatch).';
        evtEvidence = const EvidenceTag(
          section: 'Sec 4.7.5 Rec 2 · Figure 3',
          cor: 'IDD',
          loe: 'LOE B-NR',
        );
      } else if (isLate6To24h && state.pediatricSalvageableTissue == null) {
        evtStatus = EvtDecisionStatus.pendingSelectionCriteria;
        evtHeadline = 'Confirm Potentially Salvageable Brain Tissue (6–17y, 6–24h)';
        evtDetail =
            'Rec 4.7.5.2 (COR 2a B-NR) requires potentially salvageable brain tissue in 6–24h (note: pediatric perfusion thresholds are not yet standardized — use clinical–infarct mismatch).';
        evtEvidence = const EvidenceTag(
          section: 'Sec 4.7.5 Rec 2 · Figure 3',
          cor: 'COR 2a (if met)',
          loe: 'LOE B-NR',
          trials: 'Save ChildS Pro / Bhatia 2023',
        );
      } else {
        evtStatus = EvtDecisionStatus.pediatricEvtConsult;
        evtHeadline = isLate6To24h
            ? 'PEDIATRIC EVT CAN BE EFFECTIVE — Ages 6–17y (6–24h + Salvageable Tissue)'
            : 'PEDIATRIC EVT CAN BE EFFECTIVE — Ages 6–17y (0–6h LVO)';
        evtDetail = isLate6To24h
            ? 'Ages 6–17y, LVO, 6–24h with potentially salvageable brain tissue: EVT can be effective (COR 2a B-NR) at centers/operators experienced in pediatric stroke.'
            : 'Ages 6–17y, LVO, 0–6h: EVT can be effective (COR 2a B-NR; intracranial vessels nearly adult-sized per Rule of 5) if performed by experienced neurointerventionalists (Figure 3 also notes salvageable tissue).';
        evtEvidence = EvidenceTag(
          section: isLate6To24h ? 'Sec 4.7.5 Rec 2 · Figure 3' : 'Sec 4.7.5 Rec 1 · Figure 3',
          cor: 'COR 2a',
          loe: 'LOE B-NR',
          trials: 'Save ChildS Pro / Save ChildS / KidClot',
          rationaleSummary:
              'Save ChildS Pro showed superior functional outcomes vs medical care in children ≥6y (especially <6h, PedNIHSS ≥6).',
        );
      }
    } else {
      // young_child_28d_5y (0-24h)
      if (state.pediatricSalvageableTissue == false) {
        evtStatus = EvtDecisionStatus.insufficientDataIdd;
        evtHeadline = 'Ages 28d–5y (0–24h) Without Salvageable Tissue — IDD';
        evtDetail =
            'Rec 4.7.5.3 (28d–5y, 0–24h, COR 2b B-NR) requires potentially salvageable brain tissue.';
        evtEvidence = const EvidenceTag(
          section: 'Sec 4.7.5 Rec 3 · Figure 3',
          cor: 'IDD',
          loe: 'LOE B-NR',
        );
      } else if (state.pediatricSalvageableTissue == null) {
        evtStatus = EvtDecisionStatus.pendingSelectionCriteria;
        evtHeadline = 'Confirm Potentially Salvageable Brain Tissue (28d–5y, 0–24h)';
        evtDetail =
            'Rec 4.7.5.3 (28d–5y, 0–24h, including first-time seizure + LVO) requires potentially salvageable brain tissue and a neurointerventionalist with pediatric experience (COR 2b B-NR).';
        evtEvidence = const EvidenceTag(
          section: 'Sec 4.7.5 Rec 3 · Figure 3',
          cor: 'COR 2b (if met)',
          loe: 'LOE B-NR',
          trials: 'Save ChildS Pro / Save ChildS',
        );
      } else {
        evtStatus = EvtDecisionStatus.pediatricEvtConsult;
        evtHeadline = 'PEDIATRIC EVT MAY BE REASONABLE — Ages 28d–5y (0–24h, COR 2b)';
        evtDetail =
            'Ages 28d–5y, acute focal deficits (including first-time seizure) + LVO within 0–24h + salvageable brain tissue: EVT performed by neurointerventionalists with pediatric experience may be reasonable (smaller vessel caliber; caution <2y).';
        evtEvidence = const EvidenceTag(
          section: 'Sec 4.7.5 Rec 3 · Figure 3',
          cor: 'COR 2b',
          loe: 'LOE B-NR',
          trials: 'Save ChildS Pro / Save ChildS / Bhatia 2023',
          rationaleSummary:
              'Smaller vessel caliber in <6y requires pediatric-experienced neurointerventionalists; evidence in <2y and focal cerebral arteriopathy remains a Knowledge Gap.',
        );
      }
    }

    return DecisionEvaluation(
      metadata: kAha2026Metadata,
      pathwayMode: PathwayMode.pediatric,
      requiresDisablingGate: requiresDisablingGate,
      ivtStatus: ivtStatus,
      ivtHeadline: ivtHeadline,
      ivtDetail: ivtDetail,
      ivtEvidence: ivtEvidence,
      shortCircuitReasons: hitReasons,
      relativeCautionTitles: relativeReasons,
      evtStatus: evtStatus,
      evtHeadline: evtHeadline,
      evtDetail: evtDetail,
      evtEvidence: evtEvidence,
      imagingActions: imaging,
      nextSteps: nextSteps,
    );
  }
}
