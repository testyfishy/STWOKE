import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';

import '../../app/theme/app_theme.dart';
import '../../core/layout/adaptive_layout.dart';
import '../../core/legal/legal_documents.dart';
import '../../core/widgets/stwoke_brain_mark.dart';
import '../../state/app_providers.dart';

class HcpGateScreen extends ConsumerStatefulWidget {
  const HcpGateScreen({super.key});

  @override
  ConsumerState<HcpGateScreen> createState() => _HcpGateScreenState();
}

class _HcpGateScreenState extends ConsumerState<HcpGateScreen> {
  bool _confirmHcpAndCertification = false;
  bool _confirmZeroPhi = false;
  bool _confirmTermsAndPrivacy = false;

  int get _checkedCount =>
      (_confirmHcpAndCertification ? 1 : 0) +
      (_confirmZeroPhi ? 1 : 0) +
      (_confirmTermsAndPrivacy ? 1 : 0);

  bool get _canProceed => _checkedCount == 3;

  Future<void> _acceptAndEnter() async {
    if (!mounted) return;
    await ref.read(privacySettingsProvider.notifier).acceptTermsAndAttestHcp();
  }

  Widget _buildDisclosuresColumn({
    required BuildContext context,
    required ThemeData theme,
    required ClinicalPalette palette,
  }) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        // Brand Header with STWOKE vector brain mark
        Row(
          crossAxisAlignment: CrossAxisAlignment.center,
          children: [
            const StwokeBrainMark(
              key: Key('hcp_gate_stwoke_logo'),
              size: 44,
            ),
            const SizedBox(width: 14),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    'STWOKE',
                    style: theme.textTheme.headlineSmall?.copyWith(
                      fontWeight: FontWeight.w900,
                      letterSpacing: 1.0,
                      color: palette.onSurface,
                    ),
                  ),
                  Text(
                    'Offline AHA/ASA Stroke Guideline Reference & NIHSS Companion',
                    style: theme.textTheme.bodyMedium?.copyWith(
                      color: palette.mutedText,
                    ),
                  ),
                ],
              ),
            ),
          ],
        ),
        const SizedBox(height: 12),
        Wrap(
          spacing: 8,
          runSpacing: 6,
          children: [
            _StatusPill(
              icon: Icons.gavel_outlined,
              label: 'Mandatory Terms & HCP Agreement (v$kCurrentTosVersion)',
              foreground: palette.caution,
              background: palette.cautionSurface,
              borderWidth: palette.borderWidth,
            ),
          ],
        ),

        const SizedBox(height: 16),

        // High-Contrast Emergency / Not-For-Patients Warning Banner
        Container(
          padding: const EdgeInsets.all(16),
          decoration: BoxDecoration(
            color: palette.criticalSurface,
            borderRadius: BorderRadius.circular(14),
            border: Border.all(
              color: palette.critical,
              width: palette.isHighContrast ? 2.5 : 1.75,
            ),
          ),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Row(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Padding(
                    padding: const EdgeInsets.only(top: 1),
                    child: Icon(
                      Icons.emergency_outlined,
                      color: palette.critical,
                      size: 22,
                    ),
                  ),
                  const SizedBox(width: 10),
                  Expanded(
                    child: Text(
                      'HEALTHCARE PROFESSIONALS ONLY',
                      style: theme.textTheme.titleSmall?.copyWith(
                        fontWeight: FontWeight.w900,
                        letterSpacing: 0.4,
                        color: palette.critical,
                      ),
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 8),
              Text(
                'Not for patients or the general public. If you suspect '
                'a stroke, STOP using this app, call 911 / emergency '
                'services, and seek a doctor\'s advice immediately.',
                style: theme.textTheme.bodyMedium?.copyWith(
                  height: 1.4,
                  fontWeight: FontWeight.w700,
                  color: palette.onSurface,
                ),
              ),
            ],
          ),
        ),

        const SizedBox(height: 16),

        // Concise, Scannable Key Terms Card
        Card(
          child: Padding(
            padding: const EdgeInsets.all(16),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Row(
                  crossAxisAlignment: CrossAxisAlignment.center,
                  children: [
                    Icon(
                      Icons.verified_user_outlined,
                      color: palette.accent,
                      size: 20,
                    ),
                    const SizedBox(width: 8),
                    Expanded(
                      child: Text(
                        'Key Terms & Clinical Disclosures',
                        style: theme.textTheme.titleMedium?.copyWith(
                          fontWeight: FontWeight.w800,
                          color: palette.onSurface,
                        ),
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 12),
                const _KeyTermItem(
                  lead: 'Does NOT Replace Clinical Acumen: ',
                  body:
                      'Intended solely as an independent educational, '
                      'citation-linked clinical guideline reference and NIHSS '
                      'companion — not a cleared or approved medical device, '
                      'clinical service, diagnostic tool, or drug dosing '
                      'calculator (no formal FDA regulatory classification '
                      'claim; not affiliated with or endorsed by AHA/ASA, ACC, '
                      'or NIH/NINDS). Independent clinical judgment and '
                      'institutional protocols always supersede.',
                ),
                const SizedBox(height: 10),
                const _KeyTermItem(
                  lead: 'Formal NIHSS / PedNIHSS Certification Required: ',
                  body:
                      'Formal training and certification are required '
                      'to administer and score the NIH Stroke Scale and '
                      'PedNIHSS. This app is a bedside aid and does NOT '
                      'certify you.',
                ),
                const SizedBox(height: 10),
                const _KeyTermItem(
                  lead: 'Cited Authoritative Sources: ',
                  body:
                      '2026 AHA/ASA AIS, 2026 ACC/AHA Dyslipidemia, 2025 '
                      'AHA/ACC High Blood Pressure, 2024 Primary Prevention, '
                      '2022 ICH, and 2021 Secondary Prevention Guidelines, '
                      'Feb 2025 TNKase FDA USPI, and March 2025 NINDS NIHSS / '
                      'PedNIHSS.',
                ),
                const SizedBox(height: 10),
                const _KeyTermItem(
                  lead: 'Zero-PHI · 100% Offline · GNU GPLv3 AS-IS: ',
                  body:
                      'Zero data collected or transmitted; local-only '
                      'storage on this device. Provided AS-IS under GNU '
                      'GPLv3 without warranty and with limitation of '
                      'liability; no physician-patient relationship.',
                ),
              ],
            ),
          ),
        ),

        const SizedBox(height: 14),

        // Two Prominent Offline Legal Document Buttons
        LayoutBuilder(
          builder: (context, constraints) {
            final textScale = MediaQuery.textScalerOf(context).scale(1.0);
            final sideBySide =
                constraints.maxWidth >= 430 && textScale <= 1.1;

            final termsButton = OutlinedButton.icon(
              onPressed: () => LegalDocumentSheet.showTerms(context),
              style: OutlinedButton.styleFrom(
                foregroundColor: palette.onSurface,
                side: BorderSide(
                  color: palette.isHighContrast
                      ? palette.strongBorder
                      : palette.accent,
                  width: palette.borderWidth,
                ),
                padding: const EdgeInsets.symmetric(
                  horizontal: 14,
                  vertical: 12,
                ),
                minimumSize: const Size.fromHeight(46),
              ),
              icon: Icon(
                Icons.description_outlined,
                size: 18,
                color: palette.accent,
              ),
              label: const Text(
                'Read Terms of Service',
                style: TextStyle(fontWeight: FontWeight.w700),
              ),
            );

            final privacyButton = OutlinedButton.icon(
              onPressed: () => LegalDocumentSheet.showPrivacy(context),
              style: OutlinedButton.styleFrom(
                foregroundColor: palette.onSurface,
                side: BorderSide(
                  color: palette.isHighContrast
                      ? palette.strongBorder
                      : palette.clear,
                  width: palette.borderWidth,
                ),
                padding: const EdgeInsets.symmetric(
                  horizontal: 14,
                  vertical: 12,
                ),
                minimumSize: const Size.fromHeight(46),
              ),
              icon: Icon(
                Icons.privacy_tip_outlined,
                size: 18,
                color: palette.clear,
              ),
              label: const Text(
                'Read Privacy Policy',
                style: TextStyle(fontWeight: FontWeight.w700),
              ),
            );

            if (sideBySide) {
              return Row(
                children: [
                  Expanded(child: termsButton),
                  const SizedBox(width: 10),
                  Expanded(child: privacyButton),
                ],
              );
            }

            return Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                termsButton,
                const SizedBox(height: 10),
                privacyButton,
              ],
            );
          },
        ),
      ],
    );
  }

  Widget _buildCheckboxesCard({
    required ThemeData theme,
    required ClinicalPalette palette,
  }) {
    return Card(
      child: Padding(
        padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 6),
        child: Column(
          children: [
            CheckboxListTile(
              key: const Key('tos_checkbox_hcp_cert'),
              value: _confirmHcpAndCertification,
              onChanged: (v) =>
                  setState(() => _confirmHcpAndCertification = v ?? false),
              controlAffinity: ListTileControlAffinity.leading,
              contentPadding: const EdgeInsets.symmetric(
                horizontal: 4,
                vertical: 2,
              ),
              title: Text.rich(
                TextSpan(
                  style: theme.textTheme.bodyMedium?.copyWith(
                    height: 1.35,
                    color: palette.onSurface,
                  ),
                  children: const [
                    TextSpan(
                      text:
                          'I am a licensed healthcare professional / trainee, '
                          'understand STWOKE does NOT replace clinical acumen, '
                          'and know formal ',
                    ),
                    TextSpan(
                      text: 'NIHSS / PedNIHSS certification',
                      style: TextStyle(fontWeight: FontWeight.w800),
                    ),
                    TextSpan(
                      text: ' is required to administer the scale.',
                    ),
                  ],
                ),
              ),
            ),
            const Divider(height: 4),
            CheckboxListTile(
              key: const Key('tos_checkbox_zero_phi'),
              value: _confirmZeroPhi,
              onChanged: (v) => setState(() => _confirmZeroPhi = v ?? false),
              controlAffinity: ListTileControlAffinity.leading,
              contentPadding: const EdgeInsets.symmetric(
                horizontal: 4,
                vertical: 2,
              ),
              title: Text(
                'I will NOT enter patient-identifying information (PHI) '
                'and understand all data stays strictly offline on this device.',
                style: theme.textTheme.bodyMedium?.copyWith(
                  height: 1.35,
                  color: palette.onSurface,
                ),
              ),
            ),
            const Divider(height: 4),
            CheckboxListTile(
              key: const Key('tos_checkbox_terms_privacy'),
              value: _confirmTermsAndPrivacy,
              onChanged: (v) =>
                  setState(() => _confirmTermsAndPrivacy = v ?? false),
              controlAffinity: ListTileControlAffinity.leading,
              contentPadding: const EdgeInsets.symmetric(
                horizontal: 4,
                vertical: 2,
              ),
              title: Text.rich(
                TextSpan(
                  style: theme.textTheme.bodyMedium?.copyWith(
                    height: 1.35,
                    color: palette.onSurface,
                  ),
                  children: const [
                    TextSpan(text: 'I have read and agree to the '),
                    TextSpan(
                      text:
                          'Terms of Service & Clinical Disclaimer (v$kCurrentTosVersion)',
                      style: TextStyle(fontWeight: FontWeight.w800),
                    ),
                    TextSpan(text: ' and '),
                    TextSpan(
                      text: 'Privacy Policy',
                      style: TextStyle(fontWeight: FontWeight.w800),
                    ),
                    TextSpan(text: '.'),
                  ],
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildAgreementCta({
    required ThemeData theme,
    required ClinicalPalette palette,
  }) {
    return Column(
      mainAxisSize: MainAxisSize.min,
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        FilledButton.icon(
          key: const Key('tos_agree_enter_button'),
          onPressed: _canProceed ? _acceptAndEnter : null,
          style: FilledButton.styleFrom(
            padding: const EdgeInsets.symmetric(
              horizontal: 16,
              vertical: 16,
            ),
            textStyle: const TextStyle(
              fontSize: 16,
              fontWeight: FontWeight.w800,
            ),
          ),
          icon: const Icon(Icons.check_circle_outline),
          label: const Text('I Agree & Enter Clinical Workspace'),
        ),
        if (!_canProceed) ...[
          const SizedBox(height: 6),
          Text(
            '$_checkedCount/3 attestations confirmed · Check all 3 mandatory boxes to continue.',
            textAlign: TextAlign.center,
            style: theme.textTheme.bodySmall?.copyWith(
              color: palette.mutedText,
              fontWeight: FontWeight.w600,
            ),
          ),
        ],
      ],
    );
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final palette = ClinicalPalette.of(context);
    final metrics = AdaptiveLayoutMetrics.of(context);

    // Dual-Screen / Foldable (>= 640dp): Hinge-aware 2-pane onboarding
    if (metrics.isDualPane) {
      return Scaffold(
        body: SafeArea(
          child: DualPaneSplitView(
            key: const Key('hcp_gate_dual_pane_split'),
            leftFraction: 0.50,
            minLeftWidth: 300,
            maxLeftWidth: 520,
            left: SingleChildScrollView(
              padding: const EdgeInsets.fromLTRB(20, 20, 20, 28),
              child: _buildDisclosuresColumn(
                context: context,
                theme: theme,
                palette: palette,
              ),
            ),
            right: Center(
              child: SingleChildScrollView(
                padding: const EdgeInsets.fromLTRB(20, 20, 20, 28),
                child: ConstrainedBox(
                  constraints: const BoxConstraints(maxWidth: 480),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.stretch,
                    children: [
                      Text(
                        'Mandatory Clinician Attestation',
                        style: theme.textTheme.titleMedium?.copyWith(
                          fontWeight: FontWeight.w800,
                          color: palette.onSurface,
                        ),
                      ),
                      const SizedBox(height: 10),
                      _buildCheckboxesCard(theme: theme, palette: palette),
                      const SizedBox(height: 18),
                      _buildAgreementCta(theme: theme, palette: palette),
                    ],
                  ),
                ),
              ),
            ),
          ),
        ),
      );
    }

    // Compact (< 640dp): Centered single column with sticky CTA footer
    return Scaffold(
      body: SafeArea(
        child: CenteredReadingContainer(
          maxWidth: 560,
          child: SingleChildScrollView(
            padding: const EdgeInsets.fromLTRB(20, 20, 20, 28),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                _buildDisclosuresColumn(
                  context: context,
                  theme: theme,
                  palette: palette,
                ),
                const SizedBox(height: 16),
                _buildCheckboxesCard(theme: theme, palette: palette),
              ],
            ),
          ),
        ),
      ),
      bottomNavigationBar: DecoratedBox(
        decoration: BoxDecoration(
          color: palette.surface,
          border: Border(
            top: BorderSide(
              color: palette.isHighContrast
                  ? palette.strongBorder
                  : palette.border,
              width: palette.isHighContrast ? 1.5 : 0.8,
            ),
          ),
        ),
        child: SafeArea(
          top: false,
          child: CenteredReadingContainer(
            maxWidth: 560,
            child: Padding(
              padding: const EdgeInsets.fromLTRB(20, 12, 20, 12),
              child: _buildAgreementCta(theme: theme, palette: palette),
            ),
          ),
        ),
      ),
    );
  }
}

class _StatusPill extends StatelessWidget {
  const _StatusPill({
    required this.icon,
    required this.label,
    required this.foreground,
    required this.background,
    required this.borderWidth,
  });

  final IconData icon;
  final String label;
  final Color foreground;
  final Color background;
  final double borderWidth;

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 6),
      decoration: BoxDecoration(
        color: background,
        borderRadius: BorderRadius.circular(8),
        border: Border.all(color: foreground, width: borderWidth),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          Icon(icon, size: 15, color: foreground),
          const SizedBox(width: 6),
          Flexible(
            child: Text(
              label,
              style: TextStyle(
                fontSize: 12,
                fontWeight: FontWeight.w800,
                color: foreground,
              ),
            ),
          ),
        ],
      ),
    );
  }
}

class _KeyTermItem extends StatelessWidget {
  const _KeyTermItem({required this.lead, required this.body});

  final String lead;
  final String body;

  @override
  Widget build(BuildContext context) {
    final palette = ClinicalPalette.of(context);
    return Row(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Padding(
          padding: const EdgeInsets.only(top: 6),
          child: Icon(Icons.circle, size: 6, color: palette.accent),
        ),
        const SizedBox(width: 10),
        Expanded(
          child: Text.rich(
            TextSpan(
              style: Theme.of(context).textTheme.bodyMedium?.copyWith(
                    height: 1.4,
                    color: palette.onSurface,
                  ),
              children: [
                TextSpan(
                  text: lead,
                  style: const TextStyle(fontWeight: FontWeight.w800),
                ),
                TextSpan(text: body),
              ],
            ),
          ),
        ),
      ],
    );
  }
}
