import 'package:material_ui/material_ui.dart';

import '../../app/theme/app_theme.dart';
import 'decision_tree_widgets.dart';

enum _LipidScenario {
  all('All Pathways'),
  ldlStepwise('Post-AIS LDL-C'),
  biomarkers('Lp(a) & ApoB'),
  triglycerides('High TG'),
  postIch('Post-ICH Statin'),
  primaryPrev('Primary Prev');

  const _LipidScenario(this.label);
  final String label;
}

/// ACC/AHA & AHA/ASA Hyperlipidemia & Dyslipidemia Decision Tree integrating
/// the 2026 ACC/AHA/Multisociety Dyslipidemia Guideline alongside 2021 AHA/ASA
/// Secondary Prevention (§4.3.1–4.3.2, §5.1.1–§5.1.3), 2022 ICH (§9.1.4), and
/// 2024 Primary Prevention (§4.7).
class HyperlipidemiaTreeScreen extends StatelessWidget {
  const HyperlipidemiaTreeScreen({super.key});

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: const Text(
          'Hyperlipidemia Decision Tree',
          style: TextStyle(fontWeight: FontWeight.w800),
        ),
      ),
      body: const SafeArea(
        child: HyperlipidemiaTreeBody(),
      ),
    );
  }
}

/// Embeddable body for the Hyperlipidemia & Dyslipidemia Decision Tree (used by
/// [HyperlipidemiaTreeScreen] and Dual-Screen Master–Detail layouts).
class HyperlipidemiaTreeBody extends StatefulWidget {
  const HyperlipidemiaTreeBody({super.key});

  @override
  State<HyperlipidemiaTreeBody> createState() => _HyperlipidemiaTreeBodyState();
}

class _HyperlipidemiaTreeBodyState extends State<HyperlipidemiaTreeBody> {
  _LipidScenario _selected = _LipidScenario.all;

  bool _show(_LipidScenario s) =>
      _selected == _LipidScenario.all || _selected == s;

  @override
  Widget build(BuildContext context) {
    final palette = ClinicalPalette.of(context);

    return Center(
      child: ConstrainedBox(
        constraints: const BoxConstraints(maxWidth: 720),
        child: ListView(
          key: const Key('lipid_tree_list'),
          padding: const EdgeInsets.fromLTRB(14, 12, 14, 36),
          children: [
            TreeRootBanner(
              icon: Icons.science_outlined,
              title: 'Hyperlipidemia & Dyslipidemia Therapy',
              subtitle:
                  '2026 ACC/AHA Dyslipidemia targets: LDL-C <55 mg/dL '
                  '(Very High-Risk ASCVD) vs <70 mg/dL (non–very high risk), '
                  'flexible non-statin escalation (ezetimibe, PCSK9 mAb, '
                  'bempedoic acid, inclisiran), universal Lp(a), High TG, '
                  'Post-ICH nuance, and Primary Prevention.',
              accentColor: palette.pediatric,
              surfaceColor: palette.pediatricSurface,
            ),
            const SizedBox(height: 10),
            const DecisionCorLegendBar(),
            const SizedBox(height: 10),
            Wrap(
              spacing: 8,
              runSpacing: 6,
              children: [
                for (final scenario in _LipidScenario.values)
                  FlowsheetFilterChip(
                    key: Key('lipid_filter_${scenario.name}'),
                    label: scenario.label,
                    selected: _selected == scenario,
                    onSelected: (_) => setState(() => _selected = scenario),
                  ),
              ],
            ),
            const SizedBox(height: 14),

                // =============================================================
                // BRANCH 1: POST-AIS / TIA LDL-C PATHWAY (2026 DYSLIPIDEMIA + 2021 SECPREV)
                // =============================================================
                if (_show(_LipidScenario.ldlStepwise)) ...[
                  DecisionBranchSection(
                    key: const Key('lipid_branch_ldl'),
                    icon: Icons.trending_down_rounded,
                    title: 'Secondary Prevention Post-AIS / TIA — LDL-C Pathway',
                    sourceLabel: '2026 ACC/AHA Dyslipidemia · 2021 SecPrev §4.3.1',
                    accentColor: palette.clear,
                    surfaceColor: palette.clearSurface,
                    subtitle:
                        'Reconciliation: 2021 AHA/ASA SecPrev (TST) established '
                        'LDL-C <70 mg/dL; 2026 ACC/AHA Dyslipidemia lowered Very '
                        'High-Risk Clinical ASCVD (most atherosclerotic AIS/TIA) '
                        'to LDL-C <55 mg/dL (non-HDL-C <85 mg/dL). SPARCL & TST '
                        'apply to noncardioembolic / atherosclerotic AIS/TIA.',
                    children: [
                      const RecommendationNodeCard(
                        cor: GuidelineCor.cor1,
                        loe: 'A',
                        sectionTag: '2026 Dyslipidemia · 2021 SecPrev §4.3.1',
                        targetHighlight:
                            'Very High-Risk ASCVD → LDL-C <55 mg/dL · Non-HDL-C <85 mg/dL (≥50% Reduction)',
                        headline:
                            'Intensive Statin + Escalation for Very High-Risk Atherosclerotic AIS/TIA',
                        summary:
                            'Most atherosclerotic ischemic stroke/TIA patients meet '
                            '2026 Very High-Risk Clinical ASCVD criteria. Start '
                            'maximally tolerated high-intensity statin (COR 1) and '
                            'escalate with ezetimibe and/or PCSK9 mAb (COR 1) to '
                            'achieve LDL-C <55 mg/dL (<1.4 mmol/L) and non-HDL-C <85 mg/dL.',
                        trialTags: [
                          'SPARCL',
                          'TST',
                          'IMPROVE-IT',
                          'FOURIER',
                          'ODYSSEY OUTCOMES',
                        ],
                        bullets: [
                          'Very High-Risk ASCVD = ≥2 Major ASCVD Events (ischemic stroke, recent ACS ≤12 mo, prior MI, or symptomatic PAD with revascularization/amputation) OR 1 Major Event + ≥2 High-Risk Conditions (age ≥65 y, prior CABG/PCI, current smoking, diabetes, heart failure, HTN, CKD, heterozygous FH, or persistent LDL-C ≥100 mg/dL on max statin + ezetimibe).',
                          'High-intensity statin regimens (≥50% LDL-C lowering): atorvastatin 80 mg/d (SPARCL: stroke 11.2% vs 13.1%, adj HR 0.84 for LDL-C >100 without CHD, 2021 §4.3.1.1 COR 1 A) or rosuvastatin 20–40 mg/d.',
                          'Atherosclerotic territories with explicit COR 1 lipid recs (2021 SecPrev): symptomatic 50%–99% ICAS high-intensity statin (§5.1.1.6, COR 1 B-NR); extracranial carotid (§5.1.2.1 Rec 3) & vertebral (§5.1.2.2 Rec 1) intensive medical/lipid therapy (COR 1 A); aortic arch atheroma intensive lipid lowering to <70 mg/dL (§5.1.3.1, COR 1 B-R; <55 if very high-risk ASCVD).',
                        ],
                      ),
                      TreeBranchConnector(
                        label: 'Clinical ASCVD NOT at Very High Risk',
                        color: palette.clear,
                      ),
                      const RecommendationNodeCard(
                        cor: GuidelineCor.cor1,
                        loe: 'A',
                        sectionTag: '2026 Dyslipidemia · 2021 SecPrev §4.3.1.2',
                        targetHighlight:
                            'Non–Very High-Risk ASCVD → LDL-C <70 mg/dL · Non-HDL-C <100 mg/dL',
                        headline:
                            'Standard Atherosclerotic AIS/TIA Goal (Intensifying to <55 Reasonable)',
                        summary:
                            'In atherosclerotic AIS or TIA NOT meeting Very High-Risk '
                            'criteria, treat to LDL-C <70 mg/dL (<1.8 mmol/L) and '
                            'non-HDL-C <100 mg/dL (TST: MACE 8.5% vs 10.9%, HR 0.78). '
                            'Intensifying to LDL-C <55 mg/dL is reasonable when tolerated (2026 COR 2a).',
                        trialTags: ['TST', 'IMPROVE-IT'],
                        bullets: [
                          'Guideline reconciliation: 2021 AHA/ASA SecPrev §4.3.1.2–3 (COR 1 A / 2a B-NR) set <70 mg/dL for atherosclerotic AIS/TIA and PCSK9i if >70 on max statin + ezetimibe; 2026 ACC/AHA Dyslipidemia lowered the Very High-Risk ASCVD goal to <55 mg/dL.',
                        ],
                      ),
                      TreeBranchConnector(
                        label:
                            'Flexible Gap-Based Non-Statin Escalation (If Not at Goal or Statin-Intolerant)',
                        color: palette.accent,
                      ),
                      const RecommendationNodeCard(
                        cor: GuidelineCor.cor1,
                        loe: 'A',
                        sectionTag: '2026 ACC/AHA Dyslipidemia',
                        targetHighlight:
                            'Gap-Based Add-On: Ezetimibe (COR 1) · PCSK9 mAb (COR 1/2a) · Bempedoic Acid (COR 1 Statin Intolerance)',
                        headline:
                            'Flexible Non-Statin Sequencing (Retires Rigid Ezetimibe-First Gate)',
                        summary:
                            'Match non-statin selection to distance from LDL-C goal '
                            '(<55 or <70 mg/dL), statin tolerance, and access rather '
                            'than requiring sequential ezetimibe failure when a large '
                            'LDL-C gap exists.',
                        trialTags: [
                          'IMPROVE-IT',
                          'FOURIER',
                          'ODYSSEY OUTCOMES',
                          'CLEAR Outcomes',
                        ],
                        bullets: [
                          'Ezetimibe (COR 1): oral first-line add-on (~18%–25% incremental LDL-C lowering; low-cost generic).',
                          'PCSK9 mAb — evolocumab or alirocumab (COR 1 / COR 2a by risk tier & gap): ~50%–60% additional LDL-C lowering; can be added directly when gap to <55 mg/dL is large.',
                          'Bempedoic acid (COR 1 in statin intolerance): backed by CLEAR Outcomes (13% MACE reduction) and effective oral add-on toward <55 mg/dL.',
                        ],
                      ),
                      const SizedBox(height: 8),
                      const RecommendationNodeCard(
                        cor: GuidelineCor.cor2a,
                        loe: 'C-LD',
                        sectionTag: '2026 ACC/AHA Dyslipidemia',
                        targetHighlight:
                            'Inclisiran (PCSK9 siRNA, Twice-Yearly SC) — COR 2a Alternative',
                        headline: 'Twice-Yearly siRNA Option for Persistent LDL-C Gap',
                        summary:
                            'Practical COR 2a alternative (~50% LDL-C reduction in '
                            'ORION-9/10/11) for patients not at goal on maximally '
                            'tolerated statin ± ezetimibe or with PCSK9 mAb '
                            'intolerance/access barriers (dedicated CV outcomes '
                            'trials ORION-4 / VICTORION-2P ongoing).',
                      ),
                      TreeBranchConnector(
                        label: 'Follow-Up Lipid & Safety Monitoring',
                        color: palette.clear,
                      ),
                      const RecommendationNodeCard(
                        cor: GuidelineCor.cor1,
                        loe: 'A',
                        sectionTag: '2021 SecPrev §4.3.1.4 & §3 Rec 5',
                        targetHighlight:
                            'Monitor Fasting Lipids at 4–12 Weeks, Then Every 3–12 Months',
                        headline: 'Reassess Adherence, LDL-C / Non-HDL-C Response & Safety',
                        summary:
                            'Measure fasting lipids and appropriate safety indicators '
                            '4 to 12 weeks after statin/non-statin initiation or dose '
                            'adjustment, and every 3 to 12 months thereafter.',
                        bullets: [
                          'Baseline diagnostic evaluation (§3 Rec 5, COR 1 B-NR): fasting or nonfasting lipid profile acceptable; repeat fasting if nonfasting TG >440 mg/dL.',
                        ],
                      ),
                    ],
                  ),
                  const SizedBox(height: 14),
                ],

                // =============================================================
                // BRANCH 2: UNIVERSAL Lp(a), ApoB & NON-HDL-C (2026 DYSLIPIDEMIA)
                // =============================================================
                if (_show(_LipidScenario.biomarkers)) ...[
                  DecisionBranchSection(
                    key: const Key('lipid_branch_biomarkers'),
                    icon: Icons.biotech_outlined,
                    title: 'Universal Lp(a) Screening, ApoB & Non-HDL-C',
                    sourceLabel: '2026 ACC/AHA Dyslipidemia',
                    accentColor: palette.accent,
                    surfaceColor: palette.accentSurface,
                    subtitle:
                        'Capture genetically driven residual risk and atherogenic '
                        'particle burden beyond LDL-C alone.',
                    children: [
                      const RecommendationNodeCard(
                        cor: GuidelineCor.cor1,
                        loe: 'B-NR',
                        sectionTag: '2026 ACC/AHA Dyslipidemia',
                        targetHighlight:
                            'Universal Once-in-Lifetime Adult Lp(a) Screening (Elevated ≥50 mg/dL or ≥125 nmol/L)',
                        headline: 'Measure Lipoprotein(a) At Least Once in All Adults',
                        summary:
                            'Lp(a) is predominantly genetically determined. Elevated '
                            'Lp(a) ≥50 mg/dL (≥125 nmol/L) confers ~40% relative '
                            'ASCVD risk increase and prompts risk reclassification, '
                            'intensified LDL-C lowering, and family cascade screening.',
                        bullets: [
                          'ApoB & Non-HDL-C: elevated role alongside LDL-C in diabetes, metabolic/CKM syndrome, or hypertriglyceridemia to capture total atherogenic particles (non-HDL-C <85 mg/dL and typical ApoB <65–70 mg/dL in very high-risk ASCVD).',
                        ],
                      ),
                    ],
                  ),
                  const SizedBox(height: 14),
                ],

                // =============================================================
                // BRANCH 3: HYPERTRIGLYCERIDEMIA (2021 SecPrev §4.3.2 + 2026 Dyslipidemia)
                // =============================================================
                if (_show(_LipidScenario.triglycerides)) ...[
                  DecisionBranchSection(
                    key: const Key('lipid_branch_tg'),
                    icon: Icons.water_drop_outlined,
                    title: 'Hypertriglyceridemia Post-AIS / TIA',
                    sourceLabel: '2021 SecPrev §4.3.2 · 2026 Dyslipidemia',
                    accentColor: palette.accent,
                    surfaceColor: palette.accentSurface,
                    subtitle:
                        'Separate pathways for moderate hyperTG (135–499 / 150–499 mg/dL) '
                        'and severe hyperTG (≥500 mg/dL).',
                    children: [
                      const RecommendationNodeCard(
                        cor: GuidelineCor.cor2a,
                        loe: 'B-R',
                        sectionTag: '2021 SecPrev §4.3.2.1 · 2026 Dyslipidemia',
                        targetHighlight:
                            'Fasting TG 135–499 mg/dL → Icosapent Ethyl (IPE) 2 g BID',
                        headline: 'Icosapent Ethyl 2 g Twice Daily on Statin Therapy',
                        summary:
                            'Reasonable to reduce recurrent stroke in AIS/TIA patients '
                            'with fasting TG 135–499 mg/dL and LDL-C 41–100 mg/dL on '
                            'moderate/high-intensity statin, HbA1c <10%, and NO history '
                            'of pancreatitis, AF, or severe heart failure.',
                        trialTags: ['REDUCE-IT', 'JELIS'],
                        bullets: [
                          '2026 Dyslipidemia reconciliation: aligns on persistent fasting TG 150–499 mg/dL on maximally tolerated statin in established ASCVD or DM + risk factors → icosapent ethyl 2 g BID (2021 SecPrev used the REDUCE-IT inclusion floor of 135 mg/dL).',
                          'REDUCE-IT: 25% MACE reduction (17.2% vs 22.0%, HR 0.75); small increase in AF (5.3% vs 3.9% — hence AF exclusion).',
                          'Do NOT substitute mixed EPA/DHA fish oil formulations (STRENGTH & OMEMI showed no benefit).',
                        ],
                      ),
                      TreeBranchConnector(
                        label: 'Severe Hypertriglyceridemia (Fasting TG ≥500 mg/dL)',
                        color: palette.caution,
                      ),
                      const RecommendationNodeCard(
                        cor: GuidelineCor.cor2a,
                        loe: 'B-NR',
                        sectionTag: '2021 SecPrev §4.3.2.2',
                        targetHighlight:
                            'Fasting TG ≥500 mg/dL → Secondary Causes, Diet, Omega-3 & Fibrate',
                        headline: 'Prevent Acute Pancreatitis & Lower ASCVD Risk',
                        summary:
                            'Identify/address secondary causes; if persistently elevated '
                            'or rising, implement very low-fat diet, avoid refined carbs '
                            'and alcohol, add omega-3 fatty acids, and use fibrate therapy '
                            'if needed to prevent acute pancreatitis.',
                        bullets: [
                          'When combining a fibrate with a statin, fenofibrate is safer than gemfibrozil (lower severe myopathy risk).',
                          'Extended-release niacin and routine fibrates added to statins have NOT improved cardiovascular outcomes.',
                        ],
                      ),
                    ],
                  ),
                  const SizedBox(height: 14),
                ],

                // =============================================================
                // BRANCH 4: POST-ICH STATIN NUANCE (2022 ICH §9.1.4)
                // =============================================================
                if (_show(_LipidScenario.postIch)) ...[
                  DecisionBranchSection(
                    key: const Key('lipid_branch_post_ich'),
                    icon: Icons.warning_amber_rounded,
                    title: 'Post-Spontaneous ICH Statin Nuance',
                    sourceLabel: '2022 ICH §9.1.4',
                    accentColor: palette.caution,
                    surfaceColor: palette.cautionSurface,
                    subtitle:
                        'Balance ischemic ASCVD / stroke risk against lobar/CAA ICH recurrence.',
                    children: [
                      const RecommendationNodeCard(
                        cor: GuidelineCor.cor2b,
                        loe: 'B-NR',
                        sectionTag: '2022 ICH §9.1.4.1',
                        targetHighlight:
                            'Post-ICH Statins: Uncertain Risk/Benefit — Individualize',
                        headline:
                            'Individualize Statin Start/Resumption by ASCVD vs Lobar/CAA Risk',
                        summary:
                            'In patients with spontaneous ICH and an established statin '
                            'indication, the risks and benefits of statin therapy on ICH '
                            'outcomes and recurrence relative to overall CV prevention '
                            'are uncertain.',
                        trialTags: ['SPARCL'],
                        bullets: [
                          'SPARCL showed higher ICH with atorvastatin 80 mg (especially prior ICH), while observational cohorts have not replicated excess recurrence and suggest lower mortality.',
                          'Lipophilic statins may have higher ICH rates than hydrophilic statins; PCSK9i have not suggested increased first-ICH risk (post-ICH recurrence unstudied).',
                          'Note (§9.1.4.2, COR 3: Harm · LOE B-NR): Avoid regular long-term NSAIDs after spontaneous ICH due to increased ICH risk.',
                        ],
                      ),
                    ],
                  ),
                  const SizedBox(height: 14),
                ],

                // =============================================================
                // BRANCH 5: PRIMARY PREVENTION (2024 PriPrev §4.7 + 2026 PREVENT-ASCVD)
                // =============================================================
                if (_show(_LipidScenario.primaryPrev)) ...[
                  DecisionBranchSection(
                    key: const Key('lipid_branch_primary_prev'),
                    icon: Icons.shield_outlined,
                    title: 'Primary Prevention Lipids Callout',
                    sourceLabel: '2024 PriPrev §4.7 · 2026 PREVENT-ASCVD',
                    accentColor: palette.pediatric,
                    surfaceColor: palette.pediatricSurface,
                    subtitle:
                        'First-stroke prevention across statins, PREVENT-ASCVD risk '
                        'stratification, non-statins, and omega-3.',
                    children: [
                      const RecommendationNodeCard(
                        cor: GuidelineCor.cor1,
                        loe: 'A',
                        sectionTag: '2024 PriPrev §4.7.1 · 2026 Dyslipidemia',
                        targetHighlight:
                            'Statin Therapy Recommended · 2026 PREVENT-ASCVD Replaces PCE',
                        headline: 'Statins Reduce First Stroke Without Raising Primary ICH',
                        summary:
                            'Recommended for qualifying adults (2024 PriPrev §4.7.1: '
                            'LDL-C >190 mg/dL, high 10-y ASCVD risk, or intermediate '
                            'risk + enhancers). 2026 Dyslipidemia replaces Pooled Cohort '
                            'Equations (PCE) with race-free PREVENT-ASCVD equations.',
                        trialTags: ['HOPE-3', 'PREVENT-ASCVD'],
                        bullets: [
                          '2026 PREVENT-ASCVD Primary Prevention targets: High-risk (10-y PREVENT-ASCVD ≥10%) → LDL-C <70 mg/dL; borderline/intermediate risk → LDL-C <100 mg/dL.',
                          'HOPE-3 (HR 0.70): no evidence that statins increase hemorrhagic stroke risk in primary prevention.',
                        ],
                      ),
                      const SizedBox(height: 8),
                      const RecommendationNodeCard(
                        cor: GuidelineCor.cor2b,
                        loe: 'A',
                        sectionTag: '2024 PriPrev §4.7.2 & §4.7.3',
                        targetHighlight:
                            'PCSK9i (2b · A) & Bempedoic Acid (2b · B-R): First-Stroke Benefit Uncertain',
                        headline: 'Non-Statin First-Stroke Evidence Is Uncertain',
                        summary:
                            'Alirocumab or evolocumab benefit vs active lipid therapy for '
                            'first stroke is uncertain (§4.7.2, COR 2b · LOE A). In '
                            'statin-intolerant adults without CVD, LDL-C >100 mg/dL, '
                            'and elevated CV risk, bempedoic acid for first stroke is '
                            'not well established (§4.7.3, COR 2b · LOE B-R; note 2026 '
                            'Dyslipidemia elevates bempedoic acid to COR 1 for statin-intolerant ASCVD/MACE).',
                        trialTags: ['CLEAR Outcomes'],
                      ),
                      const SizedBox(height: 8),
                      const RecommendationNodeCard(
                        cor: GuidelineCor.cor3NoBenefit,
                        loe: 'A',
                        sectionTag: '2024 PriPrev §4.7.4',
                        targetHighlight:
                            'OTC / Long-Chain Omega-3 Supplementation: NOT Recommended',
                        headline: 'No Primary Stroke Prevention Benefit From Omega-3 Supplements',
                        summary:
                            'In adults with moderate or low intake of long-chain omega-3 '
                            'fatty acids, supplementation is not recommended to reduce '
                            'first stroke risk.',
                      ),
                    ],
                  ),
                  const SizedBox(height: 14),
                ],

                const GuidelineCitationsFooter(
                  citations: [
                    '2026 ACC/AHA/Multisociety Dyslipidemia Guideline: Circulation / JACC (Mar 2026). DOI: 10.1161/CIR.0000000000001423 / 10.1016/j.jacc.2025.11.016 (Very High-Risk LDL-C <55, Non-HDL-C <85, Flexible Non-Statins, Universal Lp(a), PREVENT-ASCVD).',
                    '2021 AHA/ASA Secondary Prevention Guideline: Kleindorfer DO, et al. Stroke. 2021;52:e364–e467. DOI: 10.1161/STR.0000000000000375 (§4.3.1–4.3.2, Table 5, §5.1.1–§5.1.3).',
                    '2022 AHA/ASA Spontaneous ICH Guideline: Greenberg SM, et al. Stroke. 2022;53:e282–e361. DOI: 10.1161/STR.0000000000000407 (§9.1.4).',
                    '2024 AHA/ASA Primary Prevention Guideline: Bushnell C, et al. Stroke. 2024;55:e344–e424. DOI: 10.1161/STR.0000000000000475 (§4.7).',
                  ],
                ),
                const SizedBox(height: 6),
                const FlowsheetIndependentFooterNote(
                  referenceLabel: 'AHA/ASA & ACC/AHA Guideline Reference',
                ),
              ],
            ),
          ),
        );
  }
}
