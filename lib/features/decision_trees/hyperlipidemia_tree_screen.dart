import 'package:material_ui/material_ui.dart';

import '../../app/theme/app_theme.dart';
import 'decision_tree_widgets.dart';

enum _LipidScenario {
  all('All Pathways'),
  ldlStepwise('Post-AIS LDL-C'),
  triglycerides('High TG'),
  postIch('Post-ICH Statin'),
  primaryPrev('Primary Prev');

  const _LipidScenario(this.label);
  final String label;
}

/// Verbatim-verified AHA/ASA Hyperlipidemia & Lipid-Lowering Therapy Decision
/// Tree (2021 SecPrev §4.3.1–4.3.2 & Table 5, 2022 ICH §9.1.4, 2024 PriPrev §4.7).
class HyperlipidemiaTreeScreen extends StatefulWidget {
  const HyperlipidemiaTreeScreen({super.key});

  @override
  State<HyperlipidemiaTreeScreen> createState() =>
      _HyperlipidemiaTreeScreenState();
}

class _HyperlipidemiaTreeScreenState extends State<HyperlipidemiaTreeScreen> {
  _LipidScenario _selected = _LipidScenario.all;

  bool _show(_LipidScenario s) =>
      _selected == _LipidScenario.all || _selected == s;

  @override
  Widget build(BuildContext context) {
    final palette = ClinicalPalette.of(context);
    final theme = Theme.of(context);

    return Scaffold(
      appBar: AppBar(
        title: const Text(
          'Hyperlipidemia Decision Tree',
          style: TextStyle(fontWeight: FontWeight.w800),
        ),
      ),
      body: SafeArea(
        child: Center(
          child: ConstrainedBox(
            constraints: const BoxConstraints(maxWidth: 720),
            child: ListView(
              key: const Key('lipid_tree_list'),
              padding: const EdgeInsets.fromLTRB(14, 12, 14, 36),
              children: [
                TreeRootBanner(
                  icon: Icons.science_outlined,
                  title: 'Hyperlipidemia & Lipid-Lowering Therapy',
                  subtitle:
                      'Stepwise Post-AIS/TIA LDL-C <70 mg/dL escalation (statin → '
                      'ezetimibe → PCSK9i), hypertriglyceridemia, Post-ICH statin '
                      'nuance, and Primary Prevention.',
                  accentColor: palette.pediatric,
                  surfaceColor: palette.pediatricSurface,
                ),
                const SizedBox(height: 10),
                const DecisionCorLegendBar(),
                const SizedBox(height: 10),
                Wrap(
                  spacing: 6,
                  runSpacing: 6,
                  children: [
                    for (final scenario in _LipidScenario.values)
                      ChoiceChip(
                        key: Key('lipid_filter_${scenario.name}'),
                        label: Text(scenario.label),
                        selected: _selected == scenario,
                        onSelected: (_) => setState(() => _selected = scenario),
                      ),
                  ],
                ),
                const SizedBox(height: 14),

                // =============================================================
                // BRANCH 1: POST-AIS / TIA STEPWISE LDL-C LOWERING
                // =============================================================
                if (_show(_LipidScenario.ldlStepwise)) ...[
                  DecisionBranchSection(
                    key: const Key('lipid_branch_ldl'),
                    icon: Icons.trending_down_rounded,
                    title: 'Secondary Prevention Post-AIS / TIA — LDL-C Pathway',
                    sourceLabel: '2021 SecPrev §4.3.1 & Table 5',
                    accentColor: palette.clear,
                    surfaceColor: palette.clearSurface,
                    subtitle:
                        'SPARCL and TST apply to noncardioembolic / atherosclerotic '
                        'stroke or TIA (not purely cardioembolic stroke without ASCVD).',
                    children: [
                      const RecommendationNodeCard(
                        cor: GuidelineCor.cor1,
                        loe: 'A',
                        sectionTag: '2021 SecPrev §4.3.1.1',
                        targetHighlight:
                            'Step 1: Atorvastatin 80 mg Daily (LDL-C >100 mg/dL)',
                        headline:
                            'High-Intensity Statin for Noncardioembolic AIS Without CHD',
                        summary:
                            'In ischemic stroke with no known CHD, no major cardiac '
                            'embolism source, and LDL-C >100 mg/dL, atorvastatin 80 mg '
                            'daily is indicated to reduce stroke recurrence.',
                        trialTags: ['SPARCL'],
                        bullets: [
                          'SPARCL: stroke 11.2% vs 13.1% (adjusted HR 0.84).',
                          'High-intensity statin regimens (Table 5): atorvastatin 80 mg or rosuvastatin 20 mg daily (≥50% LDL-C reduction).',
                        ],
                      ),
                      TreeBranchConnector(
                        label:
                            'Atherosclerotic Disease (Intracranial, Carotid, Aortic, or Coronary)',
                        color: palette.clear,
                      ),
                      const RecommendationNodeCard(
                        cor: GuidelineCor.cor1,
                        loe: 'A',
                        sectionTag: '2021 SecPrev §4.3.1.2',
                        targetHighlight:
                            'Step 2: Target LDL-C <70 mg/dL (Statin + Ezetimibe if ≥70)',
                        headline:
                            'Statin + Ezetimibe to Achieve Goal LDL-C <70 mg/dL',
                        summary:
                            'In AIS or TIA with atherosclerotic disease, treat with a '
                            'statin and add ezetimibe if needed to reach LDL-C <70 mg/dL '
                            'to reduce major cardiovascular events.',
                        trialTags: ['TST', 'IMPROVE-IT'],
                        bullets: [
                          'TST: LDL-C <70 vs 90–110 mg/dL lowered MACE (8.5% vs 10.9%, HR 0.78).',
                          'Always add ezetimibe first (15%–25% incremental LDL-C reduction) before a PCSK9 inhibitor.',
                          'Symptomatic 50%–99% ICAS also carries COR 1 · LOE B-NR for high-intensity statin (§5.1.1.6).',
                        ],
                      ),
                      TreeBranchConnector(
                        label:
                            'Very High Risk (Table 5) & LDL-C Still >70 mg/dL on Max Statin + Ezetimibe',
                        color: palette.accent,
                      ),
                      const RecommendationNodeCard(
                        cor: GuidelineCor.cor2a,
                        loe: 'B-NR',
                        sectionTag: '2021 SecPrev §4.3.1.3 & Table 5',
                        targetHighlight:
                            'Step 3: Add PCSK9 Inhibitor (Evolocumab or Alirocumab)',
                        headline:
                            'PCSK9 Inhibitor Escalation for Very High-Risk AIS',
                        summary:
                            'Reasonable to add PCSK9 inhibitor therapy when very high-risk '
                            'patients on maximally tolerated statin + ezetimibe still have '
                            'LDL-C >70 mg/dL (≥70 mg/dL threshold).',
                        trialTags: ['FOURIER', 'ODYSSEY OUTCOMES'],
                        bullets: [
                          'Table 5 Very High Risk = multiple major ASCVD events (ischemic stroke, recent ACS ≤12 mo, prior MI, symptomatic PAD with ABI <0.85 or revasc/amputation) OR 1 major ASCVD event + ≥2 high-risk conditions.',
                          'Table 5 High-Risk Conditions: age ≥65 y, heterozygous FH, prior CABG/PCI, diabetes, hypertension, CKD (eGFR 15–59), current smoking.',
                        ],
                      ),
                      TreeBranchConnector(
                        label: 'Follow-Up Lipid & Safety Monitoring',
                        color: palette.clear,
                      ),
                      const RecommendationNodeCard(
                        cor: GuidelineCor.cor1,
                        loe: 'A',
                        sectionTag: '2021 SecPrev §4.3.1.4',
                        targetHighlight:
                            'Monitor Fasting Lipids at 4–12 Weeks, Then Every 3–12 Months',
                        headline: 'Reassess Adherence, LDL-C Response & Safety Indicators',
                        summary:
                            'Measure fasting lipids and appropriate safety indicators '
                            '4 to 12 weeks after statin initiation or dose adjustment, '
                            'and every 3 to 12 months thereafter (nonfasting acceptable at baseline).',
                      ),
                    ],
                  ),
                  const SizedBox(height: 14),
                ],

                // =============================================================
                // BRANCH 2: HYPERTRIGLYCERIDEMIA (2021 SecPrev §4.3.2)
                // =============================================================
                if (_show(_LipidScenario.triglycerides)) ...[
                  DecisionBranchSection(
                    key: const Key('lipid_branch_tg'),
                    icon: Icons.water_drop_outlined,
                    title: 'Hypertriglyceridemia Post-AIS / TIA',
                    sourceLabel: '2021 SecPrev §4.3.2',
                    accentColor: palette.accent,
                    surfaceColor: palette.accentSurface,
                    subtitle:
                        'Separate pathways for moderate hyperTG (135–499 mg/dL) '
                        'and severe hyperTG (≥500 mg/dL).',
                    children: [
                      const RecommendationNodeCard(
                        cor: GuidelineCor.cor2a,
                        loe: 'B-R',
                        sectionTag: '2021 SecPrev §4.3.2.1',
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
                // BRANCH 3: POST-ICH STATIN NUANCE (2022 ICH §9.1.4)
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
                // BRANCH 4: PRIMARY PREVENTION CALLOUT (2024 PriPrev §4.7)
                // =============================================================
                if (_show(_LipidScenario.primaryPrev)) ...[
                  DecisionBranchSection(
                    key: const Key('lipid_branch_primary_prev'),
                    icon: Icons.shield_outlined,
                    title: 'Primary Prevention Lipids Callout',
                    sourceLabel: '2024 PriPrev §4.7',
                    accentColor: palette.pediatric,
                    surfaceColor: palette.pediatricSurface,
                    subtitle:
                        'First-stroke prevention across statins, PCSK9i, bempedoic acid, and omega-3.',
                    children: [
                      const RecommendationNodeCard(
                        cor: GuidelineCor.cor1,
                        loe: 'A',
                        sectionTag: '2024 PriPrev §4.7.1',
                        targetHighlight:
                            'Statin Therapy Recommended (2019 ACC/AHA Qualifying Risk)',
                        headline: 'Statins Reduce First Stroke Without Raising Primary ICH',
                        summary:
                            'Recommended for adults qualifying per 2019 ACC/AHA CVD '
                            'Primary Prevention (age 20–75 with LDL-C >190 mg/dL, '
                            '10-y ASCVD ≥20%, or 7.5%–<20% + ≥1 Table 8 risk enhancer).',
                        trialTags: ['HOPE-3'],
                        bullets: [
                          'No evidence that statins increase hemorrhagic stroke risk in primary prevention.',
                        ],
                      ),
                      const SizedBox(height: 8),
                      const RecommendationNodeCard(
                        cor: GuidelineCor.cor2b,
                        loe: 'A',
                        sectionTag: '2024 PriPrev §4.7.2 & §4.7.3',
                        targetHighlight:
                            'PCSK9i (2b · A) & Bempedoic Acid (2b · B-R): Benefit Uncertain',
                        headline: 'Non-Statin First-Stroke Evidence Is Uncertain',
                        summary:
                            'Alirocumab or evolocumab benefit vs active lipid therapy for '
                            'first stroke is uncertain (§4.7.2, COR 2b · LOE A). In '
                            'statin-intolerant adults with LDL-C >100 mg/dL and high CV '
                            'risk, bempedoic acid for first stroke is not well established '
                            '(§4.7.3, COR 2b · LOE B-R).',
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
                    '2021 AHA/ASA Secondary Prevention Guideline: Kleindorfer DO, et al. Stroke. 2021;52:e364–e467. DOI: 10.1161/STR.0000000000000375 (§4.3.1–4.3.2, Table 5, §5.1.1).',
                    '2022 AHA/ASA Spontaneous ICH Guideline: Greenberg SM, et al. Stroke. 2022;53:e282–e361. DOI: 10.1161/STR.0000000000000407 (§9.1.4).',
                    '2024 AHA/ASA Primary Prevention Guideline: Bushnell C, et al. Stroke. 2024;55:e344–e424. DOI: 10.1161/STR.0000000000000475 (§4.7).',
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
