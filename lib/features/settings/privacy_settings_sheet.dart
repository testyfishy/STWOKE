import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';

import '../../app/theme/app_theme.dart';
import '../../state/app_providers.dart';
import 'settings_and_about_screen.dart';

/// Compact quick-access bottom sheet preserving backward compatibility for
/// existing modal callers while linking directly into [SettingsAndAboutScreen].
class PrivacySettingsSheet extends ConsumerWidget {
  const PrivacySettingsSheet({super.key});

  void _openFullSettings(BuildContext context) {
    final navigator = Navigator.of(context);
    navigator.pop();
    navigator.push(
      MaterialPageRoute<void>(
        builder: (_) => const SettingsAndAboutScreen(),
      ),
    );
  }

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final settings = ref.watch(privacySettingsProvider);
    final notifier = ref.read(privacySettingsProvider.notifier);
    final palette = ClinicalPalette.of(context);
    final theme = Theme.of(context);

    return SafeArea(
      child: Padding(
        padding: const EdgeInsets.fromLTRB(20, 12, 20, 24),
        child: SingleChildScrollView(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            mainAxisSize: MainAxisSize.min,
            children: [
              Center(
                child: Container(
                  width: 40,
                  height: 4,
                  decoration: BoxDecoration(
                    color: palette.mutedText.withValues(alpha: 0.45),
                    borderRadius: BorderRadius.circular(4),
                  ),
                ),
              ),
              const SizedBox(height: 16),
              Text(
                'Privacy & Clinical Preferences',
                style: theme.textTheme.titleLarge?.copyWith(fontWeight: FontWeight.w800),
              ),
              const SizedBox(height: 6),
              Text(
                '100% local offline storage. Zero PHI fields, zero cloud sync, zero telemetry.',
                style: theme.textTheme.bodySmall?.copyWith(color: palette.mutedText),
              ),
              const SizedBox(height: 14),
              FilledButton.icon(
                style: FilledButton.styleFrom(
                  minimumSize: const Size.fromHeight(46),
                ),
                icon: const Icon(Icons.tune_rounded),
                label: const Text(
                  'Full Settings, Accessibility & About',
                  style: TextStyle(fontWeight: FontWeight.w700),
                ),
                onPressed: () => _openFullSettings(context),
              ),
              const SizedBox(height: 16),
              Text(
                'Theme Mode',
                style: theme.textTheme.titleSmall?.copyWith(fontWeight: FontWeight.w700),
              ),
              const SizedBox(height: 8),
              SizedBox(
                width: double.infinity,
                child: SegmentedButton<ThemeMode>(
                  segments: const [
                    ButtonSegment(value: ThemeMode.dark, label: Text('Dark')),
                    ButtonSegment(value: ThemeMode.light, label: Text('Light')),
                    ButtonSegment(value: ThemeMode.system, label: Text('System')),
                  ],
                  selected: {settings.themeMode},
                  onSelectionChanged: (s) => notifier.setThemeMode(s.first),
                ),
              ),
              const SizedBox(height: 8),
              SwitchListTile(
                contentPadding: EdgeInsets.zero,
                title: const Text('High-Contrast Mode (WCAG AAA)'),
                subtitle: const Text('Boost contrast and border thickness'),
                value: settings.highContrastMode,
                onChanged: notifier.setHighContrastMode,
              ),
              SwitchListTile(
                contentPadding: EdgeInsets.zero,
                title: const Text('Enable Pediatric Stroke Section'),
                subtitle: const Text('Turn off to hide Pediatric & PedNIHSS entry points'),
                value: settings.enablePediatricSection,
                onChanged: notifier.setEnablePediatricSection,
              ),
              SwitchListTile(
                contentPadding: EdgeInsets.zero,
                title: const Text('24-Hour Hospital Clock'),
                subtitle: const Text(
                  'Display & scroll times in 24h format (e.g. 22:05 vs 10:05 PM)',
                ),
                value: settings.use24HourClock,
                onChanged: notifier.setUse24HourClock,
              ),
              const Divider(),
              const SizedBox(height: 8),
              Text(
                'Auto-Scrub Exact Timestamps (Zero-PHI Guard)',
                style: theme.textTheme.titleSmall?.copyWith(fontWeight: FontWeight.w700),
              ),
              const SizedBox(height: 4),
              Text(
                'Automatically converts clock times into relative elapsed minutes and categorical windows.',
                style: theme.textTheme.bodySmall?.copyWith(color: palette.mutedText),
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
              const SizedBox(height: 16),
              Text(
                'Auto-Purge Archived Cases',
                style: theme.textTheme.titleSmall?.copyWith(fontWeight: FontWeight.w700),
              ),
              const SizedBox(height: 8),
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
                  minimumSize: const Size.fromHeight(46),
                ),
                icon: const Icon(Icons.delete_sweep_outlined),
                label: const Text('Erase All Local Cases Now'),
                onPressed: () async {
                  final ok = await showDialog<bool>(
                    context: context,
                    builder: (ctx) => AlertDialog(
                      title: const Text('Erase all local cases?'),
                      content: const Text(
                        'This permanently removes every local Case Package from this device.',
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
                    if (context.mounted) Navigator.pop(context);
                  }
                },
              ),
            ],
          ),
        ),
      ),
    );
  }
}
