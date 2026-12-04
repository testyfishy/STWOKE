import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:stwoke/app/theme/app_theme.dart';
import 'package:stwoke/core/legal/legal_documents.dart';
import 'package:stwoke/core/widgets/stwoke_brain_mark.dart';
import 'package:stwoke/features/decision_trees/decision_trees_hub_screen.dart';

Widget _wrapWithMediaQuery({
  required Widget child,
  double textScale = 1.0,
  bool highContrast = false,
  Brightness brightness = Brightness.dark,
}) {
  return MaterialApp(
    theme: AppTheme.build(
      brightness: brightness,
      highContrast: highContrast,
    ),
    home: Builder(
      builder: (context) => MediaQuery(
        data: MediaQuery.of(context).copyWith(
          textScaler: TextScaler.linear(textScale),
        ),
        child: child,
      ),
    ),
  );
}

Future<void> _pumpHub(
  WidgetTester tester, {
  Size size = const Size(390, 844),
  double textScale = 1.0,
  bool highContrast = false,
}) async {
  tester.view.physicalSize = size;
  tester.view.devicePixelRatio = 1.0;
  addTearDown(tester.view.resetPhysicalSize);
  addTearDown(tester.view.resetDevicePixelRatio);

  await tester.pumpWidget(
    _wrapWithMediaQuery(
      child: const DecisionTreesHubScreen(),
      textScale: textScale,
      highContrast: highContrast,
    ),
  );
  await tester.pumpAndSettle();
}

void main() {
  testWidgets(
    'Decision Trees Hub navigates cleanly to all 4 trees and renders verbatim COR/LOE & thresholds',
    (tester) async {
      await _pumpHub(tester);

      // Hub protective framing header + top cards visible before scroll
      expect(
        find.textContaining('Not a medical device or dosing calculator'),
        findsOneWidget,
      );
      expect(find.byKey(const Key('hub_tree_antiplatelet')), findsOneWidget);
      expect(find.byKey(const Key('hub_tree_anticoagulation')), findsOneWidget);

      // ---------------------------------------------------------------------
      // 1. Antiplatelet Decision Tree (existing interactive Figure 4 tree)
      // ---------------------------------------------------------------------
      await tester.tap(find.byKey(const Key('hub_tree_antiplatelet')));
      await tester.pumpAndSettle();
      expect(find.text('Antiplatelet Decision Tree'), findsOneWidget);
      expect(find.byKey(const Key('standalone_antiplatelet_scroll')), findsOneWidget);
      await tester.pageBack();
      await tester.pumpAndSettle();

      // ---------------------------------------------------------------------
      // 2. Anticoagulation Reinitiation Decision Tree
      // ---------------------------------------------------------------------
      await tester.tap(find.byKey(const Key('hub_tree_anticoagulation')));
      await tester.pumpAndSettle();
      expect(find.text('Anticoagulation Decision Tree'), findsOneWidget);

      final acScroll = find.descendant(
        of: find.byKey(const Key('anticoag_tree_list')),
        matching: find.byType(Scrollable),
      );
      expect(find.textContaining('COR 3: No Benefit · LOE A'), findsWidgets);
      await tester.scrollUntilVisible(
        find.text('ELAN'),
        300,
        scrollable: acScroll,
      );
      expect(find.textContaining('COR 2a · LOE A'), findsWidgets);
      expect(find.text('OPTIMAS'), findsOneWidget);
      expect(find.text('TIMING'), findsOneWidget);

      // Filter to Specific Etiologies -> verify mechanical valve dabigatran & APS rivaroxaban harms
      await tester.scrollUntilVisible(
        find.byKey(const Key('anticoag_filter_specificIndications')),
        -400,
        scrollable: acScroll,
      );
      await tester.tap(find.byKey(const Key('anticoag_filter_specificIndications')));
      await tester.pumpAndSettle();
      expect(find.byKey(const Key('anticoag_branch_post_ais')), findsNothing);
      expect(find.byKey(const Key('anticoag_branch_specific')), findsOneWidget);
      await tester.scrollUntilVisible(
        find.textContaining('Avoid Dabigatran in Mechanical Valves'),
        300,
        scrollable: acScroll,
      );
      expect(find.textContaining('COR 3: Harm · LOE B-R'), findsWidgets);
      expect(find.text('RE-ALIGN'), findsOneWidget);
      await tester.scrollUntilVisible(
        find.textContaining('Avoid Rivaroxaban in Triple-Positive'),
        300,
        scrollable: acScroll,
      );
      expect(find.textContaining('NAVIGATE ESUS'), findsOneWidget);

      // Filter to Post-ICH -> verify CAA 7.4%/y vs 1.1%/y, ~7-8 wk, LAAO
      await tester.scrollUntilVisible(
        find.byKey(const Key('anticoag_filter_postIch')),
        -400,
        scrollable: acScroll,
      );
      await tester.tap(find.byKey(const Key('anticoag_filter_postIch')));
      await tester.pumpAndSettle();
      expect(find.textContaining('7.4%/y'), findsWidgets);
      expect(find.textContaining('1.1%/y'), findsWidgets);
      await tester.scrollUntilVisible(
        find.textContaining('≈7–8 Weeks'),
        300,
        scrollable: acScroll,
      );
      await tester.scrollUntilVisible(
        find.textContaining('Consider LAAO'),
        300,
        scrollable: acScroll,
      );

      // Filter to Primary Prev -> verify CHA2DS2-VASc, APS VKA, HFrEF no OAC
      await tester.scrollUntilVisible(
        find.byKey(const Key('anticoag_filter_primaryPrev')),
        -400,
        scrollable: acScroll,
      );
      await tester.tap(find.byKey(const Key('anticoag_filter_primaryPrev')));
      await tester.pumpAndSettle();
      expect(find.textContaining('CHA₂DS₂-VASc'), findsWidgets);
      expect(find.textContaining('COR 3: No Benefit · LOE B-R'), findsWidgets);

      await tester.pageBack();
      await tester.pumpAndSettle();

      // ---------------------------------------------------------------------
      // 3. Blood Pressure Goals Decision Tree
      // ---------------------------------------------------------------------
      final hubScroll = find.descendant(
        of: find.byKey(const Key('decision_trees_hub_list')),
        matching: find.byType(Scrollable),
      );
      await tester.scrollUntilVisible(
        find.byKey(const Key('hub_tree_blood_pressure')),
        200,
        scrollable: hubScroll,
      );
      await tester.ensureVisible(find.byKey(const Key('hub_tree_blood_pressure')));
      await tester.pumpAndSettle();
      await tester.tap(find.byKey(const Key('hub_tree_blood_pressure')));
      await tester.pumpAndSettle();
      expect(find.text('Blood Pressure Goals Tree'), findsOneWidget);

      final bpScroll = find.descendant(
        of: find.byKey(const Key('bp_tree_list')),
        matching: find.byType(Scrollable),
      );
      expect(find.textContaining('<185/110'), findsWidgets);
      expect(find.textContaining('<180/105'), findsWidgets);
      expect(find.textContaining('q15 min'), findsOneWidget);

      await tester.scrollUntilVisible(
        find.textContaining('Do NOT Lower SBP <140 mm Hg for 72 h Post-EVT'),
        300,
        scrollable: bpScroll,
      );
      expect(find.textContaining('COR 3: Harm · LOE A'), findsOneWidget);
      expect(find.text('OPTIMAL-BP'), findsOneWidget);
      expect(find.text('ENCHANTED2/MT'), findsOneWidget);

      // Filter to Acute ICH -> verify 140 (130-150), COR 3 Harm <130, >60 mmHg, nitroglycerin, CPP
      await tester.scrollUntilVisible(
        find.byKey(const Key('bp_filter_acuteIch')),
        -400,
        scrollable: bpScroll,
      );
      await tester.tap(find.byKey(const Key('bp_filter_acuteIch')));
      await tester.pumpAndSettle();
      expect(find.textContaining('>60 mm Hg'), findsWidgets);
      expect(find.textContaining('nitroglycerin'), findsOneWidget);
      await tester.scrollUntilVisible(
        find.textContaining('Target SBP 140 mm Hg (Maintain 130–150 mm Hg)'),
        300,
        scrollable: bpScroll,
      );
      await tester.scrollUntilVisible(
        find.textContaining('HARM: Do NOT Lower SBP <130 mm Hg'),
        300,
        scrollable: bpScroll,
      );
      expect(find.textContaining('COR 3: Harm · LOE B-R'), findsOneWidget);
      await tester.scrollUntilVisible(
        find.text('Large / Severe ICH: Maintain CPP 60 to ≥70 mm Hg'),
        300,
        scrollable: bpScroll,
      );

      // Filter to Secondary Prev -> verify <130/80 & ICAS <140
      await tester.scrollUntilVisible(
        find.byKey(const Key('bp_filter_secondaryPrev')),
        -400,
        scrollable: bpScroll,
      );
      await tester.tap(find.byKey(const Key('bp_filter_secondaryPrev')));
      await tester.pumpAndSettle();
      expect(find.textContaining('<130/80 mm Hg'), findsWidgets);
      await tester.scrollUntilVisible(
        find.textContaining('ICAS Exception (50%–99% Stenosis): SBP <140 mm Hg'),
        300,
        scrollable: bpScroll,
      );

      // Filter to Primary Prev -> verify <130/80 & >=2 agents
      await tester.scrollUntilVisible(
        find.byKey(const Key('bp_filter_primaryPrev')),
        -400,
        scrollable: bpScroll,
      );
      await tester.tap(find.byKey(const Key('bp_filter_primaryPrev')));
      await tester.pumpAndSettle();
      expect(find.textContaining('≥2 Antihypertensive Agents'), findsOneWidget);

      await tester.pageBack();
      await tester.pumpAndSettle();

      // ---------------------------------------------------------------------
      // 4. Hyperlipidemia / Lipids Decision Tree
      // ---------------------------------------------------------------------
      await tester.scrollUntilVisible(
        find.byKey(const Key('hub_tree_hyperlipidemia')),
        200,
        scrollable: hubScroll,
      );
      await tester.ensureVisible(find.byKey(const Key('hub_tree_hyperlipidemia')));
      await tester.pumpAndSettle();
      await tester.tap(find.byKey(const Key('hub_tree_hyperlipidemia')));
      await tester.pumpAndSettle();
      expect(find.text('Hyperlipidemia Decision Tree'), findsOneWidget);

      final lipidScroll = find.descendant(
        of: find.byKey(const Key('lipid_tree_list')),
        matching: find.byType(Scrollable),
      );
      expect(find.textContaining('Atorvastatin 80 mg Daily'), findsOneWidget);
      expect(find.text('SPARCL'), findsOneWidget);
      await tester.scrollUntilVisible(
        find.textContaining('Target LDL-C <70 mg/dL'),
        300,
        scrollable: lipidScroll,
      );
      expect(find.text('TST'), findsOneWidget);
      await tester.scrollUntilVisible(
        find.textContaining('Add PCSK9 Inhibitor'),
        300,
        scrollable: lipidScroll,
      );
      expect(find.text('FOURIER'), findsOneWidget);
      expect(find.text('ODYSSEY OUTCOMES'), findsOneWidget);
      await tester.scrollUntilVisible(
        find.textContaining('4–12 Weeks'),
        300,
        scrollable: lipidScroll,
      );

      // Filter to High TG -> verify IPE 2g BID & TG >=500
      await tester.scrollUntilVisible(
        find.byKey(const Key('lipid_filter_triglycerides')),
        -400,
        scrollable: lipidScroll,
      );
      await tester.tap(find.byKey(const Key('lipid_filter_triglycerides')));
      await tester.pumpAndSettle();
      expect(find.textContaining('Icosapent Ethyl (IPE) 2 g BID'), findsOneWidget);
      expect(find.text('REDUCE-IT'), findsOneWidget);
      await tester.scrollUntilVisible(
        find.text(
          'Fasting TG ≥500 mg/dL → Secondary Causes, Diet, Omega-3 & Fibrate',
        ),
        300,
        scrollable: lipidScroll,
      );

      // Filter to Post-ICH Statin -> verify COR 2b B-NR
      await tester.scrollUntilVisible(
        find.byKey(const Key('lipid_filter_postIch')),
        -400,
        scrollable: lipidScroll,
      );
      await tester.tap(find.byKey(const Key('lipid_filter_postIch')));
      await tester.pumpAndSettle();
      expect(find.textContaining('COR 2b · LOE B-NR'), findsOneWidget);

      // Filter to Primary Prev -> verify Statin COR 1 A, Bempedoic Acid, Omega-3 COR 3 No Benefit A
      await tester.scrollUntilVisible(
        find.byKey(const Key('lipid_filter_primaryPrev')),
        -400,
        scrollable: lipidScroll,
      );
      await tester.tap(find.byKey(const Key('lipid_filter_primaryPrev')));
      await tester.pumpAndSettle();
      expect(find.textContaining('COR 1 · LOE A'), findsWidgets);
      await tester.scrollUntilVisible(
        find.textContaining('CLEAR Outcomes'),
        300,
        scrollable: lipidScroll,
      );
      await tester.scrollUntilVisible(
        find.textContaining('COR 3: No Benefit · LOE A'),
        300,
        scrollable: lipidScroll,
      );

      expect(tester.takeException(), isNull);
    },
  );

  testWidgets(
    'Zero RenderFlex overflow at portrait 390x844 @ 1.3x text scale (High Contrast) across Hub and all 4 Decision Trees',
    (tester) async {
      final errors = <FlutterErrorDetails>[];
      final oldHandler = FlutterError.onError;
      FlutterError.onError = (details) => errors.add(details);
      addTearDown(() => FlutterError.onError = oldHandler);

      await _pumpHub(
        tester,
        size: const Size(390, 844),
        textScale: 1.3,
        highContrast: true,
      );

      final hubScroll = find.descendant(
        of: find.byKey(const Key('decision_trees_hub_list')),
        matching: find.byType(Scrollable),
      );

      Future<void> visitAndScrollToBottom(
        Key hubCardKey,
        Key listKey,
      ) async {
        await tester.scrollUntilVisible(
          find.byKey(hubCardKey),
          200,
          scrollable: hubScroll,
        );
        await tester.ensureVisible(find.byKey(hubCardKey));
        await tester.pumpAndSettle();
        await tester.tap(find.byKey(hubCardKey));
        await tester.pumpAndSettle();

        final treeScroll = find.descendant(
          of: find.byKey(listKey),
          matching: find.byType(Scrollable),
        );
        // Drag down across the entire screen length to force all children to lay out
        for (int i = 0; i < 12; i++) {
          await tester.drag(treeScroll, const Offset(0, -450));
          await tester.pump();
        }
        await tester.pumpAndSettle();
        await tester.pageBack();
        await tester.pumpAndSettle();
      }

      await visitAndScrollToBottom(
        const Key('hub_tree_antiplatelet'),
        const Key('standalone_antiplatelet_scroll'),
      );
      await visitAndScrollToBottom(
        const Key('hub_tree_anticoagulation'),
        const Key('anticoag_tree_list'),
      );
      await visitAndScrollToBottom(
        const Key('hub_tree_blood_pressure'),
        const Key('bp_tree_list'),
      );
      await visitAndScrollToBottom(
        const Key('hub_tree_hyperlipidemia'),
        const Key('lipid_tree_list'),
      );

      expect(
        errors,
        isEmpty,
        reason: 'Unexpected layout/overflow errors at 390x844 @ 1.3x: '
            '${errors.map((e) => e.exceptionAsString()).join('\n')}',
      );
      expect(tester.takeException(), isNull);
    },
  );

  test('Offline legal documents include consistent plain-fact framing and all 4 AHA/ASA DOIs', () {
    final termsText = kTermsOfServiceDocument.sections
        .expand((s) => [...s.bullets, ...s.paragraphs])
        .join(' ');
    expect(termsText, contains('not a medical device, clinical service, diagnostic tool, or drug dosing calculator'));
    expect(termsText, contains('10.1161/STR.0000000000000513'));
    expect(termsText, contains('10.1161/STR.0000000000000407'));
    expect(termsText, contains('10.1161/STR.0000000000000375'));
    expect(termsText, contains('10.1161/STR.0000000000000475'));
    expect(termsText, contains('GNU General Public License v3.0'));

    final privacyText = kPrivacyPolicyDocument.sections
        .expand((s) => [...s.bullets, ...s.paragraphs])
        .join(' ');
    expect(privacyText, contains('not a medical device, clinical service, diagnostic tool, or drug dosing calculator'));
    expect(privacyText, contains('Zero Data Collected'));
  });

  testWidgets(
    'StwokeBrainMark vector CustomPainter renders cleanly across Dark, Light, and High-Contrast AAA themes without raster assets',
    (tester) async {
      for (final mode in const [
        (brightness: Brightness.dark, highContrast: false),
        (brightness: Brightness.light, highContrast: false),
        (brightness: Brightness.dark, highContrast: true),
        (brightness: Brightness.light, highContrast: true),
      ]) {
        await tester.pumpWidget(
          _wrapWithMediaQuery(
            brightness: mode.brightness,
            highContrast: mode.highContrast,
            child: const Scaffold(
              body: Center(
                child: StwokeBrainMark(size: 36),
              ),
            ),
          ),
        );
        await tester.pumpAndSettle();
        expect(find.byType(StwokeBrainMark), findsOneWidget);
        expect(
          find.descendant(
            of: find.byType(StwokeBrainMark),
            matching: find.byType(CustomPaint),
          ),
          findsOneWidget,
        );
        expect(find.byType(Image), findsNothing);
        expect(tester.takeException(), isNull);
      }
    },
  );
}
