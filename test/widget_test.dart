import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:stwoke/core/legal/legal_documents.dart';
import 'package:stwoke/core/privacy/privacy_settings.dart';
import 'package:stwoke/core/speech/bedside_tts_service.dart';
import 'package:stwoke/data/repositories/case_repository.dart';
import 'package:stwoke/domain/models/nihss_models.dart';
import 'package:stwoke/main.dart';
import 'package:stwoke/state/app_providers.dart';

Future<PrivacySettingsStore> _pumpApp(
  WidgetTester tester, {
  Size size = const Size(390, 844),
  PrivacySettings? initialSettings,
  NoopBedsideTtsService? ttsService,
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

  await tester.pumpWidget(
    ProviderScope(
      overrides: [
        privacySettingsStoreProvider.overrideWithValue(settingsStore),
        caseRepositoryProvider.overrideWithValue(repo),
        bedsideTtsProvider.overrideWithValue(tts),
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
      expect(find.textContaining('520(o)(1)(E)'), findsWidgets);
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

      // 3. Opens directly onto NIHSS tab inside Case #1; verify 4-tab Bedside Stimuli viewer
      expect(find.text('Case #1'), findsOneWidget);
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

      // Tab 0: Scene (original STWOKE plate in pinch-to-zoom InteractiveViewer + official NINDS link)
      expect(find.byType(InteractiveViewer), findsOneWidget);
      final sceneImage = tester.widget<Image>(
        find.descendant(
          of: find.byType(InteractiveViewer),
          matching: find.byType(Image),
        ),
      );
      expect((sceneImage.image as AssetImage).assetName, kNihssStwokeSceneAsset);
      expect(
        find.text('Original, non-validated line art created with AI assistance for STWOKE.'),
        findsOneWidget,
      );
      expect(find.text(kNihssOfficialNinds2025Url), findsOneWidget);
      expect(find.text('Copy official NINDS link'), findsOneWidget);

      // Tab 1: Naming (original STWOKE plate + official NINDS link)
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
        find.text('Original, non-validated line art created with AI assistance for STWOKE.'),
        findsOneWidget,
      );
      expect(find.text(kNihssOfficialNinds2025Url), findsOneWidget);
      expect(find.text('Copy official NINDS link'), findsOneWidget);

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

      // 4. Switch to Clock & Metrics tab and verify zero-keyboard scrollable wheel picker
      await tester.tap(find.text('Clock & Metrics'));
      await tester.pumpAndSettle();
      await tester.ensureVisible(find.text('Last Known Well (LKW)'));
      await tester.pumpAndSettle();
      expect(find.text('Last Known Well (LKW)'), findsOneWidget);

      await tester.tap(find.text('Last Known Well (LKW)'));
      await tester.pumpAndSettle();
      expect(find.text('Today'), findsOneWidget);
      expect(find.text('Yesterday'), findsOneWidget);
      await tester.tap(find.text('Yesterday'));
      await tester.pumpAndSettle();
      await tester.tap(find.text('Today'));
      await tester.pumpAndSettle();
      await tester.tap(find.textContaining('Save '));
      await tester.pumpAndSettle();

      // 5. Switch to 2026 Decision Tree & verify Table 8 Tier 3 10-item short-circuit wall
      await tester.tap(find.text('2026 Tree'));
      await tester.pumpAndSettle();
      final treeScrollable = find.descendant(
        of: find.byKey(const Key('decision_tree_list')),
        matching: find.byType(Scrollable),
      );
      await tester.scrollUntilVisible(
        find.text('Table 8 Tier 3: Absolute Short-Circuit Wall (10)'),
        250,
        scrollable: treeScrollable,
      );
      expect(
        find.text('Table 8 Tier 3: Absolute Short-Circuit Wall (10)'),
        findsOneWidget,
      );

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

      // Verify collapsed short-circuit banner & Relative (18) / Benefit (9) drawer, plus EVT card
      await tester.scrollUntilVisible(
        find.textContaining('Short-circuited due to:'),
        -250,
        scrollable: treeScrollable,
      );
      expect(find.textContaining('ARIA'), findsWidgets);
      expect(
        find.text('Relative Contraindications (18) & Benefit > Risk (9)'),
        findsOneWidget,
      );

      await tester.scrollUntilVisible(
        find.text('Endovascular Thrombectomy (EVT · Figure 3)'),
        250,
        scrollable: treeScrollable,
      );
      expect(find.text('Endovascular Thrombectomy (EVT · Figure 3)'), findsOneWidget);

      // Trigger ICH Stop-Gate and verify 2022 AHA/ASA ICH transition bundle
      final ichChip = find.text('NCCT / MRI: ICH PRESENT');
      await tester.scrollUntilVisible(
        ichChip,
        -250,
        scrollable: treeScrollable,
      );
      await tester.ensureVisible(ichChip);
      await tester.pumpAndSettle();
      await tester.tap(ichChip);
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
      await _pumpApp(
        tester,
        size: const Size(390, 844),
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

      // NIHSS tab (PedNIHSS) + Bedside Stimuli sheet (all 4 tabs) at 1.3x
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
        find.text('Original, non-validated line art created with AI assistance for STWOKE.'),
        findsOneWidget,
      );
      expect(find.text(kNihssOfficialNinds2025Url), findsOneWidget);
      expect(find.byKey(const Key('copy_official_ninds_link_scene')), findsOneWidget);
      await tester.tap(find.byKey(const Key('copy_official_ninds_link_scene')));
      await tester.pumpAndSettle();
      expect(copiedClipboardText, kNihssOfficialNinds2025Url);
      expect(
        find.text('Copied official NINDS March 2025 link to clipboard'),
        findsOneWidget,
      );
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
        find.text('Original, non-validated line art created with AI assistance for STWOKE.'),
        findsOneWidget,
      );
      expect(find.text(kNihssOfficialNinds2025Url), findsOneWidget);
      expect(find.byKey(const Key('copy_official_ninds_link_naming')), findsOneWidget);
      copiedClipboardText = null;
      await tester.tap(find.byKey(const Key('copy_official_ninds_link_naming')));
      await tester.pumpAndSettle();
      expect(copiedClipboardText, kNihssOfficialNinds2025Url);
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

      // Clock & Metrics tab at 1.3x
      await tester.tap(find.text('Clock & Metrics'));
      await tester.pumpAndSettle();
      expect(tester.takeException(), isNull);

      // 2026 Tree tab (Pediatric) at 1.3x
      await tester.tap(find.text('2026 Tree'));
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

      final nihssScroll = find.byType(ListView).first;
      final nihssScrollable = find.descendant(
        of: nihssScroll,
        matching: find.byType(Scrollable),
      );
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
        find.text('Original, non-validated line art created with AI assistance for STWOKE.'),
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
        find.text('Original, non-validated line art created with AI assistance for STWOKE.'),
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
    'Interactive Antiplatelet Flowchart (2026 AHA Fig. 4): auto-expands for non-revascularized pathways, routes interactively across CHANCE/POINT, CHANCE 2 (CYP2C19), INSPIRES (24-72h athero), and SAPT with zero overflow at 1.3x text scale on 390x844',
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

      // Open Adult Case #1 and save a minor NIHSS score (NIHSS 0)
      await tester.tap(find.text('New Stroke Code'));
      await tester.pumpAndSettle();
      await tester.tap(find.text('2026 Tree'));
      await tester.pumpAndSettle();

      final treeScrollable = find.descendant(
        of: find.byKey(const Key('decision_tree_list')),
        matching: find.byType(Scrollable),
      );

      // Select '> 24 h' window -> outside IVT window -> Figure 4 flowchart auto-expands
      await tester.tap(find.text('> 24 h'));
      await tester.pumpAndSettle();

      await tester.scrollUntilVisible(
        find.byKey(const Key('antiplatelet_flowchart_card')),
        250,
        scrollable: treeScrollable,
      );
      expect(
        find.text('Interactive Antiplatelet Flowchart (2026 AHA Fig. 4)'),
        findsOneWidget,
      );
      expect(find.byKey(const Key('fig4_node_lkn24')), findsOneWidget);
      expect(find.byKey(const Key('fig4_node_athero')), findsOneWidget);
      expect(tester.takeException(), isNull);

      // Branch B: LKN >= 24h -> Athero (>50%) YES -> LKN 24-72 hr YES + ABCD2 >= 4 YES -> INSPIRES DAPT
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

      // Auto-synced NIHSS 0 satisfies NIHSS <= 5 -> immediately lands on INSPIRES DAPT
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

      // Tap LKN < 24 hr YES -> ABCD2 >= 4 already YES -> CHANCE/POINT + Rec 4.8.12 21d note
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
}
