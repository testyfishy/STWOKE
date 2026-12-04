import 'package:material_ui/material_ui.dart';

import '../../app/theme/app_theme.dart';
import 'decision_tree_widgets.dart';

enum _BpScenario {
  all('All Phases'),
  acuteAis('Acute AIS'),
  acuteIch('Acute ICH'),
  secondaryPrev('Secondary Prev'),
  primaryPrev('Primary Prev');

  const _BpScenario(this.label);
  final String label;
}

/// Verbatim-verified AHA/ASA Blood Pressure Goals Decision Tree across
/// Acute AIS (2026 AIS §4.3 & Table 7), Acute Spontaneous ICH (2022 ICH §5.1),
/// Chronic Secondary Prevention (2021 SecPrev §4.2 & §5.1.1.6; 2022 ICH §9.1.2),
/// and Primary Prevention (2024 PriPrev §4.6).
class BloodPressureTreeScreen extends StatefulWidget {
  const BloodPressureTreeScreen({super.key});

  @override
  State<BloodPressureTreeScreen> createState() =>
      _BloodPressureTreeScreenState();
}

class _BloodPressureTreeScreenState extends State<BloodPressureTreeScreen> {
  _BpScenario _selected = _BpScenario.all;

  bool _show(_BpScenario s) => _selected == _BpScenario.all || _selected == s;

  @override
  Widget build(BuildContext context) {
    final palette = ClinicalPalette.of(context);
    final theme = Theme.of(context);

    return Scaffold(
      appBar: AppBar(
        title: const Text(
          'Blood Pressure Goals Tree',
          style: TextStyle(fontWeight: FontWeight.w800),
        ),
      ),
      body: SafeArea(
        child: Center(
          child: ConstrainedBox(
            constraints: const BoxConstraints(maxWidth: 720),
            child: ListView(
              key: const Key('bp_tree_list'),
              padding: const EdgeInsets.fromLTRB(14, 12, 14, 36),
              children: [
                TreeRootBanner(
                  icon: Icons.speed_outlined,
                  title: 'Blood Pressure Goals Across Stroke Phases',
                  subtitle:
                      'Select clinical phase for immediate thresholds, monitoring '
                      'cadence, and COR 3: Harm blood pressure floors.',
                  accentColor: palette.caution,
                  surfaceColor: palette.cautionSurface,
                ),
                const SizedBox(height: 10),
                const DecisionCorLegendBar(),
                const SizedBox(height: 10),
                Wrap(
                  spacing: 6,
                  runSpacing: 6,
                  children: [
                    for (final scenario in _BpScenario.values)
                      ChoiceChip(
                        key: Key('bp_filter_${scenario.name}'),
                        label: Text(scenario.label),
                        selected: _selected == scenario,
                        onSelected: (_) => setState(() => _selected = scenario),
                      ),
                  ],
                ),
                const SizedBox(height: 14),

                // =============================================================
                // BRANCH 1: ACUTE ISCHEMIC STROKE (2026 AIS §4.3 & TABLE 7)
                // =============================================================
                if (_show(_BpScenario.acuteAis)) ...[
                  DecisionBranchSection(
                    key: const Key('bp_branch_acute_ais'),
                    icon: Icons.flash_on_rounded,
                    title: 'Acute Ischemic Stroke (AIS)',
                    sourceLabel: '2026 AIS §4.3 & Table 7',
                    accentColor: palette.accent,
                    surfaceColor: palette.accentSurface,
                    subtitle:
                        'Thresholds stratified by IVT, EVT recanalization status, '
                        'or no reperfusion therapy (first 24–72 hours).',
                    children: [
                      const RecommendationNodeCard(
                        cor: GuidelineCor.cor1,
                        loe: 'B-NR',
                        sectionTag: '2026 AIS §4.3.5 & §4.3.7',
                        targetHighlight:
                            'Pre-IVT: <185/110 mm Hg · Post-IVT: <180/105 mm Hg (≥24 h)',
                        headline: 'IV Thrombolysis (IVT) Blood Pressure Pathway',
                        summary:
                            'Lower BP to <185/110 mm Hg before initiating IVT (§4.3.5, '
                            'COR 1 · LOE B-NR) and maintain <180/105 mm Hg for at least '
                            '24 hours after IVT (§4.3.7, COR 1 · LOE B-R).',
                        trialTags: ['NINDS', 'ECASS III', 'AcT', 'TRUTH', 'ENCHANTED'],
                        bullets: [
                          'Table 7 Post-IVT Monitoring Cadence: q15 min × 2 h → q30 min × 6 h → q1 h until 24 h (increase frequency if >180/105 mm Hg).',
                          'Post-IVT intensive SBP <140 mm Hg in mild–moderate AIS: NOT recommended (2026 AIS §4.3.8, COR 3: No Benefit · LOE B-R; ENCHANTED — maintain SBP 140–180 mm Hg).',
                          'Obtain 24-hour follow-up CT/MRI post-IVT before starting antiplatelets or anticoagulants (Table 7).',
                        ],
                      ),
                      TreeBranchConnector(
                        label: 'Endovascular Thrombectomy (EVT)',
                        color: palette.critical,
                      ),
                      const RecommendationNodeCard(
                        cor: GuidelineCor.cor2a,
                        loe: 'B-NR',
                        sectionTag: '2026 AIS §4.3.6 & §4.3.9',
                        targetHighlight:
                            'Pre-EVT (No IVT): ≤185/110 · Post-EVT: ≤180/105 mm Hg (24 h)',
                        headline: 'Peri-Procedural EVT Blood Pressure Targets',
                        summary:
                            'Reasonable to maintain BP ≤185/110 mm Hg before EVT without '
                            'IVT (§4.3.6) and ≤180/105 mm Hg during and for 24 h after EVT (§4.3.9).',
                        trialTags: ['MR CLEAN', 'DAWN', 'ANGEL-ASPECT'],
                      ),
                      const SizedBox(height: 8),
                      const RecommendationNodeCard(
                        cor: GuidelineCor.cor3Harm,
                        loe: 'A',
                        sectionTag: '2026 AIS §4.3.10',
                        targetHighlight:
                            'HARM: Do NOT Lower SBP <140 mm Hg for 72 h Post-EVT (mTICI 2b/2c/3)',
                        headline:
                            'Intensive SBP <140 mm Hg After Successful Anterior LVO EVT Is Harmful',
                        summary:
                            'In anterior-circulation LVO successfully recanalized by EVT '
                            '(mTICI 2b, 2c, or 3) without another specific BP indication, '
                            'targeting SBP <140 mm Hg for the first 72 hours is harmful '
                            'and not recommended.',
                        trialTags: [
                          'OPTIMAL-BP',
                          'ENCHANTED2/MT',
                          'BP-TARGET',
                          'BEST-II',
                        ],
                        bullets: [
                          'OPTIMAL-BP & meta-analysis: SBP <140 mm Hg led to lower functional independence and higher mortality.',
                          'ENCHANTED2/MT: SBP <120 mm Hg for 72 h increased early neurological deterioration and major 3-month disability.',
                        ],
                      ),
                      TreeBranchConnector(
                        label: 'No IVT / No EVT (First 48–72 Hours)',
                        color: palette.pediatric,
                      ),
                      const RecommendationNodeCard(
                        cor: GuidelineCor.cor3NoBenefit,
                        loe: 'A',
                        sectionTag: '2026 AIS §4.3.4 & §4.3.3',
                        targetHighlight:
                            'Permissive HTN <220/120 mm Hg · If ≥220/120: 15% Max Drop',
                        headline: 'Permissive Hypertension Without Reperfusion Therapy',
                        summary:
                            'For BP <220/120 mm Hg without IVT/EVT or comorbid emergency, '
                            'initiating or reinitiating antihypertensives within 48–72 h is '
                            'not effective (§4.3.4, COR 3: No Benefit · LOE A; spontaneous '
                            'BP drop occurs in ≈75%).',
                        bullets: [
                          'BP ≥220/120 mm Hg without IVT/EVT/comorbid emergency: benefit of treating within 48–72 h is uncertain (§4.3.3, COR 2b · LOE C-EO); if treated, use ~15% initial reduction.',
                          'Comorbid hypertensive emergency (ACS, acute HF, aortic dissection, post-IVT sICH, preeclampsia/eclampsia): treat early with ~15% initial reduction (§4.3.2, COR 1 · LOE C-EO).',
                          'Hypotension / hypovolemia: correct to maintain systemic perfusion (§4.3.1, COR 1 · LOE C-LD).',
                        ],
                      ),
                    ],
                  ),
                  const SizedBox(height: 14),
                ],

                // =============================================================
                // BRANCH 2: ACUTE SPONTANEOUS ICH (2022 ICH §5.1)
                // =============================================================
                if (_show(_BpScenario.acuteIch)) ...[
                  DecisionBranchSection(
                    key: const Key('bp_branch_acute_ich'),
                    icon: Icons.emergency_outlined,
                    title: 'Acute Spontaneous Intracerebral Hemorrhage (ICH)',
                    sourceLabel: '2022 ICH §5.1',
                    accentColor: palette.critical,
                    surfaceColor: palette.criticalSurface,
                    subtitle:
                        'Rapid, smooth, titratable SBP lowering to prevent hematoma '
                        'expansion while strictly protecting against hypotension (<130 mm Hg).',
                    children: [
                      const RecommendationNodeCard(
                        cor: GuidelineCor.cor2a,
                        loe: 'C-LD',
                        sectionTag: '2022 ICH §5.1.1 & §5.1.2',
                        targetHighlight:
                            'Start ≤2 h · Reach Target ≤1 h · Smooth Control (Avoid >60 mm Hg Drop)',
                        headline: 'Timing, Titration Smoothness & Agent Safeguards',
                        summary:
                            'Initiate acute BP lowering within 2 hours of ICH onset and '
                            'reach target within 1 hour (§5.1.2, COR 2a · LOE C-LD). '
                            'Maintain smooth, sustained control avoiding SBP peaks and '
                            'large variability (§5.1.1, COR 2a · LOE B-NR).',
                        trialTags: ['INTERACT2', 'ATACH-2', 'RIGHT-2'],
                        bullets: [
                          'Avoid rapid SBP drop >60 mm Hg in the first hour (linked to worse outcomes; caution when presenting SBP ≥220 mm Hg; ≥90 mm Hg drop linked to AKI).',
                          'Use rapid-onset titratable IV agents (e.g., IV nicardipine); AVOID venous vasodilators / nitroglycerin (RIGHT-2: worse outcomes & larger hematoma/edema).',
                        ],
                      ),
                      TreeBranchConnector(
                        label: 'Mild–Moderate ICH Presenting With SBP 150–220 mm Hg',
                        color: palette.caution,
                      ),
                      const RecommendationNodeCard(
                        cor: GuidelineCor.cor2b,
                        loe: 'B-R',
                        sectionTag: '2022 ICH §5.1.3',
                        targetHighlight: 'Target SBP 140 mm Hg (Maintain 130–150 mm Hg)',
                        headline: 'Mild-to-Moderate ICH Target Range',
                        summary:
                            'Acute lowering of SBP to a target of 140 mm Hg with a goal '
                            'of maintaining 130 to 150 mm Hg is safe and may be reasonable '
                            'for improving functional outcomes.',
                        trialTags: ['INTERACT2', 'ATACH-2'],
                      ),
                      const SizedBox(height: 8),
                      const RecommendationNodeCard(
                        cor: GuidelineCor.cor3Harm,
                        loe: 'B-R',
                        sectionTag: '2022 ICH §5.1.5',
                        targetHighlight: 'HARM: Do NOT Lower SBP <130 mm Hg',
                        headline: 'Acute Lowering to SBP <130 mm Hg Is Potentially Harmful',
                        summary:
                            'In mild-to-moderate ICH presenting with SBP >150 mm Hg, '
                            'acute lowering of SBP to <130 mm Hg is potentially harmful '
                            '(ATACH-2: increased renal and serious adverse events without functional benefit).',
                        trialTags: ['ATACH-2'],
                      ),
                      TreeBranchConnector(
                        label: 'Large / Severe ICH or Surgical Decompression',
                        color: palette.caution,
                      ),
                      const RecommendationNodeCard(
                        cor: GuidelineCor.cor2b,
                        loe: 'C-LD',
                        sectionTag: '2022 ICH §5.1.4',
                        targetHighlight: 'Large / Severe ICH: Maintain CPP 60 to ≥70 mm Hg',
                        headline: 'Intensive Lowering Not Well Established in Severe ICH',
                        summary:
                            'In large or severe ICH (GCS <13, NIHSS ≥10, ICH volume ≥30 mL, '
                            'or IVH) or surgical decompression, safety/efficacy of intensive '
                            'BP lowering are not well established. Maintain CPP 60 to ≥70 mm Hg '
                            'when ICP monitoring/EVD is present.',
                      ),
                    ],
                  ),
                  const SizedBox(height: 14),
                ],

                // =============================================================
                // BRANCH 3: SECONDARY PREVENTION LONG-TERM BP
                // =============================================================
                if (_show(_BpScenario.secondaryPrev)) ...[
                  DecisionBranchSection(
                    key: const Key('bp_branch_secondary_prev'),
                    icon: Icons.favorite_border_rounded,
                    title: 'Secondary Prevention Long-Term BP (Stable Outpatient)',
                    sourceLabel: '2021 SecPrev §4.2 & §5.1.1.6 · 2022 ICH §9.1.2',
                    accentColor: palette.clear,
                    surfaceColor: palette.clearSurface,
                    subtitle:
                        'Applies after acute 48–72 h stabilization once neurologically stable.',
                    children: [
                      const RecommendationNodeCard(
                        cor: GuidelineCor.cor1,
                        loe: 'B-R',
                        sectionTag: '2021 SecPrev §4.2.1–4.2.4',
                        targetHighlight:
                            'Goal <130/80 mm Hg · Preferred: Thiazide / ACEi / ARB',
                        headline: 'Standard Post-AIS / TIA Long-Term Blood Pressure Goal',
                        summary:
                            'Office BP goal <130/80 mm Hg is recommended for most patients '
                            'with stroke or TIA (§4.2.2, COR 1 · LOE B-R; initiate if avg '
                            '≥130/80 even without prior HTN, §4.2.4, COR 2a · LOE B-R).',
                        trialTags: ['RESPECT', 'PAST-BP', 'SPS3', 'PODCAST', 'PRoFESS'],
                        bullets: [
                          'First-line classes: thiazide diuretic, ACE inhibitor, or ARB (§4.2.1, COR 1 · LOE A); CCB is a reasonable additional option.',
                          'Individualize regimen for comorbidities (T2D, CKD, AF) and patient preference (§4.2.3, COR 1 · LOE B-NR).',
                        ],
                      ),
                      TreeBranchConnector(
                        label: 'Symptomatic Intracranial Stenosis (50%–99% ICAS) Carve-Out',
                        color: palette.caution,
                      ),
                      const RecommendationNodeCard(
                        cor: GuidelineCor.cor1,
                        loe: 'B-NR',
                        sectionTag: '2021 SecPrev §5.1.1.6',
                        targetHighlight: 'ICAS Exception (50%–99% Stenosis): SBP <140 mm Hg',
                        headline: 'Higher SBP Ceiling (<140 mm Hg) for Symptomatic ICAS',
                        summary:
                            'In stroke or TIA attributable to 50%–99% stenosis of a major '
                            'intracranial artery, maintain SBP <140 mm Hg alongside '
                            'high-intensity statin therapy and at least moderate physical activity.',
                      ),
                      TreeBranchConnector(
                        label: 'Post-Spontaneous ICH Long-Term Prevention',
                        color: palette.clear,
                      ),
                      const RecommendationNodeCard(
                        cor: GuidelineCor.cor1,
                        loe: 'B-R',
                        sectionTag: '2022 ICH §9.1.2.1 & §9.1.2.2',
                        targetHighlight: 'Post-ICH Long-Term Goal: ≤130/80 mm Hg',
                        headline: 'Blood Pressure Control Prevents ICH Recurrence',
                        summary:
                            'BP control is recommended after spontaneous ICH (§9.1.2.1, '
                            'COR 1 · LOE B-R); lowering BP to 130/80 mm Hg long-term is '
                            'reasonable (§9.1.2.2, COR 2a · LOE B-NR).',
                        trialTags: ['PROGRESS', 'PRoFESS'],
                      ),
                    ],
                  ),
                  const SizedBox(height: 14),
                ],

                // =============================================================
                // BRANCH 4: PRIMARY PREVENTION CALLOUT (2024 PriPrev §4.6)
                // =============================================================
                if (_show(_BpScenario.primaryPrev)) ...[
                  DecisionBranchSection(
                    key: const Key('bp_branch_primary_prev'),
                    icon: Icons.shield_outlined,
                    title: 'Primary Prevention BP Callout',
                    sourceLabel: '2024 PriPrev §4.6',
                    accentColor: palette.pediatric,
                    surfaceColor: palette.pediatricSurface,
                    subtitle:
                        'Screen all adults ≥18 y (§4.6.1, COR 1 · LOE C-LD).',
                    children: [
                      const RecommendationNodeCard(
                        cor: GuidelineCor.cor1,
                        loe: 'A',
                        sectionTag: '2024 PriPrev §4.6.2–4.6.4',
                        targetHighlight:
                            'Target <130/80 mm Hg · ≥2 Antihypertensive Agents for Most Adults',
                        headline: 'Primary Stroke Prevention Blood Pressure Therapy',
                        summary:
                            'For Stage 2 HTN (≥140/≥90) or Stage 1 HTN (130–139/80–89) '
                            'with higher ASCVD risk, treat with lifestyle + medications to '
                            '<130/80 mm Hg (§4.6.2). Most adults require ≥2 agents (§4.6.4).',
                        trialTags: ['ALLHAT', 'SPRINT', 'ACCORD BP'],
                        bullets: [
                          'Initial drug classes: thiazide / thiazide-like diuretic, CCB, ACEi, or ARB (§4.6.3, COR 1 · LOE A).',
                          'First-step β-blockers were inferior to diuretics, CCBs, ACEi, or ARBs for primary stroke prevention.',
                        ],
                      ),
                    ],
                  ),
                  const SizedBox(height: 14),
                ],

                const GuidelineCitationsFooter(
                  citations: [
                    '2026 AHA/ASA AIS Guideline: Prabhakaran S, et al. Stroke. 2026;57:e316–e436. DOI: 10.1161/STR.0000000000000513 (§4.3, Table 7).',
                    '2022 AHA/ASA Spontaneous ICH Guideline: Greenberg SM, et al. Stroke. 2022;53:e282–e361. DOI: 10.1161/STR.0000000000000407 (§5.1, §9.1.2).',
                    '2021 AHA/ASA Secondary Prevention Guideline: Kleindorfer DO, et al. Stroke. 2021;52:e364–e467. DOI: 10.1161/STR.0000000000000375 (§4.2, §5.1.1).',
                    '2024 AHA/ASA Primary Prevention Guideline: Bushnell C, et al. Stroke. 2024;55:e344–e424. DOI: 10.1161/STR.0000000000000475 (§4.6).',
                  ],
                ),
                const SizedBox(height: 6),
                Text(
                  'Offline & Zero-PHI · AHA/ASA Verbatim Reference',
                  textAlign: TextAlign.center,
                  style: theme.textTheme.labelSmall?.copyWith(
                    color: palette.mutedText,
                  ),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}
