import 'dart:io';

import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:stwoke/core/legal/legal_documents.dart';
import 'package:stwoke/core/media/local_plate_service.dart';
import 'package:stwoke/core/privacy/privacy_settings.dart';
import 'package:stwoke/core/speech/bedside_tts_service.dart';
import 'package:stwoke/core/widgets/rapid_time_picker_sheet.dart';
import 'package:stwoke/core/widgets/stwoke_brain_mark.dart';
import 'package:stwoke/data/repositories/case_repository.dart';
import 'package:stwoke/domain/models/nihss_models.dart';
import 'package:stwoke/main.dart';
import 'package:stwoke/state/app_providers.dart';

/// Valid 1x1 PNG image bytes for deterministic offline FileImage tests.
const List<int> _kTestPngBytes = <int>[
  0x89, 0x50, 0x4E, 0x47, 0x0D, 0x0A, 0x1A, 0x0A,
  0x00, 0x00, 0x00, 0x0D, 0x49, 0x48, 0x44, 0x52,
  0x00, 0x00, 0x00, 0x01, 0x00, 0x00, 0x00, 0x01,
  0x08, 0x06, 0x00, 0x00, 0x00, 0x1F, 0x15, 0xC4,
  0x89, 0x00, 0x00, 0x00, 0x0A, 0x49, 0x44, 0x41,
  0x54, 0x78, 0x9C, 0x63, 0x00, 0x01, 0x00, 0x00,
  0x05, 0x00, 0x01, 0x0D, 0x0A, 0x2D, 0xB4, 0x00,
  0x00, 0x00, 0x00, 0x49, 0x45, 0x4E, 0x44, 0xAE,
  0x42, 0x60, 0x82,
];

Future<PrivacySettingsStore> _pumpApp(
  WidgetTester tester, {
  Size size = const Size(390, 844),
  PrivacySettings? initialSettings,
  NoopBedsideTtsService? ttsService,
  FakeLocalPlateService? localPlateService,
}) async {
  tester.view.physicalSize = size;
  tester.view.devicePixelRatio = 1.0;
  addTearDown(tester.view.resetPhysicalSize);
  addTearDown(tester.view.resetDevicePixelRatio);

  SharedPreferences.setMockInitialValues({});
  final prefs = await SharedPreferences.getInstance();
  final settingsStore = PrivacySettingsStore(prefs);
  if (initialSettings != null) {
    await settingsStore.save(initialSettings);
  }
  final repo = SharedPrefsCaseRepository(prefs);
  final tts = ttsService ?? NoopBedsideTtsService();
  final plates = localPlateService ?? FakeLocalPlateService();

  await tester.pumpWidget(
    ProviderScope(
      overrides: [
        privacySettingsStoreProvider.overrideWithValue(settingsStore),
        caseRepositoryProvider.overrideWithValue(repo),
        bedsideTtsProvider.overrideWithValue(tts),
        localPlateServiceProvider.overrideWithValue(plates),
      ],
      child: const StwokeApp(),
    ),
  );
  await tester.pumpAndSettle();
  return settingsStore;
}

void main() {
  testWidgets(
    'Mandatory ToS & HCP Gate: blocks until all 3 checkboxes checked, opens offline ToS/Privacy viewers, persists version, then completes full clinical workflow',
    (tester) async {
      final store = await _pumpApp(tester, size: const Size(390, 844));

      // 1. Verify high-contrast emergency HCP-only banner & mandatory gate elements
      expect(find.text('HEALTHCARE PROFESSIONALS ONLY'), findsOneWidget);
      expect(
        find.textContaining('call 911 / emergency services'),
        findsOneWidget,
      );
      expect(find.text('Read Terms of Service'), findsOneWidget);
      expect(find.text('Read Privacy Policy'), findsOneWidget);

      final checkboxes = find.byType(CheckboxListTile);
      expect(checkboxes, findsNWidgets(3));

      // Verify offline Terms of Service modal viewer opens cleanly from gate
      await tester.ensureVisible(find.text('Read Terms of Service'));
      await tester.pumpAndSettle();
      await tester.tap(find.text('Read Terms of Service'));
      await tester.pumpAndSettle();
      expect(find.text('Terms of Service & Clinical Disclaimer'), findsOneWidget);
      expect(
        find.textContaining('Strictly for Healthcare Professionals Only'),
        findsWidgets,
      );
      expect(find.textContaining('520(o)(1)(E)'), findsNothing);
      expect(find.text('Copy GitHub URL'), findsOneWidget);
      await tester.tap(find.text('Close'));
      await tester.pumpAndSettle();

      // Verify offline Privacy Policy modal viewer opens cleanly from gate
      await tester.ensureVisible(find.text('Read Privacy Policy'));
      await tester.pumpAndSettle();
      await tester.tap(find.text('Read Privacy Policy'));
      await tester.pumpAndSettle();
      expect(find.text('Privacy Policy'), findsOneWidget);
      expect(find.textContaining('Data Not Collected'), findsWidgets);
      expect(find.text('Copy GitHub URL'), findsOneWidget);
      await tester.tap(find.text('Close'));
      await tester.pumpAndSettle();

      // Verify button is disabled with 0, 1, and 2 checkboxes checked
      final agreeBtnFinder = find.byKey(const Key('tos_agree_enter_button'));
      expect(
        tester.widget<FilledButton>(agreeBtnFinder).onPressed,
        isNull,
      );

      final cb1 = find.byKey(const Key('tos_checkbox_hcp_cert'));
      final cb2 = find.byKey(const Key('tos_checkbox_zero_phi'));
      final cb3 = find.byKey(const Key('tos_checkbox_terms_privacy'));

      await tester.ensureVisible(cb1);
      await tester.tap(cb1);
      await tester.pumpAndSettle();
      expect(
        tester.widget<FilledButton>(agreeBtnFinder).onPressed,
        isNull,
      );

      await tester.ensureVisible(cb2);
      await tester.tap(cb2);
      await tester.pumpAndSettle();
      expect(
        tester.widget<FilledButton>(agreeBtnFinder).onPressed,
        isNull,
      );

      // Check 3rd mandatory checkbox -> button becomes enabled
      await tester.ensureVisible(cb3);
      await tester.tap(cb3);
      await tester.pumpAndSettle();
      expect(
        tester.widget<FilledButton>(agreeBtnFinder).onPressed,
        isNotNull,
      );

      final enterBtn = find.text('I Agree & Enter Clinical Workspace');
      await tester.ensureVisible(enterBtn);
      await tester.tap(enterBtn);
      await tester.pumpAndSettle();

      // Verify persisted acceptance in SharedPreferences
      final saved = store.load();
      expect(saved.hcpAttested, isTrue);
      expect(saved.acceptedTosVersion, kCurrentTosVersion);
      expect(saved.hasAcceptedCurrentTos, isTrue);

      // 2. Verify Home screen shows Adult & Pediatric entry points
      expect(find.text('New Stroke Code'), findsOneWidget);
      expect(find.text('Pediatric'), findsOneWidget);
      await tester.tap(find.text('New Stroke Code'));
      await tester.pumpAndSettle();

      // 3. Opens directly onto Clock tab (Tab 0) inside Case #1; verify zero-keyboard scrollable wheel picker
      expect(find.text('Case #1'), findsOneWidget);
      expect(find.text('Last Known Well (LKW)'), findsOneWidget);
      expect(find.text('First Known Sick'), findsOneWidget);
      expect(find.text('Paged Time'), findsOneWidget);

      await tester.tap(find.byKey(const Key('clock_lkw_tap_area')));
      await tester.pumpAndSettle();
      expect(find.text('Today'), findsOneWidget);
      expect(find.text('Yesterday'), findsOneWidget);
      expect(find.text('Custom'), findsOneWidget);
      expect(find.text('2 Days Ago'), findsNothing);
      await tester.tap(find.byKey(const Key('rapid_time_day_yesterday')));
      await tester.pumpAndSettle();
      await tester.tap(find.byKey(const Key('rapid_time_day_today')));
      await tester.pumpAndSettle();
      await tester.tap(find.byKey(const Key('rapid_time_save_button')));
      await tester.pumpAndSettle();

      // 4. Jump via 1-tap CTA to NIHSS & BATHE (Tab 1) and verify 4-tab Bedside Stimuli viewer
      final continueToNihssBtn = find.byKey(
        const Key('clock_continue_to_nihss_button'),
      );
      await tester.ensureVisible(continueToNihssBtn);
      await tester.pumpAndSettle();
      await tester.tap(continueToNihssBtn);
      await tester.pumpAndSettle();
      expect(find.text('Level of Consciousness (LOC)'), findsOneWidget);

      await tester.tap(find.byTooltip('Bedside Stimuli (March 2025 NINDS)'));
      await tester.pumpAndSettle();
      expect(find.text('NIHSS Bedside Stimuli'), findsOneWidget);
      expect(find.text('Scene'), findsOneWidget);
      expect(find.text('Naming'), findsOneWidget);
      expect(find.text('Sentences'), findsOneWidget);
      expect(find.text('Words'), findsOneWidget);
      expect(find.text('Scene & Naming'), findsNothing);
      expect(find.textContaining('Apex Innovations'), findsNothing);
      expect(find.textContaining('stroke.nih.gov'), findsNothing);

      // Tab 0: Scene (original STWOKE plate in pinch-to-zoom InteractiveViewer + non-validated notice + 2 action chips)
      expect(find.byType(InteractiveViewer), findsOneWidget);
      final sceneImage = tester.widget<Image>(
        find.descendant(
          of: find.byType(InteractiveViewer),
          matching: find.byType(Image),
        ),
      );
      expect((sceneImage.image as AssetImage).assetName, kNihssStwokeSceneAsset);
      expect(
        find.textContaining('Not verified or validated'),
        findsOneWidget,
      );
      expect(
        find.textContaining('third-party copyright'),
        findsOneWidget,
      );
      expect(find.text('Open Official NINDS NIHSS'), findsOneWidget);
      expect(find.text('Use My Own Image'), findsOneWidget);

      // Tab 1: Naming (original STWOKE plate + non-validated notice + 2 action chips)
      await tester.ensureVisible(find.text('Naming'));
      await tester.pumpAndSettle();
      await tester.tap(find.text('Naming'));
      await tester.pumpAndSettle();
      expect(find.byType(InteractiveViewer), findsOneWidget);
      final namingImage = tester.widget<Image>(
        find.descendant(
          of: find.byType(InteractiveViewer),
          matching: find.byType(Image),
        ),
      );
      expect((namingImage.image as AssetImage).assetName, kNihssStwokeNamingAsset);
      expect(
        find.textContaining('Not verified or validated'),
        findsOneWidget,
      );
      expect(find.text('Open Official NINDS NIHSS'), findsOneWidget);
      expect(find.text('Use My Own Image'), findsOneWidget);

      // Tab 2: Sentences (March 2025 NINDS public domain)
      await tester.ensureVisible(find.text('Sentences'));
      await tester.pumpAndSettle();
      await tester.tap(find.text('Sentences'));
      await tester.pumpAndSettle();
      expect(find.textContaining('NIH/NINDS Public Domain'), findsOneWidget);

      // Tab 3: Words (March 2025 NINDS 7-word dysarthria list incl. CATERPILLAR)
      await tester.ensureVisible(find.text('Words'));
      await tester.pumpAndSettle();
      await tester.tap(find.text('Words'));
      await tester.pumpAndSettle();
      expect(find.textContaining('CATERPILLAR'), findsOneWidget);
      expect(find.textContaining('NIH/NINDS Public Domain'), findsOneWidget);

      await tester.tap(find.byTooltip('Close stimuli viewer'));
      await tester.pumpAndSettle();

      // 5. Switch to Decision Tree & verify Rapid IVT Exclusion Screen at the top
      await tester.tap(find.text('Decision Tree'));
      await tester.pumpAndSettle();
      final treeScrollable = find.descendant(
        of: find.byKey(const Key('decision_tree_list')),
        matching: find.byType(Scrollable),
      );
      expect(find.text('Rapid IVT Exclusion Screen'), findsOneWidget);

      // Tap ARIA absolute contraindication and verify immediate short-circuit jump to EVT
      final ariaFinder = find.textContaining('Amyloid-related imaging abnormalities (ARIA)');
      await tester.scrollUntilVisible(
        ariaFinder,
        250,
        scrollable: treeScrollable,
      );
      await tester.ensureVisible(ariaFinder);
      await tester.pumpAndSettle();
      await tester.tap(ariaFinder);
      await tester.pumpAndSettle();

      // Verify collapsed short-circuit banner & All 18 Relative & 9 Benefit > Risk drawer, plus EVT card
      await tester.scrollUntilVisible(
        find.textContaining('Short-circuited due to:'),
        -250,
        scrollable: treeScrollable,
      );
      expect(find.textContaining('ARIA'), findsWidgets);
      expect(
        find.text('All 18 Relative & 9 Benefit > Risk'),
        findsOneWidget,
      );

      await tester.scrollUntilVisible(
        find.text('Endovascular Thrombectomy (EVT · Figure 3)'),
        250,
        scrollable: treeScrollable,
      );
      expect(find.text('Endovascular Thrombectomy (EVT · Figure 3)'), findsOneWidget);

      // Trigger binary CT Bleed YES Stop-Gate and verify 2022 AHA/ASA ICH transition bundle
      final ichYes = find.byKey(const Key('ct_bleed_yes'));
      await tester.scrollUntilVisible(
        ichYes,
        -250,
        scrollable: treeScrollable,
      );
      await tester.ensureVisible(ichYes);
      await tester.pumpAndSettle();
      await tester.tap(ichYes);
      await tester.pumpAndSettle();
      await tester.scrollUntilVisible(
        find.textContaining('2022 AHA/ASA ICH Protocol'),
        -250,
        scrollable: treeScrollable,
      );
      expect(find.textContaining('2022 AHA/ASA ICH Protocol'), findsOneWidget);
      await tester.scrollUntilVisible(
        find.textContaining('STOP — Acute Intracranial Hemorrhage (ICH) Detected'),
        250,
        scrollable: treeScrollable,
      );
      expect(
        find.textContaining('STOP — Acute Intracranial Hemorrhage (ICH) Detected'),
        findsOneWidget,
      );

      expect(tester.takeException(), isNull);
    },
  );

  testWidgets(
    'Legacy hcpAttested without acceptedTosVersion re-prompts mandatory ToS gate',
    (tester) async {
      await _pumpApp(
        tester,
        size: const Size(390, 844),
        initialSettings: const PrivacySettings(
          hcpAttested: true,
          acceptedTosVersion: null,
        ),
      );

      expect(find.text('HEALTHCARE PROFESSIONALS ONLY'), findsOneWidget);
      expect(find.text('I Agree & Enter Clinical Workspace'), findsOneWidget);
      expect(find.text('New Stroke Code'), findsNothing);
      expect(tester.takeException(), isNull);
    },
  );

  testWidgets(
    'Settings & About: verifies 5 authoritative references, Legal & Store Compliance offline viewers, Adult-Only mode, and no dosing calculator UI',
    (tester) async {
      await _pumpApp(
        tester,
        size: const Size(390, 844),
        initialSettings: const PrivacySettings(
          hcpAttested: true,
          acceptedTosVersion: kCurrentTosVersion,
        ),
      );

      expect(find.text('Pediatric'), findsOneWidget);

      // Open Settings & About from Home AppBar
      await tester.tap(find.byTooltip('Settings & About'));
      await tester.pumpAndSettle();
      expect(find.text('Settings & About'), findsOneWidget);

      // Toggle Adult-Only mode (turn off Pediatric Stroke Section)
      final settingsScroll = find.byType(Scrollable).first;
      await tester.scrollUntilVisible(
        find.text('Enable Pediatric Stroke Section'),
        250,
        scrollable: settingsScroll,
      );
      await tester.tap(find.text('Enable Pediatric Stroke Section'));
      await tester.pumpAndSettle();

      // Scroll down to About & Clinical References and verify all 5 authoritative citations
      await tester.scrollUntilVisible(
        find.text('About & Clinical References'),
        300,
        scrollable: settingsScroll,
      );
      await tester.scrollUntilVisible(
        find.textContaining('GNU General Public License v3.0'),
        300,
        scrollable: settingsScroll,
      );

      expect(find.textContaining('Prabhakaran et al.'), findsOneWidget);
      expect(find.textContaining('10.1161/STR.0000000000000513'), findsOneWidget);
      expect(find.textContaining('Rev. 02/2025 (Ref ID 5540622)'), findsOneWidget);
      expect(find.textContaining('02/2018 AMI-only label is superseded'), findsOneWidget);
      expect(find.textContaining('Greenberg et al., 2022 AHA/ASA'), findsOneWidget);
      expect(find.textContaining('NINDS Know Stroke (March 2025, public domain)'), findsWidgets);
      expect(find.textContaining('Apex Innovations'), findsNothing);
      expect(find.textContaining('stroke.nih.gov'), findsNothing);
      expect(
        find.textContaining('Scene and object-naming plates are original, non-validated line art created with AI assistance for STWOKE.'),
        findsOneWidget,
      );
      expect(find.text(kNihssOfficialNinds2025Url), findsOneWidget);
      expect(find.textContaining(kNihssPrecariousPainterCitation), findsOneWidget);
      expect(
        find.byKey(const Key('settings_copy_official_ninds_link_button')),
        findsOneWidget,
      );
      expect(
        find.textContaining('Built with AI assistance (code, UI, and custom bedside illustrations).'),
        findsOneWidget,
      );
      expect(find.textContaining('PedNIHSS'), findsWidgets);
      expect(
        find.textContaining('Domínguez et al., Mayo Clin Proc. 2006;81(4):476–480'),
        findsOneWidget,
      );
      expect(find.textContaining('PMID: 16610567'), findsOneWidget);
      expect(
        find.textContaining('Prasad et al., Neurol India. 2012;60(1):40–44'),
        findsOneWidget,
      );
      expect(find.textContaining('PMID: 22406778'), findsOneWidget);
      expect(
        find.textContaining('Wiśniewski et al., PLoS ONE. 2021;16(4):e0249211'),
        findsOneWidget,
      );
      expect(find.textContaining('PMID: 33798218'), findsOneWidget);
      expect(
        find.textContaining('Kristensen et al., Sykepleien Forskning. 2020;15(82736):e-82736'),
        findsOneWidget,
      );
      expect(
        find.textContaining('Hussein et al., J Neurol Sci. 2015;357:152–156'),
        findsOneWidget,
      );
      expect(find.textContaining('PMID: 26210056'), findsOneWidget);
      expect(find.textContaining('Domínguez et al. (Stroke 2006)'), findsNothing);
      expect(find.textContaining('Montaner'), findsNothing);
      expect(find.textContaining('GNU General Public License v3.0'), findsOneWidget);

      // Scroll to Legal & Store Compliance section & verify offline viewers
      await tester.scrollUntilVisible(
        find.text('Privacy Policy'),
        300,
        scrollable: settingsScroll,
      );
      expect(find.text('Legal & Store Compliance'), findsOneWidget);
      expect(find.text('Accepted Terms: v$kCurrentTosVersion'), findsOneWidget);

      // Open offline Terms of Service from Settings
      await tester.ensureVisible(find.text('Terms of Service & Clinical Disclaimer'));
      await tester.pumpAndSettle();
      await tester.tap(find.text('Terms of Service & Clinical Disclaimer'));
      await tester.pumpAndSettle();
      final sheetScroll = find.descendant(
        of: find.byType(LegalDocumentSheet),
        matching: find.byType(Scrollable),
      );
      await tester.scrollUntilVisible(
        find.textContaining('Formal NIHSS & PedNIHSS Certification Required'),
        250,
        scrollable: sheetScroll,
      );
      expect(
        find.textContaining('Formal NIHSS & PedNIHSS Certification Required'),
        findsOneWidget,
      );
      await tester.tap(find.text('Close'));
      await tester.pumpAndSettle();

      // Open offline Privacy Policy from Settings
      await tester.ensureVisible(find.text('Privacy Policy'));
      await tester.pumpAndSettle();
      await tester.tap(find.text('Privacy Policy'));
      await tester.pumpAndSettle();
      expect(find.textContaining('Data Not Collected'), findsWidgets);
      await tester.tap(find.text('Close'));
      await tester.pumpAndSettle();

      // Confirm NO dosing calculator input fields exist
      expect(find.byType(TextField), findsNothing);
      expect(find.byType(TextFormField), findsNothing);

      // Navigate back to Home and confirm Pediatric button is hidden in Adult-Only mode
      await tester.pageBack();
      await tester.pumpAndSettle();
      expect(find.text('New Stroke Code'), findsOneWidget);
      expect(find.text('Pediatric'), findsNothing);

      expect(tester.takeException(), isNull);
    },
  );

  testWidgets(
    'Zero RenderFlex overflow at 1.3x text scale on 390x844 mobile portrait across Mandatory ToS Gate, Legal Sheets, Home, Settings, and Case Package',
    (tester) async {
      // 0. Mandatory ToS Gate + Offline Legal Sheets at 1.3x scale + High-Contrast + Color-Blind
      final plates13x = FakeLocalPlateService(launchResult: true);
      await _pumpApp(
        tester,
        size: const Size(390, 844),
        localPlateService: plates13x,
        initialSettings: const PrivacySettings(
          hcpAttested: false,
          highContrastMode: true,
          colorBlindMode: ColorBlindMode.protanopiaDeuteranopia,
          textScaleFactor: 1.3,
          enablePediatricSection: true,
        ),
      );
      expect(find.text('HEALTHCARE PROFESSIONALS ONLY'), findsOneWidget);
      expect(tester.takeException(), isNull);

      // Open Terms of Service sheet at 1.3x scale
      await tester.ensureVisible(find.text('Read Terms of Service'));
      await tester.pumpAndSettle();
      await tester.tap(find.text('Read Terms of Service'));
      await tester.pumpAndSettle();
      expect(tester.takeException(), isNull);
      await tester.tap(find.text('Close'));
      await tester.pumpAndSettle();

      // Open Privacy Policy sheet at 1.3x scale
      await tester.ensureVisible(find.text('Read Privacy Policy'));
      await tester.pumpAndSettle();
      await tester.tap(find.text('Read Privacy Policy'));
      await tester.pumpAndSettle();
      expect(tester.takeException(), isNull);
      await tester.tap(find.text('Close'));
      await tester.pumpAndSettle();

      // Accept all 3 mandatory checkboxes at 1.3x scale
      for (final key in const [
        Key('tos_checkbox_hcp_cert'),
        Key('tos_checkbox_zero_phi'),
        Key('tos_checkbox_terms_privacy'),
      ]) {
        await tester.ensureVisible(find.byKey(key));
        await tester.pumpAndSettle();
        await tester.tap(find.byKey(key));
        await tester.pumpAndSettle();
      }
      final agreeBtn = find.byKey(const Key('tos_agree_enter_button'));
      await tester.ensureVisible(agreeBtn);
      await tester.pumpAndSettle();
      await tester.tap(agreeBtn);
      await tester.pumpAndSettle();
      expect(tester.takeException(), isNull);

      // 1. Home screen at 1.3x scale (stacked Adult + Pediatric buttons)
      expect(find.text('New Stroke Code'), findsOneWidget);
      expect(find.text('Pediatric'), findsOneWidget);
      expect(tester.takeException(), isNull);

      // 2. Settings & About at 1.3x scale (switch to Tritanopia + scroll to Legal section)
      await tester.tap(find.byTooltip('Settings & About'));
      await tester.pumpAndSettle();
      expect(tester.takeException(), isNull);

      final settingsScroll = find.byType(Scrollable).first;
      await tester.scrollUntilVisible(
        find.text(ColorBlindMode.tritanopia.label),
        200,
        scrollable: settingsScroll,
      );
      await tester.ensureVisible(find.text(ColorBlindMode.tritanopia.label));
      await tester.pumpAndSettle();
      await tester.tap(find.text(ColorBlindMode.tritanopia.label));
      await tester.pumpAndSettle();
      expect(tester.takeException(), isNull);

      await tester.scrollUntilVisible(
        find.byKey(const Key('settings_copy_official_ninds_link_button')),
        300,
        scrollable: settingsScroll,
      );
      expect(find.text(kNihssOfficialNinds2025Url), findsOneWidget);
      expect(find.text('Copy official NINDS link'), findsOneWidget);
      expect(tester.takeException(), isNull);

      await tester.scrollUntilVisible(
        find.text('Legal & Store Compliance'),
        300,
        scrollable: settingsScroll,
      );
      expect(find.text('Accepted Terms: v$kCurrentTosVersion'), findsOneWidget);
      expect(tester.takeException(), isNull);

      await tester.pageBack();
      await tester.pumpAndSettle();

      // 3. Open Pediatric Case Package at 1.3x scale & check all 3 tabs
      await tester.tap(find.text('Pediatric'));
      await tester.pumpAndSettle();
      expect(tester.takeException(), isNull);

      // Intercept clipboard writes to verify 1-tap Copy official NINDS link button
      String? copiedClipboardText;
      TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger
          .setMockMethodCallHandler(SystemChannels.platform, (call) async {
        if (call.method == 'Clipboard.setData') {
          copiedClipboardText = (call.arguments as Map)['text'] as String?;
        }
        return null;
      });
      addTearDown(() {
        TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger
            .setMockMethodCallHandler(SystemChannels.platform, null);
      });

      // Clock tab (Tab 0 default) at 1.3x — including Optional Code Milestones expanded
      expect(find.text('Last Known Well (LKW)'), findsOneWidget);
      final clockScroll = find.descendant(
        of: find.byKey(const Key('clock_tab_list')),
        matching: find.byType(Scrollable),
      );
      await tester.scrollUntilVisible(
        find.byKey(const Key('clock_optional_milestones_tile')),
        200,
        scrollable: clockScroll,
      );
      await tester.tap(find.byKey(const Key('clock_optional_milestones_tile')));
      await tester.pumpAndSettle();
      expect(tester.takeException(), isNull);

      // Switch to NIHSS tab (Tab 1) + Bedside Stimuli sheet (all 4 tabs) at 1.3x
      await tester.tap(find.text('NIHSS'));
      await tester.pumpAndSettle();
      expect(tester.takeException(), isNull);

      await tester.tap(find.byTooltip('Bedside Stimuli (March 2025 NINDS)'));
      await tester.pumpAndSettle();
      final sceneImg13x = tester.widget<Image>(
        find.descendant(
          of: find.byType(InteractiveViewer),
          matching: find.byType(Image),
        ),
      );
      expect((sceneImg13x.image as AssetImage).assetName, kNihssStwokeSceneAsset);
      expect(
        find.textContaining('Not verified or validated'),
        findsOneWidget,
      );
      expect(find.byKey(const Key('open_official_ninds_link_scene')), findsOneWidget);
      expect(find.byKey(const Key('use_custom_image_scene')), findsOneWidget);
      await tester.tap(find.byKey(const Key('open_official_ninds_link_scene')));
      await tester.pumpAndSettle();
      expect(plates13x.openedUrls, contains(kNihssOfficialNinds2025Url));
      expect(tester.takeException(), isNull);

      await tester.ensureVisible(find.text('Naming'));
      await tester.pumpAndSettle();
      await tester.tap(find.text('Naming'));
      await tester.pumpAndSettle();
      final namingImg13x = tester.widget<Image>(
        find.descendant(
          of: find.byType(InteractiveViewer),
          matching: find.byType(Image),
        ),
      );
      expect((namingImg13x.image as AssetImage).assetName, kNihssStwokeNamingAsset);
      expect(
        find.textContaining('Not verified or validated'),
        findsOneWidget,
      );
      expect(find.byKey(const Key('open_official_ninds_link_naming')), findsOneWidget);
      expect(find.byKey(const Key('use_custom_image_naming')), findsOneWidget);
      // Verify fallback clipboard copy if external browser launch returns false
      plates13x.launchResult = false;
      copiedClipboardText = null;
      await tester.tap(find.byKey(const Key('open_official_ninds_link_naming')));
      await tester.pumpAndSettle();
      expect(plates13x.openedUrls.length, 2);
      expect(copiedClipboardText, kNihssOfficialNinds2025Url);
      expect(
        find.text('Could not open browser — copied official NINDS link to clipboard'),
        findsOneWidget,
      );
      expect(tester.takeException(), isNull);
      await tester.ensureVisible(find.text('Sentences'));
      await tester.pumpAndSettle();
      await tester.tap(find.text('Sentences'));
      await tester.pumpAndSettle();
      expect(tester.takeException(), isNull);
      await tester.ensureVisible(find.text('Words'));
      await tester.pumpAndSettle();
      await tester.tap(find.text('Words'));
      await tester.pumpAndSettle();
      expect(tester.takeException(), isNull);
      await tester.tap(find.byTooltip('Close stimuli viewer'));
      await tester.pumpAndSettle();

      // Scroll to bottom BATHE card inside NIHSS at 1.3x scale
      final pedsNihssScroll = find
          .descendant(
            of: find.byKey(const Key('nihss_items_list')),
            matching: find.byType(Scrollable),
          )
          .first;
      await tester.scrollUntilVisible(
        find.byKey(const Key('nihss_bathe_card')),
        350,
        scrollable: pedsNihssScroll,
      );
      expect(find.byKey(const Key('nihss_bathe_card')), findsOneWidget);
      expect(tester.takeException(), isNull);

      // Decision Tree tab (Pediatric) at 1.3x
      await tester.tap(find.text('Decision Tree'));
      await tester.pumpAndSettle();
      expect(tester.takeException(), isNull);

      // Select 6-17y pediatric age band & SCD alert at 1.3x
      final treeScrollable = find.descendant(
        of: find.byKey(const Key('decision_tree_list')),
        matching: find.byType(Scrollable),
      );
      await tester.scrollUntilVisible(
        find.text('6 – 17 y'),
        200,
        scrollable: treeScrollable,
      );
      await tester.ensureVisible(find.text('6 – 17 y'));
      await tester.pumpAndSettle();
      await tester.tap(find.text('6 – 17 y'));
      await tester.pumpAndSettle();
      expect(tester.takeException(), isNull);
    },
  );

  testWidgets(
    'Multilingual NIHSS & Offline TTS (EN, ES, HI, PL, NO, AR): EN default hides prompts, language menu switches locales, RTL Arabic renders cleanly, and zero overflow at 1.3x text scale on 390x844',
    (tester) async {
      final tts = NoopBedsideTtsService();
      await _pumpApp(
        tester,
        size: const Size(390, 844),
        ttsService: tts,
        initialSettings: const PrivacySettings(
          hcpAttested: true,
          acceptedTosVersion: kCurrentTosVersion,
          highContrastMode: true,
          textScaleFactor: 1.3,
        ),
      );

      await tester.tap(find.text('New Stroke Code'));
      await tester.pumpAndSettle();
      await tester.tap(find.text('NIHSS'));
      await tester.pumpAndSettle();
      expect(tester.takeException(), isNull);

      Future<void> selectNihssLang(String code) async {
        await tester.tap(find.byKey(const Key('nihss_lang_selector')));
        await tester.pumpAndSettle();
        await tester.tap(find.byKey(Key('nihss_lang_$code')));
        await tester.pumpAndSettle();
      }

      Future<void> selectStimuliLang(String code) async {
        await tester.tap(find.byKey(const Key('stimuli_lang_selector')));
        await tester.pumpAndSettle();
        await tester.tap(find.byKey(Key('stimuli_lang_$code')));
        await tester.pumpAndSettle();
      }

      // 1. Default mode is EN: no non-English prompts or notice banner shown
      expect(find.byKey(const Key('nihss_lang_selector')), findsOneWidget);
      expect(find.textContaining('bedside command aid'), findsNothing);
      expect(find.text('¿En qué mes estamos?'), findsNothing);
      expect(find.text('Abra y cierre los ojos.'), findsNothing);

      // 2. Switch to ES and verify banner + italicized prompt + ES TTS locale candidates
      await selectNihssLang('es');
      expect(tester.takeException(), isNull);
      expect(
        find.textContaining(
          'Español bedside command aid (offline on-device voice) — speaks commands only; does not replace a qualified medical interpreter.',
        ),
        findsOneWidget,
      );

      final nihssScroll = find.byKey(const Key('nihss_items_list'));
      final nihssScrollable = find
          .descendant(
            of: nihssScroll,
            matching: find.byType(Scrollable),
          )
          .first;
      await tester.scrollUntilVisible(
        find.text('Abra y cierre los ojos.'),
        200,
        scrollable: nihssScrollable,
      );
      await tester.ensureVisible(find.text('Abra y cierre los ojos.'));
      await tester.pumpAndSettle();
      expect(tester.takeException(), isNull);

      final esPromptText = tester.widget<Text>(find.text('Abra y cierre los ojos.'));
      expect(esPromptText.style?.fontStyle, FontStyle.italic);

      await tester.tap(find.byTooltip('Speak: Abra y cierre los ojos.'));
      await tester.pumpAndSettle();
      expect(tts.spokenPhrases, contains('Abra y cierre los ojos.'));
      expect(tts.spokenCalls.last.locales, const ['es-US', 'es-MX', 'es-ES', 'es']);
      expect(tester.takeException(), isNull);

      // 3. Switch to HI (Hindi) and verify Devanagari prompt + hi-IN TTS locale candidates
      await selectNihssLang('hi');
      expect(tester.takeException(), isNull);
      expect(find.textContaining('हिन्दी (Hindi) bedside command aid'), findsOneWidget);

      await tester.scrollUntilVisible(
        find.text('अपनी आँखें खोलिए और बंद कीजिए।'),
        -200,
        scrollable: nihssScrollable,
      );
      await tester.ensureVisible(find.text('अपनी आँखें खोलिए और बंद कीजिए।'));
      await tester.pumpAndSettle();
      await tester.tap(find.byTooltip('Speak: अपनी आँखें खोलिए और बंद कीजिए।'));
      await tester.pumpAndSettle();
      expect(tts.spokenCalls.last.text, 'अपनी आँखें खोलिए और बंद कीजिए।');
      expect(tts.spokenCalls.last.locales, const ['hi-IN', 'hi']);
      expect(tester.takeException(), isNull);

      // 4. Switch to AR (Arabic) and verify RTL rendering + ar-SA TTS locale + Stop button
      await selectNihssLang('ar');
      expect(tester.takeException(), isNull);
      expect(find.textContaining('العربية (Arabic) bedside command aid'), findsOneWidget);

      await tester.scrollUntilVisible(
        find.text('افتح عينيك وأغلقهما.'),
        -200,
        scrollable: nihssScrollable,
      );
      await tester.ensureVisible(find.text('افتح عينيك وأغلقهما.'));
      await tester.pumpAndSettle();

      final arPromptText = tester.widget<Text>(find.text('افتح عينيك وأغلقهما.'));
      expect(arPromptText.textDirection, TextDirection.rtl);
      expect(arPromptText.style?.fontStyle, FontStyle.italic);

      await tester.tap(find.byTooltip('Speak: افتح عينيك وأغلقهما.'));
      await tester.pumpAndSettle();
      expect(tts.spokenCalls.last.text, 'افتح عينيك وأغلقهما.');
      expect(tts.spokenCalls.last.locales, const ['ar-SA', 'ar-EG', 'ar-001', 'ar']);

      final stopsBefore = tts.stopCount;
      await tester.tap(find.byKey(const Key('nihss_tts_stop_button')));
      await tester.pumpAndSettle();
      expect(tts.stopCount, stopsBefore + 1);
      expect(tester.takeException(), isNull);

      // 5. Open Bedside Stimuli modal while AR is active -> Scene/Naming usable, Sentences/Words show factual Hussein 2015 note
      await tester.tap(find.byTooltip('Bedside Stimuli (March 2025 NINDS)'));
      await tester.pumpAndSettle();
      expect(tester.takeException(), isNull);
      expect(
        find.textContaining('Not verified or validated'),
        findsOneWidget,
      );

      await tester.tap(find.text('Sentences'));
      await tester.pumpAndSettle();
      expect(find.textContaining('Supplementary Material'), findsOneWidget);
      expect(find.textContaining('Hussein et al.'), findsWidgets);
      expect(tester.takeException(), isNull);

      await tester.tap(find.text('Words'));
      await tester.pumpAndSettle();
      expect(find.textContaining('Supplementary Material'), findsOneWidget);
      expect(tester.takeException(), isNull);

      // 6. Switch inside modal to ES -> Spanish Words (verbatim Fig 1) & 1-tap TTS replay
      await selectStimuliLang('es');
      expect(find.text('Mamá'), findsOneWidget);
      expect(find.text('Ta te ti'), findsOneWidget);
      expect(find.text('TA-TE-TI'), findsNothing);
      await tester.tap(find.byTooltip('Speak: Mamá'));
      await tester.pumpAndSettle();
      expect(tts.spokenCalls.last.text, 'Mamá');
      expect(tts.spokenCalls.last.locales, const ['es-US', 'es-MX', 'es-ES', 'es']);
      expect(tester.takeException(), isNull);

      await tester.tap(find.text('Sentences'));
      await tester.pumpAndSettle();
      expect(find.text('Usted sabe cómo'), findsOneWidget);
      expect(
        find.textContaining('Domínguez et al., Mayo Clin Proc. 2006;81(4):476–480'),
        findsOneWidget,
      );

      // 7. Switch inside modal to HI -> Verbatim Prasad 2012 Devanagari Sentences & Words
      await selectStimuliLang('hi');
      expect(find.text('तुम्हारा नाम क्या है ?'), findsOneWidget);
      expect(find.textContaining('Prasad et al., Neurol India. 2012;60(1):40–44'), findsOneWidget);
      await tester.tap(find.text('Words'));
      await tester.pumpAndSettle();
      expect(find.text('मामा'), findsOneWidget);
      expect(find.text('पच्चिस – छब्बिस'), findsOneWidget);
      expect(tester.takeException(), isNull);

      // 8. Switch inside modal to PL -> Verbatim Wiśniewski 2021 Polish Words & Sentences
      await selectStimuliLang('pl');
      expect(find.text('MAMA'), findsOneWidget);
      final plWordsScrollable = find.descendant(
        of: find.byType(ListView).last,
        matching: find.byType(Scrollable),
      );
      await tester.scrollUntilVisible(
        find.text('PRZECIWDESZCZOWY'),
        150,
        scrollable: plWordsScrollable,
      );
      expect(find.text('PRZECIWDESZCZOWY'), findsOneWidget);
      await tester.tap(find.text('Sentences'));
      await tester.pumpAndSettle();
      expect(find.text('WIESZ O TYM'), findsOneWidget);
      expect(find.textContaining('Wiśniewski et al., PLoS ONE. 2021'), findsOneWidget);
      expect(tester.takeException(), isNull);

      // 9. Switch inside modal to NO -> Verbatim Kristensen 2020 Norwegian Sentences & Words
      await selectStimuliLang('no');
      expect(find.text('DU VET HVORDAN'), findsOneWidget);
      expect(find.textContaining('Kristensen et al., Sykepleien Forskning. 2020'), findsOneWidget);
      await tester.tap(find.text('Words'));
      await tester.pumpAndSettle();
      expect(find.text('MAMMA'), findsOneWidget);
      final noWordsScrollable = find.descendant(
        of: find.byType(ListView).last,
        matching: find.byType(Scrollable),
      );
      await tester.scrollUntilVisible(
        find.text('BASKETBALLSPILLER'),
        150,
        scrollable: noWordsScrollable,
      );
      expect(find.text('STIKKELSBÆR'), findsOneWidget);
      expect(find.text('BASKETBALLSPILLER'), findsOneWidget);
      expect(tester.takeException(), isNull);

      // 10. Switch back to EN inside modal and confirm March 2025 NINDS English Words returns
      await selectStimuliLang('en');
      expect(find.textContaining('CATERPILLAR'), findsOneWidget);
      expect(find.text('STIKKELSBÆR'), findsNothing);
      expect(tester.takeException(), isNull);

      await tester.tap(find.byTooltip('Close stimuli viewer'));
      await tester.pumpAndSettle();

      // Confirm NIHSS tab synced back to EN (non-English notice banner hidden)
      expect(find.textContaining('bedside command aid'), findsNothing);

      // Verify Item 9 quick button opens Scene (tab 0) and Item 10 quick button opens Words (tab 3)
      await tester.scrollUntilVisible(
        find.text('Open Language Plates'),
        250,
        scrollable: nihssScrollable,
      );
      await tester.ensureVisible(find.text('Open Language Plates'));
      await tester.pumpAndSettle();
      await tester.tap(find.text('Open Language Plates'));
      await tester.pumpAndSettle();
      expect(
        find.textContaining('Not verified or validated'),
        findsOneWidget,
      );
      expect(tester.takeException(), isNull);
      await tester.tap(find.byTooltip('Close stimuli viewer'));
      await tester.pumpAndSettle();

      await tester.scrollUntilVisible(
        find.text('Open Word List'),
        250,
        scrollable: nihssScrollable,
      );
      await tester.ensureVisible(find.text('Open Word List'));
      await tester.pumpAndSettle();
      await tester.tap(find.text('Open Word List'));
      await tester.pumpAndSettle();
      expect(find.textContaining('Item 10 (Dysarthria · 7 Words):'), findsOneWidget);
      expect(tester.takeException(), isNull);
      await tester.tap(find.byTooltip('Close stimuli viewer'));
      await tester.pumpAndSettle();
      expect(tester.takeException(), isNull);
    },
  );

  testWidgets(
    'Interactive Antiplatelet Flowchart (2026 AHA Fig. 4) via Home Flowsheets tab: routes interactively across CHANCE/POINT, CHANCE 2 (CYP2C19), INSPIRES (24-72h athero), and SAPT with zero overflow at 1.3x text scale on 390x844',
    (tester) async {
      await _pumpApp(
        tester,
        size: const Size(390, 844),
        initialSettings: const PrivacySettings(
          hcpAttested: true,
          acceptedTosVersion: kCurrentTosVersion,
          highContrastMode: true,
          colorBlindMode: ColorBlindMode.protanopiaDeuteranopia,
          textScaleFactor: 1.3,
        ),
      );

      // Stroke Decision Trees card is removed from Code Stroke tab; switch via bottom NavigationBar to Flowsheets
      expect(find.byKey(const Key('home_decision_trees_hub_card')), findsNothing);
      expect(find.byKey(const Key('home_bottom_nav')), findsOneWidget);
      await tester.tap(find.byKey(const Key('home_nav_flowsheets')));
      await tester.pumpAndSettle();

      // Shared top AppBar remains consistent (single AppBar, StwokeBrainMark visible)
      expect(find.byType(AppBar), findsOneWidget);
      expect(find.byType(StwokeBrainMark), findsOneWidget);

      final hubScroll = find.descendant(
        of: find.byKey(const Key('decision_trees_hub_list')),
        matching: find.byType(Scrollable),
      );
      expect(find.byKey(const Key('hub_tree_antiplatelet')), findsOneWidget);
      expect(find.byKey(const Key('hub_tree_anticoagulation')), findsOneWidget);
      await tester.scrollUntilVisible(
        find.byKey(const Key('hub_tree_hyperlipidemia')),
        220,
        scrollable: hubScroll,
      );
      expect(find.byKey(const Key('hub_tree_blood_pressure')), findsOneWidget);
      expect(find.byKey(const Key('hub_tree_hyperlipidemia')), findsOneWidget);
      expect(tester.takeException(), isNull);

      // Scroll back to Antiplatelet card & enter Interactive Antiplatelet Decision Tree
      await tester.scrollUntilVisible(
        find.byKey(const Key('hub_tree_antiplatelet')),
        -220,
        scrollable: hubScroll,
      );
      await tester.ensureVisible(find.byKey(const Key('hub_tree_antiplatelet')));
      await tester.pumpAndSettle();
      await tester.tap(find.byKey(const Key('hub_tree_antiplatelet')));
      await tester.pumpAndSettle();
      expect(find.text('Antiplatelet Decision Tree'), findsOneWidget);

      final treeScrollable = find.descendant(
        of: find.byKey(const Key('standalone_antiplatelet_scroll')),
        matching: find.byType(Scrollable),
      );

      // Select LKN >= 24 hr -> Branch B: Athero (>50%) YES -> LKN 24-72 hr YES -> INSPIRES DAPT
      await tester.scrollUntilVisible(
        find.byKey(const Key('standalone_ap_lkn_over24')),
        180,
        scrollable: treeScrollable,
      );
      await tester.ensureVisible(find.byKey(const Key('standalone_ap_lkn_over24')));
      await tester.pumpAndSettle();
      await tester.tap(find.byKey(const Key('standalone_ap_lkn_over24')));
      await tester.pumpAndSettle();

      await tester.scrollUntilVisible(
        find.byKey(const Key('fig4_node_athero')),
        220,
        scrollable: treeScrollable,
      );
      expect(find.byKey(const Key('fig4_node_lkn24')), findsOneWidget);
      expect(find.byKey(const Key('fig4_node_athero')), findsOneWidget);
      expect(tester.takeException(), isNull);

      await tester.scrollUntilVisible(
        find.byKey(const Key('fig4_athero_yes')),
        200,
        scrollable: treeScrollable,
      );
      await tester.ensureVisible(find.byKey(const Key('fig4_athero_yes')));
      await tester.pumpAndSettle();
      await tester.tap(find.byKey(const Key('fig4_athero_yes')));
      await tester.pumpAndSettle();

      await tester.scrollUntilVisible(
        find.byKey(const Key('fig4_lkn24to72_yes')),
        200,
        scrollable: treeScrollable,
      );
      await tester.ensureVisible(find.byKey(const Key('fig4_lkn24to72_yes')));
      await tester.pumpAndSettle();
      await tester.tap(find.byKey(const Key('fig4_lkn24to72_yes')));
      await tester.pumpAndSettle();

      // Default NIHSS 0-3 satisfies NIHSS <= 5 -> immediately lands on INSPIRES DAPT
      await tester.scrollUntilVisible(
        find.byKey(const Key('fig4_terminal_late_inspires')),
        200,
        scrollable: treeScrollable,
      );
      expect(find.byKey(const Key('fig4_terminal_late_inspires')), findsOneWidget);
      expect(find.textContaining('INSPIRES'), findsWidgets);
      expect(
        find.textContaining('10.1161/STR.0000000000000513'),
        findsWidgets,
      );
      expect(tester.takeException(), isNull);

      // Switch Athero (>50%) to NO -> SAPT terminal box
      await tester.scrollUntilVisible(
        find.byKey(const Key('fig4_athero_no')),
        -200,
        scrollable: treeScrollable,
      );
      await tester.ensureVisible(find.byKey(const Key('fig4_athero_no')));
      await tester.pumpAndSettle();
      await tester.tap(find.byKey(const Key('fig4_athero_no')));
      await tester.pumpAndSettle();
      await tester.scrollUntilVisible(
        find.byKey(const Key('fig4_terminal_sapt_no_athero')),
        200,
        scrollable: treeScrollable,
      );
      expect(find.byKey(const Key('fig4_terminal_sapt_no_athero')), findsOneWidget);
      expect(tester.takeException(), isNull);

      // Tap LKN < 24 hr YES -> CHANCE/POINT + Rec 4.8.12 21d note
      await tester.scrollUntilVisible(
        find.byKey(const Key('fig4_lkn24_yes')),
        -200,
        scrollable: treeScrollable,
      );
      await tester.ensureVisible(find.byKey(const Key('fig4_lkn24_yes')));
      await tester.pumpAndSettle();
      await tester.tap(find.byKey(const Key('fig4_lkn24_yes')));
      await tester.pumpAndSettle();

      await tester.scrollUntilVisible(
        find.byKey(const Key('fig4_terminal_chance_point')),
        200,
        scrollable: treeScrollable,
      );
      expect(find.byKey(const Key('fig4_terminal_chance_point')), findsOneWidget);
      expect(find.textContaining('Rec 4.8.12'), findsWidgets);
      expect(find.textContaining('CHANCE / POINT'), findsWidgets);
      expect(tester.takeException(), isNull);

      // Tap optional dashed CYP2C19 LoF Carrier YES -> CHANCE 2 Ticagrelor + ASA x 21d
      await tester.scrollUntilVisible(
        find.byKey(const Key('fig4_cyp2c19_yes')),
        -200,
        scrollable: treeScrollable,
      );
      await tester.ensureVisible(find.byKey(const Key('fig4_cyp2c19_yes')));
      await tester.pumpAndSettle();
      await tester.tap(find.byKey(const Key('fig4_cyp2c19_yes')));
      await tester.pumpAndSettle();

      await tester.scrollUntilVisible(
        find.byKey(const Key('fig4_terminal_chance2')),
        200,
        scrollable: treeScrollable,
      );
      expect(find.byKey(const Key('fig4_terminal_chance2')), findsOneWidget);
      expect(find.textContaining('CHANCE 2'), findsWidgets);
      expect(find.textContaining('Ticagrelor + ASA × 21 days'), findsWidgets);
      expect(tester.takeException(), isNull);
    },
  );

  testWidgets(
    'Custom NIHSS Local Plates & Clickable Official NINDS Links: verifies plain-fact notice, browser launch, in-sheet & Settings upload/reset, FileImage rendering, and zero overflow at 1.3x text scale on 390x844',
    (tester) async {
      final tempDir = Directory.systemTemp.createTempSync('stwoke_plate_test_');
      addTearDown(() {
        if (tempDir.existsSync()) {
          tempDir.deleteSync(recursive: true);
        }
      });
      final customSceneFile = File('${tempDir.path}${Platform.pathSeparator}scene.png');
      final customNamingFile = File('${tempDir.path}${Platform.pathSeparator}naming.png');
      customSceneFile.writeAsBytesSync(_kTestPngBytes, flush: true);
      customNamingFile.writeAsBytesSync(_kTestPngBytes, flush: true);

      final fakePlates = FakeLocalPlateService(
        nextPickedPathsBySlot: {
          kCustomScenePlateSlot: customSceneFile.path,
          kCustomNamingPlateSlot: customNamingFile.path,
        },
        launchResult: true,
      );

      final store = await _pumpApp(
        tester,
        size: const Size(390, 844),
        localPlateService: fakePlates,
        initialSettings: const PrivacySettings(
          hcpAttested: true,
          acceptedTosVersion: kCurrentTosVersion,
          highContrastMode: true,
          textScaleFactor: 1.3,
        ),
      );

      // 1. Open Settings & verify NIHSS Visual Plates card + clickable NINDS buttons at 1.3x
      await tester.tap(find.byTooltip('Settings & About'));
      await tester.pumpAndSettle();
      final settingsScroll = find.byType(Scrollable).first;

      await tester.scrollUntilVisible(
        find.byKey(const Key('settings_nihss_visual_plates_card')),
        250,
        scrollable: settingsScroll,
      );
      expect(find.text('NIHSS Visual Plates (Scene & Naming)'), findsOneWidget);
      expect(find.textContaining('not verified or validated'), findsOneWidget);
      expect(find.textContaining('third-party copyright'), findsOneWidget);
      expect(find.text('Default unvalidated placeholder'), findsNWidgets(2));
      expect(tester.takeException(), isNull);

      // Click Open Official NINDS NIHSS PDF from the Visual Plates card
      await tester.scrollUntilVisible(
        find.byKey(const Key('settings_plates_open_official_ninds_button')),
        200,
        scrollable: settingsScroll,
      );
      await tester.ensureVisible(
        find.byKey(const Key('settings_plates_open_official_ninds_button')),
      );
      await tester.pumpAndSettle();
      await tester.tap(
        find.byKey(const Key('settings_plates_open_official_ninds_button')),
      );
      await tester.pumpAndSettle();
      expect(fakePlates.openedUrls, [kNihssOfficialNinds2025Url]);
      expect(tester.takeException(), isNull);

      // Upload custom Naming plate from Settings -> status updates & Reset button appears
      await tester.scrollUntilVisible(
        find.byKey(const Key('settings_upload_naming_plate_button')),
        200,
        scrollable: settingsScroll,
      );
      await tester.ensureVisible(
        find.byKey(const Key('settings_upload_naming_plate_button')),
      );
      await tester.pumpAndSettle();
      await tester.tap(
        find.byKey(const Key('settings_upload_naming_plate_button')),
      );
      await tester.pumpAndSettle();
      expect(fakePlates.pickedSlots, [kCustomNamingPlateSlot]);
      expect(store.load().customNamingImagePath, customNamingFile.path);
      expect(find.text('Custom local plate active (offline)'), findsOneWidget);
      expect(
        find.byKey(const Key('settings_reset_naming_plate_button')),
        findsOneWidget,
      );
      expect(tester.takeException(), isNull);

      // Verify About & References clickable Open button also calls openExternalUrl
      await tester.scrollUntilVisible(
        find.byKey(const Key('settings_open_official_ninds_link_button')),
        300,
        scrollable: settingsScroll,
      );
      await tester.ensureVisible(
        find.byKey(const Key('settings_open_official_ninds_link_button')),
      );
      await tester.pumpAndSettle();
      await tester.tap(
        find.byKey(const Key('settings_open_official_ninds_link_button')),
      );
      await tester.pumpAndSettle();
      expect(fakePlates.openedUrls.length, 2);
      expect(fakePlates.openedUrls.last, kNihssOfficialNinds2025Url);
      expect(tester.takeException(), isNull);

      // Navigate back to Home -> open Stroke Code -> switch to NIHSS -> open Bedside Stimuli sheet
      await tester.pageBack();
      await tester.pumpAndSettle();
      await tester.tap(find.text('New Stroke Code'));
      await tester.pumpAndSettle();
      await tester.tap(find.text('NIHSS'));
      await tester.pumpAndSettle();
      await tester.tap(find.byTooltip('Bedside Stimuli (March 2025 NINDS)'));
      await tester.pumpAndSettle();

      // 2. Scene tab starts on default placeholder -> tap Open Official NINDS NIHSS & Use My Own Image
      final defaultSceneImg = tester.widget<Image>(
        find.descendant(
          of: find.byType(InteractiveViewer),
          matching: find.byType(Image),
        ),
      );
      expect((defaultSceneImg.image as AssetImage).assetName, kNihssStwokeSceneAsset);
      expect(find.textContaining('Not verified or validated'), findsOneWidget);

      await tester.tap(find.byKey(const Key('open_official_ninds_link_scene')));
      await tester.pumpAndSettle();
      expect(fakePlates.openedUrls.length, 3);
      expect(fakePlates.openedUrls.last, kNihssOfficialNinds2025Url);

      await tester.tap(find.byKey(const Key('use_custom_image_scene')));
      await tester.pumpAndSettle();
      expect(fakePlates.pickedSlots, [kCustomNamingPlateSlot, kCustomScenePlateSlot]);
      expect(store.load().customSceneImagePath, customSceneFile.path);

      // Scene tab now renders Image.file with the local custom badge and zero overflow
      final customSceneImg = tester.widget<Image>(
        find.descendant(
          of: find.byType(InteractiveViewer),
          matching: find.byType(Image),
        ),
      );
      expect((customSceneImg.image as FileImage).file.path, customSceneFile.path);
      expect(
        find.text('Using your local custom plate · Change in Settings'),
        findsOneWidget,
      );
      expect(tester.takeException(), isNull);

      // 3. Naming tab already renders the custom image uploaded from Settings
      await tester.tap(find.text('Naming'));
      await tester.pumpAndSettle();
      final customNamingImg = tester.widget<Image>(
        find.descendant(
          of: find.byType(InteractiveViewer),
          matching: find.byType(Image),
        ),
      );
      expect((customNamingImg.image as FileImage).file.path, customNamingFile.path);
      expect(
        find.text('Using your local custom plate · Change in Settings'),
        findsOneWidget,
      );
      expect(tester.takeException(), isNull);

      // Close sheet -> go back to Settings -> Reset both plates to default
      await tester.tap(find.byTooltip('Close stimuli viewer'));
      await tester.pumpAndSettle();
      await tester.pageBack();
      await tester.pumpAndSettle();
      await tester.tap(find.byTooltip('Settings & About'));
      await tester.pumpAndSettle();

      final settingsScroll2 = find.byType(Scrollable).first;
      await tester.scrollUntilVisible(
        find.byKey(const Key('settings_reset_scene_plate_button')),
        250,
        scrollable: settingsScroll2,
      );
      await tester.ensureVisible(
        find.byKey(const Key('settings_reset_scene_plate_button')),
      );
      await tester.pumpAndSettle();
      await tester.tap(
        find.byKey(const Key('settings_reset_scene_plate_button')),
      );
      await tester.pumpAndSettle();

      await tester.scrollUntilVisible(
        find.byKey(const Key('settings_reset_naming_plate_button')),
        200,
        scrollable: settingsScroll2,
      );
      await tester.ensureVisible(
        find.byKey(const Key('settings_reset_naming_plate_button')),
      );
      await tester.pumpAndSettle();
      await tester.tap(
        find.byKey(const Key('settings_reset_naming_plate_button')),
      );
      await tester.pumpAndSettle();

      expect(store.load().customSceneImagePath, isNull);
      expect(store.load().customNamingImagePath, isNull);
      expect(
        fakePlates.deletedPaths,
        containsAll([customSceneFile.path, customNamingFile.path]),
      );
      expect(find.text('Default unvalidated placeholder'), findsNWidgets(2));
      expect(tester.takeException(), isNull);
    },
  );

  testWidgets(
    'Bedside UX Redesign: Clock-first tab order, uncluttered Clock layout, NIHSS + Table 4 BATHE 2-way sync, Home card timestamp & scrub, zero TextFields, and zero overflow at 1.3x on 390x844',
    (tester) async {
      await _pumpApp(
        tester,
        size: const Size(390, 844),
        initialSettings: const PrivacySettings(
          hcpAttested: true,
          acceptedTosVersion: kCurrentTosVersion,
          highContrastMode: true,
          textScaleFactor: 1.3,
          use24HourClock: false,
        ),
      );

      // Zero free-text inputs anywhere on Home
      expect(find.byType(TextField), findsNothing);
      expect(find.byType(TextFormField), findsNothing);

      // 1. Start New Stroke Code -> lands directly on Tab 0: Clock
      await tester.tap(find.text('New Stroke Code'));
      await tester.pumpAndSettle();
      expect(tester.takeException(), isNull);

      // Verify clean navigation bar labels in exact Clock -> NIHSS -> Decision Tree order
      final navBar = tester.widget<NavigationBar>(find.byType(NavigationBar));
      expect(navBar.selectedIndex, 0);
      expect(
        navBar.destinations
            .map((d) => (d as NavigationDestination).label)
            .toList(),
        ['Clock', 'NIHSS', 'Decision Tree'],
      );

      // Verify clean Clock tab hierarchy with zero developer jargon
      expect(find.text('Last Known Well (LKW)'), findsOneWidget);
      expect(find.text('Tap to set LKW time'), findsOneWidget);
      expect(find.text('Wake-Up / Unknown Onset'), findsOneWidget);
      expect(find.text('First Known Sick'), findsOneWidget);
      expect(find.text('Paged Time'), findsOneWidget);
      expect(find.textContaining('Scrollable Wheel'), findsNothing);
      expect(find.textContaining('Categorical Window Override'), findsNothing);

      // Optional Code Milestones is collapsed by default (Bedside Arrival hidden until expanded)
      final clockScroll = find.descendant(
        of: find.byKey(const Key('clock_tab_list')),
        matching: find.byType(Scrollable),
      );
      await tester.scrollUntilVisible(
        find.text('Optional Code Milestones'),
        220,
        scrollable: clockScroll,
      );
      expect(find.text('Manual Time Window'), findsOneWidget);
      expect(find.text('Optional Code Milestones'), findsOneWidget);
      expect(find.text('Bedside Arrival'), findsNothing);

      // Expand Optional Code Milestones -> shows milestone rows & elapsed pills cleanly
      final milestonesTile = find.byKey(
        const Key('clock_optional_milestones_tile'),
      );
      await tester.ensureVisible(milestonesTile);
      await tester.pumpAndSettle();
      await tester.tap(find.text('Optional Code Milestones'));
      await tester.pumpAndSettle();
      await tester.scrollUntilVisible(
        find.text('Bedside Arrival'),
        180,
        scrollable: clockScroll,
      );
      expect(find.text('Bedside Arrival'), findsOneWidget);
      expect(tester.takeException(), isNull);

      // Set LKW to Now -> jumps to < 4.5 h window, then use 1-tap CTA to jump to Tab 1 (NIHSS)
      final lkwNowBtn = find.byKey(const Key('clock_lkw_now_button'));
      await tester.scrollUntilVisible(
        lkwNowBtn,
        -250,
        scrollable: clockScroll,
      );
      await tester.ensureVisible(lkwNowBtn);
      await tester.pumpAndSettle();
      await tester.tap(lkwNowBtn);
      await tester.pumpAndSettle();
      expect(find.textContaining('< 4.5 h'), findsWidgets);

      final toNihssBtn = find.byKey(
        const Key('clock_continue_to_nihss_button'),
      );
      await tester.scrollUntilVisible(
        toNihssBtn,
        200,
        scrollable: clockScroll,
      );
      await tester.ensureVisible(toNihssBtn);
      await tester.pumpAndSettle();
      await tester.tap(toNihssBtn);
      await tester.pumpAndSettle();
      expect(
        tester.widget<NavigationBar>(find.byType(NavigationBar)).selectedIndex,
        1,
      );
      expect(tester.takeException(), isNull);

      // 2. Scroll to bottom of NIHSS -> verify 2026 AHA Table 4 BATHE card & 2-way sync
      final nihssScroll = find
          .descendant(
            of: find.byKey(const Key('nihss_items_list')),
            matching: find.byType(Scrollable),
          )
          .first;
      await tester.scrollUntilVisible(
        find.byKey(const Key('nihss_bathe_card')),
        350,
        scrollable: nihssScroll,
      );
      expect(
        find.text('Disabling Symptom Assessment (2026 AHA Table 4 BATHE)'),
        findsOneWidget,
      );
      expect(
        find.textContaining('Bathing/dressing · Ambulating · Toileting · Hygiene · Eating'),
        findsOneWidget,
      );

      // Tap YES — Disabling & select Aphasia landmark, then jump via bottom CTA to Tab 2 (2026 Tree)
      final batheYesBtn = find.byKey(const Key('nihss_bathe_yes_button'));
      await tester.scrollUntilVisible(
        batheYesBtn,
        200,
        scrollable: nihssScroll,
      );
      await tester.ensureVisible(batheYesBtn);
      await tester.pumpAndSettle();
      await tester.tap(batheYesBtn);
      await tester.pumpAndSettle();

      final nihssAphasiaChip = find.descendant(
        of: find.byKey(const Key('nihss_bathe_card')),
        matching: find.text('Aphasia'),
      );
      await tester.scrollUntilVisible(
        nihssAphasiaChip,
        200,
        scrollable: nihssScroll,
      );
      await tester.ensureVisible(nihssAphasiaChip);
      await tester.pumpAndSettle();
      await tester.tap(nihssAphasiaChip);
      await tester.pumpAndSettle();

      final toTreeBtn = find.byKey(const Key('nihss_continue_to_tree_button'));
      await tester.scrollUntilVisible(
        toTreeBtn,
        220,
        scrollable: nihssScroll,
      );
      await tester.ensureVisible(toTreeBtn);
      await tester.pumpAndSettle();
      await tester.tap(toTreeBtn);
      await tester.pumpAndSettle();
      expect(
        tester.widget<NavigationBar>(find.byType(NavigationBar)).selectedIndex,
        2,
      );
      expect(tester.takeException(), isNull);

      // Verify read-only BATHE status pill synced in DecisionTreeTab (NO duplicate BATHE card!)
      expect(find.byKey(const Key('tree_status_bathe')), findsOneWidget);
      expect(
        find.descendant(
          of: find.byKey(const Key('tree_status_bathe')),
          matching: find.textContaining('Disabling'),
        ),
        findsOneWidget,
      );
      expect(find.textContaining('Is the Deficit Clearly Disabling?'), findsNothing);
      expect(find.byKey(const Key('antiplatelet_flowchart_card')), findsNothing);

      // Zero free-text TextFields anywhere inside Case Workspace when Anticoagulant is unset/No
      expect(find.byType(TextField), findsNothing);
      expect(find.byType(TextFormField), findsNothing);

      // 3. Return to Home -> verify memory-friendly Case #1 · Today <time> header & NO < 4.5 h tag clutter
      await tester.pageBack();
      await tester.pumpAndSettle();
      expect(find.textContaining('Case #1 · Today '), findsOneWidget);
      expect(find.text('< 4.5 h'), findsNothing);
      expect(tester.takeException(), isNull);

      // Re-open Case #1 -> De-Identify Now (Scrub Exact Clock Times) -> Home shows Case #1 · Times Scrubbed
      await tester.tap(find.textContaining('Case #1 · Today '));
      await tester.pumpAndSettle();
      final clockScroll2 = find.descendant(
        of: find.byKey(const Key('clock_tab_list')),
        matching: find.byType(Scrollable),
      );
      final deidentifyBtn = find.byKey(const Key('clock_deidentify_button'));
      await tester.scrollUntilVisible(
        deidentifyBtn,
        250,
        scrollable: clockScroll2,
      );
      await tester.ensureVisible(deidentifyBtn);
      await tester.pumpAndSettle();
      await tester.tap(deidentifyBtn);
      await tester.pumpAndSettle();

      await tester.pageBack();
      await tester.pumpAndSettle();
      expect(find.text('Case #1 · Times Scrubbed'), findsOneWidget);
      expect(tester.takeException(), isNull);
    },
  );

  testWidgets(
    'RapidTimePickerSheet: blocks saving future timestamps with inline warning + Set to Now recovery, and supports Custom calendar date at 1.3x scale',
    (tester) async {
      tester.view.physicalSize = const Size(390, 844);
      tester.view.devicePixelRatio = 1.0;
      addTearDown(tester.view.resetPhysicalSize);
      addTearDown(tester.view.resetDevicePixelRatio);

      final fixedNow = DateTime(2026, 12, 4, 14, 30);
      DateTime? savedResult;

      await tester.pumpWidget(
        MaterialApp(
          theme: ThemeData.dark(),
          builder: (context, child) => MediaQuery(
            data: MediaQuery.of(context).copyWith(
              textScaler: const TextScaler.linear(1.3),
            ),
            child: child!,
          ),
          home: Scaffold(
            body: Builder(
              builder: (ctx) => Center(
                child: FilledButton(
                  onPressed: () async {
                    savedResult = await RapidTimePickerSheet.show(
                      ctx,
                      title: 'Last Known Well (LKW)',
                      initialDateTime: DateTime(2026, 12, 4, 16, 45),
                      use24HourClock: false,
                      nowProvider: () => fixedNow,
                    );
                  },
                  child: const Text('Open Picker'),
                ),
              ),
            ),
          ),
        ),
      );

      await tester.tap(find.text('Open Picker'));
      await tester.pumpAndSettle();

      // Header, Today/Yesterday/Custom segments (no 2 Days Ago), and future-time block
      expect(find.text('Set Time'), findsOneWidget);
      expect(find.text('Today'), findsOneWidget);
      expect(find.text('Yesterday'), findsOneWidget);
      expect(find.text('Custom'), findsOneWidget);
      expect(find.text('2 Days Ago'), findsNothing);

      expect(find.byKey(const Key('rapid_time_future_warning')), findsOneWidget);
      expect(find.text('Time cannot be in the future'), findsOneWidget);
      expect(
        tester
            .widget<FilledButton>(find.byKey(const Key('rapid_time_save_button')))
            .onPressed,
        isNull,
      );
      expect(tester.takeException(), isNull);

      // Tapping Yesterday makes 4:45 PM valid (in the past) and enables Save
      await tester.tap(find.byKey(const Key('rapid_time_day_yesterday')));
      await tester.pumpAndSettle();
      expect(find.byKey(const Key('rapid_time_future_warning')), findsNothing);
      expect(
        tester
            .widget<FilledButton>(find.byKey(const Key('rapid_time_save_button')))
            .onPressed,
        isNotNull,
      );

      // Back to Today -> future warning reappears; 1-tap Set to Now resolves it & enables Save
      await tester.tap(find.byKey(const Key('rapid_time_day_today')));
      await tester.pumpAndSettle();
      expect(find.byKey(const Key('rapid_time_future_warning')), findsOneWidget);

      await tester.tap(find.byKey(const Key('rapid_time_set_to_now_button')));
      await tester.pumpAndSettle();
      expect(find.byKey(const Key('rapid_time_future_warning')), findsNothing);
      expect(
        tester
            .widget<FilledButton>(find.byKey(const Key('rapid_time_save_button')))
            .onPressed,
        isNotNull,
      );

      // Tapping Custom opens Flutter's date picker; selecting Dec 1 updates the chip to "Dec 1"
      await tester.tap(find.byKey(const Key('rapid_time_day_custom')));
      await tester.pumpAndSettle();
      expect(find.text('Select date (up to 30 days ago)'), findsOneWidget);
      await tester.tap(
        find.descendant(
          of: find.byType(DatePickerDialog),
          matching: find.text('1'),
        ),
      );
      await tester.pumpAndSettle();
      await tester.tap(
        find.descendant(
          of: find.byType(DatePickerDialog),
          matching: find.text('OK'),
        ),
      );
      await tester.pumpAndSettle();
      expect(find.text('Dec 1'), findsOneWidget);

      // Save custom date + time
      await tester.tap(find.byKey(const Key('rapid_time_save_button')));
      await tester.pumpAndSettle();
      expect(savedResult, DateTime(2026, 12, 1, 14, 30));
      expect(tester.takeException(), isNull);
    },
  );

  testWidgets(
    'Fast-Exclusion 2026 Decision Tree: auto-pulled LKW strip with Clock jump, binary CT bleed gate, objective lab/BP 1-tap short-circuiting, high-yield relative amber chips, and zero overflow at 1.3x on 390x844',
    (tester) async {
      await _pumpApp(
        tester,
        size: const Size(390, 844),
        initialSettings: const PrivacySettings(
          hcpAttested: true,
          acceptedTosVersion: kCurrentTosVersion,
          highContrastMode: true,
          colorBlindMode: ColorBlindMode.protanopiaDeuteranopia,
          textScaleFactor: 1.3,
        ),
      );

      // Start a fresh Adult Stroke Code, mark BATHE = Disabling on NIHSS tab, then jump to Decision Tree
      await tester.tap(find.text('New Stroke Code'));
      await tester.pumpAndSettle();
      await tester.tap(find.text('NIHSS'));
      await tester.pumpAndSettle();
      final nihssScroll = find
          .descendant(
            of: find.byKey(const Key('nihss_items_list')),
            matching: find.byType(Scrollable),
          )
          .first;
      await tester.scrollUntilVisible(
        find.byKey(const Key('nihss_bathe_yes_button')),
        350,
        scrollable: nihssScroll,
      );
      await tester.ensureVisible(find.byKey(const Key('nihss_bathe_yes_button')));
      await tester.pumpAndSettle();
      await tester.tap(find.byKey(const Key('nihss_bathe_yes_button')));
      await tester.pumpAndSettle();

      await tester.tap(find.text('Decision Tree'));
      await tester.pumpAndSettle();
      expect(tester.takeException(), isNull);

      final treeScrollable = find.descendant(
        of: find.byKey(const Key('decision_tree_list')),
        matching: find.byType(Scrollable),
      );

      // 1. Auto-pulled synced context strip: NO duplicate 6-chip time window selector on Decision Tree
      expect(find.byKey(const Key('decision_tree_synced_strip')), findsOneWidget);
      expect(find.textContaining('Not set'), findsOneWidget);
      expect(find.byKey(const Key('tree_set_time_in_clock_chip')), findsOneWidget);
      expect(find.text('Set Time in Clock →'), findsOneWidget);
      expect(find.text('4.5 – 6 h'), findsNothing);
      expect(find.text('6 – 9 h'), findsNothing);
      expect(find.text('9 – 24 h'), findsNothing);
      expect(find.text('> 24 h'), findsNothing);
      expect(find.text('Wake-Up / Unk'), findsNothing);

      // Tap 1-tap 'Set Time in Clock →' -> jumps back to Tab 0 (Clock), set LKW to Now, return to Decision Tree
      await tester.tap(find.byKey(const Key('tree_set_time_in_clock_chip')));
      await tester.pumpAndSettle();
      expect(
        tester.widget<NavigationBar>(find.byType(NavigationBar)).selectedIndex,
        0,
      );
      await tester.tap(find.byKey(const Key('clock_lkw_now_button')));
      await tester.pumpAndSettle();

      await tester.tap(find.text('Decision Tree'));
      await tester.pumpAndSettle();
      expect(find.byKey(const Key('tree_set_time_in_clock_chip')), findsNothing);
      expect(
        find.descendant(
          of: find.byKey(const Key('tree_status_lkw')),
          matching: find.textContaining('< 4.5 h'),
        ),
        findsOneWidget,
      );
      expect(tester.takeException(), isNull);

      // 2. Single clean binary 'Intracranial Bleed on CT?' [ No ] [ YES ] toggle (unselected initially)
      expect(find.text('Intracranial Bleed on CT?'), findsOneWidget);
      expect(find.byKey(const Key('ct_bleed_no')), findsOneWidget);
      expect(find.byKey(const Key('ct_bleed_yes')), findsOneWidget);
      expect(find.text('NCCT / MRI: No ICH'), findsNothing);
      expect(find.text('NCCT / MRI: ICH PRESENT'), findsNothing);
      expect(find.byKey(const Key('tree_poc_glucose_chip')), findsOneWidget);

      // Tap YES -> immediately triggers 2022 AHA/ASA ICH Stop-Gate Card
      await tester.tap(find.byKey(const Key('ct_bleed_yes')));
      await tester.pumpAndSettle();
      expect(find.textContaining('2022 AHA/ASA ICH Protocol'), findsOneWidget);
      expect(
        find.textContaining('STOP — Acute Intracranial Hemorrhage (ICH) Detected'),
        findsOneWidget,
      );
      expect(find.byKey(const Key('rapid_exclusion_card')), findsNothing);
      expect(tester.takeException(), isNull);

      // Tap No -> exits ICH Stop-Gate and immediately brings Rapid IVT Exclusion Screen to the top
      await tester.tap(find.byKey(const Key('ct_bleed_no')));
      await tester.pumpAndSettle();
      // Confirm mandatory POC blood glucose check (§4.6.1 Rec 5)
      await tester.tap(find.byKey(const Key('tree_poc_glucose_chip')));
      await tester.pumpAndSettle();
      expect(find.byKey(const Key('rapid_exclusion_card')), findsOneWidget);
      expect(find.byKey(const Key('rapid_exclusion_row_a')), findsOneWidget);
      expect(find.byKey(const Key('rapid_exclusion_row_b')), findsOneWidget);
      expect(find.byKey(const Key('rapid_exclusion_row_c')), findsOneWidget);
      expect(tester.takeException(), isNull);

      // 3. Objective Lab & Vital Instant-Exclusion Chips (INR > 1.7, Platelets < 100k, BP > 185/110)
      for (final testCase in const [
        (
          key: Key('exclusion_chip_lab_inr_gt_1_7'),
          label: 'INR > 1.7',
          cited: 'INR > 1.7 (2026 AHA Table 8)',
        ),
        (
          key: Key('exclusion_chip_lab_plt_lt_100k'),
          label: 'Platelets < 100k',
          cited: 'Platelets < 100,000/mm³ (2026 AHA Table 8)',
        ),
        (
          key: Key('exclusion_chip_vital_bp_refractory'),
          label: 'BP > 185/110 (Refractory)',
          cited: 'Refractory BP > 185/110 mmHg (2026 AHA Sec 4.3)',
        ),
      ]) {
        await tester.scrollUntilVisible(
          find.byKey(testCase.key),
          -250,
          scrollable: treeScrollable,
        );
        await tester.ensureVisible(find.byKey(testCase.key));
        await tester.pumpAndSettle();
        expect(find.text(testCase.label), findsOneWidget);

        await tester.tap(find.byKey(testCase.key));
        await tester.pumpAndSettle();
        expect(tester.takeException(), isNull);

        // Immediately jumped toward EVT; verify EVT card is reachable & scroll up to verdict + short-circuit banner
        expect(
          find.text('Endovascular Thrombectomy (EVT · Figure 3)'),
          findsOneWidget,
        );
        await tester.scrollUntilVisible(
          find.textContaining('IVT CONTRAINDICATED'),
          -250,
          scrollable: treeScrollable,
        );
        expect(find.textContaining('IVT CONTRAINDICATED'), findsOneWidget);
        expect(find.textContaining(testCase.cited), findsWidgets);

        await tester.scrollUntilVisible(
          find.textContaining('Short-circuited due to:'),
          -250,
          scrollable: treeScrollable,
        );
        expect(find.textContaining('Short-circuited due to:'), findsOneWidget);
        expect(find.textContaining(testCase.cited), findsWidgets);

        // Expand Rapid Exclusion Screen again and unselect chip to test next one
        await tester.scrollUntilVisible(
          find.byKey(const Key('rapid_exclusion_edit_toggle')),
          -250,
          scrollable: treeScrollable,
        );
        await tester.ensureVisible(find.byKey(const Key('rapid_exclusion_edit_toggle')));
        await tester.pumpAndSettle();
        await tester.tap(find.byKey(const Key('rapid_exclusion_edit_toggle')));
        await tester.pumpAndSettle();

        await tester.ensureVisible(find.byKey(testCase.key));
        await tester.pumpAndSettle();
        await tester.tap(find.byKey(testCase.key));
        await tester.pumpAndSettle();
        expect(tester.takeException(), isNull);
      }

      // Tap big emerald 'NONE PRESENT — CLEAR FOR IVT'
      await tester.scrollUntilVisible(
        find.byKey(const Key('clear_for_ivt_button')),
        250,
        scrollable: treeScrollable,
      );
      await tester.ensureVisible(find.byKey(const Key('clear_for_ivt_button')));
      await tester.pumpAndSettle();
      await tester.tap(find.byKey(const Key('clear_for_ivt_button')));
      await tester.pumpAndSettle();
      expect(tester.takeException(), isNull);

      // 4. Row C — High-Yield Amber Relative Exclusions Quick Strip (does NOT short-circuit IVT!)
      for (final relLabel in const [
        'GI/GU Bleed ≤ 21d',
        'Prior ICH',
        'Ischemic Stroke ≤ 3 mo',
        'DOAC < 48 h',
        'TBI/Neurosurg 14d–3mo [FDA ≤2mo]',
      ]) {
        await tester.scrollUntilVisible(
          find.text(relLabel),
          200,
          scrollable: treeScrollable,
        );
        expect(find.text(relLabel), findsOneWidget);
      }

      // Tap DOAC < 48 h & TBI/Neurosurg 14d-3mo -> flags cautions WITHOUT stopping IVT
      await tester.ensureVisible(find.byKey(const Key('relative_quick_doac_exposure_lt48h')));
      await tester.pumpAndSettle();
      await tester.tap(find.byKey(const Key('relative_quick_doac_exposure_lt48h')));
      await tester.pumpAndSettle();

      await tester.ensureVisible(find.byKey(const Key('relative_quick_tbi_ns_14d_3mo')));
      await tester.pumpAndSettle();
      await tester.tap(find.byKey(const Key('relative_quick_tbi_ns_14d_3mo')));
      await tester.pumpAndSettle();

      // Verify collapsible 'All 18 Relative & 9 Benefit > Risk' reflects 3 synced relative IDs & opens cleanly
      await tester.scrollUntilVisible(
        find.byKey(const Key('all_relative_benefit_drawer_toggle')),
        200,
        scrollable: treeScrollable,
      );
      expect(find.text('All 18 Relative & 9 Benefit > Risk'), findsOneWidget);
      expect(
        find.text('3 relative caution(s) flagged for individualized review'),
        findsOneWidget,
      );
      await tester.tap(find.byKey(const Key('all_relative_benefit_drawer_toggle')));
      await tester.pumpAndSettle();
      expect(tester.takeException(), isNull);

      // Collapse drawer and verify IVT Verdict stays ELIGIBLE (relative cautions do NOT short-circuit!)
      await tester.tap(find.byKey(const Key('all_relative_benefit_drawer_toggle')));
      await tester.pumpAndSettle();

      // Mark BATHE Disabling = YES if NIHSS 0-5 gate is shown (Case #1 starts with NIHSS 0)
      if (find.text('YES — Disabling').evaluate().isNotEmpty) {
        await tester.scrollUntilVisible(
          find.text('YES — Disabling'),
          200,
          scrollable: treeScrollable,
        );
        await tester.ensureVisible(find.text('YES — Disabling'));
        await tester.pumpAndSettle();
        await tester.tap(find.text('YES — Disabling'));
        await tester.pumpAndSettle();
      }

      await tester.scrollUntilVisible(
        find.textContaining('Unified 0–4.5h IVT'),
        250,
        scrollable: treeScrollable,
      );
      expect(
        find.textContaining('Unified 0–4.5h IVT'),
        findsOneWidget,
      );
      expect(
        find.textContaining('Flagged Relative Cautions (Individualize):'),
        findsOneWidget,
      );
      expect(tester.takeException(), isNull);
    },
  );

  testWidgets(
    'v1.1.1 Home UX: Vector StwokeBrainMark logo (no raster Image), bottom NavigationBar Code Stroke | Flowsheets, deliberate swipe Pin/Archive/Undo, pinned-first sorting, collapsible Archived Cases + 1-tap Unarchive, and Settings swipe customization at 1.3x on 390x844',
    (tester) async {
      final store = await _pumpApp(
        tester,
        size: const Size(390, 844),
        initialSettings: const PrivacySettings(
          hcpAttested: true,
          acceptedTosVersion: kCurrentTosVersion,
          highContrastMode: true,
          textScaleFactor: 1.3,
        ),
      );

      // 1. Top-left vector StwokeBrainMark renders with CustomPaint (NO raster Image in AppBar)
      expect(find.byKey(const Key('home_stwoke_logo')), findsOneWidget);
      expect(find.byType(StwokeBrainMark), findsOneWidget);
      expect(
        find.descendant(
          of: find.byKey(const Key('home_stwoke_logo')),
          matching: find.byType(CustomPaint),
        ),
        findsOneWidget,
      );
      expect(
        find.descendant(
          of: find.byType(AppBar),
          matching: find.byType(Image),
        ),
        findsNothing,
      );
      expect(
        find.descendant(
          of: find.byType(AppBar),
          matching: find.byIcon(Icons.monitor_heart_outlined),
        ),
        findsNothing,
      );

      // 1b. Stroke Decision Trees card removed from Code Stroke tab; bottom NavigationBar switches tabs cleanly
      expect(find.byKey(const Key('home_decision_trees_hub_card')), findsNothing);
      final homeNav = tester.widget<NavigationBar>(
        find.byKey(const Key('home_bottom_nav')),
      );
      expect(homeNav.selectedIndex, 0);
      expect(homeNav.destinations, hasLength(2));
      expect(find.text('Code Stroke'), findsOneWidget);
      expect(find.text('Flowsheets'), findsOneWidget);

      // Switch to Flowsheets tab and verify all 4 flowsheets + shared AppBar + zero overflow at 1.3x HC
      await tester.tap(find.byKey(const Key('home_nav_flowsheets')));
      await tester.pumpAndSettle();
      expect(
        tester
            .widget<NavigationBar>(find.byKey(const Key('home_bottom_nav')))
            .selectedIndex,
        1,
      );
      expect(find.byType(AppBar), findsOneWidget);
      expect(find.byType(StwokeBrainMark), findsOneWidget);
      expect(find.byKey(const Key('hub_tree_antiplatelet')), findsOneWidget);
      expect(find.byKey(const Key('hub_tree_anticoagulation')), findsOneWidget);
      final flowsheetsScroll = find.descendant(
        of: find.byKey(const Key('decision_trees_hub_list')),
        matching: find.byType(Scrollable),
      );
      await tester.scrollUntilVisible(
        find.byKey(const Key('hub_tree_hyperlipidemia')),
        220,
        scrollable: flowsheetsScroll,
      );
      expect(find.byKey(const Key('hub_tree_blood_pressure')), findsOneWidget);
      expect(find.byKey(const Key('hub_tree_hyperlipidemia')), findsOneWidget);
      expect(tester.takeException(), isNull);

      // Switch back to Code Stroke tab
      await tester.tap(find.byKey(const Key('home_nav_code_stroke')));
      await tester.pumpAndSettle();
      expect(
        tester
            .widget<NavigationBar>(find.byKey(const Key('home_bottom_nav')))
            .selectedIndex,
        0,
      );
      expect(find.text('New Stroke Code'), findsOneWidget);
      expect(tester.takeException(), isNull);

      // 2. Create 2 cases: Case #1 and Case #2 (Case #2 is newer so it starts on top)
      await tester.tap(find.text('New Stroke Code'));
      await tester.pumpAndSettle();
      await tester.pageBack();
      await tester.pumpAndSettle();

      await tester.tap(find.text('New Stroke Code'));
      await tester.pumpAndSettle();
      await tester.pageBack();
      await tester.pumpAndSettle();

      final homeScroll = find.descendant(
        of: find.byKey(const Key('home_cases_list')),
        matching: find.byType(Scrollable),
      );
      await tester.scrollUntilVisible(
        find.textContaining('Case #1 ·'),
        200,
        scrollable: homeScroll,
      );

      final case1YBefore = tester.getTopLeft(find.textContaining('Case #1 ·')).dy;
      final case2YBefore = tester.getTopLeft(find.textContaining('Case #2 ·')).dy;
      expect(case2YBefore, lessThan(case1YBefore));

      // 3. Deliberate swipe RIGHT on Case #1 -> Pins Case #1 (springs back & sorts above Case #2!)
      await tester.drag(
        find.textContaining('Case #1 ·'),
        const Offset(260, 0),
      );
      await tester.pumpAndSettle();
      expect(find.textContaining('Case #1 pinned to top.'), findsOneWidget);

      await tester.scrollUntilVisible(
        find.textContaining('Case #1 ·'),
        -200,
        scrollable: homeScroll,
      );
      final case1YAfterPin = tester.getTopLeft(find.textContaining('Case #1 ·')).dy;
      final case2YAfterPin = tester.getTopLeft(find.textContaining('Case #2 ·')).dy;
      expect(case1YAfterPin, lessThan(case2YAfterPin));
      expect(find.byIcon(Icons.push_pin_rounded), findsOneWidget);

      // 4. Deliberate swipe LEFT on Case #2 -> Archives Case #2 with Undo SnackBar & collapsible Archived Cases (1)
      await tester.drag(
        find.textContaining('Case #2 ·'),
        const Offset(-260, 0),
      );
      await tester.pumpAndSettle();
      expect(find.textContaining('Case #2 archived'), findsOneWidget);
      expect(find.text('Undo'), findsOneWidget);
      expect(find.text('Active Cases (1)'), findsOneWidget);

      // Wait for Undo SnackBar to auto-dismiss so Archived Cases header is unobstructed
      await tester.pump(const Duration(seconds: 5));
      await tester.pumpAndSettle();

      // Collapsible Archived Cases (1) starts collapsed (Unarchive hidden until expanded)
      await tester.scrollUntilVisible(
        find.byKey(const Key('home_archived_cases_tile')),
        200,
        scrollable: homeScroll,
      );
      expect(find.text('Archived Cases (1)'), findsOneWidget);
      expect(find.text('Unarchive'), findsNothing);

      // Expand Archived Cases -> tap 1-tap Unarchive -> Case #2 returns to Active Cases (2)
      await tester.ensureVisible(find.text('Archived Cases (1)'));
      await tester.pumpAndSettle();
      await tester.tap(find.text('Archived Cases (1)'));
      await tester.pumpAndSettle();
      await tester.scrollUntilVisible(
        find.text('Unarchive'),
        150,
        scrollable: homeScroll,
      );
      await tester.ensureVisible(find.text('Unarchive'));
      await tester.pumpAndSettle();
      await tester.tap(find.text('Unarchive'));
      await tester.pumpAndSettle();
      expect(find.text('Active Cases (2)'), findsOneWidget);
      expect(tester.takeException(), isNull);

      // 5. Settings Swipe Action customization dropdowns persist cleanly at 1.3x
      await tester.tap(find.byTooltip('Settings & About'));
      await tester.pumpAndSettle();
      final settingsScroll = find.byType(Scrollable).first;
      await tester.scrollUntilVisible(
        find.byKey(const Key('settings_swipe_left_dropdown')),
        250,
        scrollable: settingsScroll,
      );
      expect(find.byKey(const Key('settings_swipe_right_dropdown')), findsOneWidget);
      expect(find.byKey(const Key('settings_swipe_left_dropdown')), findsOneWidget);

      await tester.ensureVisible(find.byKey(const Key('settings_swipe_right_dropdown')));
      await tester.pumpAndSettle();
      await tester.tap(find.byKey(const Key('settings_swipe_right_dropdown')));
      await tester.pumpAndSettle();
      await tester.tap(find.text('Scrub Clock Times (Zero-PHI)').last);
      await tester.pumpAndSettle();
      expect(store.load().swipeRightAction, SwipeCaseAction.scrubTimestamps);
      expect(tester.takeException(), isNull);
    },
  );

  testWidgets(
    'v1.1 Clock Collapsible Caret, NIHSS Plain-English Summary & BATHE Step Transition, Anticoag Gate, ASPECTS 10-Region Map, Conditional Advanced Imaging, and Bilateral Multi-Vessel CTA at 1.3x on 390x844',
    (tester) async {
      await _pumpApp(
        tester,
        size: const Size(390, 844),
        initialSettings: const PrivacySettings(
          hcpAttested: true,
          acceptedTosVersion: kCurrentTosVersion,
          highContrastMode: true,
          textScaleFactor: 1.3,
        ),
      );

      // Open Adult Case #1 on Clock tab
      await tester.tap(find.text('New Stroke Code'));
      await tester.pumpAndSettle();

      // 1. Clock Tab: Manual Time Window starts collapsed behind caret with summary chip
      final clockScroll = find.descendant(
        of: find.byKey(const Key('clock_tab_list')),
        matching: find.byType(Scrollable),
      );
      await tester.scrollUntilVisible(
        find.byKey(const Key('clock_manual_window_tile')),
        220,
        scrollable: clockScroll,
      );
      expect(find.byKey(const Key('clock_manual_window_summary_chip')), findsOneWidget);
      expect(find.text('Auto · Not set'), findsOneWidget);
      expect(find.byKey(const Key('clock_manual_window_h4_5To6')), findsNothing);

      // Expand Manual Time Window caret -> chips appear cleanly
      await tester.ensureVisible(find.byKey(const Key('clock_manual_window_tile')));
      await tester.pumpAndSettle();
      await tester.tap(find.text('Manual Time Window'));
      await tester.pumpAndSettle();
      expect(find.byKey(const Key('clock_manual_window_h4_5To6')), findsOneWidget);
      expect(tester.takeException(), isNull);

      // 2. NIHSS Tab: plain-English summary replaces 'Minor'/'Moderate' + unmistakable step transition to BATHE
      await tester.tap(find.text('NIHSS'));
      await tester.pumpAndSettle();
      expect(
        tester.widget<Text>(find.byKey(const Key('nihss_deficit_summary'))).data,
        'Exam not started',
      );

      final nihssScroll = find
          .descendant(
            of: find.byKey(const Key('nihss_items_list')),
            matching: find.byType(Scrollable),
          )
          .first;

      // Score 5b (Motor — Right Arm) = 2 ('Some effort')
      await tester.scrollUntilVisible(
        find.text('Motor — Right Arm'),
        250,
        scrollable: nihssScroll,
      );
      final rightArmCard = find.ancestor(
        of: find.text('Motor — Right Arm'),
        matching: find.byType(Card),
      );
      final rightArm2 = find.descendant(
        of: rightArmCard,
        matching: find.text('Some effort'),
      );
      await tester.ensureVisible(rightArm2);
      await tester.pumpAndSettle();
      await tester.tap(rightArm2);
      await tester.pumpAndSettle();

      // Score 9 (Best Language) = 2 ('Severe')
      await tester.scrollUntilVisible(
        find.text('Best Language'),
        250,
        scrollable: nihssScroll,
      );
      final langCard = find.ancestor(
        of: find.text('Best Language'),
        matching: find.byType(Card),
      );
      final langSevere = find.descendant(
        of: langCard,
        matching: find.text('Severe'),
      );
      await tester.ensureVisible(langSevere);
      await tester.pumpAndSettle();
      await tester.tap(langSevere);
      await tester.pumpAndSettle();

      // Verify top NIHSS bar shows attending-ready plain-English summary
      expect(
        tester.widget<Text>(find.byKey(const Key('nihss_deficit_summary'))).data,
        'R arm weakness · severe aphasia',
      );

      // Scroll past Item 11 -> verify unmistakable step transition divider + Next Step BATHE header
      await tester.scrollUntilVisible(
        find.byKey(const Key('nihss_next_step_bathe_header')),
        300,
        scrollable: nihssScroll,
      );
      expect(find.byKey(const Key('nihss_exam_complete_divider')), findsOneWidget);
      expect(
        find.text('NIHSS Partial Score 4 (2/15 scored)'),
        findsOneWidget,
      );
      expect(
        find.text('Next Step · Disabling Symptoms (2026 Table 4 BATHE)'),
        findsOneWidget,
      );

      // Mark BATHE Disabling = YES so IVT/EVT evaluation proceeds cleanly
      await tester.scrollUntilVisible(
        find.byKey(const Key('nihss_bathe_yes_button')),
        200,
        scrollable: nihssScroll,
      );
      await tester.ensureVisible(find.byKey(const Key('nihss_bathe_yes_button')));
      await tester.pumpAndSettle();
      await tester.tap(find.byKey(const Key('nihss_bathe_yes_button')));
      await tester.pumpAndSettle();

      // 3. Decision Tree Tab (renamed): Conditional Advanced Imaging, Anticoag Gate, ASPECTS 10-Region Map, Bilateral CTA
      await tester.tap(find.text('Decision Tree'));
      await tester.pumpAndSettle();
      expect(find.textContaining('Is the Deficit Clearly Disabling?'), findsNothing);
      expect(find.byKey(const Key('antiplatelet_flowchart_card')), findsNothing);

      final treeScroll = find
          .descendant(
            of: find.byKey(const Key('decision_tree_list')),
            matching: find.byType(Scrollable),
          )
          .first;

      // LKW is unset -> Advanced Imaging IS shown automatically
      await tester.scrollUntilVisible(
        find.byKey(const Key('advanced_imaging_card')),
        250,
        scrollable: treeScroll,
      );
      expect(find.byKey(const Key('advanced_imaging_card')), findsOneWidget);

      // Set LKW to Now (< 4.5 h) on Clock tab -> Advanced Imaging HIDES completely!
      await tester.tap(find.text('Clock'));
      await tester.pumpAndSettle();
      await tester.scrollUntilVisible(
        find.byKey(const Key('clock_lkw_now_button')),
        -250,
        scrollable: clockScroll,
      );
      await tester.ensureVisible(find.byKey(const Key('clock_lkw_now_button')));
      await tester.pumpAndSettle();
      await tester.tap(find.byKey(const Key('clock_lkw_now_button')));
      await tester.pumpAndSettle();

      await tester.tap(find.text('Decision Tree'));
      await tester.pumpAndSettle();
      expect(find.byKey(const Key('advanced_imaging_card')), findsNothing);

      // Anticoagulation Gate: Yes -> DOAC + < 48 h -> INR = 2.1 auto-stops IVT!
      await tester.scrollUntilVisible(
        find.byKey(const Key('anticoag_yes')),
        -250,
        scrollable: treeScroll,
      );
      await tester.ensureVisible(find.byKey(const Key('anticoag_yes')));
      await tester.pumpAndSettle();
      await tester.tap(find.byKey(const Key('anticoag_yes')));
      await tester.pumpAndSettle();

      await tester.scrollUntilVisible(
        find.byKey(const Key('anticoag_agent_doac')),
        180,
        scrollable: treeScroll,
      );
      await tester.tap(find.byKey(const Key('anticoag_agent_doac')));
      await tester.pumpAndSettle();
      await tester.scrollUntilVisible(
        find.byKey(const Key('anticoag_dose_lt_48h')),
        180,
        scrollable: treeScroll,
      );
      await tester.ensureVisible(find.byKey(const Key('anticoag_dose_lt_48h')));
      await tester.pumpAndSettle();
      await tester.tap(find.byKey(const Key('anticoag_dose_lt_48h')));
      await tester.pumpAndSettle();
      expect(find.byKey(const Key('anticoag_doac_lt48h_banner')), findsOneWidget);

      // Enter INR 2.1 -> auto-short-circuits IVT!
      await tester.scrollUntilVisible(
        find.byKey(const Key('anticoag_inr_input')),
        180,
        scrollable: treeScroll,
      );
      await tester.enterText(find.byKey(const Key('anticoag_inr_input')), '2.1');
      await tester.pumpAndSettle();
      expect(find.text('INR > 1.7 · IVT Stop'), findsOneWidget);
      // Dismiss numeric keypad via v1.3.0 Done button so lab edits flush & IVT wall collapses cleanly
      final labsDoneBtn = find.byKey(const Key('anticoag_labs_done_button'));
      if (labsDoneBtn.evaluate().isNotEmpty) {
        await tester.ensureVisible(labsDoneBtn);
        await tester.pumpAndSettle();
        await tester.tap(labsDoneBtn);
        await tester.pumpAndSettle();
      }
      await tester.scrollUntilVisible(
        find.textContaining('IVT CONTRAINDICATED'),
        220,
        scrollable: treeScroll,
      );
      expect(find.textContaining('IVT CONTRAINDICATED'), findsOneWidget);
      expect(tester.takeException(), isNull);

      // ASPECTS Loss Gate + Collapsible 10-Region ASPECTS Map (I, M2, M5 -> Left ASPECTS 7)
      await tester.scrollUntilVisible(
        find.byKey(const Key('aspects_loss_yes')),
        -250,
        scrollable: treeScroll,
      );
      await tester.ensureVisible(find.byKey(const Key('aspects_loss_yes')));
      await tester.pumpAndSettle();
      await tester.tap(find.byKey(const Key('aspects_loss_yes')));
      await tester.pumpAndSettle();

      await tester.scrollUntilVisible(
        find.byKey(const Key('aspects_map_expansion_tile')),
        200,
        scrollable: treeScroll,
      );
      // Map starts collapsed
      expect(find.byKey(const Key('aspects_region_I')), findsNothing);
      await tester.ensureVisible(find.byKey(const Key('aspects_map_expansion_tile')));
      await tester.pumpAndSettle();
      await tester.tap(find.text('Interactive 10-Region ASPECTS Map'));
      await tester.pumpAndSettle();

      for (final code in const ['I', 'M2', 'M5']) {
        final regionFinder = find.byKey(Key('aspects_region_$code'));
        await tester.scrollUntilVisible(
          regionFinder,
          180,
          scrollable: treeScroll,
        );
        await tester.ensureVisible(regionFinder);
        await tester.pumpAndSettle();
        await tester.tap(regionFinder);
        await tester.pumpAndSettle();
      }
      await tester.scrollUntilVisible(
        find.byKey(const Key('aspects_map_readout')),
        -180,
        scrollable: treeScroll,
      );
      expect(
        tester.widget<Text>(find.byKey(const Key('aspects_map_readout'))).data,
        'Left ASPECTS 7 (I, M2, M5)',
      );

      // Collapse ASPECTS map before scrolling to Bilateral Multi-Vessel CTA Selector
      await tester.scrollUntilVisible(
        find.text('Interactive 10-Region ASPECTS Map'),
        -180,
        scrollable: treeScroll,
      );
      await tester.tap(find.text('Interactive 10-Region ASPECTS Map'));
      await tester.pumpAndSettle();

      // Bilateral Multi-Vessel CTA: select R ICA + switch to Left + select L P1
      await tester.scrollUntilVisible(
        find.byKey(const Key('cta_vessel_R_ICA')),
        250,
        scrollable: treeScroll,
      );
      await tester.ensureVisible(find.byKey(const Key('cta_vessel_R_ICA')));
      await tester.pumpAndSettle();
      await tester.tap(find.byKey(const Key('cta_vessel_R_ICA')));
      await tester.pumpAndSettle();

      await tester.scrollUntilVisible(
        find.byKey(const Key('cta_side_left')),
        -180,
        scrollable: treeScroll,
      );
      await tester.ensureVisible(find.byKey(const Key('cta_side_left')));
      await tester.pumpAndSettle();
      await tester.tap(find.byKey(const Key('cta_side_left')));
      await tester.pumpAndSettle();

      await tester.scrollUntilVisible(
        find.byKey(const Key('cta_vessel_L_P1')),
        180,
        scrollable: treeScroll,
      );
      await tester.ensureVisible(find.byKey(const Key('cta_vessel_L_P1')));
      await tester.pumpAndSettle();
      await tester.tap(find.byKey(const Key('cta_vessel_L_P1')));
      await tester.pumpAndSettle();

      // Active occlusion chips show BOTH R ICA and L P1
      await tester.scrollUntilVisible(
        find.byKey(const Key('cta_active_occlusions_strip')),
        180,
        scrollable: treeScroll,
      );
      expect(find.byKey(const Key('cta_active_chip_R_ICA')), findsOneWidget);
      expect(find.byKey(const Key('cta_active_chip_L_P1')), findsOneWidget);

      // EVT Verdict Banner evaluates BOTH territories
      await tester.scrollUntilVisible(
        find.textContaining('R ICA + L P1'),
        220,
        scrollable: treeScroll,
      );
      expect(find.textContaining('R ICA + L P1'), findsWidgets);
      expect(tester.takeException(), isNull);
    },
  );
}
