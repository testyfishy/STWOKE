import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:stwoke/core/legal/legal_documents.dart';
import 'package:stwoke/core/privacy/privacy_settings.dart';
import 'package:stwoke/core/speech/bedside_tts_service.dart';
import 'package:stwoke/data/repositories/case_repository.dart';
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

      // Tab 0: Scene (original STWOKE plate in pinch-to-zoom InteractiveViewer)
      expect(find.byType(InteractiveViewer), findsOneWidget);
      expect(
        find.text('Original, non-validated line art created with AI assistance for STWOKE.'),
        findsOneWidget,
      );

      // Tab 1: Naming (original STWOKE plate)
      await tester.ensureVisible(find.text('Naming'));
      await tester.pumpAndSettle();
      await tester.tap(find.text('Naming'));
      await tester.pumpAndSettle();
      expect(find.byType(InteractiveViewer), findsOneWidget);
      expect(
        find.text('Original, non-validated line art created with AI assistance for STWOKE.'),
        findsOneWidget,
      );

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
      expect(
        find.textContaining('Built with AI assistance (code, UI, and custom bedside illustrations).'),
        findsOneWidget,
      );
      expect(find.textContaining('PedNIHSS'), findsWidgets);
      expect(find.textContaining('Domínguez et al. (Stroke 2006)'), findsOneWidget);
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

      // NIHSS tab (PedNIHSS) + Bedside Stimuli sheet (all 4 tabs) at 1.3x
      await tester.tap(find.byTooltip('Bedside Stimuli (March 2025 NINDS)'));
      await tester.pumpAndSettle();
      expect(
        find.text('Original, non-validated line art created with AI assistance for STWOKE.'),
        findsOneWidget,
      );
      expect(tester.takeException(), isNull);
      await tester.ensureVisible(find.text('Naming'));
      await tester.pumpAndSettle();
      await tester.tap(find.text('Naming'));
      await tester.pumpAndSettle();
      expect(
        find.text('Original, non-validated line art created with AI assistance for STWOKE.'),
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
    'Spanish NIHSS & Offline TTS: EN default hides prompts, ES toggle reveals italicized prompts & speaks via bedsideTtsProvider, Spanish Bedside Stimuli renders cleanly with zero overflow at 1.3x text scale on 390x844',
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

      // 1. Default mode is EN: no Spanish prompts or ES notice banner shown
      expect(find.byKey(const Key('nihss_lang_en')), findsOneWidget);
      expect(find.byKey(const Key('nihss_lang_es')), findsOneWidget);
      expect(
        find.textContaining('Español bedside command aid'),
        findsNothing,
      );
      expect(find.text('¿En qué mes estamos?'), findsNothing);
      expect(find.text('Abra y cierre los ojos.'), findsNothing);

      // 2. Toggle ES mode on
      await tester.tap(find.byKey(const Key('nihss_lang_es')));
      await tester.pumpAndSettle();
      expect(tester.takeException(), isNull);
      expect(
        find.textContaining(
          'Español bedside command aid (offline on-device voice) — does not replace a qualified medical interpreter.',
        ),
        findsOneWidget,
      );

      // 3. Scroll to item 1c and verify italicized Spanish prompt + 1-tap speaker call
      final nihssScroll = find.byType(ListView).first;
      await tester.scrollUntilVisible(
        find.text('Abra y cierre los ojos.'),
        200,
        scrollable: find.descendant(
          of: nihssScroll,
          matching: find.byType(Scrollable),
        ),
      );
      await tester.ensureVisible(find.text('Abra y cierre los ojos.'));
      await tester.pumpAndSettle();
      expect(tester.takeException(), isNull);

      final promptText = tester.widget<Text>(find.text('Abra y cierre los ojos.'));
      expect(promptText.style?.fontStyle, FontStyle.italic);

      await tester.tap(find.byTooltip('Speak: Abra y cierre los ojos.'));
      await tester.pumpAndSettle();
      expect(tts.spokenPhrases, contains('Abra y cierre los ojos.'));
      expect(tester.takeException(), isNull);

      // 4. Open Bedside Stimuli modal while ES is active -> Scene & Naming plates + Spanish Sentences & Words
      await tester.tap(find.byTooltip('Bedside Stimuli (March 2025 NINDS)'));
      await tester.pumpAndSettle();
      expect(tester.takeException(), isNull);

      // Tab 0 (Scene) renders language-independent STWOKE plate in ES mode
      expect(
        find.text('Original, non-validated line art created with AI assistance for STWOKE.'),
        findsOneWidget,
      );
      expect(
        find.textContaining('Domínguez et al. (Stroke 2006)'),
        findsWidgets,
      );

      // Switch to Naming tab in ES mode
      await tester.ensureVisible(find.text('Naming'));
      await tester.pumpAndSettle();
      await tester.tap(find.text('Naming'));
      await tester.pumpAndSettle();
      expect(
        find.text('Original, non-validated line art created with AI assistance for STWOKE.'),
        findsOneWidget,
      );
      expect(tester.takeException(), isNull);

      // Switch to Sentences tab in ES mode
      await tester.ensureVisible(find.text('Sentences'));
      await tester.pumpAndSettle();
      await tester.tap(find.text('Sentences'));
      await tester.pumpAndSettle();
      expect(find.text('Usted sabe cómo.'), findsOneWidget);
      expect(tester.takeException(), isNull);

      // Switch to Words tab in ES mode and tap a dysarthria word speaker button
      await tester.ensureVisible(find.text('Words'));
      await tester.pumpAndSettle();
      await tester.tap(find.text('Words'));
      await tester.pumpAndSettle();
      expect(tester.takeException(), isNull);
      expect(find.text('MAMÁ'), findsOneWidget);
      expect(find.text('TA-TE-TI'), findsOneWidget);

      await tester.tap(find.byTooltip('Speak: MAMÁ'));
      await tester.pumpAndSettle();
      expect(tts.spokenPhrases, contains('MAMÁ'));

      // Toggle back to EN inside the modal and confirm March 2025 NINDS English Words returns
      await tester.tap(find.byKey(const Key('stimuli_lang_en')));
      await tester.pumpAndSettle();
      expect(find.textContaining('CATERPILLAR'), findsOneWidget);
      expect(find.text('MAMÁ'), findsNothing);
      expect(tester.takeException(), isNull);

      await tester.tap(find.byTooltip('Close stimuli viewer'));
      await tester.pumpAndSettle();

      // Confirm NIHSS tab synced back to EN (Spanish prompts hidden again)
      expect(find.textContaining('Español bedside command aid'), findsNothing);

      // Verify Item 9 quick button opens Scene (tab 0) and Item 10 quick button opens Words (tab 3)
      final nihssScrollable = find.descendant(
        of: nihssScroll,
        matching: find.byType(Scrollable),
      );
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
}
