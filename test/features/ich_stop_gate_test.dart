import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:stwoke/core/legal/legal_documents.dart';
import 'package:stwoke/core/media/local_plate_service.dart';
import 'package:stwoke/core/privacy/privacy_settings.dart';
import 'package:stwoke/core/speech/bedside_tts_service.dart';
import 'package:stwoke/data/repositories/case_repository.dart';
import 'package:stwoke/domain/models/case_package.dart';
import 'package:stwoke/main.dart';
import 'package:stwoke/state/app_providers.dart';

Future<SharedPrefsCaseRepository> _pumpIntoDecisionTree(
  WidgetTester tester, {
  Size size = const Size(390, 844),
  double textScale = 1.0,
  PrivacySettings? settings,
}) async {
  tester.view.physicalSize = size;
  tester.view.devicePixelRatio = 1.0;
  tester.platformDispatcher.textScaleFactorTestValue = textScale;
  addTearDown(tester.view.resetPhysicalSize);
  addTearDown(tester.view.resetDevicePixelRatio);
  addTearDown(tester.platformDispatcher.clearTextScaleFactorTestValue);

  SharedPreferences.setMockInitialValues({});
  final prefs = await SharedPreferences.getInstance();
  final settingsStore = PrivacySettingsStore(prefs);
  await settingsStore.save(
    settings ??
        const PrivacySettings(
          hcpAttested: true,
          acceptedTosVersion: kCurrentTosVersion,
        ),
  );
  final repo = SharedPrefsCaseRepository(prefs);

  await tester.pumpWidget(
    ProviderScope(
      overrides: [
        privacySettingsStoreProvider.overrideWithValue(settingsStore),
        caseRepositoryProvider.overrideWithValue(repo),
        bedsideTtsProvider.overrideWithValue(NoopBedsideTtsService()),
        localPlateServiceProvider.overrideWithValue(FakeLocalPlateService()),
      ],
      child: const StwokeApp(),
    ),
  );
  await tester.pumpAndSettle();

  await tester.tap(find.text('New Stroke Code'));
  await tester.pumpAndSettle();

  await tester.tap(find.text('Decision Tree'));
  await tester.pumpAndSettle();

  return repo;
}

void main() {
  testWidgets(
    'ICH Stop-Gate: 1-tap Peak SBP chips update dynamic BP target banner & persist in CaseDecisionState',
    (tester) async {
      final repo = await _pumpIntoDecisionTree(tester);

      // Tap Intracranial Bleed on CT? -> YES
      final ichYes = find.byKey(const Key('ct_bleed_yes'));
      await tester.ensureVisible(ichYes);
      await tester.pumpAndSettle();
      await tester.tap(ichYes);
      await tester.pumpAndSettle();

      // Verify ICH Stop-Gate Card & all 4 Peak SBP chips appear immediately
      expect(find.byKey(const Key('ich_stop_gate_card')), findsOneWidget);
      expect(find.byKey(const Key('ich_peak_sbp_under150')), findsOneWidget);
      expect(find.byKey(const Key('ich_peak_sbp_range150To180')), findsOneWidget);
      expect(find.byKey(const Key('ich_peak_sbp_range181To220')), findsOneWidget);
      expect(find.byKey(const Key('ich_peak_sbp_over220')), findsOneWidget);

      // Default unselected prompt
      expect(
        find.textContaining('Tap Peak Observed SBP Above'),
        findsOneWidget,
      );

      // 1. Tap < 150
      await tester.tap(find.byKey(const Key('ich_peak_sbp_under150')));
      await tester.pumpAndSettle();
      expect(find.textContaining('Hold Further Acute BP Lowering'), findsWidgets);
      expect(find.textContaining('<130 mm Hg'), findsWidgets);
      var savedCases = await repo.loadAllCases();
      expect(
        savedCases.first.decisionState.ichPeakSbpRange,
        IchPeakSbpRange.under150,
      );

      // 2. Tap 150–180
      await tester.tap(find.byKey(const Key('ich_peak_sbp_range150To180')));
      await tester.pumpAndSettle();
      expect(find.textContaining('2025 HTN COR 2a · LOE A'), findsOneWidget);
      expect(find.textContaining('Target SBP 130 to <140 mm Hg'), findsWidgets);
      expect(find.textContaining('nicardipine or clevidipine'), findsWidgets);
      savedCases = await repo.loadAllCases();
      expect(
        savedCases.first.decisionState.ichPeakSbpRange,
        IchPeakSbpRange.range150To180,
      );

      // 3. Tap 181–220
      await tester.tap(find.byKey(const Key('ich_peak_sbp_range181To220')));
      await tester.pumpAndSettle();
      expect(find.textContaining('Avoid >60 mm Hg/1 h Drop'), findsWidgets);
      expect(find.textContaining('~20%'), findsWidgets);
      savedCases = await repo.loadAllCases();
      expect(
        savedCases.first.decisionState.ichPeakSbpRange,
        IchPeakSbpRange.range181To220,
      );

      // 4. Tap > 220
      await tester.tap(find.byKey(const Key('ich_peak_sbp_over220')));
      await tester.pumpAndSettle();
      expect(find.textContaining('Cautious, Gradual IV Lowering Only'), findsWidgets);
      expect(find.textContaining('COR 3: Harm · LOE B-NR'), findsWidgets);
      savedCases = await repo.loadAllCases();
      expect(
        savedCases.first.decisionState.ichPeakSbpRange,
        IchPeakSbpRange.over220,
      );

      // Verify all 6 immediate rapid checklist items are present
      expect(find.text('STOP IVT / Antithrombotics'), findsOneWidget);
      expect(find.text('Urgent Anticoagulant Reversal'), findsOneWidget);
      expect(find.text('Arterial Line (A-Line) & IV Drip'), findsOneWidget);
      expect(find.text('Stat Neurosurgery Consult'), findsOneWidget);
      expect(
        find.text('Activate Hemorrhagic Stroke Alert / Neuro-ICU'),
        findsOneWidget,
      );
      expect(find.text('Stat CTA Head & Baseline Labs'), findsOneWidget);

      // Verify zero institutional endorsement claims
      expect(find.textContaining('University of Utah'), findsNothing);
      expect(tester.takeException(), isNull);
    },
  );

  testWidgets(
    'ICH Stop-Gate: auto-highlights Urgent Anticoagulant Reversal in bold crimson when onAnticoagulant == true',
    (tester) async {
      final repo = await _pumpIntoDecisionTree(tester);

      // First mark On Blood Thinner / Anticoagulant? -> Yes & Warfarin in Case Context
      final anticoagYes = find.byKey(const Key('anticoag_yes'));
      await tester.ensureVisible(anticoagYes);
      await tester.pumpAndSettle();
      await tester.tap(anticoagYes);
      await tester.pumpAndSettle();

      final warfarinChip = find.byKey(const Key('anticoag_agent_warfarin'));
      await tester.ensureVisible(warfarinChip);
      await tester.pumpAndSettle();
      await tester.tap(warfarinChip);
      await tester.pumpAndSettle();

      // Now trigger Intracranial Bleed on CT? -> YES
      final ichYes = find.byKey(const Key('ct_bleed_yes'));
      await tester.ensureVisible(ichYes);
      await tester.pumpAndSettle();
      await tester.tap(ichYes);
      await tester.pumpAndSettle();

      // Verify bold crimson reversal banner auto-highlighted with Warfarin context
      expect(find.byKey(const Key('ich_anticoag_crimson_banner')), findsOneWidget);
      expect(
        find.textContaining('ACTIVE ANTICOAGULANT (Warfarin) — REVERSE STAT'),
        findsOneWidget,
      );
      expect(find.textContaining('4F-PCC'), findsWidgets);
      expect(find.textContaining('PATCH'), findsWidgets);

      // Verify toggling quick toggle off removes crimson banner and updates persisted state
      final quickToggle = find.byKey(const Key('ich_anticoag_quick_toggle'));
      await tester.ensureVisible(quickToggle);
      await tester.pumpAndSettle();
      await tester.tap(quickToggle);
      await tester.pumpAndSettle();

      expect(find.byKey(const Key('ich_anticoag_crimson_banner')), findsNothing);
      final savedCases = await repo.loadAllCases();
      expect(savedCases.first.decisionState.onAnticoagulant, isFalse);
      expect(tester.takeException(), isNull);
    },
  );

  for (final mode in [ThemeMode.dark, ThemeMode.light]) {
    testWidgets(
      'ICH Stop-Gate zero-overflow stress test at 390x844 @ 1.3x text scale + High-Contrast (${mode.name})',
      (tester) async {
        final errors = <FlutterErrorDetails>[];
        final prevOnError = FlutterError.onError;
        FlutterError.onError = (details) => errors.add(details);

        try {
          await _pumpIntoDecisionTree(
            tester,
            size: const Size(390, 844),
            textScale: 1.3,
            settings: PrivacySettings(
              hcpAttested: true,
              acceptedTosVersion: kCurrentTosVersion,
              themeMode: mode,
              highContrastMode: true,
              textScaleFactor: 1.3,
            ),
          );

          // Enable onAnticoagulant in Case Context first
          final anticoagYes = find.byKey(const Key('anticoag_yes'));
          await tester.ensureVisible(anticoagYes);
          await tester.pumpAndSettle();
          await tester.tap(anticoagYes);
          await tester.pumpAndSettle();

          // Trigger ICH Stop-Gate
          final ichYes = find.byKey(const Key('ct_bleed_yes'));
          await tester.ensureVisible(ichYes);
          await tester.pumpAndSettle();
          await tester.tap(ichYes);
          await tester.pumpAndSettle();

          // Cycle through all 4 Peak SBP ranges at 1.3x High-Contrast
          for (final keyName in [
            'ich_peak_sbp_under150',
            'ich_peak_sbp_range150To180',
            'ich_peak_sbp_range181To220',
            'ich_peak_sbp_over220',
          ]) {
            final chip = find.byKey(Key(keyName));
            await tester.ensureVisible(chip);
            await tester.pumpAndSettle();
            await tester.tap(chip);
            await tester.pumpAndSettle();
          }

          // Scroll all the way through the expanded ICH Stop-Gate checklist & bundle
          final treeScrollable = find.descendant(
            of: find.byKey(const Key('decision_tree_list')),
            matching: find.byType(Scrollable),
          );
          await tester.scrollUntilVisible(
            find.text('Stat CTA Head & Baseline Labs'),
            220,
            scrollable: treeScrollable,
          );
          await tester.pumpAndSettle();

          expect(
            find.byKey(const Key('ich_anticoag_crimson_banner')),
            findsOneWidget,
          );
          expect(
            errors,
            isEmpty,
            reason:
                'Expected zero layout/overflow errors in $mode High-Contrast @ 1.3x, got: $errors',
          );
          expect(tester.takeException(), isNull);
        } finally {
          FlutterError.onError = prevOnError;
        }
      },
    );
  }
}
