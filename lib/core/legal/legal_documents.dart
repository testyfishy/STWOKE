import 'dart:ui' show DisplayFeature, DisplayFeatureState, DisplayFeatureType;

import 'package:flutter/services.dart';
import 'package:material_ui/material_ui.dart';

import '../../app/theme/app_theme.dart';

/// Current mandatory Terms of Service & Clinical Disclaimer version.
///
/// Incrementing this constant requires clinicians to review and affirmatively
/// re-accept the updated Terms before entering the clinical workspace.
const String kCurrentTosVersion = '1.0';

/// Effective date matching repository `TERMS_OF_SERVICE.md` and `PRIVACY_POLICY.md`.
const String kLegalEffectiveDate = 'December 18, 2026';

/// Public repository URLs for copy/sharing alongside the 100% offline copies.
const String kTermsOfServiceUrl =
    'https://github.com/testyfishy/STWOKE/blob/main/TERMS_OF_SERVICE.md';
const String kPrivacyPolicyUrl =
    'https://github.com/testyfishy/STWOKE/blob/main/PRIVACY_POLICY.md';

enum LegalDocumentType {
  termsOfService,
  privacyPolicy,
}

@immutable
class LegalSection {
  const LegalSection({
    required this.heading,
    this.paragraphs = const [],
    this.bullets = const [],
    this.isEmergencyCallout = false,
  });

  final String heading;
  final List<String> paragraphs;
  final List<String> bullets;
  final bool isEmergencyCallout;
}

@immutable
class LegalDocumentData {
  const LegalDocumentData({
    required this.type,
    required this.title,
    required this.subtitle,
    required this.url,
    required this.urlLabel,
    required this.preamble,
    required this.sections,
  });

  final LegalDocumentType type;
  final String title;
  final String subtitle;
  final String url;
  final String urlLabel;
  final String preamble;
  final List<LegalSection> sections;
}

/// Complete offline Terms of Service & Clinical Disclaimer matching `TERMS_OF_SERVICE.md`.
const LegalDocumentData kTermsOfServiceDocument = LegalDocumentData(
  type: LegalDocumentType.termsOfService,
  title: 'Terms of Service & Clinical Disclaimer',
  subtitle: 'Version $kCurrentTosVersion · Effective $kLegalEffectiveDate · Offline Copy',
  url: kTermsOfServiceUrl,
  urlLabel: 'Terms of Service URL',
  preamble:
      'By downloading, installing, accessing, or using STWOKE ("the App"), you '
      'agree to these Terms of Service & Clinical Disclaimer ("Terms"). If you '
      'do not agree to these Terms, or if you are not a qualified healthcare '
      'professional or supervised clinical trainee, do not use this App.',
  sections: [
    LegalSection(
      heading: '1. Strictly for Healthcare Professionals Only — Not for Patients',
      isEmergencyCallout: true,
      bullets: [
        'Authorized Users Only: STWOKE is designed exclusively for licensed '
            'physicians, neurology trainees, advanced practice providers, '
            'registered nurses, emergency medical clinicians, and other '
            'qualified acute stroke healthcare professionals ("HCPs").',
        'Not for Patients or the General Public: STWOKE is NOT intended for '
            'patients, family members, caregivers, or consumers for '
            'self-assessment, self-triage, diagnosis, or treatment decisions.',
        'Medical Emergency Notice: If you are not a healthcare professional, '
            'or if you or someone else may be experiencing symptoms of a stroke '
            'or any medical emergency, STOP using this App immediately, call '
            '911 (or your local emergency services), and seek immediate advice '
            'and care from a qualified physician.',
      ],
    ),
    LegalSection(
      heading: '2. Reference Tool Only — Does Not Replace Clinical Judgment',
      bullets: [
        'No Substitute for Clinical Acumen: STWOKE is an offline AHA/ASA & '
            'ACC/AHA stroke guideline reference and NIHSS educational companion '
            'for healthcare professionals and trainees — not a medical device, '
            'clinical service, diagnostic tool, or drug dosing calculator. '
            'It NEVER replaces your independent clinical judgment, clinical '
            'acumen, bedside physical examination, neuroimaging review, '
            'specialist consultation, or local hospital/institutional stroke '
            'protocols, which always supersede.',
        'Verify Every Clinical Decision: You are solely responsible for '
            'independently verifying all clinical criteria, drug doses, '
            'contraindications, imaging findings, laboratory thresholds, and '
            'time windows against primary clinical guidelines, current FDA '
            'prescribing information, and your institution\'s approved policies '
            'before making any clinical decision or administering any therapy.',
      ],
    ),
    LegalSection(
      heading: '3. Regulatory Status — Educational Guideline Reference Only',
      bullets: [
        'Not a Medical Device: STWOKE is NOT a medical device (Software as a '
            'Medical Device / SaMD), clinical service, diagnostic tool, or '
            'drug dosing calculator, and has NOT been cleared, authorized, or '
            'approved by the U.S. Food and Drug Administration (FDA), EMA, or '
            'any other regulatory authority. STWOKE does not diagnose, treat, '
            'cure, mitigate, or prevent any disease or medical condition.',
        'Educational Reference Scope (No Regulatory Classification Claim): '
            'STWOKE is intended solely as an offline, citation-linked '
            'educational clinical guideline reference for qualified healthcare '
            'professionals. It does not acquire, process, or analyze medical '
            'images or physiological signals, and it surfaces inline source '
            'citations (guideline sections, COR/LOE grades, DOIs, and FDA label '
            'divergence notes) so clinicians always independently review '
            'primary sources. The developer makes no formal FDA regulatory '
            'classification claim.',
      ],
    ),
    LegalSection(
      heading: '4. Formal NIHSS & PedNIHSS Certification Required',
      bullets: [
        'Certification Requirement: Formal clinical training and certification '
            'are required to accurately administer, interpret, and score the '
            'NIH Stroke Scale (NIHSS) and Pediatric NIH Stroke Scale (PedNIHSS) '
            'in patient care.',
        'Scoring Aid Only: STWOKE provides a bedside reference checklist, '
            'serial score delta display, and stimulus reference tools for '
            'already-trained clinicians. Using STWOKE does NOT train, test, '
            'qualify, or certify you to administer the NIHSS or PedNIHSS.',
      ],
    ),
    LegalSection(
      heading: '5. Governing Clinical Sources & Currency of Information',
      bullets: [
        '2026 AHA/ASA Acute Ischemic Stroke Guideline: Prabhakaran S, et al. '
            'Stroke. 2026;57:e316–e436. DOI: 10.1161/STR.0000000000000513.',
        'Tenecteplase FDA Prescribing Information: TNKase (tenecteplase) for '
            'Injection, Genentech, Inc., Full Prescribing Information, Revised '
            '02/2025 (Ref ID 5540622) — acute ischemic stroke indication and '
            'weight-tiered dosing (0.25 mg/kg IV bolus, max 25 mg). The '
            'superseded 02/2018 AMI-only label is excluded.',
        '2026 ACC/AHA/Multisociety Dyslipidemia Guideline: Circulation / JACC '
            '(March 2026). DOI: 10.1161/CIR.0000000000001423 / '
            '10.1016/j.jacc.2025.11.016.',
        '2025 AHA/ACC High Blood Pressure Guideline: Circulation. '
            '2025;152(11):e114–e218. DOI: 10.1161/CIR.0000000000001356.',
        '2024 AHA/ASA Primary Prevention of Stroke Guideline: Bushnell C, '
            'et al. Stroke. 2024;55:e344–e424. '
            'DOI: 10.1161/STR.0000000000000475.',
        '2022 AHA/ASA Spontaneous ICH Guideline: Greenberg SM, et al. '
            'Stroke. 2022;53:e282–e361. DOI: 10.1161/STR.0000000000000407.',
        '2021 AHA/ASA Secondary Prevention of Stroke and TIA Guideline: '
            'Kleindorfer DO, et al. Stroke. 2021;52:e364–e467. '
            'DOI: 10.1161/STR.0000000000000375.',
        'NIH Stroke Scale & Pediatric NIHSS: NINDS / NIH Know Stroke Campaign '
            '(Updated March 2025; English scale text, reading sentences, and '
            'dysarthria word list are U.S. Federal Government public-domain '
            'works) and PedNIHSS (Ichord RN, et al. / TIPS).',
      ],
      paragraphs: [
        'Medical knowledge, clinical guidelines, and drug labels evolve '
            'continuously. The developer makes no guarantee that STWOKE is free '
            'of typographical, programming, or clinical-logic errors, or that '
            'it reflects subsequent guideline errata, label revisions, or local '
            'regulatory variations outside the United States.',
      ],
    ),
    LegalSection(
      heading: '6. Strict Zero-PHI User Obligation',
      bullets: [
        'No Protected Health Information (PHI): You agree NEVER to enter '
            'patient names, medical record numbers (MRNs), dates of birth, '
            'addresses, phone numbers, images of patients, or any other '
            'individually identifiable health information (PHI or personal data '
            'under HIPAA, GDPR, or equivalent laws) into STWOKE.',
        'Not an EHR / Not a Business Associate: STWOKE is an offline local '
            'reference utility, not an Electronic Health Record (EHR). The '
            'independent developer (testyfishy) does not receive, process, or '
            'store patient data and is not a HIPAA Business Associate. You are '
            'solely responsible for device security and institutional compliance.',
      ],
    ),
    LegalSection(
      heading: '7. No Physician-Patient Relationship & No Medical Advice',
      paragraphs: [
        'Nothing in STWOKE creates a physician-patient relationship, '
            'clinician-patient relationship, or any professional duty between '
            'you (or any patient) and the developer (testyfishy) or any '
            'contributor. STWOKE does not provide medical advice, legal advice, '
            'or regulatory advice.',
      ],
    ),
    LegalSection(
      heading: '8. Intellectual Property, Non-Affiliation & Open-Source License (GNU GPLv3)',
      bullets: [
        'No Affiliation or Endorsement: STWOKE is an independent open-source '
            'educational project and is NOT affiliated with, sponsored by, '
            'verified by, or endorsed by the American Heart Association (AHA), '
            'American Stroke Association (ASA), American College of Cardiology '
            '(ACC), National Institutes of Health (NIH/NINDS), U.S. Food and '
            'Drug Administration (FDA), Genentech, Inc., or any hospital, '
            'health system, or university.',
        'Source Code License: STWOKE\'s source code is copyright testyfishy '
            'and licensed under the GNU General Public License v3.0 (GNU GPLv3) '
            'at https://github.com/testyfishy/STWOKE.',
        'Binary & TestFlight Distribution: Official signed Android APKs '
            '(via GitHub Releases) and iOS TestFlight / store builds are '
            'published by the sole copyright owner (testyfishy) alongside '
            'GNU GPLv3 source availability.',
        'Third-Party Materials & Bedside Illustrations: Referenced clinical '
            'guidelines and trademarks (AHA/ASA, ACC, TNKase®/Genentech, '
            'NIH/NINDS) remain the property of their respective owners. STWOKE '
            '(software and custom illustrations) was built with AI assistance. '
            'Built-in scene and object-naming plates are original, non-validated '
            'line art created for STWOKE; English NIHSS scale text, reading '
            'sentences, and dysarthria words are U.S. Government public-domain '
            'NINDS materials. Translated NIHSS references remain subject to '
            'their respective authors\' and publishers\' terms, and clinicians '
            'may optionally import their own institutionally licensed bedside '
            'stimulus images locally.',
      ],
    ),
    LegalSection(
      heading: '9. Disclaimer of Warranties ("AS-IS")',
      paragraphs: [
        'TO THE MAXIMUM EXTENT PERMITTED BY APPLICABLE LAW, STWOKE IS PROVIDED '
            '"AS IS" AND "AS AVAILABLE," WITH ALL FAULTS AND WITHOUT WARRANTY '
            'OF ANY KIND. THE DEVELOPER (testyfishy) AND CONTRIBUTORS EXPRESSLY '
            'DISCLAIM ALL WARRANTIES, EXPRESS, IMPLIED, OR STATUTORY, INCLUDING '
            'MERCHANTABILITY, FITNESS FOR A PARTICULAR PURPOSE, CLINICAL '
            'ACCURACY, COMPLETENESS, RELIABILITY, NON-INFRINGEMENT, OR '
            'UNINTERRUPTED OPERATION. YOU ASSUME ALL RISK ASSOCIATED WITH YOUR '
            'USE OF THE APP.',
      ],
    ),
    LegalSection(
      heading: '10. Limitation of Liability & Indemnification',
      bullets: [
        'Limitation of Liability: TO THE MAXIMUM EXTENT PERMITTED BY '
            'APPLICABLE LAW, IN NO EVENT SHALL THE DEVELOPER (testyfishy) OR '
            'ANY CONTRIBUTOR BE LIABLE FOR ANY DIRECT, INDIRECT, INCIDENTAL, '
            'SPECIAL, CONSEQUENTIAL, EXEMPLARY, OR PUNITIVE DAMAGES — INCLUDING '
            'PERSONAL INJURY, WRONGFUL DEATH, CLINICAL ERROR, LOSS OF DATA, OR '
            'PROFESSIONAL MALPRACTICE CLAIMS — ARISING OUT OF OR RELATED TO '
            'YOUR USE OF OR INABILITY TO USE STWOKE.',
        'Indemnification: To the extent permitted by law, you agree to '
            'indemnify and hold harmless the developer (testyfishy) from any '
            'claims, liabilities, damages, losses, or expenses arising from '
            'your clinical care decisions, violation of these Terms (including '
            'entering PHI), or misuse of the App.',
      ],
    ),
    LegalSection(
      heading: '11. Changes, Severability & Safety Reporting',
      bullets: [
        'Updates & Severability: These Terms may be updated when STWOKE or '
            'underlying guidelines change. If any provision is unenforceable, '
            'remaining provisions stay in full force. Use of STWOKE is also '
            'governed by the Privacy Policy.',
        'Private Clinical-Safety / Privacy Reporting: '
            'https://github.com/testyfishy/STWOKE/security/advisories/new or '
            'testyfishy@outlook.com',
      ],
    ),
  ],
);

/// Complete offline Privacy Policy matching `PRIVACY_POLICY.md`.
const LegalDocumentData kPrivacyPolicyDocument = LegalDocumentData(
  type: LegalDocumentType.privacyPolicy,
  title: 'Privacy Policy',
  subtitle: 'Data Not Collected · Effective $kLegalEffectiveDate · Offline Copy',
  url: kPrivacyPolicyUrl,
  urlLabel: 'Privacy Policy URL',
  preamble:
      'STWOKE collects zero data, transmits zero data, and shares zero data. '
      'Everything you enter remains 100% offline in local device storage.',
  sections: [
    LegalSection(
      heading: '1. Plain-English Summary — Data Not Collected',
      bullets: [
        'Zero Data Collected: We do not collect, transmit, store on external '
            'servers, sell, or share any personal information, health '
            'information, device identifiers, location data, usage analytics, '
            'or crash reports.',
        '100% Offline Local Storage: Everything stays strictly on your device. '
            'Release builds of STWOKE do not request network or internet '
            'permissions.',
        'Zero PHI by Design: Offline AHA/ASA & ACC/AHA stroke guideline '
            'reference and NIHSS educational companion for healthcare '
            'professionals and trainees — not a medical device, clinical '
            'service, diagnostic tool, or drug dosing calculator. There are no '
            'fields for patient names, MRNs, dates of birth, or other Protected '
            'Health Information (PHI).',
      ],
    ),
    LegalSection(
      heading: '2. Information We Collect: None',
      paragraphs: [
        'STWOKE does not create user accounts, does not require login or '
            'registration, and does not connect to any remote server or cloud '
            'backend. STWOKE collects NO contact information, identifiable '
            'health records, PHI, location/camera/microphone/contacts, '
            'analytics/telemetry/advertising IDs/cookies/crash logs, or inputs '
            'sent to third-party AI or cloud services, and never browses your '
            'photo library.',
      ],
    ),
    LegalSection(
      heading: '3. Data Stored Locally on Your Device',
      bullets: [
        'App Preferences (SharedPreferences / iOS UserDefaults): Your HCP & '
            'Terms attestation version, display & accessibility settings '
            '(theme, high-contrast, color-vision palette, text size, 24-hour '
            'clock, pediatric toggle), and local privacy timer settings.',
        'De-Identified Local Case Packages (Local SQLite stwoke_local_v1.db): '
            'Sequential local case numbers (e.g., Case #1, #2 — no patient '
            'identifiers) and de-identified stroke workflow metrics and serial '
            'NIHSS / PedNIHSS numerical scores.',
        'Optional User-Imported NIHSS Stimulus Images (custom_nihss_plates/): '
            'If you optionally import your own licensed bedside stimulus images '
            '(e.g., action scene or naming sheet) via the operating system\'s '
            'standard file/photo picker (file_picker), STWOKE copies ONLY the '
            'specific image file(s) you select into app-private local sandbox '
            'storage and records the local path in app preferences. STWOKE '
            'never browses your photo library, never transmits imported images '
            'off-device, and lets you delete or reset them anytime in Settings '
            '& About.',
        'Developer Access: Because STWOKE has no servers, no backend, and no '
            'telemetry, the developer (testyfishy) has ZERO access to any data '
            'stored on your device.',
      ],
    ),
    LegalSection(
      heading: '4. Zero-PHI Protections & Local Data Controls',
      bullets: [
        'No PHI Fields: Never enter patient-identifying information anywhere '
            'in the App.',
        'Auto-Scrub Exact Timestamps: Automatically converts exact clock '
            'times into relative elapsed minutes and categorical windows '
            '(default 24h; configurable 12h, 24h, 48h, 72h, or manual).',
        'Auto-Purge Archived Cases: Optionally auto-deletes archived local '
            'cases after 7, 14, or 30 days.',
        'Instant Local Erasure: Permanently erase all local cases anytime via '
            'Settings & About → Erase All Local Cases Now, or by uninstalling '
            'STWOKE.',
      ],
    ),
    LegalSection(
      heading: '5. Device Permissions, Optional External Links & Third-Party SDKs',
      bullets: [
        'Zero Unnecessary Permissions: Release builds request NO internet, '
            'camera, microphone, location, contacts, Bluetooth, HealthKit, or '
            'sensor permissions. Optional custom NIHSS plate import uses the '
            'operating system\'s standard single-file picker without requesting '
            'broad photo-library access.',
        'Optional External Reference Links: STWOKE itself makes zero network '
            'requests. If you explicitly tap an external reference or support '
            'link (such as "Open Official NINDS NIHSS PDF" to ninds.nih.gov or '
            'repository/issue links to github.com), STWOKE hands that public '
            'URL to your device\'s system web browser, where your browser\'s '
            'network connection and the external site\'s privacy policy apply.',
        'Zero Third-Party Tracking SDKs: No advertising networks, analytics '
            'libraries, telemetry SDKs, social media SDKs, or cloud sync.',
        'Operating System Backups: Manage device-level encryption and backups '
            'per your institution\'s policies, and never enter PHI.',
      ],
    ),
    LegalSection(
      heading: '6. Intended Audience & Children\'s Privacy',
      paragraphs: [
        'STWOKE is intended strictly for qualified healthcare professionals '
            'and clinical trainees (18+ / licensed or supervised clinical '
            'personnel). It is not directed to patients or children under 13, '
            'and we knowingly collect no personal data from anyone of any age.',
      ],
    ),
    LegalSection(
      heading: '7. Data Retention, Deletion & Contact',
      bullets: [
        'Retention & Deletion: Local data remains only on your device until '
            'scrubbed, auto-purged, manually deleted in Settings & About, or '
            'removed by uninstalling the App.',
        'Policy Updates: Any updates appear in the repository and in-app with '
            'a new Effective Date before taking effect.',
        'Maintainer Contact Email: testyfishy@outlook.com',
        'Private Security / Privacy Advisories: '
            'https://github.com/testyfishy/STWOKE/security/advisories/new',
        'Public Issues (No PHI): https://github.com/testyfishy/STWOKE/issues',
      ],
    ),
  ],
);

/// Reusable, 100% offline, 1.3x-text-scale-safe modal viewer for STWOKE legal documents.
class LegalDocumentSheet extends StatefulWidget {
  const LegalDocumentSheet({
    super.key,
    required this.document,
    this.isDialogPresentation = false,
  });

  final LegalDocumentData document;
  final bool isDialogPresentation;

  static Future<void> showTerms(BuildContext context) {
    return _show(context, kTermsOfServiceDocument);
  }

  static Future<void> showPrivacy(BuildContext context) {
    return _show(context, kPrivacyPolicyDocument);
  }

  static Future<void> _show(
    BuildContext context,
    LegalDocumentData document,
  ) {
    final size = MediaQuery.sizeOf(context);
    final features = MediaQuery.displayFeaturesOf(context);

    Rect? verticalHinge;
    for (final DisplayFeature f in features) {
      final isFoldOrHinge = f.type == DisplayFeatureType.hinge ||
          f.type == DisplayFeatureType.fold;
      if (!isFoldOrHinge) continue;
      final b = f.bounds;
      final spansVertically =
          b.height >= size.height * 0.80 && b.left > 0 && b.right < size.width;
      if (spansVertically &&
          (f.type == DisplayFeatureType.hinge ||
              f.state == DisplayFeatureState.postureHalfOpened ||
              f.state == DisplayFeatureState.postureFlat)) {
        verticalHinge = b;
        break;
      }
    }

    if (size.width >= 640.0 || verticalHinge != null) {
      return showDialog<void>(
        context: context,
        builder: (ctx) {
          final rightPaneWidth = verticalHinge != null
              ? (size.width - verticalHinge.right - 24).clamp(300.0, 680.0)
              : 680.0;
          final dialogContent = ConstrainedBox(
            constraints: BoxConstraints(
              maxWidth: rightPaneWidth,
              maxHeight: size.height * 0.88,
            ),
            child: ClipRRect(
              borderRadius: BorderRadius.circular(18),
              child: Material(
                color: Theme.of(ctx).colorScheme.surface,
                child: LegalDocumentSheet(
                  document: document,
                  isDialogPresentation: true,
                ),
              ),
            ),
          );

          if (verticalHinge != null) {
            return SafeArea(
              child: Align(
                alignment: Alignment.centerRight,
                child: Padding(
                  padding: const EdgeInsets.only(right: 12, top: 12, bottom: 12),
                  child: dialogContent,
                ),
              ),
            );
          }

          return Dialog(
            insetPadding:
                const EdgeInsets.symmetric(horizontal: 24, vertical: 24),
            clipBehavior: Clip.antiAlias,
            shape: RoundedRectangleBorder(
              borderRadius: BorderRadius.circular(18),
            ),
            child: ConstrainedBox(
              constraints: BoxConstraints(
                maxWidth: 680,
                maxHeight: size.height * 0.88,
              ),
              child: LegalDocumentSheet(
                document: document,
                isDialogPresentation: true,
              ),
            ),
          );
        },
      );
    }

    return showModalBottomSheet<void>(
      context: context,
      isScrollControlled: true,
      useSafeArea: true,
      builder: (ctx) => LegalDocumentSheet(document: document),
    );
  }

  @override
  State<LegalDocumentSheet> createState() => _LegalDocumentSheetState();
}

class _LegalDocumentSheetState extends State<LegalDocumentSheet> {
  bool _copiedUrl = false;

  Future<void> _copyGitHubUrl() async {
    await Clipboard.setData(ClipboardData(text: widget.document.url));
    if (!mounted) return;
    setState(() => _copiedUrl = true);
    ScaffoldMessenger.maybeOf(context)?.showSnackBar(
      SnackBar(
        content: Text('Copied ${widget.document.urlLabel} to clipboard'),
        duration: const Duration(seconds: 2),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final palette = ClinicalPalette.of(context);
    final doc = widget.document;
    final isTerms = doc.type == LegalDocumentType.termsOfService;
    final headerAccent = isTerms ? palette.caution : palette.clear;

    final body = Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        // Drag handle (compact bottom sheet only)
        if (!widget.isDialogPresentation)
          Center(
            child: Container(
              margin: const EdgeInsets.only(top: 10, bottom: 6),
              width: 40,
              height: 4,
              decoration: BoxDecoration(
                color: palette.mutedText.withValues(alpha: 0.45),
                borderRadius: BorderRadius.circular(2),
              ),
            ),
          )
        else
          const SizedBox(height: 10),
          // Header
          Padding(
            padding: const EdgeInsets.fromLTRB(16, 4, 8, 10),
            child: Row(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Container(
                  padding: const EdgeInsets.all(8),
                  decoration: BoxDecoration(
                    color: headerAccent.withValues(alpha: 0.14),
                    borderRadius: BorderRadius.circular(10),
                    border: Border.all(
                      color: headerAccent,
                      width: palette.borderWidth,
                    ),
                  ),
                  child: Icon(
                    isTerms
                        ? Icons.gavel_outlined
                        : Icons.privacy_tip_outlined,
                    size: 20,
                    color: headerAccent,
                  ),
                ),
                const SizedBox(width: 12),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        doc.title,
                        style: theme.textTheme.titleMedium?.copyWith(
                          fontWeight: FontWeight.w800,
                          color: palette.onSurface,
                        ),
                      ),
                      const SizedBox(height: 2),
                      Text(
                        doc.subtitle,
                        style: theme.textTheme.bodySmall?.copyWith(
                          color: palette.mutedText,
                          fontWeight: FontWeight.w600,
                        ),
                      ),
                    ],
                  ),
                ),
                IconButton(
                  tooltip: 'Close legal document',
                  onPressed: () => Navigator.of(context).pop(),
                  icon: Icon(Icons.close, color: palette.onSurface),
                ),
              ],
            ),
          ),
          const Divider(height: 1),
          // Scrollable offline document body
          Expanded(
            child: ListView(
              padding: const EdgeInsets.fromLTRB(16, 14, 16, 20),
              children: [
                Container(
                  padding: const EdgeInsets.all(14),
                  decoration: BoxDecoration(
                    color: isTerms
                        ? palette.cautionSurface
                        : palette.clearSurface,
                    borderRadius: BorderRadius.circular(12),
                    border: Border.all(
                      color: headerAccent,
                      width: palette.borderWidth,
                    ),
                  ),
                  child: Text(
                    doc.preamble,
                    style: theme.textTheme.bodyMedium?.copyWith(
                      height: 1.45,
                      fontWeight: FontWeight.w600,
                      color: palette.onSurface,
                    ),
                  ),
                ),
                const SizedBox(height: 14),
                for (final section in doc.sections) ...[
                  _LegalSectionCard(section: section),
                  const SizedBox(height: 12),
                ],
                // Source URL reference block
                Container(
                  padding: const EdgeInsets.all(12),
                  decoration: BoxDecoration(
                    color: palette.cardSurface,
                    borderRadius: BorderRadius.circular(10),
                    border: Border.all(
                      color: palette.isHighContrast
                          ? palette.strongBorder
                          : palette.border,
                      width: palette.borderWidth,
                    ),
                  ),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        'Canonical Repository URL',
                        style: theme.textTheme.labelMedium?.copyWith(
                          fontWeight: FontWeight.w800,
                          color: palette.mutedText,
                        ),
                      ),
                      const SizedBox(height: 4),
                      Text(
                        doc.url,
                        style: theme.textTheme.bodySmall?.copyWith(
                          color: palette.accent,
                          fontWeight: FontWeight.w600,
                        ),
                      ),
                    ],
                  ),
                ),
              ],
            ),
          ),
          const Divider(height: 1),
          // Overflow-safe footer actions
          Padding(
            padding: const EdgeInsets.fromLTRB(16, 12, 16, 16),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              mainAxisSize: MainAxisSize.min,
              children: [
                if (_copiedUrl) ...[
                  Padding(
                    padding: const EdgeInsets.only(bottom: 8),
                    child: Row(
                      children: [
                        Icon(
                          Icons.check_circle_outline,
                          size: 16,
                          color: palette.clear,
                        ),
                        const SizedBox(width: 6),
                        Expanded(
                          child: Text(
                            'Copied GitHub URL to clipboard.',
                            style: theme.textTheme.bodySmall?.copyWith(
                              color: palette.clear,
                              fontWeight: FontWeight.w700,
                            ),
                          ),
                        ),
                      ],
                    ),
                  ),
                ],
                Wrap(
                  spacing: 10,
                  runSpacing: 10,
                  alignment: WrapAlignment.end,
                  children: [
                    OutlinedButton.icon(
                      onPressed: _copyGitHubUrl,
                      icon: const Icon(Icons.copy_outlined, size: 18),
                      label: const Text('Copy GitHub URL'),
                    ),
                    FilledButton(
                      onPressed: () => Navigator.of(context).pop(),
                      child: const Text('Close'),
                    ),
                  ],
                ),
              ],
            ),
          ),
        ],
      );

    if (widget.isDialogPresentation) {
      return body;
    }

    return FractionallySizedBox(
      heightFactor: 0.90,
      child: body,
    );
  }
}

class _LegalSectionCard extends StatelessWidget {
  const _LegalSectionCard({required this.section});

  final LegalSection section;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final palette = ClinicalPalette.of(context);
    final isEmergency = section.isEmergencyCallout;

    return Container(
      padding: const EdgeInsets.all(14),
      decoration: BoxDecoration(
        color: isEmergency ? palette.criticalSurface : palette.cardSurface,
        borderRadius: BorderRadius.circular(12),
        border: Border.all(
          color: isEmergency
              ? palette.critical
              : (palette.isHighContrast
                    ? palette.strongBorder
                    : palette.border),
          width: isEmergency
              ? (palette.isHighContrast ? 2.25 : 1.5)
              : palette.borderWidth,
        ),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              if (isEmergency) ...[
                Padding(
                  padding: const EdgeInsets.only(top: 2, right: 8),
                  child: Icon(
                    Icons.warning_amber_rounded,
                    size: 18,
                    color: palette.critical,
                  ),
                ),
              ],
              Expanded(
                child: Text(
                  section.heading,
                  style: theme.textTheme.titleSmall?.copyWith(
                    fontWeight: FontWeight.w800,
                    color: isEmergency ? palette.critical : palette.onSurface,
                  ),
                ),
              ),
            ],
          ),
          for (final bullet in section.bullets) ...[
            const SizedBox(height: 8),
            Row(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Padding(
                  padding: const EdgeInsets.only(top: 7),
                  child: Icon(
                    Icons.circle,
                    size: 5,
                    color: isEmergency ? palette.critical : palette.accent,
                  ),
                ),
                const SizedBox(width: 8),
                Expanded(
                  child: Text(
                    bullet,
                    style: theme.textTheme.bodySmall?.copyWith(
                      height: 1.45,
                      color: palette.onSurface,
                    ),
                  ),
                ),
              ],
            ),
          ],
          for (final paragraph in section.paragraphs) ...[
            const SizedBox(height: 8),
            Text(
              paragraph,
              style: theme.textTheme.bodySmall?.copyWith(
                height: 1.45,
                color: palette.onSurface,
              ),
            ),
          ],
        ],
      ),
    );
  }
}
