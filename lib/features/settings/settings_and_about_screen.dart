import 'dart:io';

import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';

import '../../app/theme/app_theme.dart';
import '../../core/legal/legal_documents.dart';
import '../../core/media/local_plate_service.dart';
import '../../core/privacy/privacy_settings.dart';
import '../../domain/models/nihss_models.dart';
import '../../state/app_providers.dart';

/// Full Settings, Accessibility, Clinical Workflow, Zero-PHI Privacy,
/// and About / Guideline References screen.
class SettingsAndAboutScreen extends ConsumerWidget {
  const SettingsAndAboutScreen({super.key});

  static const _repoUrl = 'https://github.com/testyfishy/STWOKE';
  static const _ahaDoi = '10.1161/STR.0000000000000513';

  Future<void> _copyText(
    BuildContext context, {
    required String value,
    required String label,
  }) async {
    await Clipboard.setData(ClipboardData(text: value));
    if (!context.mounted) return;
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        content: Text('Copied $label to clipboard'),
        duration: const Duration(seconds: 2),
      ),
    );
  }

  Future<void> _openOfficialNindsUrl(
    BuildContext context,
    WidgetRef ref,
  ) async {
    final launched = await ref
        .read(localPlateServiceProvider)
        .openExternalUrl(kNihssOfficialNinds2025Url);
    if (launched || !context.mounted) return;
    await Clipboard.setData(
      const ClipboardData(text: kNihssOfficialNinds2025Url),
    );
    if (!context.mounted) return;
    ScaffoldMessenger.of(context).showSnackBar(
      const SnackBar(
        content: Text(
          'Could not open browser — copied official NINDS link to clipboard',
        ),
        duration: Duration(seconds: 2),
      ),
    );
  }

  Future<void> _uploadCustomPlate(
    BuildContext context,
    WidgetRef ref, {
    required String slotName,
    required String label,
  }) async {
    final savedPath = await ref
        .read(localPlateServiceProvider)
        .pickAndSavePlateImage(slotName);
    if (savedPath == null || savedPath.trim().isEmpty) return;

    final notifier = ref.read(privacySettingsProvider.notifier);
    if (slotName == kCustomScenePlateSlot) {
      await notifier.setCustomSceneImagePath(savedPath);
    } else if (slotName == kCustomNamingPlateSlot) {
      await notifier.setCustomNamingImagePath(savedPath);
    }
    if (!context.mounted) return;
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        content: Text('Saved local custom $label plate on this device.'),
        duration: const Duration(seconds: 2),
      ),
    );
  }

  Future<void> _resetCustomPlate(
    BuildContext context,
    WidgetRef ref, {
    required String slotName,
    required String label,
  }) async {
    final notifier = ref.read(privacySettingsProvider.notifier);
    if (slotName == kCustomScenePlateSlot) {
      await notifier.clearCustomSceneImage();
    } else if (slotName == kCustomNamingPlateSlot) {
      await notifier.clearCustomNamingImage();
    }
    if (!context.mounted) return;
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        content: Text('Reset $label plate to default placeholder.'),
        duration: const Duration(seconds: 2),
      ),
    );
  }

  Future<void> _confirmEraseAllCases(BuildContext context, WidgetRef ref) async {
    final palette = ClinicalPalette.of(context);
    final ok = await showDialog<bool>(
      context: context,
      builder: (ctx) => AlertDialog(
        title: const Text('Erase all local cases?'),
        content: const Text(
          'This permanently removes every local Case Package from this device. '
          'Because STWOKE is 100% offline with zero cloud backup, this cannot be undone.',
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(ctx, false),
            child: const Text('Cancel'),
          ),
          FilledButton(
            style: FilledButton.styleFrom(
              backgroundColor: palette.critical,
              foregroundColor: Theme.of(ctx).colorScheme.onError,
            ),
            onPressed: () => Navigator.pop(ctx, true),
            child: const Text('Erase All'),
          ),
        ],
      ),
    );
    if (ok == true) {
      await ref.read(casesProvider.notifier).wipeAllCases();
      if (!context.mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text('All local Case Packages erased.'),
          duration: Duration(seconds: 2),
        ),
      );
    }
  }

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final settings = ref.watch(privacySettingsProvider);
    final notifier = ref.read(privacySettingsProvider.notifier);
    final palette = ClinicalPalette.of(context);
    final theme = Theme.of(context);

    return Scaffold(
      appBar: AppBar(
        title: const Text(
          'Settings & About',
          style: TextStyle(fontWeight: FontWeight.w800),
        ),
      ),
      body: SafeArea(
        child: Center(
          child: ConstrainedBox(
            constraints: const BoxConstraints(maxWidth: 720),
            child: ListView(
              padding: const EdgeInsets.fromLTRB(16, 16, 16, 40),
              children: [
                // (a) Display & Accessibility
                _SectionHeader(
                  icon: Icons.accessibility_new_rounded,
                  title: 'Display & Accessibility',
                  subtitle:
                      'Adapt theme, contrast, color-vision palettes, and text scale for bedside legibility.',
                  color: palette.accent,
                ),
                const SizedBox(height: 10),
                Card(
                  child: Padding(
                    padding: const EdgeInsets.all(16),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          'Theme Mode',
                          style: theme.textTheme.titleSmall?.copyWith(
                            fontWeight: FontWeight.w700,
                          ),
                        ),
                        const SizedBox(height: 10),
                        SizedBox(
                          width: double.infinity,
                          child: SegmentedButton<ThemeMode>(
                            segments: const [
                              ButtonSegment<ThemeMode>(
                                value: ThemeMode.dark,
                                icon: Icon(Icons.dark_mode_outlined, size: 18),
                                label: Text('Dark'),
                              ),
                              ButtonSegment<ThemeMode>(
                                value: ThemeMode.light,
                                icon: Icon(Icons.light_mode_outlined, size: 18),
                                label: Text('Light'),
                              ),
                              ButtonSegment<ThemeMode>(
                                value: ThemeMode.system,
                                icon: Icon(Icons.brightness_auto_outlined, size: 18),
                                label: Text('System'),
                              ),
                            ],
                            selected: {settings.themeMode},
                            onSelectionChanged: (selection) =>
                                notifier.setThemeMode(selection.first),
                          ),
                        ),
                        const Divider(height: 28),
                        SwitchListTile(
                          contentPadding: EdgeInsets.zero,
                          title: const Text(
                            'High-Contrast Mode (WCAG AAA)',
                            style: TextStyle(fontWeight: FontWeight.w700),
                          ),
                          subtitle: const Text(
                            'Maximizes foreground contrast and thickens card & alert borders for bright wards or dim call rooms.',
                          ),
                          value: settings.highContrastMode,
                          onChanged: notifier.setHighContrastMode,
                        ),
                        const Divider(height: 28),
                        Text(
                          'Color-Blindness Palette',
                          style: theme.textTheme.titleSmall?.copyWith(
                            fontWeight: FontWeight.w700,
                          ),
                        ),
                        const SizedBox(height: 4),
                        Text(
                          settings.colorBlindMode.description,
                          style: theme.textTheme.bodySmall?.copyWith(
                            color: palette.mutedText,
                          ),
                        ),
                        const SizedBox(height: 10),
                        Wrap(
                          spacing: 8,
                          runSpacing: 8,
                          children: [
                            for (final mode in ColorBlindMode.values)
                              ChoiceChip(
                                label: Text(mode.label),
                                selected: settings.colorBlindMode == mode,
                                onSelected: (_) => notifier.setColorBlindMode(mode),
                              ),
                          ],
                        ),
                        const SizedBox(height: 14),
                        // Live colored + icon alert badge preview
                        Container(
                          width: double.infinity,
                          padding: const EdgeInsets.all(12),
                          decoration: BoxDecoration(
                            color: palette.surface,
                            borderRadius: BorderRadius.circular(12),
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
                                'Live Alert Badge Preview (Color + Icon + Border)',
                                style: theme.textTheme.labelMedium?.copyWith(
                                  fontWeight: FontWeight.w700,
                                  color: palette.mutedText,
                                ),
                              ),
                              const SizedBox(height: 10),
                              Wrap(
                                spacing: 8,
                                runSpacing: 8,
                                children: [
                                  _AlertPreviewBadge(
                                    icon: Icons.check_circle_outline,
                                    label: 'Clear / Eligible',
                                    foreground: palette.clear,
                                    background: palette.clearSurface,
                                    borderWidth: palette.borderWidth,
                                  ),
                                  _AlertPreviewBadge(
                                    icon: Icons.warning_amber_rounded,
                                    label: 'Caution / Relative',
                                    foreground: palette.caution,
                                    background: palette.cautionSurface,
                                    borderWidth: palette.borderWidth,
                                  ),
                                  _AlertPreviewBadge(
                                    icon: Icons.dangerous_outlined,
                                    label: 'Critical / Contraindicated',
                                    foreground: palette.critical,
                                    background: palette.criticalSurface,
                                    borderWidth: palette.borderWidth,
                                  ),
                                  _AlertPreviewBadge(
                                    icon: Icons.child_care,
                                    label: 'Pediatric Pathway',
                                    foreground: palette.pediatric,
                                    background: palette.pediatricSurface,
                                    borderWidth: palette.borderWidth,
                                  ),
                                  _AlertPreviewBadge(
                                    icon: Icons.monitor_heart_outlined,
                                    label: 'Primary Accent',
                                    foreground: palette.accent,
                                    background: palette.accentSurface,
                                    borderWidth: palette.borderWidth,
                                  ),
                                ],
                              ),
                            ],
                          ),
                        ),
                        const Divider(height: 28),
                        Text(
                          'Text Size',
                          style: theme.textTheme.titleSmall?.copyWith(
                            fontWeight: FontWeight.w700,
                          ),
                        ),
                        const SizedBox(height: 4),
                        Text(
                          'Adjust bedside typography independently of system font settings.',
                          style: theme.textTheme.bodySmall?.copyWith(
                            color: palette.mutedText,
                          ),
                        ),
                        const SizedBox(height: 10),
                        Wrap(
                          spacing: 8,
                          runSpacing: 8,
                          children: [
                            for (final scale in PrivacySettings.supportedTextScales)
                              ChoiceChip(
                                label: Text(_scaleLabel(scale)),
                                selected: settings.textScaleFactor == scale,
                                onSelected: (_) => notifier.setTextScaleFactor(scale),
                              ),
                          ],
                        ),
                        const SizedBox(height: 12),
                        // Live text-size preview
                        MediaQuery(
                          data: MediaQuery.of(context).copyWith(
                            textScaler: TextScaler.linear(settings.textScaleFactor),
                          ),
                          child: Container(
                            width: double.infinity,
                            padding: const EdgeInsets.all(12),
                            decoration: BoxDecoration(
                              color: palette.accentSurface,
                              borderRadius: BorderRadius.circular(12),
                              border: Border.all(
                                color: palette.accent,
                                width: palette.borderWidth,
                              ),
                            ),
                            child: Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                Row(
                                  children: [
                                    Icon(
                                      Icons.text_fields_rounded,
                                      size: 18,
                                      color: palette.accent,
                                    ),
                                    const SizedBox(width: 8),
                                    Expanded(
                                      child: Text(
                                        'Live Text Preview (${_scaleShort(settings.textScaleFactor)})',
                                        style: theme.textTheme.titleSmall?.copyWith(
                                          fontWeight: FontWeight.w800,
                                          color: palette.accent,
                                        ),
                                      ),
                                    ),
                                  ],
                                ),
                                const SizedBox(height: 6),
                                Text(
                                  'IVT Candidate · 0–4.5h Window',
                                  style: theme.textTheme.bodyMedium?.copyWith(
                                    fontWeight: FontWeight.w700,
                                  ),
                                ),
                                const SizedBox(height: 2),
                                Text(
                                  'Tenecteplase 0.25 mg/kg IV bolus (max 25 mg) over 5 seconds; BP < 185/110 mmHg pre-IVT.',
                                  style: theme.textTheme.bodySmall?.copyWith(
                                    color: palette.onSurface,
                                  ),
                                ),
                              ],
                            ),
                          ),
                        ),
                      ],
                    ),
                  ),
                ),

                const SizedBox(height: 24),

                // (b) Clinical Workflow
                _SectionHeader(
                  icon: Icons.medical_services_outlined,
                  title: 'Clinical Workflow',
                  subtitle: 'Tailor bedside pathways and hospital clock display to your practice.',
                  color: palette.accent,
                ),
                const SizedBox(height: 10),
                Card(
                  child: Padding(
                    padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
                    child: Column(
                      children: [
                        SwitchListTile(
                          contentPadding: EdgeInsets.zero,
                          secondary: Icon(
                            Icons.child_care,
                            color: settings.enablePediatricSection
                                ? palette.pediatric
                                : palette.mutedText,
                          ),
                          title: const Text(
                            'Enable Pediatric Stroke Section',
                            style: TextStyle(fontWeight: FontWeight.w700),
                          ),
                          subtitle: const Text(
                            'Show Pediatric Acute Stroke & PedNIHSS entry points. Turn off for adult-only clinical practice.',
                          ),
                          value: settings.enablePediatricSection,
                          onChanged: notifier.setEnablePediatricSection,
                        ),
                        const Divider(height: 12),
                        SwitchListTile(
                          contentPadding: EdgeInsets.zero,
                          secondary: Icon(
                            Icons.schedule_outlined,
                            color: palette.accent,
                          ),
                          title: const Text(
                            '24-Hour Hospital Clock',
                            style: TextStyle(fontWeight: FontWeight.w700),
                          ),
                          subtitle: const Text(
                            'Display & scroll timestamps in 24h format (e.g., 22:05 vs 10:05 PM).',
                          ),
                          value: settings.use24HourClock,
                          onChanged: notifier.setUse24HourClock,
                        ),
                        const Divider(height: 16),
                        _SwipeActionSelectorRow(
                          dropdownKey:
                              const Key('settings_swipe_right_dropdown'),
                          icon: Icons.swipe_right_outlined,
                          title: 'Case Card Swipe Right',
                          subtitle:
                              'Deliberate slide right gesture on Home Active Cases.',
                          value: settings.swipeRightAction,
                          onChanged: notifier.setSwipeRightAction,
                        ),
                        const Divider(height: 16),
                        _SwipeActionSelectorRow(
                          dropdownKey:
                              const Key('settings_swipe_left_dropdown'),
                          icon: Icons.swipe_left_outlined,
                          title: 'Case Card Swipe Left',
                          subtitle:
                              'Deliberate slide left gesture on Home Active Cases.',
                          value: settings.swipeLeftAction,
                          onChanged: notifier.setSwipeLeftAction,
                        ),
                        const SizedBox(height: 6),
                      ],
                    ),
                  ),
                ),

                const SizedBox(height: 24),

                // (b2) NIHSS Visual Plates (Scene & Naming)
                _SectionHeader(
                  icon: Icons.photo_library_outlined,
                  title: 'NIHSS Visual Plates (Scene & Naming)',
                  subtitle:
                      'Open the official NINDS March 2025 PDF or import your own local offline reference images.',
                  color: palette.accent,
                ),
                const SizedBox(height: 10),
                Card(
                  key: const Key('settings_nihss_visual_plates_card'),
                  child: Padding(
                    padding: const EdgeInsets.all(16),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Container(
                          width: double.infinity,
                          padding: const EdgeInsets.all(12),
                          decoration: BoxDecoration(
                            color: palette.surface,
                            borderRadius: BorderRadius.circular(10),
                            border: Border.all(
                              color: palette.isHighContrast
                                  ? palette.strongBorder
                                  : palette.border,
                              width: palette.borderWidth,
                            ),
                          ),
                          child: Text(
                            'Bundled Scene and Naming line art is original and not verified or validated (built with AI assistance) because official NIHSS visual plates carry third-party copyright and are not bundled.\n\n'
                            'You can (1) open the official March 2025 NINDS PDF booklet from ninds.nih.gov, or (2) upload your own locally authorized Scene and Naming images from Photos or Files to display privately offline on this device.',
                            style: theme.textTheme.bodySmall?.copyWith(
                              color: palette.onSurface,
                              height: 1.4,
                            ),
                          ),
                        ),
                        const SizedBox(height: 12),
                        SizedBox(
                          width: double.infinity,
                          child: OutlinedButton.icon(
                            key: const Key(
                              'settings_plates_open_official_ninds_button',
                            ),
                            onPressed: () => _openOfficialNindsUrl(context, ref),
                            style: OutlinedButton.styleFrom(
                              foregroundColor: palette.accent,
                              side: BorderSide(
                                color: palette.isHighContrast
                                    ? palette.strongBorder
                                    : palette.accent,
                                width: palette.borderWidth,
                              ),
                              minimumSize: const Size.fromHeight(44),
                            ),
                            icon: const Icon(Icons.open_in_new_rounded, size: 18),
                            label: const Text(
                              'Open Official NINDS NIHSS PDF',
                              style: TextStyle(fontWeight: FontWeight.w700),
                            ),
                          ),
                        ),
                        const Divider(height: 24),
                        _CustomPlateSlotRow(
                          title: 'Action Scene Plate (Item 9)',
                          defaultAssetPath: kNihssStwokeSceneAsset,
                          customImagePath: settings.customSceneImagePath,
                          uploadButtonKey: const Key(
                            'settings_upload_scene_plate_button',
                          ),
                          resetButtonKey: const Key(
                            'settings_reset_scene_plate_button',
                          ),
                          onUpload: () => _uploadCustomPlate(
                            context,
                            ref,
                            slotName: kCustomScenePlateSlot,
                            label: 'Scene',
                          ),
                          onReset: () => _resetCustomPlate(
                            context,
                            ref,
                            slotName: kCustomScenePlateSlot,
                            label: 'Scene',
                          ),
                        ),
                        const Divider(height: 20),
                        _CustomPlateSlotRow(
                          title: 'Object Naming Plate (Item 9)',
                          defaultAssetPath: kNihssStwokeNamingAsset,
                          customImagePath: settings.customNamingImagePath,
                          uploadButtonKey: const Key(
                            'settings_upload_naming_plate_button',
                          ),
                          resetButtonKey: const Key(
                            'settings_reset_naming_plate_button',
                          ),
                          onUpload: () => _uploadCustomPlate(
                            context,
                            ref,
                            slotName: kCustomNamingPlateSlot,
                            label: 'Naming',
                          ),
                          onReset: () => _resetCustomPlate(
                            context,
                            ref,
                            slotName: kCustomNamingPlateSlot,
                            label: 'Naming',
                          ),
                        ),
                      ],
                    ),
                  ),
                ),

                const SizedBox(height: 24),

                // (c) Zero-PHI Privacy & Data
                _SectionHeader(
                  icon: Icons.shield_outlined,
                  title: 'Zero-PHI Privacy & Data',
                  subtitle:
                      '100% local offline storage. Zero PHI fields, zero cloud sync, zero telemetry.',
                  color: palette.clear,
                ),
                const SizedBox(height: 10),
                Card(
                  child: Padding(
                    padding: const EdgeInsets.all(16),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Container(
                          width: double.infinity,
                          padding: const EdgeInsets.all(12),
                          decoration: BoxDecoration(
                            color: palette.clearSurface,
                            borderRadius: BorderRadius.circular(10),
                            border: Border.all(
                              color: palette.clear,
                              width: palette.borderWidth,
                            ),
                          ),
                          child: Row(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Icon(
                                Icons.verified_user_outlined,
                                color: palette.clear,
                                size: 20,
                              ),
                              const SizedBox(width: 10),
                              Expanded(
                                child: Text(
                                  'No patient names, MRNs, or dates of birth are ever collected. '
                                  'All Case Packages remain strictly on this device.',
                                  style: theme.textTheme.bodySmall?.copyWith(
                                    fontWeight: FontWeight.w600,
                                    color: palette.onSurface,
                                  ),
                                ),
                              ),
                            ],
                          ),
                        ),
                        const SizedBox(height: 16),
                        Text(
                          'Auto-Scrub Exact Timestamps (Zero-PHI Guard)',
                          style: theme.textTheme.titleSmall?.copyWith(
                            fontWeight: FontWeight.w700,
                          ),
                        ),
                        const SizedBox(height: 4),
                        Text(
                          'Automatically converts clock times into relative elapsed minutes and categorical windows.',
                          style: theme.textTheme.bodySmall?.copyWith(
                            color: palette.mutedText,
                          ),
                        ),
                        const SizedBox(height: 10),
                        Wrap(
                          spacing: 8,
                          runSpacing: 8,
                          children: [
                            for (final hrs in [12, 24, 48, 72, 0])
                              ChoiceChip(
                                label: Text(hrs == 0 ? 'Manual Only' : '${hrs}h'),
                                selected: settings.autoScrubHours == hrs,
                                onSelected: (_) => notifier.setAutoScrubHours(hrs),
                              ),
                          ],
                        ),
                        const Divider(height: 28),
                        Text(
                          'Auto-Purge Archived Cases',
                          style: theme.textTheme.titleSmall?.copyWith(
                            fontWeight: FontWeight.w700,
                          ),
                        ),
                        const SizedBox(height: 4),
                        Text(
                          'Automatically delete archived Case Packages after the chosen retention window.',
                          style: theme.textTheme.bodySmall?.copyWith(
                            color: palette.mutedText,
                          ),
                        ),
                        const SizedBox(height: 10),
                        Wrap(
                          spacing: 8,
                          runSpacing: 8,
                          children: [
                            for (final days in [0, 7, 14, 30])
                              ChoiceChip(
                                label: Text(days == 0 ? 'Never' : '${days}d'),
                                selected: settings.autoPurgeDays == days,
                                onSelected: (_) => notifier.setAutoPurgeDays(days),
                              ),
                          ],
                        ),
                        const SizedBox(height: 20),
                        OutlinedButton.icon(
                          style: OutlinedButton.styleFrom(
                            foregroundColor: palette.critical,
                            side: BorderSide(
                              color: palette.critical,
                              width: palette.isHighContrast ? 2.0 : 1.25,
                            ),
                            minimumSize: const Size.fromHeight(48),
                          ),
                          icon: const Icon(Icons.delete_sweep_outlined),
                          label: const Text(
                            'Erase All Local Cases Now',
                            style: TextStyle(fontWeight: FontWeight.w700),
                          ),
                          onPressed: () => _confirmEraseAllCases(context, ref),
                        ),
                      ],
                    ),
                  ),
                ),

                const SizedBox(height: 24),

                // (d) About & References
                _SectionHeader(
                  icon: Icons.menu_book_outlined,
                  title: 'About & Clinical References',
                  subtitle:
                      'Exact authoritative sources mapped to each component of STWOKE.',
                  color: palette.accent,
                ),
                const SizedBox(height: 10),
                Card(
                  child: Padding(
                    padding: const EdgeInsets.all(16),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        _ReferenceItem(
                          component: 'Primary AIS Decision Engine',
                          citation:
                              'Prabhakaran et al., 2026 AHA/ASA Guideline for the Early Management of Patients With Acute Ischemic Stroke.',
                          details:
                              'Stroke 2026;57:e316-e436 · DOI: 10.1161/STR.0000000000000513 — Includes Table 3 (Extended IVT), Table 8 (37-item 3-Tier IVT Contraindications), Figure 3 (EVT Eligibility, p. e377), and Figure 4 (DAPT for Minor Noncardioembolic AIS & TIA, p. e379; Sec 4.8 Recs 12–15).',
                          badgeIcon: Icons.account_tree_outlined,
                          badgeColor: palette.accent,
                          onCopy: () => _copyText(
                            context,
                            value:
                                'Prabhakaran et al. 2026 AHA/ASA Guideline for the Early Management of Patients With Acute Ischemic Stroke. Stroke. 2026;57:e316-e436. DOI: $_ahaDoi',
                            label: 'AHA/ASA 2026 citation',
                          ),
                        ),
                        const Divider(height: 24),
                        _ReferenceItem(
                          component: 'Tenecteplase FDA Label Notes',
                          citation:
                              'TNKase (tenecteplase) Prescribing Information, Genentech, Inc., Rev. 02/2025 (Ref ID 5540622).',
                          details:
                              'Includes FDA-approved AIS indication & weight-tiered dosing (0.25 mg/kg, max 25 mg). Note: the 02/2018 AMI-only label is superseded and excluded.',
                          badgeIcon: Icons.medication_outlined,
                          badgeColor: palette.caution,
                        ),
                        const Divider(height: 24),
                        _ReferenceItem(
                          component: 'ICH Stop-Gate Transition',
                          citation:
                              'Greenberg et al., 2022 AHA/ASA Guideline for the Management of Patients With Spontaneous Intracerebral Hemorrhage.',
                          details:
                              'Stroke 2022;53:e282-e361 · DOI: 10.1161/STR.0000000000000407 — Acute ICH transition guidance: acute BP lowering targets, emergent anticoagulation reversal, urgent vascular imaging, and neurosurgical triggers.',
                          badgeIcon: Icons.emergency_outlined,
                          badgeColor: palette.critical,
                        ),
                        const Divider(height: 24),
                        _ReferenceItem(
                          component: 'Secondary & Primary Stroke Prevention Flowsheets',
                          citation:
                              'Kleindorfer et al., 2021 AHA/ASA Secondary Prevention & Bushnell et al., 2024 AHA/ASA Primary Prevention Guidelines.',
                          details:
                              '2021 Secondary Prevention: Stroke 2021;52:e364–e467 · DOI: 10.1161/STR.0000000000000375 (AF Screening §3, BP §4.2, Lipids §4.3/Table 5, Diabetes §4.4, ICAS/Carotid/Arch §5.1, Anticoagulation §5.4–§5.19).\n'
                              '2024 Primary Prevention: Stroke 2024;55:e344–e424 · DOI: 10.1161/STR.0000000000000475 (AFib §3, Blood Sugar §4.5, BP §4.6, Lipids §4.7, APS §6.3.2, HFrEF §7.1, Antiplatelets §8).',
                          badgeIcon: Icons.account_tree_rounded,
                          badgeColor: palette.clear,
                        ),
                        const Divider(height: 24),
                        _ReferenceItem(
                          component: '2025 High Blood Pressure & 2026 Dyslipidemia Updates',
                          citation:
                              '2025 AHA/ACC/Multisociety High Blood Pressure & 2026 ACC/AHA/Multisociety Dyslipidemia Guidelines.',
                          details:
                              '2025 High Blood Pressure: Circulation 2025;152(11):e114–e218 · DOI: 10.1161/CIR.0000000000001356 (Acute ICH §5.3.9.1 COR 2a A 130 to <140 × ≥7 d, Secondary Prev §5.3.9.3 <130/80 & <120 nuance, PREVENT, race-neutral initial therapy, single-pill dual combos).\n'
                              '2026 Dyslipidemia: Circulation / JACC (Mar 2026) · DOI: 10.1161/CIR.0000000000001423 / 10.1016/j.jacc.2025.11.016 (Very High-Risk ASCVD LDL-C <55 mg/dL & non-HDL-C <85, flexible ezetimibe/PCSK9 mAb/bempedoic acid/inclisiran, universal Lp(a), ApoB, PREVENT-ASCVD).',
                          badgeIcon: Icons.science_outlined,
                          badgeColor: palette.accent,
                        ),
                        const Divider(height: 24),
                        _ReferenceItem(
                          component: 'NIHSS Bedside Scale & Stimuli',
                          citation:
                              'NINDS Know Stroke (March 2025, public domain) & PedNIHSS (Ichord et al. / TIPS).',
                          details:
                              'English scale text, reading sentences, and dysarthria words: NINDS Know Stroke (March 2025, public domain) & PedNIHSS (Ichord et al. / TIPS).\n'
                              '• Spanish (Item 9 sentences & Item 10 words): Domínguez et al., Mayo Clin Proc. 2006;81(4):476–480 (DOI: 10.4065/81.4.476 · PMID: 16610567).\n'
                              '• Hindi (Item 9 sentences & Item 10 words): Prasad et al., Neurol India. 2012;60(1):40–44 (DOI: 10.4103/0028-3886.93587 · PMID: 22406778).\n'
                              '• Polish (Item 9 sentences & Item 10 words): Wiśniewski et al., PLoS ONE. 2021;16(4):e0249211 (DOI: 10.1371/journal.pone.0249211 · PMID: 33798218 · CC BY).\n'
                              '• Norwegian (Item 9 sentences, Item 10 words & item cues): Kristensen et al., Sykepleien Forskning. 2020;15(82736):e-82736 (DOI: 10.4220/Sykepleienf.2020.82736en).\n'
                              '• Arabic (reference only; supplementary stimuli online-only, not bundled): Hussein et al., J Neurol Sci. 2015;357:152–156 (DOI: 10.1016/j.jns.2015.07.022 · PMID: 26210056).\n'
                              'Non-English item command cues and offline on-device TTS are practical bedside aids and do not replace a qualified medical interpreter. Scene and object-naming plates are original, non-validated line art created with AI assistance for STWOKE.',
                          badgeIcon: Icons.checklist_rtl_outlined,
                          badgeColor: palette.pediatric,
                        ),
                        const SizedBox(height: 10),
                        Container(
                          width: double.infinity,
                          padding: const EdgeInsets.all(10),
                          decoration: BoxDecoration(
                            color: palette.surface,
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
                                'Official NINDS March 2025 NIHSS Booklet ($kNihssPrecariousPainterCitation)',
                                style: theme.textTheme.labelMedium?.copyWith(
                                  fontWeight: FontWeight.w800,
                                  color: palette.onSurface,
                                ),
                              ),
                              const SizedBox(height: 4),
                              InkWell(
                                key: const Key(
                                  'settings_official_ninds_url_link',
                                ),
                                onTap: () =>
                                    _openOfficialNindsUrl(context, ref),
                                borderRadius: BorderRadius.circular(4),
                                child: Padding(
                                  padding: const EdgeInsets.symmetric(
                                    vertical: 2,
                                  ),
                                  child: Text(
                                    kNihssOfficialNinds2025Url,
                                    style: theme.textTheme.bodySmall?.copyWith(
                                      color: palette.accent,
                                      fontWeight: FontWeight.w600,
                                      decoration: TextDecoration.underline,
                                      decorationColor: palette.accent,
                                    ),
                                  ),
                                ),
                              ),
                              const SizedBox(height: 8),
                              Wrap(
                                spacing: 8,
                                runSpacing: 6,
                                children: [
                                  OutlinedButton.icon(
                                    key: const Key(
                                      'settings_open_official_ninds_link_button',
                                    ),
                                    onPressed: () =>
                                        _openOfficialNindsUrl(context, ref),
                                    style: OutlinedButton.styleFrom(
                                      foregroundColor: palette.accent,
                                      visualDensity: VisualDensity.compact,
                                      tapTargetSize:
                                          MaterialTapTargetSize.shrinkWrap,
                                      padding: const EdgeInsets.symmetric(
                                        horizontal: 10,
                                        vertical: 6,
                                      ),
                                    ),
                                    icon: const Icon(
                                      Icons.open_in_new_rounded,
                                      size: 16,
                                    ),
                                    label: const Text('Open'),
                                  ),
                                  OutlinedButton.icon(
                                    key: const Key(
                                      'settings_copy_official_ninds_link_button',
                                    ),
                                    onPressed: () => _copyText(
                                      context,
                                      value: kNihssOfficialNinds2025Url,
                                      label: 'official NINDS March 2025 link',
                                    ),
                                    style: OutlinedButton.styleFrom(
                                      visualDensity: VisualDensity.compact,
                                      tapTargetSize:
                                          MaterialTapTargetSize.shrinkWrap,
                                      padding: const EdgeInsets.symmetric(
                                        horizontal: 10,
                                        vertical: 6,
                                      ),
                                    ),
                                    icon: const Icon(
                                      Icons.copy_outlined,
                                      size: 16,
                                    ),
                                    label: const Text('Copy official NINDS link'),
                                  ),
                                ],
                              ),
                            ],
                          ),
                        ),
                        const Divider(height: 24),
                        _ReferenceItem(
                          component: 'Open-Source License & Development',
                          citation: 'GNU General Public License v3.0 (GNU GPLv3)',
                          details:
                              'Built with AI assistance (code, UI, and custom bedside illustrations).\n$_repoUrl\nIssues-only community feedback: please report bugs, guideline feedback, or feature requests via GitHub Issues (pull requests restricted to repository maintainer).',
                          badgeIcon: Icons.code_rounded,
                          badgeColor: palette.clear,
                          onCopy: () => _copyText(
                            context,
                            value: _repoUrl,
                            label: 'GitHub repository URL',
                          ),
                        ),
                        const Divider(height: 24),
                        // HCP-only FDA Non-Device CDS statement
                        Container(
                          width: double.infinity,
                          padding: const EdgeInsets.all(14),
                          decoration: BoxDecoration(
                            color: palette.cautionSurface,
                            borderRadius: BorderRadius.circular(12),
                            border: Border.all(
                              color: palette.caution,
                              width: palette.borderWidth,
                            ),
                          ),
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Row(
                                children: [
                                  Icon(
                                    Icons.gavel_outlined,
                                    size: 18,
                                    color: palette.caution,
                                  ),
                                  const SizedBox(width: 8),
                                  Expanded(
                                    child: Text(
                                      'HCP-Only · FDA Non-Device CDS Statement',
                                      style: theme.textTheme.titleSmall?.copyWith(
                                        fontWeight: FontWeight.w800,
                                        color: palette.caution,
                                      ),
                                    ),
                                  ),
                                ],
                              ),
                              const SizedBox(height: 8),
                              Text(
                                'STWOKE is an offline AHA/ASA stroke guideline reference and NIHSS '
                                'educational companion exclusively for healthcare professionals and '
                                'trainees (transparent Non-Device CDS under Section 520(o)(1)(E) '
                                'of the Federal Food, Drug, and Cosmetic Act). It is NOT a medical '
                                'device, clinical service, diagnostic tool, or drug dosing calculator. '
                                'Zero PHI is collected; provided AS-IS under GNU GPLv3. Independent '
                                'clinical judgment and institutional protocols always supersede.',
                                style: theme.textTheme.bodySmall?.copyWith(
                                  height: 1.45,
                                  color: palette.onSurface,
                                ),
                              ),
                            ],
                          ),
                        ),
                        const Divider(height: 28),
                        // Legal & Store Compliance (Offline ToS & Privacy Policy)
                        Row(
                          crossAxisAlignment: CrossAxisAlignment.center,
                          children: [
                            Icon(
                              Icons.policy_outlined,
                              size: 18,
                              color: palette.accent,
                            ),
                            const SizedBox(width: 8),
                            Expanded(
                              child: Text(
                                'Legal & Store Compliance',
                                style: theme.textTheme.titleSmall?.copyWith(
                                  fontWeight: FontWeight.w800,
                                  color: palette.onSurface,
                                ),
                              ),
                            ),
                          ],
                        ),
                        const SizedBox(height: 8),
                        Wrap(
                          spacing: 8,
                          runSpacing: 6,
                          children: [
                            _AlertPreviewBadge(
                              icon: Icons.verified_outlined,
                              label: settings.acceptedTosVersion != null
                                  ? 'Accepted Terms: v${settings.acceptedTosVersion}'
                                  : 'Accepted Terms: Pending',
                              foreground: palette.clear,
                              background: palette.clearSurface,
                              borderWidth: palette.borderWidth,
                            ),
                            _AlertPreviewBadge(
                              icon: Icons.cloud_off_outlined,
                              label: 'Data Not Collected · Offline',
                              foreground: palette.accent,
                              background: palette.accentSurface,
                              borderWidth: palette.borderWidth,
                            ),
                          ],
                        ),
                        const SizedBox(height: 8),
                        Text(
                          'Full Terms of Service & Clinical Disclaimer and Privacy Policy '
                          'are bundled 100% offline for instant clinical and store review.',
                          style: theme.textTheme.bodySmall?.copyWith(
                            color: palette.mutedText,
                            height: 1.4,
                          ),
                        ),
                        const SizedBox(height: 12),
                        OutlinedButton.icon(
                          style: OutlinedButton.styleFrom(
                            foregroundColor: palette.onSurface,
                            side: BorderSide(
                              color: palette.isHighContrast
                                  ? palette.strongBorder
                                  : palette.accent,
                              width: palette.borderWidth,
                            ),
                            minimumSize: const Size.fromHeight(46),
                            alignment: Alignment.centerLeft,
                            padding: const EdgeInsets.symmetric(
                              horizontal: 14,
                              vertical: 12,
                            ),
                          ),
                          icon: Icon(
                            Icons.description_outlined,
                            size: 18,
                            color: palette.accent,
                          ),
                          label: const Text(
                            'Terms of Service & Clinical Disclaimer',
                            style: TextStyle(fontWeight: FontWeight.w700),
                          ),
                          onPressed: () => LegalDocumentSheet.showTerms(context),
                        ),
                        const SizedBox(height: 10),
                        OutlinedButton.icon(
                          style: OutlinedButton.styleFrom(
                            foregroundColor: palette.onSurface,
                            side: BorderSide(
                              color: palette.isHighContrast
                                  ? palette.strongBorder
                                  : palette.clear,
                              width: palette.borderWidth,
                            ),
                            minimumSize: const Size.fromHeight(46),
                            alignment: Alignment.centerLeft,
                            padding: const EdgeInsets.symmetric(
                              horizontal: 14,
                              vertical: 12,
                            ),
                          ),
                          icon: Icon(
                            Icons.privacy_tip_outlined,
                            size: 18,
                            color: palette.clear,
                          ),
                          label: const Text(
                            'Privacy Policy',
                            style: TextStyle(fontWeight: FontWeight.w700),
                          ),
                          onPressed: () => LegalDocumentSheet.showPrivacy(context),
                        ),
                        const SizedBox(height: 6),
                        Align(
                          alignment: Alignment.centerLeft,
                          child: TextButton.icon(
                            onPressed: () async {
                              await notifier.revokeTosAcceptance();
                              if (!context.mounted) return;
                              Navigator.of(context).popUntil((r) => r.isFirst);
                            },
                            icon: const Icon(Icons.replay_outlined, size: 18),
                            label: const Text('Review Mandatory HCP & Terms Gate'),
                          ),
                        ),
                      ],
                    ),
                  ),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }

  static String _scaleShort(double scale) =>
      scale == 1.0 ? '1.0x' : '${scale}x';

  static String _scaleLabel(double scale) => switch (scale) {
        0.9 => '0.9x · Compact',
        1.0 => '1.0x · Default',
        1.15 => '1.15x · Large',
        1.3 => '1.3x · Extra Large',
        _ => '${scale}x',
      };
}

class _SectionHeader extends StatelessWidget {
  const _SectionHeader({
    required this.icon,
    required this.title,
    required this.subtitle,
    required this.color,
  });

  final IconData icon;
  final String title;
  final String subtitle;
  final Color color;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final palette = ClinicalPalette.of(context);
    return Row(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Container(
          padding: const EdgeInsets.all(8),
          decoration: BoxDecoration(
            color: color.withValues(alpha: 0.14),
            borderRadius: BorderRadius.circular(10),
            border: Border.all(
              color: color.withValues(alpha: palette.isHighContrast ? 1.0 : 0.4),
              width: palette.borderWidth,
            ),
          ),
          child: Icon(icon, size: 20, color: color),
        ),
        const SizedBox(width: 12),
        Expanded(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                title,
                style: theme.textTheme.titleMedium?.copyWith(
                  fontWeight: FontWeight.w800,
                ),
              ),
              const SizedBox(height: 2),
              Text(
                subtitle,
                style: theme.textTheme.bodySmall?.copyWith(
                  color: palette.mutedText,
                ),
              ),
            ],
          ),
        ),
      ],
    );
  }
}

class _AlertPreviewBadge extends StatelessWidget {
  const _AlertPreviewBadge({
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
          Icon(icon, size: 16, color: foreground),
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

class _ReferenceItem extends StatelessWidget {
  const _ReferenceItem({
    required this.component,
    required this.citation,
    required this.details,
    required this.badgeIcon,
    required this.badgeColor,
    this.onCopy,
  });

  final String component;
  final String citation;
  final String details;
  final IconData badgeIcon;
  final Color badgeColor;
  final VoidCallback? onCopy;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final palette = ClinicalPalette.of(context);
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Row(
          crossAxisAlignment: CrossAxisAlignment.center,
          children: [
            Icon(badgeIcon, size: 18, color: badgeColor),
            const SizedBox(width: 8),
            Expanded(
              child: Text(
                component,
                style: theme.textTheme.titleSmall?.copyWith(
                  fontWeight: FontWeight.w800,
                  color: badgeColor,
                ),
              ),
            ),
            if (onCopy != null)
              IconButton(
                tooltip: 'Copy reference',
                icon: Icon(Icons.copy_outlined, size: 18, color: palette.mutedText),
                visualDensity: VisualDensity.compact,
                onPressed: onCopy,
              ),
          ],
        ),
        const SizedBox(height: 4),
        Text(
          citation,
          style: theme.textTheme.bodyMedium?.copyWith(
            fontWeight: FontWeight.w700,
          ),
        ),
        const SizedBox(height: 4),
        Text(
          details,
          style: theme.textTheme.bodySmall?.copyWith(
            color: palette.mutedText,
            height: 1.4,
          ),
        ),
      ],
    );
  }
}

class _CustomPlateSlotRow extends StatelessWidget {
  const _CustomPlateSlotRow({
    required this.title,
    required this.defaultAssetPath,
    required this.customImagePath,
    required this.uploadButtonKey,
    required this.resetButtonKey,
    required this.onUpload,
    required this.onReset,
  });

  final String title;
  final String defaultAssetPath;
  final String? customImagePath;
  final Key uploadButtonKey;
  final Key resetButtonKey;
  final VoidCallback onUpload;
  final VoidCallback onReset;

  File? _resolveExistingFile(String? path) {
    final trimmed = path?.trim();
    if (trimmed == null || trimmed.isEmpty) return null;
    final file = File(trimmed);
    return file.existsSync() ? file : null;
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final palette = ClinicalPalette.of(context);
    final customFile = _resolveExistingFile(customImagePath);
    final hasCustomPath =
        customImagePath != null && customImagePath!.trim().isNotEmpty;
    final isActive = customFile != null;

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Row(
          crossAxisAlignment: CrossAxisAlignment.center,
          children: [
            Container(
              width: 68,
              height: 52,
              decoration: BoxDecoration(
                color: Colors.white,
                borderRadius: BorderRadius.circular(8),
                border: Border.all(
                  color: isActive
                      ? palette.clear
                      : (palette.isHighContrast
                          ? palette.strongBorder
                          : palette.border),
                  width: isActive ? 1.8 : palette.borderWidth,
                ),
              ),
              child: ClipRRect(
                borderRadius: BorderRadius.circular(6),
                child: Padding(
                  padding: const EdgeInsets.all(2),
                  child: isActive
                      ? Image.file(
                          customFile,
                          fit: BoxFit.contain,
                          errorBuilder: (_, _, _) => Image.asset(
                            defaultAssetPath,
                            fit: BoxFit.contain,
                          ),
                        )
                      : Image.asset(
                          defaultAssetPath,
                          fit: BoxFit.contain,
                        ),
                ),
              ),
            ),
            const SizedBox(width: 12),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    title,
                    style: theme.textTheme.titleSmall?.copyWith(
                      fontWeight: FontWeight.w700,
                    ),
                  ),
                  const SizedBox(height: 4),
                  Row(
                    crossAxisAlignment: CrossAxisAlignment.center,
                    children: [
                      Icon(
                        isActive
                            ? Icons.check_circle_outline_rounded
                            : Icons.info_outline_rounded,
                        size: 14,
                        color: isActive ? palette.clear : palette.mutedText,
                      ),
                      const SizedBox(width: 5),
                      Expanded(
                        child: Text(
                          isActive
                              ? 'Custom local plate active (offline)'
                              : 'Default unvalidated placeholder',
                          style: theme.textTheme.bodySmall?.copyWith(
                            color: isActive ? palette.clear : palette.mutedText,
                            fontWeight:
                                isActive ? FontWeight.w700 : FontWeight.w500,
                          ),
                        ),
                      ),
                    ],
                  ),
                ],
              ),
            ),
          ],
        ),
        const SizedBox(height: 10),
        Wrap(
          spacing: 8,
          runSpacing: 6,
          children: [
            OutlinedButton.icon(
              key: uploadButtonKey,
              onPressed: onUpload,
              style: OutlinedButton.styleFrom(
                foregroundColor: palette.accent,
                visualDensity: VisualDensity.compact,
                tapTargetSize: MaterialTapTargetSize.shrinkWrap,
                padding: const EdgeInsets.symmetric(
                  horizontal: 10,
                  vertical: 6,
                ),
              ),
              icon: const Icon(Icons.add_photo_alternate_outlined, size: 16),
              label: Text(isActive ? 'Replace Image' : 'Upload Image'),
            ),
            if (hasCustomPath)
              TextButton.icon(
                key: resetButtonKey,
                onPressed: onReset,
                style: TextButton.styleFrom(
                  foregroundColor: palette.critical,
                  visualDensity: VisualDensity.compact,
                  tapTargetSize: MaterialTapTargetSize.shrinkWrap,
                  padding: const EdgeInsets.symmetric(
                    horizontal: 10,
                    vertical: 6,
                  ),
                ),
                icon: const Icon(Icons.restore_outlined, size: 16),
                label: const Text('Reset to Default'),
              ),
          ],
        ),
      ],
    );
  }
}

class _SwipeActionSelectorRow extends StatelessWidget {
  const _SwipeActionSelectorRow({
    required this.dropdownKey,
    required this.icon,
    required this.title,
    required this.subtitle,
    required this.value,
    required this.onChanged,
  });

  final Key dropdownKey;
  final IconData icon;
  final String title;
  final String subtitle;
  final SwipeCaseAction value;
  final ValueChanged<SwipeCaseAction> onChanged;

  @override
  Widget build(BuildContext context) {
    final palette = ClinicalPalette.of(context);
    final theme = Theme.of(context);

    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 6),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Padding(
                padding: const EdgeInsets.only(top: 2),
                child: Icon(icon, color: palette.accent, size: 22),
              ),
              const SizedBox(width: 12),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      title,
                      style: const TextStyle(
                        fontWeight: FontWeight.w700,
                        fontSize: 15,
                      ),
                    ),
                    const SizedBox(height: 2),
                    Text(
                      subtitle,
                      style: theme.textTheme.bodySmall?.copyWith(
                        color: palette.mutedText,
                      ),
                    ),
                  ],
                ),
              ),
            ],
          ),
          const SizedBox(height: 8),
          Container(
            width: double.infinity,
            padding: const EdgeInsets.symmetric(horizontal: 12),
            decoration: BoxDecoration(
              color: palette.surface,
              borderRadius: BorderRadius.circular(10),
              border: Border.all(
                color: palette.isHighContrast
                    ? palette.strongBorder
                    : palette.border,
                width: palette.borderWidth,
              ),
            ),
            child: DropdownButtonHideUnderline(
              child: DropdownButton<SwipeCaseAction>(
                key: dropdownKey,
                isExpanded: true,
                value: value,
                dropdownColor: palette.cardSurface,
                items: [
                  for (final action in SwipeCaseAction.values)
                    DropdownMenuItem<SwipeCaseAction>(
                      value: action,
                      child: Text(
                        action.label,
                        overflow: TextOverflow.ellipsis,
                        style: TextStyle(
                          fontWeight: FontWeight.w600,
                          color: palette.onSurface,
                        ),
                      ),
                    ),
                ],
                onChanged: (next) {
                  if (next != null) onChanged(next);
                },
              ),
            ),
          ),
        ],
      ),
    );
  }
}
