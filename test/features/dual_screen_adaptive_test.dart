import 'dart:ui' as ui;

import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:stwoke/core/legal/legal_documents.dart';
import 'package:stwoke/core/media/local_plate_service.dart';
import 'package:stwoke/core/privacy/privacy_settings.dart';
import 'package:stwoke/core/speech/bedside_tts_service.dart';
import 'package:stwoke/core/widgets/rapid_time_picker_sheet.dart';
import 'package:stwoke/data/repositories/case_repository.dart';
import 'package:stwoke/domain/models/case_package.dart';
import 'package:stwoke/domain/models/clinical_enums.dart';
import 'package:stwoke/domain/models/nihss_models.dart';
import 'package:stwoke/features/decision_tree/decision_tree_tab.dart';
import 'package:stwoke/features/metrics/metrics_tab.dart';
import 'package:stwoke/main.dart';
import 'package:stwoke/state/app_providers.dart';

/// Simulated Dual-Screen / Foldable physical vertical hinge at x = 408..432 on 840x844.
const Size _kDualScreenSize = Size(840, 844);
const Rect _kVerticalHingeBounds = Rect.fromLTWH(408, 0, 24, 844);
const List<ui.DisplayFeature> _kDualScreenHingeFeatures = <ui.DisplayFeature>[
  ui.DisplayFeature(
    bounds: _kVerticalHingeBounds,
    type: ui.DisplayFeatureType.hinge,
    state: ui.DisplayFeatureState.postureFlat,
  ),
];

Future<({PrivacySettingsStore settingsStore, SharedPrefsCaseRepository repo})>
    _pumpAdaptiveApp(
  WidgetTester tester, {
  required Size size,
  List<ui.DisplayFeature> displayFeatures = const <ui.DisplayFeature>[],
  PrivacySettings? initialSettings,
  List<CasePackage> seedCases = const <CasePackage>[],
}) async {
  tester.view.physicalSize = size;
  tester.view.devicePixelRatio = 1.0;
  tester.view.displayFeatures = displayFeatures;
  addTearDown(tester.view.resetPhysicalSize);
  addTearDown(tester.view.resetDevicePixelRatio);
  addTearDown(tester.view.resetDisplayFeatures);

  SharedPreferences.setMockInitialValues({});
  final prefs = await SharedPreferences.getInstance();
  final settingsStore = PrivacySettingsStore(prefs);
  if (initialSettings != null) {
    await settingsStore.save(initialSettings);
  }
  final repo = SharedPrefsCaseRepository(prefs);
  for (final pkg in seedCases) {
    await repo.saveCase(pkg);
  }

  await tester.pumpWidget(
    ProviderScope(
      key: UniqueKey(),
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
  return (settingsStore: settingsStore, repo: repo);
}

CasePackage _buildSeedAdultCase({String id = 'case_dual_1'}) {
  final now = DateTime.now();
  return CasePackage(
    id: id,
    caseNumber: 1,
    pathwayMode: PathwayMode.adult,
    createdAt: now,
    updatedAt: now,
    nihssHistory: [
      NihssAssessment(
        id: '${id}_baseline',
        caseId: id,
        stageLabel: 'Baseline',
        scores: const {},
        recordedAt: now,
        relativeMinutesFromStart: 0,
        isPediatric: false,
      ),
    ],
  );
}

void main() {
  testWidgets(
    'Dual-Screen Hinge (840x844, hinge 408..432): CasesHomeScreen renders slim NavigationRail + Code Stroke Master-Detail + Flowsheets live *TreeBody without straddling hinge',
    (tester) async {
      final seedCase = _buildSeedAdultCase();
      await _pumpAdaptiveApp(
        tester,
        size: _kDualScreenSize,
        displayFeatures: _kDualScreenHingeFeatures,
        initialSettings: const PrivacySettings(
          hcpAttested: true,
          acceptedTosVersion: kCurrentTosVersion,
        ),
        seedCases: [seedCase],
      );

      // Slim NavigationRail (not extended at 840dp) and NO compact bottom NavigationBar
      final railFinder = find.byKey(const Key('home_nav_rail'));
      expect(railFinder, findsOneWidget);
      expect(tester.widget<NavigationRail>(railFinder).extended, isFalse);
      expect(find.byKey(const Key('home_bottom_nav')), findsNothing);

      // Code Stroke Master-Detail split: active case list left + live preview right
      expect(find.byKey(const Key('home_dual_code_stroke_split')), findsOneWidget);
      final leftListFinder = find.byKey(const Key('home_cases_list'));
      final previewFinder = find.byKey(Key('home_case_preview_${seedCase.id}'));
      final openCockpitBtn =
          find.byKey(const Key('home_open_dual_screen_cockpit_button'));
      expect(leftListFinder, findsOneWidget);
      expect(previewFinder, findsOneWidget);
      expect(openCockpitBtn, findsOneWidget);
      expect(find.text('Open Dual-Screen Cockpit'), findsOneWidget);

      // Hinge geometry check on Code Stroke tab: NOTHING straddles 408..432
      final leftRect = tester.getRect(leftListFinder);
      final rightRect = tester.getRect(previewFinder);
      final hingeGapFinder = find.descendant(
        of: find.byKey(const Key('home_dual_code_stroke_split')),
        matching: find.byKey(const Key('dual_pane_physical_hinge_gap')),
      );
      expect(hingeGapFinder, findsOneWidget);
      final hingeGapRect = tester.getRect(hingeGapFinder);

      expect(leftRect.right, lessThanOrEqualTo(_kVerticalHingeBounds.left));
      expect(rightRect.left, greaterThanOrEqualTo(_kVerticalHingeBounds.right));
      expect(hingeGapRect.left, closeTo(_kVerticalHingeBounds.left, 0.5));
      expect(hingeGapRect.right, closeTo(_kVerticalHingeBounds.right, 0.5));
      expect(tester.takeException(), isNull);

      // Switch to Flowsheets on NavigationRail -> Master-Detail left hub list + live right *TreeBody
      await tester.tap(find.byKey(const Key('home_nav_flowsheets')));
      await tester.pumpAndSettle();

      expect(find.byKey(const Key('home_dual_flowsheets_split')), findsOneWidget);
      final hubListFinder = find.byKey(const Key('decision_trees_hub_list'));
      final antiplateletBody =
          find.byKey(const ValueKey('dual_flowsheet_body_antiplatelet'));
      expect(hubListFinder, findsOneWidget);
      expect(antiplateletBody, findsOneWidget);

      final flowLeftRect = tester.getRect(hubListFinder);
      final flowRightRect = tester.getRect(antiplateletBody);
      expect(flowLeftRect.right, lessThanOrEqualTo(_kVerticalHingeBounds.left));
      expect(
        flowRightRect.left,
        greaterThanOrEqualTo(_kVerticalHingeBounds.right),
      );

      // Tap Blood Pressure card on left -> right pane swaps live to BloodPressureTreeBody
      final hubScrollable = find
          .descendant(
            of: hubListFinder,
            matching: find.byType(Scrollable),
          )
          .first;
      await tester.scrollUntilVisible(
        find.byKey(const Key('hub_tree_blood_pressure')),
        200,
        scrollable: hubScrollable,
      );
      await tester.ensureVisible(find.byKey(const Key('hub_tree_blood_pressure')));
      await tester.pumpAndSettle();
      await tester.tap(find.byKey(const Key('hub_tree_blood_pressure')));
      await tester.pumpAndSettle();
      expect(
        find.byKey(const ValueKey('dual_flowsheet_body_blood_pressure')),
        findsOneWidget,
      );
      expect(tester.takeException(), isNull);

      // Tap Glycemic card on left -> right pane swaps live to GlycemicTreeBody
      await tester.scrollUntilVisible(
        find.byKey(const Key('hub_tree_glycemic')),
        200,
        scrollable: hubScrollable,
      );
      await tester.ensureVisible(find.byKey(const Key('hub_tree_glycemic')));
      await tester.pumpAndSettle();
      await tester.tap(find.byKey(const Key('hub_tree_glycemic')));
      await tester.pumpAndSettle();
      expect(
        find.byKey(const ValueKey('dual_flowsheet_body_glycemic')),
        findsOneWidget,
      );
      expect(tester.takeException(), isNull);
    },
  );

  testWidgets(
    'Dual-Screen Hinge (840x844, hinge 408..432): CaseWorkspaceScreen Live Dual-Screen Cockpit syncs panes, supports Left|Split|Right toggle & tree_status_nihss jump, and never straddles crease',
    (tester) async {
      final seedCase = _buildSeedAdultCase();
      await _pumpAdaptiveApp(
        tester,
        size: _kDualScreenSize,
        displayFeatures: _kDualScreenHingeFeatures,
        initialSettings: const PrivacySettings(
          hcpAttested: true,
          acceptedTosVersion: kCurrentTosVersion,
        ),
        seedCases: [seedCase],
      );

      // Launch Live Dual-Screen Cockpit via Master-Detail CTA
      await tester.tap(
        find.byKey(const Key('home_open_dual_screen_cockpit_button')),
      );
      await tester.pumpAndSettle();

      // Verify Dual-Screen Cockpit layout: NO bottom NavigationBar, left switcher + right DecisionTreeTab + Left|Split|Right toggle
      expect(find.byType(NavigationBar), findsNothing);
      expect(
        find.byKey(Key('workspace_dual_cockpit_${seedCase.id}')),
        findsOneWidget,
      );
      expect(find.byKey(const Key('workspace_pane_focus_toggle')), findsOneWidget);
      expect(
        find.byKey(const Key('workspace_left_pane_switcher')),
        findsOneWidget,
      );
      expect(find.byType(MetricsTab), findsOneWidget);
      expect(find.byType(DecisionTreeTab), findsOneWidget);

      // Exact hinge clearance check: left pane <= 408, right pane >= 432
      final leftPaneRect =
          tester.getRect(find.byKey(const Key('workspace_left_pane_switcher')));
      final rightPaneRect = tester.getRect(find.byType(DecisionTreeTab));
      final hingeGapRect =
          tester.getRect(find.byKey(const Key('dual_pane_physical_hinge_gap')));

      expect(leftPaneRect.right, lessThanOrEqualTo(_kVerticalHingeBounds.left));
      expect(
        rightPaneRect.left,
        greaterThanOrEqualTo(_kVerticalHingeBounds.right),
      );
      expect(hingeGapRect.left, closeTo(_kVerticalHingeBounds.left, 0.5));
      expect(hingeGapRect.right, closeTo(_kVerticalHingeBounds.right, 0.5));
      expect(tester.takeException(), isNull);

      // Tap tree_status_nihss pill in right pane -> jumps left pane cleanly to NIHSS & BATHE!
      final nihssPill = find.byKey(const Key('tree_status_nihss'));
      expect(nihssPill, findsOneWidget);
      await tester.tap(nihssPill);
      await tester.pumpAndSettle();

      expect(find.text('Level of Consciousness (LOC)'), findsOneWidget);
      expect(tester.takeException(), isNull);

      // Score NIHSS Item 1a = 1 ('Drowsy') on left -> right pane DecisionTreeTab updates in real time!
      final drowsyChip = find.text('Drowsy').first;
      await tester.ensureVisible(drowsyChip);
      await tester.pumpAndSettle();
      await tester.tap(drowsyChip);
      await tester.pumpAndSettle();

      expect(
        find.descendant(
          of: find.byKey(const Key('tree_status_nihss')),
          matching: find.textContaining('NIHSS: 1'),
        ),
        findsOneWidget,
      );
      expect(tester.takeException(), isNull);

      // Exercise Left | Split | Right 1-tap pane focus toggle
      final focusToggle = find.byKey(const Key('workspace_pane_focus_toggle'));
      await tester.tap(
        find.descendant(of: focusToggle, matching: find.text('Left')),
      );
      await tester.pumpAndSettle();
      expect(find.byType(DecisionTreeTab), findsNothing);
      expect(
        find.byKey(const Key('workspace_left_pane_switcher')),
        findsOneWidget,
      );

      await tester.tap(
        find.descendant(of: focusToggle, matching: find.text('Right')),
      );
      await tester.pumpAndSettle();
      expect(
        find.byKey(const Key('workspace_left_pane_switcher')),
        findsNothing,
      );
      expect(find.byType(DecisionTreeTab), findsOneWidget);
      final expandedTreeRect = tester.getRect(find.byType(DecisionTreeTab));
      expect(expandedTreeRect.left, closeTo(0.0, 0.5));
      expect(expandedTreeRect.right, closeTo(_kDualScreenSize.width, 0.5));

      await tester.tap(
        find.descendant(of: focusToggle, matching: find.text('Split')),
      );
      await tester.pumpAndSettle();
      expect(
        tester
            .getRect(find.byKey(const Key('workspace_left_pane_switcher')))
            .right,
        lessThanOrEqualTo(_kVerticalHingeBounds.left),
      );
      expect(
        tester.getRect(find.byType(DecisionTreeTab)).left,
        greaterThanOrEqualTo(_kVerticalHingeBounds.right),
      );
      expect(tester.takeException(), isNull);
    },
  );

  testWidgets(
    'Dual-Screen Hinge (840x844, hinge 408..432): Bedside Stimuli renders Examiner pane + Patient Plate pane + 180° flip toggle cleanly without straddling crease',
    (tester) async {
      final seedCase = _buildSeedAdultCase();
      await _pumpAdaptiveApp(
        tester,
        size: _kDualScreenSize,
        displayFeatures: _kDualScreenHingeFeatures,
        initialSettings: const PrivacySettings(
          hcpAttested: true,
          acceptedTosVersion: kCurrentTosVersion,
        ),
        seedCases: [seedCase],
      );

      // Open Dual-Screen Cockpit -> switch left pane to NIHSS & BATHE -> open Bedside Stimuli
      await tester.tap(
        find.byKey(const Key('home_open_dual_screen_cockpit_button')),
      );
      await tester.pumpAndSettle();
      await tester.tap(find.text('NIHSS & BATHE'));
      await tester.pumpAndSettle();

      await tester.tap(find.byTooltip('Bedside Stimuli (March 2025 NINDS)'));
      await tester.pumpAndSettle();

      final examinerPane = find.byKey(const Key('stimuli_dual_examiner_pane'));
      final patientPane = find.byKey(const Key('stimuli_dual_patient_pane'));
      expect(examinerPane, findsOneWidget);
      expect(patientPane, findsOneWidget);

      // Verify neither Examiner pane nor Patient Plate pane straddles the physical hinge
      final examinerRect = tester.getRect(examinerPane);
      final patientRect = tester.getRect(patientPane);
      expect(examinerRect.right, lessThanOrEqualTo(_kVerticalHingeBounds.left));
      expect(patientRect.left, greaterThanOrEqualTo(_kVerticalHingeBounds.right));

      // Verify 180° flip toggle starts unflipped (quarterTurns == 0), flips to 2, and resets to 0
      final rotatedFinder = find.byKey(const Key('stimuli_patient_rotated_box'));
      final flipButton = find.byKey(const Key('stimuli_flip_180_button'));
      expect(rotatedFinder, findsOneWidget);
      expect(flipButton, findsOneWidget);
      expect(tester.widget<RotatedBox>(rotatedFinder).quarterTurns, 0);
      expect(find.text('Flip 180°'), findsOneWidget);

      await tester.tap(flipButton);
      await tester.pumpAndSettle();
      expect(tester.widget<RotatedBox>(rotatedFinder).quarterTurns, 2);
      expect(find.text('Flipped 180° (Tap to Reset)'), findsOneWidget);
      expect(tester.takeException(), isNull);

      // Switch patient plate to Dysarthria Words while flipped -> renders CATERPILLAR cleanly
      await tester.tap(find.byKey(const Key('stimuli_dual_plate_words')));
      await tester.pumpAndSettle();
      expect(find.textContaining('CATERPILLAR'), findsWidgets);
      expect(tester.takeException(), isNull);

      // Reset 180° flip -> back to quarterTurns == 0, then close viewer cleanly
      await tester.tap(flipButton);
      await tester.pumpAndSettle();
      expect(tester.widget<RotatedBox>(rotatedFinder).quarterTurns, 0);

      await tester.tap(find.byTooltip('Close stimuli viewer'));
      await tester.pumpAndSettle();
      expect(examinerPane, findsNothing);
      expect(tester.takeException(), isNull);
    },
  );

  testWidgets(
    'Dual-Screen Hinge (840x844, hinge 408..432): HcpGateScreen 2-pane onboarding and RapidTimePickerSheet dock cleanly without straddling crease',
    (tester) async {
      await _pumpAdaptiveApp(
        tester,
        size: _kDualScreenSize,
        displayFeatures: _kDualScreenHingeFeatures,
      );

      // Dual-pane HCP Gate splits disclosures left and mandatory attestations right
      expect(find.byKey(const Key('hcp_gate_dual_pane_split')), findsOneWidget);
      final leftLogoRect =
          tester.getRect(find.byKey(const Key('hcp_gate_stwoke_logo')));
      final rightCheckboxRect =
          tester.getRect(find.byKey(const Key('tos_checkbox_hcp_cert')));
      expect(leftLogoRect.right, lessThanOrEqualTo(_kVerticalHingeBounds.left));
      expect(
        rightCheckboxRect.left,
        greaterThanOrEqualTo(_kVerticalHingeBounds.right),
      );

      // Complete onboarding
      await tester.tap(find.byKey(const Key('tos_checkbox_hcp_cert')));
      await tester.pumpAndSettle();
      await tester.tap(find.byKey(const Key('tos_checkbox_zero_phi')));
      await tester.pumpAndSettle();
      await tester.tap(find.byKey(const Key('tos_checkbox_terms_privacy')));
      await tester.pumpAndSettle();
      await tester.tap(find.byKey(const Key('tos_agree_enter_button')));
      await tester.pumpAndSettle();

      // Start new code stroke -> open RapidTimePickerSheet from Clock pane
      await tester.tap(find.text('New Stroke Code'));
      await tester.pumpAndSettle();
      await tester.tap(find.byKey(const Key('clock_lkw_tap_area')));
      await tester.pumpAndSettle();

      final pickerFinder = find.byType(RapidTimePickerSheet);
      expect(pickerFinder, findsOneWidget);
      final pickerRect = tester.getRect(pickerFinder);
      expect(pickerRect.width, lessThanOrEqualTo(520.0));
      // Must dock cleanly on one side of the vertical hinge (never straddle 408..432)
      final cleanlyLeft = pickerRect.right <= _kVerticalHingeBounds.left;
      final cleanlyRight = pickerRect.left >= _kVerticalHingeBounds.right;
      expect(cleanlyLeft || cleanlyRight, isTrue);

      await tester.tap(find.byKey(const Key('rapid_time_save_button')));
      await tester.pumpAndSettle();
      expect(pickerFinder, findsNothing);
      expect(tester.takeException(), isNull);
    },
  );

  testWidgets(
    'Zero RenderFlex overflow at 1.3x text scale + High-Contrast across Compact (390x844), Dual-Screen (840x844 + hinge), and Wide Landscape (1180x820)',
    (tester) async {
      final profiles = <({
        String name,
        Size size,
        List<ui.DisplayFeature> features,
        bool expectDualPane,
        bool expectExtendedRail,
      })>[
        (
          name: 'Compact 390x844',
          size: const Size(390, 844),
          features: const <ui.DisplayFeature>[],
          expectDualPane: false,
          expectExtendedRail: false,
        ),
        (
          name: 'Dual-Screen 840x844 + Hinge',
          size: _kDualScreenSize,
          features: _kDualScreenHingeFeatures,
          expectDualPane: true,
          expectExtendedRail: false,
        ),
        (
          name: 'Wide Landscape 1180x820',
          size: const Size(1180, 820),
          features: const <ui.DisplayFeature>[],
          expectDualPane: true,
          expectExtendedRail: true,
        ),
      ];

      for (final profile in profiles) {
        final seedCase = _buildSeedAdultCase(id: 'case_${profile.size.width.toInt()}');
        await _pumpAdaptiveApp(
          tester,
          size: profile.size,
          displayFeatures: profile.features,
          initialSettings: const PrivacySettings(
            hcpAttested: true,
            acceptedTosVersion: kCurrentTosVersion,
            highContrastMode: true,
            colorBlindMode: ColorBlindMode.protanopiaDeuteranopia,
            textScaleFactor: 1.3,
          ),
          seedCases: [seedCase],
        );

        expect(
          tester.takeException(),
          isNull,
          reason: '${profile.name}: Home Code Stroke overflow',
        );

        if (profile.expectDualPane) {
          final rail = tester.widget<NavigationRail>(
            find.byKey(const Key('home_nav_rail')),
          );
          expect(rail.extended, profile.expectExtendedRail);
        } else {
          expect(find.byKey(const Key('home_bottom_nav')), findsOneWidget);
        }

        // Flowsheets tab at 1.3x + High-Contrast
        if (profile.expectDualPane) {
          await tester.tap(find.byKey(const Key('home_nav_flowsheets')));
        } else {
          await tester.tap(find.text('Flowsheets'));
        }
        await tester.pumpAndSettle();
        expect(
          tester.takeException(),
          isNull,
          reason: '${profile.name}: Flowsheets overflow',
        );

        // Return to Code Stroke tab and open Settings
        if (profile.expectDualPane) {
          await tester.tap(find.byKey(const Key('home_nav_code_stroke')));
        } else {
          await tester.tap(find.text('Code Stroke'));
        }
        await tester.pumpAndSettle();

        if (profile.expectExtendedRail) {
          await tester.tap(find.text('Settings'));
        } else {
          await tester.tap(find.byTooltip('Settings & About'));
        }
        await tester.pumpAndSettle();
        expect(
          tester.takeException(),
          isNull,
          reason: '${profile.name}: Settings overflow',
        );
        if (profile.expectDualPane) {
          expect(
            find.byKey(const Key('settings_dual_pane_split')),
            findsOneWidget,
          );
        }

        // Pop back to Home and open Case Workspace
        await tester.pageBack();
        await tester.pumpAndSettle();

        if (profile.expectDualPane) {
          await tester.tap(
            find.byKey(const Key('home_open_dual_screen_cockpit_button')),
          );
        } else {
          final homeListScrollable = find
              .descendant(
                of: find.byKey(const Key('home_cases_list')),
                matching: find.byType(Scrollable),
              )
              .first;
          final caseCardFinder = find.byKey(Key('swipe_case_${seedCase.id}'));
          await tester.scrollUntilVisible(
            caseCardFinder,
            200,
            scrollable: homeListScrollable,
          );
          await tester.ensureVisible(caseCardFinder);
          await tester.pumpAndSettle();
          await tester.tap(caseCardFinder);
        }
        await tester.pumpAndSettle();
        expect(
          tester.takeException(),
          isNull,
          reason: '${profile.name}: Case Workspace initial overflow',
        );

        // Open RapidTimePickerSheet at 1.3x + High-Contrast
        await tester.tap(find.byKey(const Key('clock_lkw_tap_area')));
        await tester.pumpAndSettle();
        expect(
          tester.takeException(),
          isNull,
          reason: '${profile.name}: RapidTimePickerSheet overflow',
        );
        await tester.tap(find.byKey(const Key('rapid_time_save_button')));
        await tester.pumpAndSettle();

        // Open NIHSS & Bedside Stimuli at 1.3x + High-Contrast
        if (profile.expectDualPane) {
          await tester.tap(find.text('NIHSS & BATHE'));
        } else {
          await tester.tap(find.text('NIHSS'));
        }
        await tester.pumpAndSettle();
        expect(
          tester.takeException(),
          isNull,
          reason: '${profile.name}: NIHSS tab overflow',
        );

        await tester.tap(find.byTooltip('Bedside Stimuli (March 2025 NINDS)'));
        await tester.pumpAndSettle();
        expect(
          tester.takeException(),
          isNull,
          reason: '${profile.name}: Bedside Stimuli overflow',
        );
        if (profile.expectDualPane) {
          await tester.tap(find.byKey(const Key('stimuli_flip_180_button')));
          await tester.pumpAndSettle();
          expect(
            tester.takeException(),
            isNull,
            reason: '${profile.name}: Bedside Stimuli Flip 180° overflow',
          );
        }
        await tester.tap(find.byTooltip('Close stimuli viewer'));
        await tester.pumpAndSettle();

        // Compact mode: also visit Decision Tree tab at 1.3x + High-Contrast
        if (!profile.expectDualPane) {
          await tester.tap(find.text('Decision Tree'));
          await tester.pumpAndSettle();
          expect(
            tester.takeException(),
            isNull,
            reason: '${profile.name}: Decision Tree tab overflow',
          );
        }
      }
    },
  );
}
