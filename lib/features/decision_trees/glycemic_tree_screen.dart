import 'package:material_ui/material_ui.dart';

import '../../app/theme/app_theme.dart';
import 'decision_tree_widgets.dart';

enum _GlycemicScenario {
  all('All Phases'),
  acuteAis('Acute AIS'),
  acuteIch('Acute ICH'),
  secondaryPrev('Secondary Prev'),
  primaryPrev('Primary Prev');

  const _GlycemicScenario(this.label);
  final String label;
}

/// AHA/ASA Diabetes & Glycemic Targets Decision Tree across Acute AIS
/// (2026 AIS §4.5 & §4.6.1), Acute Spontaneous ICH (2022 ICH §5.3.5),
/// Secondary Prevention (2021 SecPrev §3.5 & §4.4, all 8 recommendations), and
/// Primary Prevention (2024 PriPrev §4.5).
class GlycemicTreeScreen extends StatelessWidget {
  const GlycemicTreeScreen({super.key});

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: const Text(
          'Diabetes & Glycemic Targets',
          style: TextStyle(fontWeight: FontWeight.w800),
        ),
      ),
      body: const SafeArea(
        child: GlycemicTreeBody(),
      ),
    );
  }
}

/// Embeddable body for the Diabetes & Glycemic Targets Decision Tree (used by
/// [GlycemicTreeScreen] and Dual-Screen Master–Detail layouts).
class GlycemicTreeBody extends StatefulWidget {
  const GlycemicTreeBody({super.key});

  @override
  State<GlycemicTreeBody> createState() => _GlycemicTreeBodyState();
}

class _GlycemicTreeBodyState extends State<GlycemicTreeBody> {
  _GlycemicScenario _selected = _GlycemicScenario.all;

  bool _show(_GlycemicScenario s) =>
      _selected == _GlycemicScenario.all || _selected == s;

  @override
  Widget build(BuildContext context) {
    final palette = ClinicalPalette.of(context);

    return Center(
      child: ConstrainedBox(
        constraints: const BoxConstraints(maxWidth: 720),
        child: ListView(
          key: const Key('glycemic_tree_list'),
          padding: const EdgeInsets.fromLTRB(14, 12, 14, 36),
          children: [
            TreeRootBanner(
              icon: Icons.monitor_heart_outlined,
              title: 'Diabetes & Glycemic Targets Across Stroke Phases',
              subtitle:
                  'Acute AIS (140–180 mg/dL, SHINE 80–130 COR 3: No Benefit), '
                  'Acute ICH (QASC / NICE-SUGAR), Secondary Prevention '
                  '(HbA1c ≤7%, GLP-1 RA, SGLT2i, IRIS pioglitazone), and '
                  'Primary Prevention (GLP-1 RA COR 1 A).',
              accentColor: palette.accent,
              surfaceColor: palette.accentSurface,
            ),
            const SizedBox(height: 10),
            const DecisionCorLegendBar(),
            const SizedBox(height: 10),
            Wrap(
              spacing: 8,
              runSpacing: 6,
              children: [
                for (final scenario in _GlycemicScenario.values)
                  FlowsheetFilterChip(
                    key: Key('glycemic_filter_${scenario.name}'),
                    label: scenario.label,
                    selected: _selected == scenario,
                    onSelected: (_) => setState(() => _selected = scenario),
                  ),
              ],
            ),
            const SizedBox(height: 14),

                // =============================================================
                // BRANCH 1: ACUTE ISCHEMIC STROKE (2026 AIS §4.5 & §4.6.1)
                // =============================================================
                if (_show(_GlycemicScenario.acuteAis)) ...[
                  DecisionBranchSection(
                    key: const Key('glycemic_branch_acute_ais'),
                    icon: Icons.flash_on_rounded,
                    title: 'Acute Ischemic Stroke (AIS)',
                    sourceLabel: '2026 AIS §4.5 & §4.6.1',
                    accentColor: palette.accent,
                    surfaceColor: palette.accentSurface,
                    subtitle:
                        'Mandatory pre-IVT glucose check, in-hospital 140–180 mg/dL '
                        'target, hypoglycemia <60 mg/dL rescue, and SHINE intensive '
                        'IV insulin guardrail.',
                    children: [
                      const RecommendationNodeCard(
                        cor: GuidelineCor.cor1,
                        loe: 'B-NR',
                        sectionTag: '2026 AIS §4.6.1.5 & §4.6.1.6',
                        targetHighlight:
                            'Pre-IVT Mandatory Glucose Check · Treat <50 or >400 mg/dL',
                        headline:
                            'Rule Out Glycemic Stroke Mimics Before IVT; IVT Criteria Apply If Disabling Deficits Persist',
                        summary:
                            'Determine blood glucose before IVT initiation to urgently '
                            'treat severe hypoglycemia (<50 mg/dL) or hyperglycemia '
                            '(>400 mg/dL) that may mimic acute stroke (§4.6.1.5, COR 1 · LOE B-NR). '
                            'If disabling stroke symptoms persist after correction to '
                            'normoglycemia, standard IVT criteria apply (§4.6.1.6, COR 1 · LOE C-LD).',
                      ),
                      TreeBranchConnector(
                        label: 'In-Hospital AIS Hypoglycemia & Hyperglycemia Targets',
                        color: palette.clear,
                      ),
                      const RecommendationNodeCard(
                        cor: GuidelineCor.cor1,
                        loe: 'C-LD',
                        sectionTag: '2026 AIS §4.5.1',
                        targetHighlight: 'Treat In-Hospital Hypoglycemia (<60 mg/dL)',
                        headline: 'Correct Blood Glucose <60 mg/dL Immediately',
                        summary:
                            'In patients with AIS, hypoglycemia (blood glucose <60 mg/dL) '
                            'should be treated promptly to avoid neurological complications '
                            '(J-shaped mortality and functional outcome curve).',
                      ),
                      const SizedBox(height: 8),
                      const RecommendationNodeCard(
                        cor: GuidelineCor.cor2a,
                        loe: 'C-LD',
                        sectionTag: '2026 AIS §4.5.2',
                        targetHighlight:
                            'Persistent Hyperglycemia (>180 mg/dL) → Target 140–180 mg/dL',
                        headline: 'Moderate In-Hospital Glycemic Control With Close Monitoring',
                        summary:
                            'In patients with AIS, it is reasonable to treat persistent '
                            'hyperglycemia (>180 mg/dL) to achieve blood glucose levels '
                            'in the range of 140 to 180 mg/dL with close monitoring to '
                            'prevent worse functional outcomes.',
                      ),
                      const SizedBox(height: 8),
                      const RecommendationNodeCard(
                        cor: GuidelineCor.cor3NoBenefit,
                        loe: 'A',
                        sectionTag: '2026 AIS §4.5.3',
                        targetHighlight:
                            'SHINE: Intensive IV Insulin (80–130 mg/dL) NOT Recommended',
                        headline:
                            'No Functional Benefit From Intensive IV Insulin 80–130 mg/dL',
                        summary:
                            'In hospitalized AIS patients with hyperglycemia, IV insulin '
                            'targeting 80 to 130 mg/dL is not recommended to improve '
                            '3-month functional outcomes.',
                        trialTags: ['SHINE'],
                        bullets: [
                          'SHINE RCT (n=1,151): stopped early for futility; severe hypoglycemia (<40 mg/dL) occurred ONLY in the intensive IV insulin arm.',
                        ],
                      ),
                    ],
                  ),
                  const SizedBox(height: 14),
                ],

                // =============================================================
                // BRANCH 2: ACUTE SPONTANEOUS ICH (2022 ICH §5.3.5)
                // =============================================================
                if (_show(_GlycemicScenario.acuteIch)) ...[
                  DecisionBranchSection(
                    key: const Key('glycemic_branch_acute_ich'),
                    icon: Icons.emergency_outlined,
                    title: 'Acute Spontaneous Intracerebral Hemorrhage (ICH)',
                    sourceLabel: '2022 ICH §5.3.5',
                    accentColor: palette.critical,
                    surfaceColor: palette.criticalSurface,
                    subtitle:
                        'Structured glucose monitoring, hypoglycemia rescue, and '
                        'avoiding overly tight insulin targets linked to cerebral energy crisis.',
                    children: [
                      const RecommendationNodeCard(
                        cor: GuidelineCor.cor1,
                        loe: 'C-LD',
                        sectionTag: '2022 ICH §5.3.5.1 & §5.3.5.2',
                        targetHighlight:
                            'Monitor Serum Glucose · Treat Hypoglycemia (<40–60 mg/dL)',
                        headline: 'Routine Glucose Monitoring & Prompt Hypoglycemia Rescue',
                        summary:
                            'Monitoring serum glucose is recommended to reduce both '
                            'hyperglycemia and hypoglycemia (§5.3.5.1, COR 1 · LOE C-LD). '
                            'Treating hypoglycemia (<40–60 mg/dL; <2.2–3.3 mmol/L) is '
                            'recommended to reduce mortality (§5.3.5.2, COR 1 · LOE C-LD).',
                        trialTags: ['QASC'],
                        bullets: [
                          'QASC cluster RCT: protocolized fever, sugar, and swallow management bundle improved 90-day death and dependency.',
                        ],
                      ),
                      const SizedBox(height: 8),
                      const RecommendationNodeCard(
                        cor: GuidelineCor.cor2a,
                        loe: 'C-LD',
                        sectionTag: '2022 ICH §5.3.5.3',
                        targetHighlight:
                            'Treat Moderate–Severe Hyperglycemia (>180–200 mg/dL)',
                        headline: 'Avoid Tight 80–110 mg/dL Regimens (NICE-SUGAR Nuance)',
                        summary:
                            'Treating moderate-to-severe hyperglycemia (>180–200 mg/dL; '
                            '>10.0–11.1 mmol/L) is reasonable to improve outcomes.',
                        trialTags: ['NICE-SUGAR'],
                        bullets: [
                          'NICE-SUGAR: conventional target (<180 mg/dL) had lower 90-day mortality than intensive 81–109 mg/dL (severe hypoglycemia ≤40 mg/dL was 6.8% vs 0.5%).',
                          'Cerebral microdialysis studies link tight 80–110 mg/dL glucose targets to brain energy crisis in acute brain injury.',
                        ],
                      ),
                    ],
                  ),
                  const SizedBox(height: 14),
                ],

                // =============================================================
                // BRANCH 3: SECONDARY PREVENTION (2021 SecPrev §3.5 & §4.4)
                // =============================================================
                if (_show(_GlycemicScenario.secondaryPrev)) ...[
                  DecisionBranchSection(
                    key: const Key('glycemic_branch_secondary_prev'),
                    icon: Icons.favorite_border_rounded,
                    title: 'Secondary Prevention Post-AIS / TIA',
                    sourceLabel: '2021 SecPrev §3.5 & §4.4 (Recs 1–8)',
                    accentColor: palette.clear,
                    surfaceColor: palette.clearSurface,
                    subtitle:
                        'HbA1c screening & individualized targets, cardioprotective '
                        'GLP-1 RA / SGLT2i therapy, prediabetes, and IRIS pioglitazone.',
                    children: [
                      const RecommendationNodeCard(
                        cor: GuidelineCor.cor1,
                        loe: 'A',
                        sectionTag: '2021 SecPrev §4.4.1 & §4.4.6',
                        targetHighlight:
                            'Individualized Goal: HbA1c ≤7% (7%–8% in Elderly / Comorbid)',
                        headline: 'Target HbA1c ≤7% for Most Patients to Reduce Microvascular Risk',
                        summary:
                            'Individualize glycemic targets based on adverse-event risk, '
                            'patient characteristics, and preferences. For most patients '
                            '(especially <65 y without life-limiting illness), HbA1c ≤7% '
                            'is recommended to reduce microvascular complications (§4.4.1).',
                        trialTags: ['DCCT', 'UKPDS', 'ACCORD', 'ADVANCE', 'VADT'],
                        bullets: [
                          'Relaxed targets (7%–8% or 8%–9% per ADA) are appropriate in elderly, frail/comorbid patients, limited life expectancy, or history of severe hypoglycemia.',
                          'Rec §4.4.6 (COR 2b · LOE B-R): usefulness of intensive HbA1c ≤7% beyond the acute phase specifically to prevent macrovascular recurrent stroke is unknown (ACCORD, ADVANCE, VADT).',
                        ],
                      ),
                      TreeBranchConnector(
                        label: 'Cardioprotective Agents & Multidimensional Care',
                        color: palette.clear,
                      ),
                      const RecommendationNodeCard(
                        cor: GuidelineCor.cor1,
                        loe: 'B-R',
                        sectionTag: '2021 SecPrev §4.4.2 & §4.4.3',
                        targetHighlight:
                            'Add GLP-1 RA or SGLT2i With Proven CV Benefit + Multidimensional Care',
                        headline:
                            'Glucose-Lowering Agents With Proven MACE Reduction & Team-Based Care',
                        summary:
                            'Include glucose-lowering agents with proven cardiovascular '
                            'benefit (stroke, MI, CV death) alongside metformin + lifestyle '
                            '(§4.4.2, COR 1 · LOE B-R). Multidimensional care (nutrition, '
                            'lifestyle, DSMES, medication) is indicated (§4.4.3, COR 1 · LOE C-EO).',
                        bullets: [
                          'GLP-1 RA: add independent of baseline HbA1c when ASCVD / stroke prevention is the clinical priority.',
                          'SGLT2i: add when heart failure or CKD predominates (note SGLT2i CVOTs reduce CV death/MI/HF rather than stroke specifically).',
                        ],
                      ),
                      TreeBranchConnector(
                        label: 'Screening (HbA1c) & Prediabetes Management',
                        color: palette.accent,
                      ),
                      const RecommendationNodeCard(
                        cor: GuidelineCor.cor2a,
                        loe: 'B-R',
                        sectionTag: '2021 SecPrev §3.5, §4.4.4, §4.4.5 & §4.4.7',
                        targetHighlight:
                            'Screen With HbA1c · Prediabetes → Lifestyle (2a) ± Metformin (2b)',
                        headline: 'Nonfasting HbA1c Screening & Diabetes Progression Prevention',
                        summary:
                            'Obtain glucose and HbA1c during stroke evaluation (§3.5, '
                            'COR 1 · LOE B-NR). Screening with HbA1c is reasonable and '
                            'convenient in acute stroke because it is nonfasting and less '
                            'perturbed by acute stress hyperglycemia (§4.4.5, COR 2a · LOE C-EO).',
                        trialTags: ['DPP'],
                        bullets: [
                          'Acute stroke screening identifies ~11.5%–20% undiagnosed T2D and ~30%–36% prediabetes.',
                          'Prediabetes lifestyle optimization (diet, exercise, smoking cessation): prevents diabetes progression by 43%–58% over 3–5 y (§4.4.4, COR 2a · LOE B-R).',
                          'Prediabetes metformin (850 mg BID): may be beneficial especially if BMI ≥35 kg/m², age <60 y, or prior gestational diabetes (§4.4.7, COR 2b · LOE B-R; DPP 31% progression reduction).',
                        ],
                      ),
                      TreeBranchConnector(
                        label: 'Insulin Resistance Without Diabetes (≤6 mo Post-AIS/TIA)',
                        color: palette.caution,
                      ),
                      const RecommendationNodeCard(
                        cor: GuidelineCor.cor2b,
                        loe: 'B-R',
                        sectionTag: '2021 SecPrev §4.4.8',
                        targetHighlight:
                            'IRIS: Pioglitazone (≤6 mo Post-AIS/TIA, Insulin Resistance, HbA1c <7%)',
                        headline:
                            'Consider Pioglitazone Only If No Heart Failure or Bladder Cancer',
                        summary:
                            'In patients ≤6 months after TIA or ischemic stroke with '
                            'insulin resistance, HbA1c <7.0%, and WITHOUT heart failure '
                            'or bladder cancer, pioglitazone may be considered to prevent '
                            'recurrent stroke.',
                        trialTags: ['IRIS'],
                        bullets: [
                          'IRIS RCT (mean 3.8 y): recurrent stroke or MI 9.0% vs 11.8% (RR 0.76, 95% CI 0.62–0.93).',
                          'Key safety caveats: weight gain, peripheral edema / HF exclusion, and increased risk of bone fractures.',
                        ],
                      ),
                    ],
                  ),
                  const SizedBox(height: 14),
                ],

                // =============================================================
                // BRANCH 4: PRIMARY PREVENTION (2024 PriPrev §4.5)
                // =============================================================
                if (_show(_GlycemicScenario.primaryPrev)) ...[
                  DecisionBranchSection(
                    key: const Key('glycemic_branch_primary_prev'),
                    icon: Icons.shield_outlined,
                    title: 'Primary Prevention Blood Sugar & Diabetes',
                    sourceLabel: '2024 PriPrev §4.5',
                    accentColor: palette.pediatric,
                    surfaceColor: palette.pediatricSurface,
                    subtitle:
                        'Screening (Table 7 cutoffs), GLP-1 RA Class 1 A stroke '
                        'reduction, and avoiding intensive HbA1c ≤6.5% targets.',
                    children: [
                      const RecommendationNodeCard(
                        cor: GuidelineCor.cor1,
                        loe: 'A',
                        sectionTag: '2024 PriPrev §4.5.2 & §4.5.1',
                        targetHighlight:
                            'GLP-1 RA (COR 1 · LOE A) for Diabetes + High CV Risk / CVD & HbA1c ≥7%',
                        headline: 'GLP-1 Receptor Agonists Reduce First Stroke Risk',
                        summary:
                            'In patients with diabetes, high cardiovascular risk or '
                            'established CVD, and HbA1c ≥7%, a GLP-1 receptor agonist '
                            'is effective to reduce the risk of stroke (§4.5.2, COR 1 · LOE A).',
                        trialTags: ['SUSTAIN-6', 'REWIND'],
                        bullets: [
                          'SUSTAIN-6 (semaglutide HR 0.61), REWIND (dulaglutide ischemic stroke HR 0.75), and 12-RCT meta-analysis (n=20,867; RR 0.73, I²=0%).',
                          'SGLT2i have NOT established individual or aggregated stroke risk reduction in primary prevention CVOTs.',
                          'Screening (§4.5.1, COR 1 · LOE C-LD): screen asymptomatic adults ≥18 y with overweight, obesity, or ASCVD (Table 7: Normal HbA1c <5.7% / FPG <100; Prediabetes 5.7–6.4% / 100–125; Diabetes ≥6.5% / ≥126 or 2-h OGTT ≥200).',
                        ],
                      ),
                      const SizedBox(height: 8),
                      const RecommendationNodeCard(
                        cor: GuidelineCor.cor3NoBenefit,
                        loe: 'B-R',
                        sectionTag: '2024 PriPrev §4.5.3',
                        targetHighlight:
                            'Intensive HbA1c ≤6.5% Target: NOT Beneficial for Stroke Prevention',
                        headline: 'Do Not Target HbA1c ≤6.5% Specifically to Prevent Stroke',
                        summary:
                            'In patients with type 1 or type 2 diabetes, intensive '
                            'glycemic control targeting HbA1c ≤6.5% is not beneficial '
                            'for stroke prevention (no stroke advantage vs 7%–8%; '
                            'increases severe hypoglycemia, burden, and cost).',
                      ),
                    ],
                  ),
                  const SizedBox(height: 14),
                ],

                const GuidelineCitationsFooter(
                  citations: [
                    '2026 AHA/ASA AIS Guideline: Prabhakaran S, et al. Stroke. 2026;57:e316–e436. DOI: 10.1161/STR.0000000000000513 (§4.5, §4.6.1).',
                    '2022 AHA/ASA Spontaneous ICH Guideline: Greenberg SM, et al. Stroke. 2022;53:e282–e361. DOI: 10.1161/STR.0000000000000407 (§5.3.5).',
                    '2021 AHA/ASA Secondary Prevention Guideline: Kleindorfer DO, et al. Stroke. 2021;52:e364–e467. DOI: 10.1161/STR.0000000000000375 (§3.5, §4.4).',
                    '2024 AHA/ASA Primary Prevention Guideline: Bushnell C, et al. Stroke. 2024;55:e344–e424. DOI: 10.1161/STR.0000000000000475 (§4.5).',
                  ],
                ),
                const SizedBox(height: 6),
                const FlowsheetIndependentFooterNote(
                  referenceLabel: 'AHA/ASA Guideline Reference',
                ),
              ],
            ),
          ),
        );
  }
}
