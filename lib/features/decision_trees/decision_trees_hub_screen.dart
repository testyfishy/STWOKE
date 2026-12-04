import 'package:material_ui/material_ui.dart';

import '../../app/theme/app_theme.dart';
import '../../domain/models/case_package.dart';
import '../../domain/models/clinical_enums.dart';
import '../decision_tree/antiplatelet_flowchart_widget.dart';
import 'anticoagulation_tree_screen.dart';
import 'blood_pressure_tree_screen.dart';
import 'hyperlipidemia_tree_screen.dart';

/// Standalone Stroke Decision Trees Hub reachable directly from the Home screen
/// alongside Code Stroke.
///
/// Hosts the interactive 2026 AHA/ASA Figure 4 Antiplatelet Decision Tree plus
/// structured guideline pathway entries for Anticoagulation Reinitiation,
/// Blood Pressure Goals, and Hyperlipidemia & Statin Therapy.
class DecisionTreesHubScreen extends StatelessWidget {
  const DecisionTreesHubScreen({super.key});

  @override
  Widget build(BuildContext context) {
    final palette = ClinicalPalette.of(context);
    final theme = Theme.of(context);

    return Scaffold(
      appBar: AppBar(
        title: const Text(
          'Stroke Decision Trees',
          style: TextStyle(fontWeight: FontWeight.w800),
        ),
      ),
      body: SafeArea(
        child: Center(
          child: ConstrainedBox(
            constraints: const BoxConstraints(maxWidth: 720),
            child: ListView(
              key: const Key('decision_trees_hub_list'),
              padding: const EdgeInsets.fromLTRB(16, 14, 16, 36),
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
                          'Offline AHA/ASA Reference · Not a medical device or dosing calculator · Zero-PHI',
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
                _DecisionTreeHubCard(
                  key: const Key('hub_tree_antiplatelet'),
                  icon: Icons.medication_outlined,
                  accentColor: palette.clear,
                  surfaceColor: palette.clearSurface,
                  badgeLabel: 'Interactive · 2026 AIS §4.8 Fig. 4',
                  title: 'Antiplatelet Therapy (DAPT vs SAPT)',
                  subtitle:
                      'Interactive 2026 AHA/ASA Figure 4 flowchart for minor noncardioembolic AIS & high-risk TIA (CHANCE, POINT, THALES, INSPIRES, CHANCE 2).',
                  onTap: () {
                    Navigator.push(
                      context,
                      MaterialPageRoute<void>(
                        builder: (_) => const StandaloneAntiplateletTreeScreen(),
                      ),
                    );
                  },
                ),
                const SizedBox(height: 12),
                _DecisionTreeHubCard(
                  key: const Key('hub_tree_anticoagulation'),
                  icon: Icons.bloodtype_outlined,
                  accentColor: palette.accent,
                  surfaceColor: palette.accentSurface,
                  badgeLabel: '2026 AIS §4.9 · 2022 ICH · 2021 SecPrev',
                  title: 'Anticoagulation Reinitiation',
                  subtitle:
                      'Post-AIS AFib early DOAC timing (ELAN, OPTIMAS, TIMING), valvular/LVT/APS/ESUS rules, Post-ICH resumption (≈7–8 wk, CAA risk, LAAO), and Primary Prevention.',
                  onTap: () {
                    Navigator.push(
                      context,
                      MaterialPageRoute<void>(
                        builder: (_) => const AnticoagulationTreeScreen(),
                      ),
                    );
                  },
                ),
                const SizedBox(height: 12),
                _DecisionTreeHubCard(
                  key: const Key('hub_tree_blood_pressure'),
                  icon: Icons.speed_outlined,
                  accentColor: palette.caution,
                  surfaceColor: palette.cautionSurface,
                  badgeLabel: '2026 AIS §4.3 · 2022 ICH §5.1 · 2021 SecPrev',
                  title: 'Blood Pressure Goals',
                  subtitle:
                      'Pre/Post-IVT (<185/110, <180/105), Post-EVT (COR 3: Harm <140), Permissive HTN (<220/120), Acute ICH (140, COR 3: Harm <130), and outpatient (<130/80; ICAS <140).',
                  onTap: () {
                    Navigator.push(
                      context,
                      MaterialPageRoute<void>(
                        builder: (_) => const BloodPressureTreeScreen(),
                      ),
                    );
                  },
                ),
                const SizedBox(height: 12),
                _DecisionTreeHubCard(
                  key: const Key('hub_tree_hyperlipidemia'),
                  icon: Icons.science_outlined,
                  accentColor: palette.pediatric,
                  surfaceColor: palette.pediatricSurface,
                  badgeLabel: '2021 SecPrev §4.3 · 2022 ICH · 2024 PriPrev',
                  title: 'Hyperlipidemia & Statin Therapy',
                  subtitle:
                      'Atorvastatin 80 mg (SPARCL), LDL-C <70 mg/dL (TST + ezetimibe → PCSK9i), icosapent ethyl 2 g BID (REDUCE-IT), TG ≥500, Post-ICH statin nuance, and Primary Prevention.',
                  onTap: () {
                    Navigator.push(
                      context,
                      MaterialPageRoute<void>(
                        builder: (_) => const HyperlipidemiaTreeScreen(),
                      ),
                    );
                  },
                ),
                const SizedBox(height: 14),
                Text(
                  'Educational AHA/ASA guideline reference for healthcare professionals & trainees — not a medical device, clinical service, diagnostic tool, or drug dosing calculator. Zero PHI collected; provided AS-IS under GNU GPLv3. Independent clinical judgment and institutional protocols always supersede.',
                  style: theme.textTheme.bodySmall?.copyWith(
                    color: palette.mutedText,
                    height: 1.35,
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
  });

  final IconData icon;
  final Color accentColor;
  final Color surfaceColor;
  final String badgeLabel;
  final String title;
  final String subtitle;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final palette = ClinicalPalette.of(context);
    final theme = Theme.of(context);

    return Card(
      clipBehavior: Clip.antiAlias,
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(14),
        side: BorderSide(
          color: palette.isHighContrast
              ? accentColor
              : accentColor.withValues(alpha: 0.45),
          width: palette.borderWidth,
        ),
      ),
      child: InkWell(
        onTap: onTap,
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
                              fontSize: 10.5,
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
              const SizedBox(width: 6),
              Padding(
                padding: const EdgeInsets.only(top: 10),
                child: Icon(
                  Icons.chevron_right_rounded,
                  color: palette.mutedText,
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

/// Standalone interactive screen for the 2026 AHA/ASA Figure 4 Antiplatelet
/// Decision Tree (accessible directly from the Home Stroke Decision Trees hub).
class StandaloneAntiplateletTreeScreen extends StatefulWidget {
  const StandaloneAntiplateletTreeScreen({super.key});

  @override
  State<StandaloneAntiplateletTreeScreen> createState() =>
      _StandaloneAntiplateletTreeScreenState();
}

class _StandaloneAntiplateletTreeScreenState
    extends State<StandaloneAntiplateletTreeScreen> {
  bool _eligibleForRevasc = false;
  int? _nihssTierScore = 2; // 2 (<=3), 4 (4-5), 8 (>5), null (TIA / unset)
  LkwWindowCategory? _window = LkwWindowCategory.under4_5h;
  CaseDecisionState _decisionState = const CaseDecisionState();

  @override
  Widget build(BuildContext context) {
    final palette = ClinicalPalette.of(context);
    final theme = Theme.of(context);

    return Scaffold(
      appBar: AppBar(
        title: const Text(
          'Antiplatelet Decision Tree',
          style: TextStyle(fontWeight: FontWeight.w800),
        ),
      ),
      body: SafeArea(
        child: Center(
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
                            'Baseline NIHSS Band',
                            style: theme.textTheme.labelSmall?.copyWith(
                              color: palette.mutedText,
                              fontWeight: FontWeight.w700,
                            ),
                          ),
                          const SizedBox(height: 6),
                          Wrap(
                            spacing: 6,
                            runSpacing: 6,
                            children: [
                              ChoiceChip(
                                key: const Key('standalone_ap_nihss_le3'),
                                label: const Text('NIHSS 0–3'),
                                selected: _nihssTierScore == 2,
                                onSelected: (_) =>
                                    setState(() => _nihssTierScore = 2),
                              ),
                              ChoiceChip(
                                key: const Key('standalone_ap_nihss_4to5'),
                                label: const Text('NIHSS 4–5'),
                                selected: _nihssTierScore == 4,
                                onSelected: (_) =>
                                    setState(() => _nihssTierScore = 4),
                              ),
                              ChoiceChip(
                                key: const Key('standalone_ap_nihss_gt5'),
                                label: const Text('NIHSS > 5'),
                                selected: _nihssTierScore == 8,
                                onSelected: (_) =>
                                    setState(() => _nihssTierScore = 8),
                              ),
                              ChoiceChip(
                                key: const Key('standalone_ap_nihss_tia'),
                                label: const Text('TIA / No NIHSS'),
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
                            spacing: 6,
                            runSpacing: 6,
                            children: [
                              ChoiceChip(
                                key: const Key('standalone_ap_lkn_under24'),
                                label: const Text('LKN < 24 hr'),
                                selected:
                                    _window == LkwWindowCategory.under4_5h,
                                onSelected: (_) => setState(
                                  () => _window = LkwWindowCategory.under4_5h,
                                ),
                              ),
                              ChoiceChip(
                                key: const Key('standalone_ap_lkn_over24'),
                                label: const Text('LKN ≥ 24 hr'),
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
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }
}
