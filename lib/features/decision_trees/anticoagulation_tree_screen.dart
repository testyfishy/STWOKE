import 'package:material_ui/material_ui.dart';

import '../../app/theme/app_theme.dart';
import 'decision_tree_widgets.dart';

enum _AnticoagScenario {
  all('All Pathways'),
  postAisAfib('Post-AIS & AFib'),
  specificIndications('Valvular / LVT / APS / ESUS'),
  postIch('Post-ICH Restart'),
  primaryPrev('Primary Prev');

  const _AnticoagScenario(this.label);
  final String label;
}

/// Verbatim-verified AHA/ASA Anticoagulation Initiation & Reinitiation
/// Decision Tree (2026 AIS §4.9, 2022 ICH §9.1.1 & §9.1.3, 2021 SecPrev
/// §5.4/§5.8.2/§5.18/§5.19, 2024 PriPrev).
class AnticoagulationTreeScreen extends StatefulWidget {
  const AnticoagulationTreeScreen({super.key});

  @override
  State<AnticoagulationTreeScreen> createState() =>
      _AnticoagulationTreeScreenState();
}

class _AnticoagulationTreeScreenState extends State<AnticoagulationTreeScreen> {
  _AnticoagScenario _selected = _AnticoagScenario.all;

  bool _show(_AnticoagScenario s) =>
      _selected == _AnticoagScenario.all || _selected == s;

  @override
  Widget build(BuildContext context) {
    final palette = ClinicalPalette.of(context);
    final theme = Theme.of(context);

    return Scaffold(
      appBar: AppBar(
        title: const Text(
          'Anticoagulation Decision Tree',
          style: TextStyle(fontWeight: FontWeight.w800),
        ),
      ),
      body: SafeArea(
        child: Center(
          child: ConstrainedBox(
            constraints: const BoxConstraints(maxWidth: 720),
            child: ListView(
              key: const Key('anticoag_tree_list'),
              padding: const EdgeInsets.fromLTRB(14, 12, 14, 36),
              children: [
                const TreeRootBanner(
                  icon: Icons.bloodtype_outlined,
                  title: 'Anticoagulation Initiation & Reinitiation',
                  subtitle:
                      'Filter by clinical phase: Post-AIS AFib (ELAN/OPTIMAS/TIMING), '
                      'specific cardiac/thrombotic etiologies, Post-ICH resumption, '
                      'and Primary Prevention.',
                ),
                const SizedBox(height: 10),
                const DecisionCorLegendBar(),
                const SizedBox(height: 10),
                Wrap(
                  spacing: 6,
                  runSpacing: 6,
                  children: [
                    for (final scenario in _AnticoagScenario.values)
                      ChoiceChip(
                        key: Key('anticoag_filter_${scenario.name}'),
                        label: Text(scenario.label),
                        selected: _selected == scenario,
                        onSelected: (_) => setState(() => _selected = scenario),
                      ),
                  ],
                ),
                const SizedBox(height: 14),

                // =============================================================
                // BRANCH 1: POST-AIS WITH AFIB & ACUTE <48H GUARDRAILS
                // =============================================================
                if (_show(_AnticoagScenario.postAisAfib)) ...[
                  DecisionBranchSection(
                    key: const Key('anticoag_branch_post_ais'),
                    icon: Icons.schedule_rounded,
                    title: 'Post-AIS With AFib & Acute <48 h Rules',
                    sourceLabel: '2026 AIS §4.9 & Table 7 · 2021 SecPrev §5.4.1',
                    accentColor: palette.accent,
                    surfaceColor: palette.accentSurface,
                    subtitle:
                        'Avoid routine urgent anticoagulation within 48 h; use '
                        'infarct-size-stratified early DOAC initiation for selected AFib.',
                    children: [
                      const RecommendationNodeCard(
                        cor: GuidelineCor.cor3NoBenefit,
                        loe: 'A',
                        sectionTag: '2026 AIS §4.9.6 & §4.9.5',
                        targetHighlight:
                            'NO routine early AC (<48 h) · NO adjunctive argatroban + IVT',
                        headline:
                            'Do Not Use Urgent Heparin/AC <48 h or Argatroban With IVT',
                        summary:
                            'Early anticoagulation within 48 h of AIS onset does not '
                            'reduce early neurological worsening or improve functional '
                            'outcome. Argatroban is not effective as adjunctive therapy with IVT.',
                        trialTags: ['28 Trials (n=24,025)', 'TOAST', 'MOST', 'ARAIS'],
                        bullets: [
                          'Urgent AC <48 h (UFH, LMWH, heparinoids, OAC, DTI): death/dependence OR 0.98; recurrent stroke reduction (OR 0.75) offset by sICH (OR 2.47) & extracranial bleeding (OR 2.99).',
                          'Ipsilateral high-grade ICA stenosis (§4.9.2, COR 2b B-NR) & nonocclusive intraluminal thrombus (§4.9.3, COR 2b C-LD): urgent/short-term AC not well established.',
                          'Knowledge-gap special populations where individualized <48 h AC may be considered: intracardiac thrombus (LA/LV), LVAD, or mechanical valve.',
                        ],
                      ),
                      TreeBranchConnector(
                        label: 'AFib Confirmed (Nonvalvular AF or Atrial Flutter)',
                        color: palette.clear,
                      ),
                      const RecommendationNodeCard(
                        cor: GuidelineCor.cor2a,
                        loe: 'A',
                        sectionTag: '2026 AIS §4.9.1',
                        targetHighlight:
                            'Early DOAC: Minor/Mod ≤48 h (or ≤4 d) · Major Day 6–7',
                        headline:
                            'Early DOAC Initiation Stratified by Infarct Size / Severity',
                        summary:
                            'In carefully selected (e.g., milder severity) AIS patients '
                            'with AF, early oral anticoagulation is low risk and reasonable '
                            'compared with delayed initiation.',
                        trialTags: ['ELAN', 'OPTIMAS', 'TIMING'],
                        bullets: [
                          'TIA with nonvalvular AF: initiate immediately (2021 SecPrev §5.4.1.7, COR 2a · LOE C-EO).',
                          'ELAN infarct-size arm: within 48 h for minor or moderate AIS; day 6–7 for major AIS (vs delayed: d 3–4 minor, d 6–7 moderate, d 12–14 major).',
                          'OPTIMAS (n=3648) & TIMING: early DOAC ≤4 days was noninferior to delayed initiation (5–14 days).',
                          'High hemorrhagic conversion risk (large infarct, NIHSS >15, early hemorrhage): delaying >14 days remains reasonable (2021 SecPrev §5.4.1.6, COR 2a · LOE B-NR).',
                          'Post-IVT prerequisite (2026 AIS Table 7): obtain 24-hour follow-up CT or MRI before starting anticoagulants.',
                        ],
                      ),
                      TreeBranchConnector(
                        label: 'Agent Selection (Nonvalvular AF / Flutter)',
                        color: palette.clear,
                      ),
                      const RecommendationNodeCard(
                        cor: GuidelineCor.cor1,
                        loe: 'B-R',
                        sectionTag: '2021 SecPrev §5.4.1.1–5.4.1.4',
                        targetHighlight:
                            'DOAC Preferred Over Warfarin (Apixaban, Dabigatran, Edoxaban, Rivaroxaban)',
                        headline:
                            'DOAC First-Line Across Paroxysmal, Persistent, Permanent AF & Flutter',
                        summary:
                            'Recommended over warfarin in patients without moderate-to-severe '
                            'mitral stenosis or a mechanical heart valve (51% lower hemorrhagic '
                            'stroke across pivotal DOAC trials).',
                        trialTags: ['RE-LY', 'ROCKET AF', 'ARISTOTLE', 'ENGAGE AF'],
                        bullets: [
                          'Atrial flutter carries the same OAC indication as AF (§5.4.1.4, COR 1 · LOE B-NR).',
                          'Subtherapeutic INR on warfarin (nonvalvular AF): switch to a DOAC (§5.4.1.5, COR 1 · LOE C-EO).',
                          'ESRD / dialysis with AF: warfarin or dose-adjusted apixaban may be reasonable (§5.4.1.10, COR 2b · LOE B-NR).',
                        ],
                      ),
                      TreeBranchConnector(
                        label: 'If Hemorrhagic Transformation (HT) Occurs',
                        color: palette.caution,
                      ),
                      const RecommendationNodeCard(
                        cor: GuidelineCor.cor2b,
                        loe: 'C-LD',
                        sectionTag: '2026 AIS §4.9.4',
                        headline:
                            'Hemorrhagic Transformation — Individualize Continuation / Restart',
                        summary:
                            'In AIS patients who experience HT, initiation or continuation '
                            'of anticoagulation may be considered depending on the specific '
                            'clinical scenario, HT severity, and underlying thrombotic indication.',
                      ),
                    ],
                  ),
                  const SizedBox(height: 14),
                ],

                // =============================================================
                // BRANCH 2: SPECIFIC ETIOLOGIES (VALVULAR, LVT, APS, ESUS)
                // =============================================================
                if (_show(_AnticoagScenario.specificIndications)) ...[
                  DecisionBranchSection(
                    key: const Key('anticoag_branch_specific'),
                    icon: Icons.fact_check_outlined,
                    title: 'Specific Indications & No-OAC Pathways',
                    sourceLabel: '2021 SecPrev §5.4.2, §5.4.3, §5.8.2, §5.18–5.19',
                    accentColor: palette.critical,
                    surfaceColor: palette.criticalSurface,
                    subtitle:
                        'Mandatory warfarin scenarios (valvular AF, mechanical valves, '
                        'LV thrombus, APS) and explicit DOAC/OAC harms or no-benefit rules.',
                    children: [
                      const RecommendationNodeCard(
                        cor: GuidelineCor.cor1,
                        loe: 'B-R',
                        sectionTag: '2021 SecPrev §5.4.2.1–5.4.2.6',
                        targetHighlight:
                            'Valvular AF / Mechanical Valve → Warfarin Only',
                        headline:
                            'Warfarin Mandatory for Mod–Severe Mitral Stenosis or Mechanical Valves',
                        summary:
                            'Valvular AF = moderate-to-severe mitral stenosis or any '
                            'mechanical heart valve. Bioprosthetic valves (beyond 3–6 mo, '
                            'no other OAC need) or native nonrheumatic valve disease without '
                            'AF → antiplatelet therapy (§5.4.2.3–5.4.2.4, COR 1 · LOE C-EO).',
                        bullets: [
                          'Mechanical mitral valve + prior stroke/TIA: warfarin INR 3.0 (2.5–3.5) + aspirin 75–100 mg/d (§5.4.2.2, COR 1 · LOE C-LD).',
                          'Mechanical aortic valve + prior stroke/TIA: warfarin INR 3.0 (2.5–3.5) or add aspirin 75–100 mg/d (§5.4.2.6, COR 2a · LOE C-EO).',
                        ],
                      ),
                      const SizedBox(height: 8),
                      const RecommendationNodeCard(
                        cor: GuidelineCor.cor3Harm,
                        loe: 'B-R',
                        sectionTag: '2021 SecPrev §5.4.2.10',
                        targetHighlight: 'HARM: Avoid Dabigatran in Mechanical Valves',
                        headline:
                            'Dabigatran Causes Harm in Mechanical Heart Valves',
                        summary:
                            'Stopped early in RE-ALIGN due to excess thromboembolic and '
                            'bleeding events; warfarin remains the only recommended OAC.',
                        trialTags: ['RE-ALIGN'],
                      ),
                      TreeBranchConnector(
                        label: 'LV Thrombus or Antiphospholipid Syndrome (APS)',
                        color: palette.accent,
                      ),
                      const RecommendationNodeCard(
                        cor: GuidelineCor.cor1,
                        loe: 'B-NR',
                        sectionTag: '2021 SecPrev §5.4.3.1 & §5.4.3.3',
                        targetHighlight: 'LV Thrombus → Warfarin (INR 2.0–3.0) ≥3 Months',
                        headline: 'Therapeutic Warfarin for Left Ventricular Thrombus',
                        summary:
                            'Anticoagulation with therapeutic warfarin (goal INR 2.0–3.0) '
                            'for at least 3 months is recommended to reduce recurrent stroke.',
                        bullets: [
                          'New LV thrombus (<3 mo): safety of DOACs is uncertain (§5.4.3.3, COR 2b · LOE C-LD).',
                          'Acute anterior MI with LVEF <50% without LV thrombus: empirical OAC ≥3 mo might be considered (§5.4.3.4, COR 2b · LOE C-EO).',
                        ],
                      ),
                      const SizedBox(height: 8),
                      const RecommendationNodeCard(
                        cor: GuidelineCor.cor2a,
                        loe: 'C-LD',
                        sectionTag: '2021 SecPrev §5.8.2.1–5.8.2.3',
                        targetHighlight: 'Confirmed APS → Warfarin (Target INR 2–3)',
                        headline: 'Warfarin INR 2–3 for Confirmed APS (Not High-Intensity >3)',
                        summary:
                            'Reasonable to anticoagulate confirmed APS with warfarin (§5.8.2.3) '
                            'at target INR 2–3 over >3 (§5.8.2.2, COR 2a · LOE B-R). Isolated '
                            'aPL antibody without APS criteria → antiplatelet alone (§5.8.2.1, COR 1 · LOE B-NR).',
                      ),
                      const SizedBox(height: 8),
                      const RecommendationNodeCard(
                        cor: GuidelineCor.cor3Harm,
                        loe: 'B-R',
                        sectionTag: '2021 SecPrev §5.8.2.4',
                        targetHighlight:
                            'HARM: Avoid Rivaroxaban in Triple-Positive Thrombotic APS',
                        headline:
                            'Rivaroxaban Not Recommended in Triple-Positive APS',
                        summary:
                            'Associated with excess thrombotic events compared with warfarin '
                            'in APS with thrombosis and triple-positive aPL (lupus anticoagulant, '
                            'anticardiolipin, anti-β2 glycoprotein-I).',
                      ),
                      TreeBranchConnector(
                        label: 'ESUS or Noncardioembolic AIS / TIA',
                        color: palette.pediatric,
                      ),
                      const RecommendationNodeCard(
                        cor: GuidelineCor.cor3NoBenefit,
                        loe: 'B-R',
                        sectionTag: '2021 SecPrev §5.18.1 & §5.19.1',
                        targetHighlight: 'NO OAC for ESUS or Noncardioembolic Stroke/TIA',
                        headline:
                            'DOACs Not Recommended in ESUS; Use Antiplatelets in Noncardioembolic AIS',
                        summary:
                            'In ESUS, DOACs do not reduce recurrent stroke (§5.18.1; ticagrelor '
                            'also COR 3: No Benefit · LOE B-NR, §5.18.2). In noncardioembolic '
                            'AIS/TIA, antiplatelet therapy is indicated over OAC (§5.19.1, COR 1 · LOE A).',
                        trialTags: ['NAVIGATE ESUS', 'RESPECT ESUS', 'WARSS'],
                      ),
                    ],
                  ),
                  const SizedBox(height: 14),
                ],

                // =============================================================
                // BRANCH 3: POST-SPONTANEOUS ICH RESUMPTION
                // =============================================================
                if (_show(_AnticoagScenario.postIch)) ...[
                  DecisionBranchSection(
                    key: const Key('anticoag_branch_post_ich'),
                    icon: Icons.warning_amber_rounded,
                    title: 'Post-Spontaneous ICH Antithrombotic Resumption',
                    sourceLabel: '2022 ICH §9.1.1 & §9.1.3',
                    accentColor: palette.caution,
                    surfaceColor: palette.cautionSurface,
                    subtitle:
                        'Weigh thromboembolic urgency against recurrent ICH risk '
                        '(especially cerebral amyloid angiopathy / lobar location).',
                    children: [
                      const RecommendationNodeCard(
                        cor: GuidelineCor.cor2a,
                        loe: 'B-NR',
                        sectionTag: '2022 ICH §9.1.1.1',
                        targetHighlight:
                            'Recurrence Risk: CAA Lobar 7.4%/y vs Non-CAA 1.1%/y',
                        headline: 'Step 1: Stratify Future ICH Recurrence Risk',
                        summary:
                            'Incorporate lobar location (HR 4.8), older age (>65 HR 2.8), '
                            'lobar microbleeds on MRI (HR 1.88–4.12), disseminated cortical '
                            'superficial siderosis (HR 4.69), poorly controlled HTN, Asian or '
                            'Black race, and APOE ε2/ε4 alleles into resumption decisions.',
                        bullets: [
                          'Undifferentiated ICH recurrence: 1.2%/y to 3%/y (highest in year 1).',
                          'CAA-related ICH: 7.4%/y (95% CI, 3.2%–12.6%/y) vs non-CAA ICH: 1.1%/y (95% CI, 0.5%–1.7%/y).',
                        ],
                      ),
                      TreeBranchConnector(
                        label: 'Mechanical Heart Valve or LVAD (High Thromboembolic Risk)',
                        color: palette.accent,
                      ),
                      const RecommendationNodeCard(
                        cor: GuidelineCor.cor2a,
                        loe: 'C-LD',
                        sectionTag: '2022 ICH §9.1.3.1',
                        targetHighlight:
                            'Early Restart Reasonable (LVAD ~14 d · Mech Valve as early as Day 6)',
                        headline: 'Mechanical Valve or LVAD → Early Anticoagulation Resumption',
                        summary:
                            'Early resumption of anticoagulation is reasonable to prevent '
                            'catastrophic thromboembolic complications.',
                        bullets: [
                          'LVAD: observational data support resuming warfarin at a median of ~14 days post-ICH.',
                          'Mechanical valves: restarting as early as day 6 may be considered in patients with relatively small ICHs (individualized).',
                        ],
                      ),
                      TreeBranchConnector(
                        label: 'Nonvalvular AFib Post-ICH',
                        color: palette.caution,
                      ),
                      const RecommendationNodeCard(
                        cor: GuidelineCor.cor2b,
                        loe: 'C-LD',
                        sectionTag: '2022 ICH §9.1.3.3 & §9.1.3.4',
                        targetHighlight:
                            'AFib OAC Restart: ≈7–8 Weeks Post-ICH (DOAC Favored Over VKA)',
                        headline: 'Nonvalvular AFib Eligible for OAC → Consider Restart at ~7–8 Weeks',
                        summary:
                            'Resumption may be considered after weighing risk/benefit '
                            '(§9.1.3.3, COR 2b · LOE B-NR) at ≈7 to 8 weeks post-ICH '
                            '(§9.1.3.4, COR 2b · LOE C-LD).',
                        bullets: [
                          'DOACs may be favored over VKAs given lower ICH risk.',
                          'Restarting before 4 to 8 weeks is associated with significantly higher bleeding risk.',
                          'Antiplatelet resumption when indicated: may be reasonable (§9.1.3.2, COR 2b · LOE B-R; RESTART RCT showed no significant increase in recurrent ICH).',
                        ],
                      ),
                      const SizedBox(height: 8),
                      const RecommendationNodeCard(
                        cor: GuidelineCor.cor2b,
                        loe: 'C-LD',
                        sectionTag: '2022 ICH §9.1.3.5',
                        targetHighlight: 'OAC-Ineligible AFib (e.g., CAA) → Consider LAAO',
                        headline: 'Left Atrial Appendage Closure (LAAO) Option',
                        summary:
                            'In patients with AF and spontaneous ICH deemed ineligible for '
                            'long-term anticoagulation (such as CAA / high lobar ICH risk), '
                            'LAAO may be considered to reduce thromboembolic events.',
                        trialTags: ['PROTECT-AF', 'PREVAIL'],
                        bullets: [
                          'Watchman device may also be considered in nonvalvular AF with contraindication to lifelong OAC if able to tolerate ≥45 d OAC (2021 SecPrev §5.4.1.8, COR 2b · LOE B-R).',
                        ],
                      ),
                    ],
                  ),
                  const SizedBox(height: 14),
                ],

                // =============================================================
                // BRANCH 4: PRIMARY PREVENTION CALLOUT
                // =============================================================
                if (_show(_AnticoagScenario.primaryPrev)) ...[
                  DecisionBranchSection(
                    key: const Key('anticoag_branch_primary_prev'),
                    icon: Icons.shield_outlined,
                    title: 'Primary Prevention Anticoagulation Callout',
                    sourceLabel: '2024 PriPrev §3, §6.3.2, §7.1',
                    accentColor: palette.clear,
                    surfaceColor: palette.clearSurface,
                    subtitle:
                        'Direct anticoagulation recommendations from the 2024 AHA/ASA '
                        'Primary Prevention of Stroke Guideline.',
                    children: [
                      const RecommendationNodeCard(
                        cor: GuidelineCor.cor1,
                        loe: 'B-NR',
                        sectionTag: '2024 PriPrev §3 Rec 2',
                        targetHighlight:
                            'AFib: Calculate CHA₂DS₂-VASc (OAC if ≥2 Men / ≥3 Women)',
                        headline: 'CHA₂DS₂-VASc Score Guides Primary Prevention OAC in AF',
                        summary:
                            'Recommended for individuals with AF to guide oral '
                            'anticoagulation decisions (generally annual stroke risk ≥2%).',
                      ),
                      const SizedBox(height: 8),
                      const RecommendationNodeCard(
                        cor: GuidelineCor.cor2a,
                        loe: 'B-R',
                        sectionTag: '2024 PriPrev §6.3.2 Rec 3',
                        targetHighlight: 'APS + Prior Unprovoked VTE → VKA (INR 2–3)',
                        headline: 'Prefer VKA Over Aspirin or DOACs in APS With Prior VTE',
                        summary:
                            'VKA (target INR 2–3) is reasonable over aspirin or DOACs for '
                            'preventing recurrent thrombosis including stroke (4-RCT meta-analysis: '
                            'DOAC vs VKA arterial thrombosis OR 5.43).',
                      ),
                      const SizedBox(height: 8),
                      const RecommendationNodeCard(
                        cor: GuidelineCor.cor3NoBenefit,
                        loe: 'B-R',
                        sectionTag: '2024 PriPrev §7.1 Rec 1',
                        targetHighlight:
                            'HFrEF (LVEF ≤35%–40%) Without AF / LVT → NO OAC',
                        headline: 'No Anticoagulation for Reduced LVEF Without AF or LV Thrombus',
                        summary:
                            'Anticoagulation is not indicated to prevent first stroke in '
                            'LV systolic dysfunction without AF or LV thrombus and is '
                            'associated with higher bleeding risk.',
                        trialTags: ['WARCEF', 'COMMANDER HF'],
                      ),
                    ],
                  ),
                  const SizedBox(height: 14),
                ],

                const GuidelineCitationsFooter(
                  citations: [
                    '2026 AHA/ASA AIS Guideline: Prabhakaran S, et al. Stroke. 2026;57:e316–e436. DOI: 10.1161/STR.0000000000000513 (§4.9, Table 7).',
                    '2022 AHA/ASA Spontaneous ICH Guideline: Greenberg SM, et al. Stroke. 2022;53:e282–e361. DOI: 10.1161/STR.0000000000000407 (§9.1.1, §9.1.3).',
                    '2021 AHA/ASA Secondary Prevention Guideline: Kleindorfer DO, et al. Stroke. 2021;52:e364–e467. DOI: 10.1161/STR.0000000000000375 (§5.4, §5.8.2, §5.18–5.19).',
                    '2024 AHA/ASA Primary Prevention Guideline: Bushnell C, et al. Stroke. 2024;55:e344–e424. DOI: 10.1161/STR.0000000000000475 (§3, §6.3.2, §7.1).',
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
