import 'package:material_ui/material_ui.dart';

import '../../app/theme/app_theme.dart';
import '../../domain/models/case_package.dart';
import '../../domain/models/clinical_enums.dart';
import '../decision_tree/antiplatelet_flowchart_widget.dart';
import 'anticoagulation_tree_screen.dart';
import 'blood_pressure_tree_screen.dart';
import 'decision_tree_widgets.dart';
import 'glycemic_tree_screen.dart';
import 'hyperlipidemia_tree_screen.dart';

/// Canonical catalog of the 5 offline Stroke Flowsheet topics for both compact
/// push navigation and Dual-Screen / Foldable Master–Detail embedding.
enum FlowsheetTopic {
  antiplatelet(
    id: 'antiplatelet',
    cardKeyName: 'hub_tree_antiplatelet',
    title: 'Antiplatelet Therapy (DAPT vs SAPT)',
    shortTitle: 'Antiplatelet',
    badgeLabel: 'Interactive · 2026 AIS §4.8 · 2021 SecPrev · 2024 PriPrev',
    subtitle: '2026 Fig. 4 acute DAPT, ICAS 90-d DAPT, carotid CEA & PFO.',
    icon: Icons.medication_outlined,
  ),
  anticoagulation(
    id: 'anticoagulation',
    cardKeyName: 'hub_tree_anticoagulation',
    title: 'Anticoagulation Reinitiation',
    shortTitle: 'Anticoagulation',
    badgeLabel: '2026 AIS §4.8.11/§4.9 · 2022 ICH · 2021 SecPrev',
    subtitle: 'Post-AIS AF early DOAC, valvular/LVT/APS, Post-ICH restart & LAAO.',
    icon: Icons.bloodtype_outlined,
  ),
  bloodPressure(
    id: 'blood_pressure',
    cardKeyName: 'hub_tree_blood_pressure',
    title: 'Blood Pressure Goals',
    shortTitle: 'Blood Pressure',
    badgeLabel: '2026 AIS §4.3 · 2025 HTN · 2022 ICH · 2021 SecPrev',
    subtitle: 'IVT/EVT <140 harm, 2025 ICH 130 to <140, outpatient & ICAS <140.',
    icon: Icons.speed_outlined,
  ),
  hyperlipidemia(
    id: 'hyperlipidemia',
    cardKeyName: 'hub_tree_hyperlipidemia',
    title: 'Hyperlipidemia & Dyslipidemia Therapy',
    shortTitle: 'Lipids',
    badgeLabel: '2026 Dyslipidemia · 2021 SecPrev · 2022 ICH · 2024 PriPrev',
    subtitle: '2026 LDL-C <55 vs <70, flexible non-statins, Lp(a), TG & Post-ICH.',
    icon: Icons.science_outlined,
  ),
  glycemic(
    id: 'glycemic',
    cardKeyName: 'hub_tree_glycemic',
    title: 'Diabetes & Glycemic Targets',
    shortTitle: 'Glycemic',
    badgeLabel: '2026 AIS §4.5 · 2022 ICH §5.3.5 · 2021 §4.4 · 2024 §4.5',
    subtitle: 'Acute AIS 140–180 & SHINE, ICH, HbA1c ≤7%, GLP-1 RA & IRIS.',
    icon: Icons.monitor_heart_outlined,
  );

  const FlowsheetTopic({
    required this.id,
    required this.cardKeyName,
    required this.title,
    required this.shortTitle,
    required this.badgeLabel,
    required this.subtitle,
    required this.icon,
  });

  final String id;
  final String cardKeyName;
  final String title;
  final String shortTitle;
  final String badgeLabel;
  final String subtitle;
  final IconData icon;

  /// Resolves a [FlowsheetTopic] from its stable string [id], falling back to
  /// [FlowsheetTopic.antiplatelet] if null or unrecognized.
  static FlowsheetTopic fromId(String? id) {
    for (final topic in values) {
      if (topic.id == id) return topic;
    }
    return FlowsheetTopic.antiplatelet;
  }

  (Color accent, Color surface) colors(ClinicalPalette palette) => switch (this) {
        FlowsheetTopic.antiplatelet => (palette.clear, palette.clearSurface),
        FlowsheetTopic.anticoagulation => (palette.accent, palette.accentSurface),
        FlowsheetTopic.bloodPressure => (palette.caution, palette.cautionSurface),
        FlowsheetTopic.hyperlipidemia => (palette.pediatric, palette.pediatricSurface),
        FlowsheetTopic.glycemic => (palette.critical, palette.criticalSurface),
      };

  /// Returns the embeddable `*TreeBody` widget (without an outer `Scaffold` or
  /// `AppBar`) for live Dual-Screen / Foldable right-pane rendering.
  Widget buildBody() => switch (this) {
        FlowsheetTopic.antiplatelet => const AntiplateletTreeBody(),
        FlowsheetTopic.anticoagulation => const AnticoagulationTreeBody(),
        FlowsheetTopic.bloodPressure => const BloodPressureTreeBody(),
        FlowsheetTopic.hyperlipidemia => const HyperlipidemiaTreeBody(),
        FlowsheetTopic.glycemic => const GlycemicTreeBody(),
      };

  /// Returns the standalone `*TreeScreen` widget (with `Scaffold` + `AppBar`)
  /// for compact single-pane push navigation.
  Widget buildScreen() => switch (this) {
        FlowsheetTopic.antiplatelet => const StandaloneAntiplateletTreeScreen(),
        FlowsheetTopic.anticoagulation => const AnticoagulationTreeScreen(),
        FlowsheetTopic.bloodPressure => const BloodPressureTreeScreen(),
        FlowsheetTopic.hyperlipidemia => const HyperlipidemiaTreeScreen(),
        FlowsheetTopic.glycemic => const GlycemicTreeScreen(),
      };
}

/// Standalone Stroke Decision Trees Hub screen.
///
/// Wraps [DecisionTreesHubBody] with its own [AppBar] for direct push routes,
/// while the root Home shell embeds [DecisionTreesHubBody] directly inside its
/// `Flowsheets` tab without a duplicate AppBar.
class DecisionTreesHubScreen extends StatelessWidget {
  const DecisionTreesHubScreen({super.key});

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: const Text(
          'Stroke Decision Trees',
          style: TextStyle(fontWeight: FontWeight.w800),
        ),
      ),
      body: const SafeArea(
        child: DecisionTreesHubBody(),
      ),
    );
  }
}

/// Embeddable body hosting the 5 AHA/ASA & ACC/AHA Flowsheets (Antiplatelet
/// Figure 4 + Secondary Pathways, Anticoagulation Reinitiation, Blood Pressure
/// Goals, Hyperlipidemia & Dyslipidemia, and Diabetes & Glycemic Targets).
///
/// Pass [selectedTopicId] and [onSelectTopic] on Dual-Screen / Foldable layouts
/// to render a selectable left topic rail synced to a live right-pane `*TreeBody`
/// without pushing new routes or duplicating `AppBar`s.
class DecisionTreesHubBody extends StatelessWidget {
  const DecisionTreesHubBody({
    super.key,
    this.padding = const EdgeInsets.fromLTRB(16, 14, 16, 36),
    this.selectedTopicId,
    this.onSelectTopic,
  });

  final EdgeInsetsGeometry padding;
  final String? selectedTopicId;
  final ValueChanged<FlowsheetTopic>? onSelectTopic;

  @override
  Widget build(BuildContext context) {
    final palette = ClinicalPalette.of(context);
    final theme = Theme.of(context);
    final isMasterDetail = onSelectTopic != null;

    return Center(
      child: ConstrainedBox(
        constraints: const BoxConstraints(maxWidth: 720),
        child: ListView(
          key: const Key('decision_trees_hub_list'),
          padding: padding,
          children: [
            Container(
              padding:
                  const EdgeInsets.symmetric(horizontal: 12, vertical: 10),
              decoration: BoxDecoration(
                color: palette.accentSurface,
                borderRadius: BorderRadius.circular(12),
                border: Border.all(
                  color: palette.accent,
                  width: palette.borderWidth,
                ),
              ),
              child: Row(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Padding(
                    padding: const EdgeInsets.only(top: 1),
                    child: Icon(
                      Icons.account_tree_outlined,
                      color: palette.accent,
                      size: 18,
                    ),
                  ),
                  const SizedBox(width: 8),
                  Expanded(
                    child: Text(
                      'Offline AHA/ASA & ACC/AHA Guideline Reference · Independent educational tool (not affiliated with or endorsed by AHA/ASA or ACC) · Not a medical device or dosing calculator · Zero-PHI',
                      style: theme.textTheme.bodySmall?.copyWith(
                        fontWeight: FontWeight.w700,
                        color: palette.onSurface,
                        height: 1.3,
                      ),
                    ),
                  ),
                ],
              ),
            ),
            const SizedBox(height: 14),
            for (int i = 0; i < FlowsheetTopic.values.length; i++) ...[
              if (i > 0) const SizedBox(height: 12),
              Builder(
                builder: (context) {
                  final topic = FlowsheetTopic.values[i];
                  final (accent, surface) = topic.colors(palette);
                  final isSelected =
                      isMasterDetail && selectedTopicId == topic.id;
                  return _DecisionTreeHubCard(
                    key: Key(topic.cardKeyName),
                    icon: topic.icon,
                    accentColor: accent,
                    surfaceColor: surface,
                    badgeLabel: topic.badgeLabel,
                    title: topic.title,
                    subtitle: topic.subtitle,
                    isSelected: isSelected,
                    showChevron: !isMasterDetail,
                    onTap: () {
                      if (onSelectTopic != null) {
                        onSelectTopic!(topic);
                      } else {
                        Navigator.push(
                          context,
                          MaterialPageRoute<void>(
                            builder: (_) => topic.buildScreen(),
                          ),
                        );
                      }
                    },
                  );
                },
              ),
            ],
            const SizedBox(height: 14),
            Text(
              'Independent educational AHA/ASA & ACC/AHA guideline reference for healthcare professionals & trainees — not affiliated with or endorsed by AHA/ASA or ACC, and not a medical device, clinical service, diagnostic tool, or drug dosing calculator. Zero PHI collected; provided AS-IS under GNU GPLv3. Independent clinical judgment and institutional protocols always supersede.',
              style: theme.textTheme.bodySmall?.copyWith(
                color: palette.mutedText,
                height: 1.35,
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _DecisionTreeHubCard extends StatelessWidget {
  const _DecisionTreeHubCard({
    super.key,
    required this.icon,
    required this.accentColor,
    required this.surfaceColor,
    required this.badgeLabel,
    required this.title,
    required this.subtitle,
    required this.onTap,
    this.isSelected = false,
    this.showChevron = true,
  });

  final IconData icon;
  final Color accentColor;
  final Color surfaceColor;
  final String badgeLabel;
  final String title;
  final String subtitle;
  final VoidCallback onTap;
  final bool isSelected;
  final bool showChevron;

  @override
  Widget build(BuildContext context) {
    final palette = ClinicalPalette.of(context);
    final theme = Theme.of(context);

    return Card(
      clipBehavior: Clip.antiAlias,
      color: isSelected ? surfaceColor.withValues(alpha: 0.45) : null,
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(14),
        side: BorderSide(
          color: isSelected
              ? accentColor
              : (palette.isHighContrast
                  ? accentColor
                  : accentColor.withValues(alpha: 0.45)),
          width: isSelected
              ? (palette.isHighContrast ? 2.5 : 2.0)
              : palette.borderWidth,
        ),
      ),
      child: InkWell(
        onTap: onTap,
        child: IntrinsicHeight(
          child: Row(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              if (isSelected)
                Container(
                  width: 4,
                  color: accentColor,
                ),
              Expanded(
                child: Padding(
                  padding: const EdgeInsets.all(14),
                  child: Row(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Container(
                        width: 42,
                        height: 42,
                        decoration: BoxDecoration(
                          color: surfaceColor,
                          borderRadius: BorderRadius.circular(10),
                          border: Border.all(
                            color: accentColor,
                            width: palette.borderWidth,
                          ),
                        ),
                        child: Icon(icon, color: accentColor, size: 22),
                      ),
                      const SizedBox(width: 12),
                      Expanded(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Wrap(
                              spacing: 6,
                              runSpacing: 4,
                              crossAxisAlignment: WrapCrossAlignment.center,
                              children: [
                                Container(
                                  padding: const EdgeInsets.symmetric(
                                    horizontal: 7,
                                    vertical: 2,
                                  ),
                                  decoration: BoxDecoration(
                                    color: surfaceColor,
                                    borderRadius: BorderRadius.circular(6),
                                    border: Border.all(
                                      color: accentColor,
                                      width: palette.borderWidth,
                                    ),
                                  ),
                                  child: Text(
                                    badgeLabel,
                                    style: TextStyle(
                                      fontSize: 11,
                                      fontWeight: FontWeight.w800,
                                      color: accentColor,
                                    ),
                                  ),
                                ),
                              ],
                            ),
                            const SizedBox(height: 6),
                            Text(
                              title,
                              style: theme.textTheme.titleSmall?.copyWith(
                                fontWeight: FontWeight.w800,
                                color: palette.onSurface,
                              ),
                            ),
                            const SizedBox(height: 4),
                            Text(
                              subtitle,
                              style: theme.textTheme.bodySmall?.copyWith(
                                color: palette.mutedText,
                                height: 1.35,
                              ),
                            ),
                          ],
                        ),
                      ),
                      if (showChevron) ...[
                        const SizedBox(width: 6),
                        Padding(
                          padding: const EdgeInsets.only(top: 10),
                          child: Icon(
                            Icons.chevron_right_rounded,
                            color: palette.mutedText,
                          ),
                        ),
                      ],
                    ],
                  ),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

enum _AntiplateletSecondaryFilter {
  all('All Secondary'),
  secPrevAndHarm('SecPrev & Harm'),
  icasAndCarotid('ICAS & Carotid'),
  structural('PFO / Dissection / Arch'),
  ivAndPriPrev('IV Agents & PriPrev');

  const _AntiplateletSecondaryFilter(this.label);
  final String label;
}

/// Standalone interactive screen for the 2026 AHA/ASA Figure 4 Antiplatelet
/// Decision Tree PLUS Secondary Prevention & Structural Antiplatelet Pathways
/// (2026 AIS §4.8 & §4.12.1, 2021 SecPrev §5.1–§5.19, 2024 PriPrev §8).
class StandaloneAntiplateletTreeScreen extends StatelessWidget {
  const StandaloneAntiplateletTreeScreen({super.key});

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: const Text(
          'Antiplatelet Decision Tree',
          style: TextStyle(fontWeight: FontWeight.w800),
        ),
      ),
      body: const SafeArea(
        child: AntiplateletTreeBody(),
      ),
    );
  }
}

/// Embeddable body for the interactive Antiplatelet Decision Tree & Secondary
/// Prevention pathways (used by [StandaloneAntiplateletTreeScreen] and Dual-Screen
/// Master–Detail Flowsheets pane without a duplicate AppBar).
class AntiplateletTreeBody extends StatefulWidget {
  const AntiplateletTreeBody({super.key});

  @override
  State<AntiplateletTreeBody> createState() => _AntiplateletTreeBodyState();
}

class _AntiplateletTreeBodyState extends State<AntiplateletTreeBody> {
  bool _eligibleForRevasc = false;
  int? _nihssTierScore = 2; // 2 (<=3), 4 (4-5), 8 (>5), null (TIA / unset)
  LkwWindowCategory? _window = LkwWindowCategory.under4_5h;
  CaseDecisionState _decisionState = const CaseDecisionState();
  _AntiplateletSecondaryFilter _secondaryFilter =
      _AntiplateletSecondaryFilter.all;

  bool _showSec(_AntiplateletSecondaryFilter f) =>
      _secondaryFilter == _AntiplateletSecondaryFilter.all ||
      _secondaryFilter == f;

  void _selectStrokeNihssTier(int score) {
    setState(() {
      _nihssTierScore = score;
      // Clear TIA ABCD2 flag whenever selecting a persistent-stroke NIHSS band
      // so stale ABCD2 >= 4 can never override NIHSS > 3 / > 5.
      if (_decisionState.isHighRiskTiaAbcd2Ge4 == true) {
        _decisionState = _decisionState.copyWith(isHighRiskTiaAbcd2Ge4: false);
      }
    });
  }

  @override
  Widget build(BuildContext context) {
    final palette = ClinicalPalette.of(context);
    final theme = Theme.of(context);

    return Center(
      child: ConstrainedBox(
        constraints: const BoxConstraints(maxWidth: 720),
        child: SingleChildScrollView(
          key: const Key('standalone_antiplatelet_scroll'),
          padding: const EdgeInsets.fromLTRB(14, 12, 14, 36),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              Card(
                child: Padding(
                  padding: const EdgeInsets.all(14),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        'Quick Clinical Inputs (2026 AHA Fig. 4)',
                        style: theme.textTheme.titleSmall?.copyWith(
                          fontWeight: FontWeight.w800,
                        ),
                      ),
                      const SizedBox(height: 8),
                      SwitchListTile(
                        key: const Key('standalone_ap_revasc_switch'),
                        dense: true,
                        contentPadding: EdgeInsets.zero,
                        title: const Text(
                          'Eligible for Acute IVT / EVT Revascularization?',
                          style: TextStyle(fontWeight: FontWeight.w700),
                        ),
                        value: _eligibleForRevasc,
                        onChanged: (v) =>
                            setState(() => _eligibleForRevasc = v),
                      ),
                      const Divider(height: 16),
                      Text(
                        'Baseline NIHSS Band (TIA ABCD2 ≥ 4 applies only to TIA / NIHSS 0)',
                        style: theme.textTheme.labelSmall?.copyWith(
                          color: palette.mutedText,
                          fontWeight: FontWeight.w700,
                        ),
                      ),
                      const SizedBox(height: 6),
                      Wrap(
                        spacing: 8,
                        runSpacing: 6,
                        children: [
                          FlowsheetFilterChip(
                            key: const Key('standalone_ap_nihss_le3'),
                            label: 'NIHSS 0–3',
                            selected: _nihssTierScore == 2,
                            onSelected: (_) => _selectStrokeNihssTier(2),
                          ),
                          FlowsheetFilterChip(
                            key: const Key('standalone_ap_nihss_4to5'),
                            label: 'NIHSS 4–5',
                            selected: _nihssTierScore == 4,
                            onSelected: (_) => _selectStrokeNihssTier(4),
                          ),
                          FlowsheetFilterChip(
                            key: const Key('standalone_ap_nihss_gt5'),
                            label: 'NIHSS > 5',
                            selected: _nihssTierScore == 8,
                            onSelected: (_) => _selectStrokeNihssTier(8),
                          ),
                          FlowsheetFilterChip(
                            key: const Key('standalone_ap_nihss_tia'),
                            label: 'TIA (ABCD2) / No NIHSS',
                            selected: _nihssTierScore == null,
                            onSelected: (_) =>
                                setState(() => _nihssTierScore = null),
                          ),
                        ],
                      ),
                      const SizedBox(height: 10),
                      Text(
                        'Time From Last Known Normal (LKN)',
                        style: theme.textTheme.labelSmall?.copyWith(
                          color: palette.mutedText,
                          fontWeight: FontWeight.w700,
                        ),
                      ),
                      const SizedBox(height: 6),
                      Wrap(
                        spacing: 8,
                        runSpacing: 6,
                        children: [
                          FlowsheetFilterChip(
                            key: const Key('standalone_ap_lkn_under24'),
                            label: 'LKN < 24 hr',
                            selected: _window == LkwWindowCategory.under4_5h,
                            onSelected: (_) => setState(
                              () => _window = LkwWindowCategory.under4_5h,
                            ),
                          ),
                          FlowsheetFilterChip(
                            key: const Key('standalone_ap_lkn_over24'),
                            label: 'LKN ≥ 24 hr',
                            selected: _window == LkwWindowCategory.over24h,
                            onSelected: (_) => setState(
                              () => _window = LkwWindowCategory.over24h,
                            ),
                          ),
                        ],
                      ),
                    ],
                  ),
                ),
              ),
              const SizedBox(height: 12),
              Card(
                child: Padding(
                  padding: const EdgeInsets.all(14),
                  child: AntiplateletFlowchartWidget(
                    eligibleForRevascularization: _eligibleForRevasc,
                    latestNihss: _nihssTierScore,
                    window: _window,
                    decisionState: _decisionState,
                    onUpdateDecision: (next) =>
                        setState(() => _decisionState = next),
                  ),
                ),
              ),
              const SizedBox(height: 16),

              // ===============================================================
              // SECONDARY PREVENTION & STRUCTURAL ANTIPLATELET PATHWAYS (G6)
              // ===============================================================
              TreeRootBanner(
                icon: Icons.layers_outlined,
                title: 'Secondary Prevention & Structural Pathways',
                subtitle:
                    'Long-term SAPT, >90-d DAPT & AF+OAC harms, severe ICAS '
                    '90-d DAPT / PTAS, Carotid CEA ≤2 wk, PFO closure, '
                    'Dissection, Aortic Arch, Cilostazol, IV agents, and Primary Prev.',
                accentColor: palette.clear,
                surfaceColor: palette.clearSurface,
              ),
              const SizedBox(height: 10),
              Wrap(
                spacing: 8,
                runSpacing: 6,
                children: [
                  for (final f in _AntiplateletSecondaryFilter.values)
                    FlowsheetFilterChip(
                      key: Key('ap_sec_filter_${f.name}'),
                      label: f.label,
                      selected: _secondaryFilter == f,
                      onSelected: (_) =>
                          setState(() => _secondaryFilter = f),
                    ),
                ],
              ),
              const SizedBox(height: 12),

                  if (_showSec(_AntiplateletSecondaryFilter.secPrevAndHarm)) ...[
                    DecisionBranchSection(
                      key: const Key('ap_branch_sec_prev'),
                      icon: Icons.verified_user_outlined,
                      title: 'Long-Term SAPT & Major Bleeding Harms',
                      sourceLabel: '2026 AIS §4.8.8, §4.8.11 · 2021 SecPrev §5.19',
                      accentColor: palette.critical,
                      surfaceColor: palette.criticalSurface,
                      children: [
                        const RecommendationNodeCard(
                          cor: GuidelineCor.cor3Harm,
                          loe: 'B-NR',
                          sectionTag: '2026 AIS §4.8.11',
                          targetHighlight:
                              'HARM: Do NOT Routinely Add Antiplatelet to OAC in AFib (Without Active CAD / Recent Stent)',
                          headline: 'Routine Antiplatelet + OAC in AFib Increases Bleeding',
                          summary:
                              'In AIS + AF without active CAD or recent intravascular '
                              'stent, routinely adding antiplatelet therapy to OAC is '
                              'potentially harmful (SPORTIF III/IV 4.95%/y vs 1.5%/y; '
                              'GARFIELD-AF bleeding HR 1.41 & stroke HR 1.49).',
                          trialTags: ['SPORTIF III/IV', 'GARFIELD-AF'],
                        ),
                        const SizedBox(height: 8),
                        const RecommendationNodeCard(
                          cor: GuidelineCor.cor1,
                          loe: 'A',
                          sectionTag: '2021 SecPrev §5.19.1–5.19.2 & §5.19.6',
                          targetHighlight:
                              'Long-Term SAPT: ASA 50–325 mg, Clopidogrel 75 mg, or ASA/ER-Dipyridamole',
                          headline: 'Standard Noncardioembolic SAPT · Avoid DAPT >90 Days',
                          summary:
                              'Noncardioembolic AIS/TIA: antiplatelet preferred over OAC '
                              '(§5.19.1 / 2026 §4.8.5, COR 1 A; WARSS). Long-term SAPT '
                              'options (§5.19.2, COR 1 A): aspirin 50–325 mg/d, clopidogrel '
                              '75 mg/d, or aspirin 25 mg / ER-dipyridamole 200 mg BID.',
                          trialTags: [
                            'ESPS2',
                            'ESPRIT',
                            'PRoFESS',
                            'CAPRIE',
                            'MATCH',
                            'SPS3',
                          ],
                          bullets: [
                            'COR 3: Harm · LOE A-SR (§5.19.6): Continuous DAPT (ASA + clopidogrel) >90 days OR triple therapy causes excess hemorrhage (MATCH, CHARISMA, SPS3, TARDIS).',
                            'Stroke while already taking aspirin (2026 §4.8.8 / 2021 §5.19.5, COR 2b · LOE B-NR): increasing ASA dose or switching agent is not well established — verify adherence and etiology first.',
                          ],
                        ),
                      ],
                    ),
                    const SizedBox(height: 12),
                  ],

                  if (_showSec(_AntiplateletSecondaryFilter.icasAndCarotid)) ...[
                    DecisionBranchSection(
                      key: const Key('ap_branch_icas_carotid'),
                      icon: Icons.alt_route_rounded,
                      title: 'Symptomatic ICAS (70%–99%) & Extracranial Carotid Stenosis',
                      sourceLabel: '2021 SecPrev §5.1.1–§5.1.2 · 2026 AIS §4.12.1',
                      accentColor: palette.accent,
                      surfaceColor: palette.accentSurface,
                      children: [
                        const RecommendationNodeCard(
                          cor: GuidelineCor.cor2a,
                          loe: 'B-NR',
                          sectionTag: '2021 SecPrev §5.1.1.1–5.1.1.4 & §5.3.1',
                          targetHighlight:
                              'Severe ICAS (70%–99%, ≤30 d) → 90-Day DAPT (ASA 325 mg + Clopidogrel 75 mg)',
                          headline: 'Intensive Medical Therapy + 90-Day DAPT for Severe ICAS',
                          summary:
                              'For 50%–99% ICAS, aspirin 325 mg/d is preferred over '
                              'warfarin (§5.1.1.1, COR 1 B-R; WASID). For recent (≤30 d) '
                              'severe 70%–99% ICAS, adding clopidogrel 75 mg/d to aspirin '
                              'for up to 90 days is reasonable (§5.1.1.2, COR 2a B-NR).',
                          trialTags: ['SAMMPRIS', 'WASID', 'CLAIR', 'THALES', 'CSPS'],
                          bullets: [
                            'SAMMPRIS medical arm (90-d DAPT + SBP <140 + high-intensity statin + exercise): 1-y stroke 12.2% vs WASID 25%.',
                            'Minor AIS/high-risk TIA <24 h + ipsilateral >30% ICAS: ticagrelor 90 mg BID + ASA × 30 d (§5.1.1.3, COR 2b B-NR; THALES ICAS HR 0.66).',
                            'Cilostazol (COR 2b): adding 200 mg/d to aspirin or clopidogrel in 50%–99% ICAS (§5.1.1.4 · LOE C-LD), or cilostazol monotherapy in small-vessel/lacunar stroke (§5.3.1 · LOE B-R; CSPS/CSPS II Asian cohorts — avoid in heart failure; watch for headache/palpitations/tachycardia).',
                          ],
                        ),
                        const SizedBox(height: 8),
                        const RecommendationNodeCard(
                          cor: GuidelineCor.cor3Harm,
                          loe: 'A',
                          sectionTag: '2021 SecPrev §5.1.1.8–5.1.1.10',
                          targetHighlight:
                              'HARM: Do NOT Perform Initial PTAS (Angioplasty/Stenting) for ICAS',
                          headline: 'PTAS Causes Excess Stroke & Death vs Aggressive Medical Therapy',
                          summary:
                              'PTAS is NOT recommended as initial therapy for severe '
                              '70%–99% ICAS (§5.1.1.8, COR 3: Harm · LOE A; SAMMPRIS/VISSIT) '
                              'or 50%–69% ICAS (§5.1.1.9, COR 3: Harm · LOE B-NR).',
                          trialTags: ['SAMMPRIS', 'VISSIT', 'WEAVE'],
                          bullets: [
                            'Refractory medical failures: PTAS uncertain (§5.1.1.7, COR 2b C-LD; WEAVE HDE 2.6% vs off-label 23.9%). EC-IC bypass: COR 3: No Benefit B-R (§5.1.1.10).',
                          ],
                        ),
                        TreeBranchConnector(
                          label: 'Symptomatic Extracranial Carotid Stenosis',
                          color: palette.clear,
                        ),
                        const RecommendationNodeCard(
                          cor: GuidelineCor.cor1,
                          loe: 'A',
                          sectionTag: '2021 SecPrev §5.1.2.1 · 2026 AIS §4.12.1',
                          targetHighlight:
                              'Carotid 70%–99%: CEA ≤2 Weeks (COR 1 A / 2a) · NO Emergent CEA <48 h',
                          headline: 'Carotid Revascularization Timing, CEA vs CAS & Medical Therapy',
                          summary:
                              'Nondisabling AIS/TIA ≤6 mo with 70%–99% stenosis and '
                              'periop risk <6%: CEA recommended (§5.1.2.1.1, COR 1 A; '
                              '50%–69% CEA COR 1 B-R) alongside intensive medical therapy '
                              '(§5.1.2.1.3, COR 1 A). Perform ≤2 weeks (§5.1.2.1.7, COR 2a C-LD).',
                          trialTags: ['NASCET', 'ECST', 'CREST', 'SAPPHIRE'],
                          bullets: [
                            '2026 AIS §4.12.1 (COR 3: No Benefit · LOE B-NR): NO emergent CEA <48 h after AIS.',
                            'Prefer CEA over CAS if age ≥70 y (§5.1.2.1.5) or within 1 week of event (§5.1.2.1.6, COR 2a B-R). CAS reasonable if high surgical risk (§5.1.2.1.8, COR 2a C-LD) or average risk (§5.1.2.1.9, COR 2b A); TCAR COR 2b B-NR.',
                            'Stenosis <50%: NO CEA or CAS (§5.1.2.1.11, COR 3: No Benefit · LOE A).',
                          ],
                        ),
                      ],
                    ),
                    const SizedBox(height: 12),
                  ],

                  if (_showSec(_AntiplateletSecondaryFilter.structural)) ...[
                    DecisionBranchSection(
                      key: const Key('ap_branch_structural'),
                      icon: Icons.hub_outlined,
                      title: 'PFO Closure, Cervical Dissection, Aortic Arch, Web & FMD',
                      sourceLabel: '2021 SecPrev §5.1.3, §5.4.5, §5.7, §5.15–5.16 · 2026 §4.8.7',
                      accentColor: palette.clear,
                      surfaceColor: palette.clearSurface,
                      children: [
                        const RecommendationNodeCard(
                          cor: GuidelineCor.cor2a,
                          loe: 'B-R',
                          sectionTag: '2021 SecPrev §5.4.5.1–5.4.5.4',
                          targetHighlight:
                              'PFO Closure (Age 18–60 y, Nonlacunar, High-Risk PFO) + Long-Term Antiplatelet',
                          headline: 'Transcatheter PFO Closure With Joint Neuro/Cardiology Decision',
                          summary:
                              'Joint neurologist + cardiologist + patient decision (§5.4.5.1, '
                              'COR 1 C-EO). In age 18–60 y with nonlacunar stroke of '
                              'undetermined cause and high-risk PFO (atrial septal aneurysm '
                              'or large shunt >20 microbubbles), PFO closure + long-term '
                              'antiplatelet is reasonable over antiplatelet alone (§5.4.5.2, COR 2a B-R).',
                          trialTags: ['RESPECT', 'CLOSE', 'REDUCE'],
                          bullets: [
                            'NNT 13 over 10 person-years; ~4.9% perioperative complication rate including AF. Without high-risk PFO features (use RoPE score): COR 2b C-LD. Rarely performed >60 y (10.9% complication rate).',
                          ],
                        ),
                        const SizedBox(height: 8),
                        const RecommendationNodeCard(
                          cor: GuidelineCor.cor2a,
                          loe: 'B-R',
                          sectionTag: '2026 AIS §4.8.7 · 2021 SecPrev §5.7, §5.1.3, §5.15–5.16',
                          targetHighlight:
                              'Dissection: Antiplatelet OR OAC ≥3 mo · Aortic Arch / Web / FMD: Antiplatelet',
                          headline: 'Cervical Dissection, Aortic Arch Atheroma, Carotid Web & FMD',
                          summary:
                              'Extracranial carotid/vertebral dissection: antithrombotic '
                              '≥3 months (§5.7.1, COR 1 C-EO) — either antiplatelet OR '
                              'anticoagulation is reasonable (2026 §4.8.7 / 2021 §5.7.2, COR 2a B-R).',
                          trialTags: ['CADISS', 'TREAT-CAD', 'ARCH'],
                          bullets: [
                            'Aortic arch atheroma (§5.1.3.1–2, COR 1): antiplatelet therapy (ARCH: no advantage of warfarin over DAPT; long-term SAPT ASA unless minor stroke DAPT criteria) + intensive lipid lowering.',
                            'Carotid web (§5.15): antiplatelet first-line (COR 1 B-NR); CAS/CEA if medically refractory (COR 2b C-LD). FMD (§5.16): antiplatelet + BP + lifestyle (COR 1 C-LD).',
                          ],
                        ),
                      ],
                    ),
                    const SizedBox(height: 12),
                  ],

                  if (_showSec(_AntiplateletSecondaryFilter.ivAndPriPrev)) ...[
                    DecisionBranchSection(
                      key: const Key('ap_branch_iv_priprev'),
                      icon: Icons.shield_outlined,
                      title: 'Acute IV Agents, Ticagrelor Monotherapy & Primary Prevention',
                      sourceLabel: '2026 AIS §4.8.2–4.8.4, §4.8.9, §4.8.16–4.8.18 · 2024 PriPrev §8',
                      accentColor: palette.pediatric,
                      surfaceColor: palette.pediatricSurface,
                      children: [
                        const RecommendationNodeCard(
                          cor: GuidelineCor.cor3Harm,
                          loe: 'B-R',
                          sectionTag: '2026 AIS §4.8.4 & §4.8.17',
                          targetHighlight:
                              'HARM: IV Abciximab & Early IV Aspirin ≤90 min Post-IVT',
                          headline: 'Acute IV Antiplatelet Harm Guardrails',
                          summary:
                              'IV abciximab is NOT recommended due to sICH/fatal ICH '
                              '(§4.8.4, COR 3: Harm · LOE B-R; AbESTT-II 5.5% vs 0.5%). '
                              'IV aspirin concurrently or ≤90 min post-IVT is harmful '
                              '(§4.8.17, COR 3: Harm · LOE B-R; ARTIS 4.3% vs 1.6%).',
                          trialTags: ['AbESTT-II', 'ARTIS'],
                        ),
                        const SizedBox(height: 8),
                        const RecommendationNodeCard(
                          cor: GuidelineCor.cor3NoBenefit,
                          loe: 'B-R',
                          sectionTag: '2026 AIS §4.8.18 & §4.8.9',
                          targetHighlight:
                              'NO Benefit: Adjunctive IV Eptifibatide With IVT & Ticagrelor Monotherapy',
                          headline: 'Acute Antiplatelet Agents Without Demonstrated Benefit',
                          summary:
                              'Adjunctive IV eptifibatide with IVT ≤3 h shows no benefit '
                              '(§4.8.18, COR 3: No Benefit · LOE B-R; MOST/CLEAR). '
                              'Ticagrelor monotherapy is not superior to aspirin in minor '
                              'AIS/TIA (§4.8.9, COR 3: No Benefit · LOE B-R; SOCRATES — '
                              'alternative only when aspirin is contraindicated).',
                          trialTags: ['MOST', 'CLEAR', 'SOCRATES'],
                        ),
                        const SizedBox(height: 8),
                        const RecommendationNodeCard(
                          cor: GuidelineCor.cor2b,
                          loe: 'B-R / B-NR',
                          sectionTag: '2026 AIS §4.8.3 & §4.8.2',
                          targetHighlight:
                              'Special Circumstances (COR 2b): IV Tirofiban & Antiplatelet ≤24 h Post-IVT',
                          headline: 'Uncertain Efficacy — Individualized Specialist Use Only',
                          summary:
                              'IV tirofiban efficacy is not well established (§4.8.3, '
                              'COR 2b · LOE B-R; SaTIS/TREND). Initiating antiplatelet '
                              'therapy ≤24 h after IVT has uncertain benefit (§4.8.2, '
                              'COR 2b · LOE B-NR; standard practice holds 24 h until '
                              'follow-up CT/MRI excludes hemorrhage).',
                          trialTags: ['SaTIS', 'TREND'],
                        ),
                        const SizedBox(height: 8),
                        const RecommendationNodeCard(
                          cor: GuidelineCor.cor3NoBenefit,
                          loe: 'A',
                          sectionTag: '2024 PriPrev §8.1–8.4',
                          targetHighlight:
                              'Primary Prev: NO Routine Aspirin in Adults ≥70 y (COR 3 A) or CKD (COR 3 B-NR)',
                          headline: 'Primary Stroke Prevention Antiplatelet Exclusions',
                          summary:
                              'Aspirin is NOT beneficial for primary stroke prevention '
                              'in adults ≥70 y with ≥1 CV risk factor (§8.3, COR 3: No '
                              'Benefit A; ASPREE +0.7% ICH) or in CKD (§8.4, COR 3: No Benefit B-NR).',
                          trialTags: ['ASPREE', 'ARRIVE', 'JPPP', 'PEGASUS-TIMI 54'],
                          bullets: [
                            'DM / common risk factors without prior stroke: aspirin not well established (§8.1, COR 2b A). Stable CAD + low bleed risk: ASA + ticagrelor 60 mg 1–3 y (§8.2, COR 2b B-R).',
                          ],
                        ),
                      ],
                    ),
                    const SizedBox(height: 12),
                  ],

                  const GuidelineCitationsFooter(
                    citations: [
                      '2026 AHA/ASA AIS Guideline: Prabhakaran S, et al. Stroke. 2026;57:e316–e436. DOI: 10.1161/STR.0000000000000513 (§4.8, Fig. 4, §4.12.1).',
                      '2021 AHA/ASA Secondary Prevention Guideline: Kleindorfer DO, et al. Stroke. 2021;52:e364–e467. DOI: 10.1161/STR.0000000000000375 (§5.1, §5.3, §5.4.5, §5.7, §5.15–5.16, §5.19).',
                      '2024 AHA/ASA Primary Prevention Guideline: Bushnell C, et al. Stroke. 2024;55:e344–e424. DOI: 10.1161/STR.0000000000000475 (§8).',
                    ],
                  ),
                  const SizedBox(height: 6),
                  const FlowsheetIndependentFooterNote(
                    referenceLabel: 'AHA/ASA Guideline Reference',
                  ),
                ],
              ),
            ),
          ),
        );
  }
}
