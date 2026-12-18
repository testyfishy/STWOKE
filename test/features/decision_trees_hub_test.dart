import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:stwoke/app/theme/app_theme.dart';
import 'package:stwoke/core/legal/legal_documents.dart';
import 'package:stwoke/core/widgets/stwoke_brain_mark.dart';
import 'package:stwoke/domain/models/case_package.dart';
import 'package:stwoke/domain/models/clinical_enums.dart';
import 'package:stwoke/features/decision_trees/anticoagulation_tree_screen.dart';
import 'package:stwoke/features/decision_trees/blood_pressure_tree_screen.dart';
import 'package:stwoke/features/decision_trees/decision_tree_widgets.dart';
import 'package:stwoke/features/decision_trees/decision_trees_hub_screen.dart';
import 'package:stwoke/features/decision_trees/glycemic_tree_screen.dart';
import 'package:stwoke/features/decision_trees/hyperlipidemia_tree_screen.dart';
import 'package:stwoke/guidelines/aha_2026/guideline_metadata.dart';
import 'package:stwoke/guidelines/engine/stroke_decision_engine.dart';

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
    'Decision Trees Hub navigates cleanly to all 5 Flowsheets and renders verified G1-G12 COR/LOE & thresholds',
    (tester) async {
      await _pumpHub(tester);

      // Hub protective framing header + top cards visible before scroll
      expect(
        find.textContaining('Not a medical device or dosing calculator'),
        findsOneWidget,
      );
      expect(find.byKey(const Key('hub_tree_antiplatelet')), findsOneWidget);
      expect(find.byKey(const Key('hub_tree_anticoagulation')), findsOneWidget);

      final hubScroll = find.descendant(
        of: find.byKey(const Key('decision_trees_hub_list')),
        matching: find.byType(Scrollable),
      );

      // ---------------------------------------------------------------------
      // 1. Antiplatelet Flowsheet (2026 Figure 4 + Secondary & Structural G6)
      // ---------------------------------------------------------------------
      await tester.tap(find.byKey(const Key('hub_tree_antiplatelet')));
      await tester.pumpAndSettle();
      expect(find.text('Antiplatelet Decision Tree'), findsOneWidget);
      expect(find.byKey(const Key('standalone_antiplatelet_scroll')), findsOneWidget);

      final apScroll = find.descendant(
        of: find.byKey(const Key('standalone_antiplatelet_scroll')),
        matching: find.byType(Scrollable),
      );
      // Verify AF+OAC Harm (§4.8.11), ICAS 90-day DAPT + PTAS Harm, Carotid CEA, PFO, IV agents
      await tester.scrollUntilVisible(
        find.textContaining('2026 AIS §4.8.11'),
        300,
        scrollable: apScroll,
      );
      expect(find.text('SPORTIF III/IV'), findsOneWidget);
      expect(find.text('GARFIELD-AF'), findsOneWidget);
      await tester.scrollUntilVisible(
        find.textContaining('Severe ICAS (70%–99%, ≤30 d) → 90-Day DAPT'),
        300,
        scrollable: apScroll,
      );
      expect(find.text('SAMMPRIS'), findsWidgets);
      await tester.scrollUntilVisible(
        find.textContaining('HARM: Do NOT Perform Initial PTAS'),
        300,
        scrollable: apScroll,
      );
      await tester.scrollUntilVisible(
        find.textContaining('NO emergent CEA <48 h'),
        300,
        scrollable: apScroll,
      );
      await tester.scrollUntilVisible(
        find.textContaining('PFO Closure (Age 18–60 y'),
        300,
        scrollable: apScroll,
      );
      await tester.scrollUntilVisible(
        find.textContaining('Primary Prev: NO Routine Aspirin in Adults ≥70 y'),
        300,
        scrollable: apScroll,
      );
      await tester.pageBack();
      await tester.pumpAndSettle();

      // ---------------------------------------------------------------------
      // 2. Anticoagulation Reinitiation Flowsheet (G4, G5, G9, G12)
      // ---------------------------------------------------------------------
      await tester.tap(find.byKey(const Key('hub_tree_anticoagulation')));
      await tester.pumpAndSettle();
      expect(find.text('Anticoagulation Decision Tree'), findsOneWidget);

      final acScroll = find.descendant(
        of: find.byKey(const Key('anticoag_tree_list')),
        matching: find.byType(Scrollable),
      );
      // G4: 2026 AIS §4.8.11 AF + antiplatelet Harm at top of Branch 1
      expect(find.textContaining('2026 AIS §4.8.11'), findsWidgets);
      expect(find.textContaining('COR 3: Harm · LOE B-NR'), findsWidgets);
      expect(find.text('SPORTIF III/IV'), findsOneWidget);

      await tester.scrollUntilVisible(
        find.text('ELAN'),
        300,
        scrollable: acScroll,
      );
      expect(find.textContaining('COR 2a · LOE A'), findsWidgets);
      expect(find.text('OPTIMAS'), findsOneWidget);
      expect(find.text('TIMING'), findsOneWidget);

      // G5: Cryptogenic AFib Screening (MCOT / ILR)
      await tester.scrollUntilVisible(
        find.text('CRYSTAL-AF'),
        300,
        scrollable: acScroll,
      );
      expect(find.text('EMBRACE'), findsOneWidget);
      expect(find.text('Find-AF'), findsOneWidget);

      // Filter to Specific Etiologies -> verify mechanical valve/LVAD dabigatran, Fontan, Cancer+AF, Dissection, Thrombophilia, APS, ESUS
      await tester.scrollUntilVisible(
        find.byKey(const Key('anticoag_filter_specificIndications')),
        -400,
        scrollable: acScroll,
      );
      await tester.tap(find.byKey(const Key('anticoag_filter_specificIndications')));
      await tester.pumpAndSettle();
      expect(find.byKey(const Key('anticoag_branch_post_ais')), findsNothing);
      expect(find.byKey(const Key('anticoag_branch_specific')), findsOneWidget);
      expect(find.textContaining('bioprosthetic heart valve OR mild mitral stenosis'), findsOneWidget);
      await tester.scrollUntilVisible(
        find.textContaining('Avoid Dabigatran in Mechanical Valves AND in LVADs'),
        300,
        scrollable: acScroll,
      );
      expect(find.textContaining('COR 3: Harm · LOE B-R'), findsWidgets);
      expect(find.text('RE-ALIGN'), findsOneWidget);
      await tester.scrollUntilVisible(
        find.textContaining('Fontan → Warfarin'),
        300,
        scrollable: acScroll,
      );
      await tester.scrollUntilVisible(
        find.textContaining('Cancer + AF → DOAC > Warfarin'),
        300,
        scrollable: acScroll,
      );
      expect(find.text('CADISS'), findsOneWidget);
      expect(find.textContaining('Inherited thrombophilias'), findsOneWidget);
      await tester.scrollUntilVisible(
        find.textContaining('Avoid Rivaroxaban in Triple-Positive'),
        300,
        scrollable: acScroll,
      );
      await tester.scrollUntilVisible(
        find.text('NAVIGATE ESUS'),
        300,
        scrollable: acScroll,
      );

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
      // 3. Blood Pressure Goals Flowsheet (G3: 2025 HTN Upgrade)
      // ---------------------------------------------------------------------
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

      // Filter to Acute ICH -> verify 2025 HTN 130 to <140 COR 2a A, >60 mmHg, nitroglycerin, COR 3 Harm <130, CPP
      await tester.scrollUntilVisible(
        find.byKey(const Key('bp_filter_acuteIch')),
        -400,
        scrollable: bpScroll,
      );
      await tester.tap(find.byKey(const Key('bp_filter_acuteIch')));
      await tester.pumpAndSettle();
      expect(find.textContaining('130 to <140 mm Hg × ≥7 Days'), findsOneWidget);
      expect(find.text('COR 2a · LOE A'), findsOneWidget);
      await tester.scrollUntilVisible(
        find.textContaining('Avoid >60 mm Hg Drop'),
        300,
        scrollable: bpScroll,
      );
      expect(find.textContaining('nitroglycerin'), findsOneWidget);
      await tester.scrollUntilVisible(
        find.textContaining('HARM: Do NOT Lower SBP <130 mm Hg'),
        300,
        scrollable: bpScroll,
      );
      expect(find.text('COR 3: Harm · LOE B-R'), findsOneWidget);
      await tester.scrollUntilVisible(
        find.text('Large / Severe ICH: Maintain CPP 60 to ≥70 mm Hg'),
        300,
        scrollable: bpScroll,
      );

      // Filter to Secondary Prev -> verify <130/80, <120 nuance, & ICAS <140 carve-out
      await tester.scrollUntilVisible(
        find.byKey(const Key('bp_filter_secondaryPrev')),
        -400,
        scrollable: bpScroll,
      );
      await tester.tap(find.byKey(const Key('bp_filter_secondaryPrev')));
      await tester.pumpAndSettle();
      expect(find.textContaining('<130/80 mm Hg'), findsWidgets);
      expect(find.textContaining('Encourage SBP <120'), findsOneWidget);
      await tester.scrollUntilVisible(
        find.textContaining('ICAS Exception (50%–99% Stenosis): SBP <140 mm Hg'),
        300,
        scrollable: bpScroll,
      );

      // Filter to Primary Prev -> verify PREVENT, Single-Pill Dual Combo & >=2 agents
      await tester.scrollUntilVisible(
        find.byKey(const Key('bp_filter_primaryPrev')),
        -400,
        scrollable: bpScroll,
      );
      await tester.tap(find.byKey(const Key('bp_filter_primaryPrev')));
      await tester.pumpAndSettle();
      expect(find.textContaining('PREVENT ≥7.5%'), findsOneWidget);
      expect(find.textContaining('Single-Pill Dual Combo'), findsOneWidget);
      expect(find.textContaining('≥2 antihypertensive agents'), findsOneWidget);

      await tester.pageBack();
      await tester.pumpAndSettle();

      // ---------------------------------------------------------------------
      // 4. Hyperlipidemia / Dyslipidemia Flowsheet (G1, G10, G11)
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
      expect(
        find.textContaining('Very High-Risk ASCVD → LDL-C <55 mg/dL'),
        findsOneWidget,
      );
      expect(find.textContaining('Non-HDL-C <85 mg/dL'), findsOneWidget);
      expect(find.text('SPARCL'), findsOneWidget);
      await tester.scrollUntilVisible(
        find.textContaining('Non–Very High-Risk ASCVD → LDL-C <70 mg/dL'),
        300,
        scrollable: lipidScroll,
      );
      expect(find.text('TST'), findsWidgets);
      await tester.scrollUntilVisible(
        find.textContaining('Bempedoic Acid (COR 1 Statin Intolerance)'),
        300,
        scrollable: lipidScroll,
      );
      expect(find.text('CLEAR Outcomes'), findsWidgets);
      await tester.scrollUntilVisible(
        find.textContaining('Inclisiran (PCSK9 siRNA'),
        300,
        scrollable: lipidScroll,
      );
      await tester.scrollUntilVisible(
        find.textContaining('4–12 Weeks'),
        300,
        scrollable: lipidScroll,
      );

      // Filter to Lp(a) & ApoB -> verify Universal Lp(a)
      await tester.scrollUntilVisible(
        find.byKey(const Key('lipid_filter_biomarkers')),
        -400,
        scrollable: lipidScroll,
      );
      await tester.tap(find.byKey(const Key('lipid_filter_biomarkers')));
      await tester.pumpAndSettle();
      expect(
        find.textContaining('Universal Once-in-Lifetime Adult Lp(a) Screening'),
        findsOneWidget,
      );
      expect(find.textContaining('≥125 nmol/L'), findsWidgets);

      // Filter to High TG -> verify IPE 2g BID, 150-499 reconciliation, & TG >=500
      await tester.tap(find.byKey(const Key('lipid_filter_triglycerides')));
      await tester.pumpAndSettle();
      expect(find.textContaining('Icosapent Ethyl (IPE) 2 g BID'), findsOneWidget);
      expect(find.textContaining('150–499 mg/dL'), findsWidgets);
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

      // Filter to Primary Prev -> verify PREVENT-ASCVD, CLEAR Outcomes, Omega-3 COR 3 No Benefit A
      await tester.tap(find.byKey(const Key('lipid_filter_primaryPrev')));
      await tester.pumpAndSettle();
      expect(find.textContaining('PREVENT-ASCVD'), findsWidgets);
      await tester.scrollUntilVisible(
        find.text('CLEAR Outcomes'),
        300,
        scrollable: lipidScroll,
      );
      await tester.scrollUntilVisible(
        find.text('COR 3: No Benefit · LOE A'),
        300,
        scrollable: lipidScroll,
      );

      await tester.pageBack();
      await tester.pumpAndSettle();

      // ---------------------------------------------------------------------
      // 5. NEW 5th Flowsheet: Diabetes & Glycemic Targets (G2)
      // ---------------------------------------------------------------------
      await tester.scrollUntilVisible(
        find.byKey(const Key('hub_tree_glycemic')),
        200,
        scrollable: hubScroll,
      );
      await tester.ensureVisible(find.byKey(const Key('hub_tree_glycemic')));
      await tester.pumpAndSettle();
      await tester.tap(find.byKey(const Key('hub_tree_glycemic')));
      await tester.pumpAndSettle();
      expect(find.text('Diabetes & Glycemic Targets'), findsOneWidget);

      final glycemicScroll = find.descendant(
        of: find.byKey(const Key('glycemic_tree_list')),
        matching: find.byType(Scrollable),
      );
      // Acute AIS: pre-IVT <50/>400, <60 rescue, 140-180, SHINE 80-130 COR 3 No Benefit A
      expect(find.textContaining('<50 or >400 mg/dL'), findsOneWidget);
      await tester.scrollUntilVisible(
        find.textContaining('Treat In-Hospital Hypoglycemia (<60 mg/dL)'),
        300,
        scrollable: glycemicScroll,
      );
      await tester.scrollUntilVisible(
        find.textContaining('Target 140–180 mg/dL'),
        300,
        scrollable: glycemicScroll,
      );
      await tester.scrollUntilVisible(
        find.textContaining('SHINE: Intensive IV Insulin (80–130 mg/dL)'),
        300,
        scrollable: glycemicScroll,
      );
      expect(find.text('COR 3: No Benefit · LOE A'), findsOneWidget);

      // Acute ICH filter -> QASC & NICE-SUGAR
      await tester.scrollUntilVisible(
        find.byKey(const Key('glycemic_filter_acuteIch')),
        -400,
        scrollable: glycemicScroll,
      );
      await tester.tap(find.byKey(const Key('glycemic_filter_acuteIch')));
      await tester.pumpAndSettle();
      expect(find.text('QASC'), findsOneWidget);
      await tester.scrollUntilVisible(
        find.text('NICE-SUGAR'),
        300,
        scrollable: glycemicScroll,
      );

      // Secondary Prev filter -> HbA1c <=7%, GLP-1 RA / SGLT2i, IRIS pioglitazone
      await tester.scrollUntilVisible(
        find.byKey(const Key('glycemic_filter_secondaryPrev')),
        -400,
        scrollable: glycemicScroll,
      );
      await tester.tap(find.byKey(const Key('glycemic_filter_secondaryPrev')));
      await tester.pumpAndSettle();
      expect(find.textContaining('HbA1c ≤7%'), findsWidgets);
      await tester.scrollUntilVisible(
        find.textContaining('GLP-1 RA or SGLT2i'),
        300,
        scrollable: glycemicScroll,
      );
      await tester.scrollUntilVisible(
        find.textContaining('IRIS: Pioglitazone'),
        300,
        scrollable: glycemicScroll,
      );

      // Primary Prev filter -> 2024 PriPrev §4.5, GLP-1 RA COR 1 A, HbA1c <=6.5% COR 3 No Benefit B-R
      await tester.scrollUntilVisible(
        find.byKey(const Key('glycemic_filter_primaryPrev')),
        -400,
        scrollable: glycemicScroll,
      );
      await tester.tap(find.byKey(const Key('glycemic_filter_primaryPrev')));
      await tester.pumpAndSettle();
      expect(find.textContaining('2024 PriPrev §4.5'), findsWidgets);
      expect(find.textContaining('GLP-1 RA (COR 1 · LOE A)'), findsOneWidget);
      await tester.scrollUntilVisible(
        find.textContaining('Intensive HbA1c ≤6.5% Target: NOT Beneficial'),
        300,
        scrollable: glycemicScroll,
      );
      expect(find.text('COR 3: No Benefit · LOE B-R'), findsOneWidget);

      expect(tester.takeException(), isNull);
    },
  );

  testWidgets(
    'Zero RenderFlex overflow at portrait 390x844 @ 1.3x text scale (High Contrast) across Hub and all 5 Flowsheets',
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
        Key listKey, {
        int drags = 16,
      }) async {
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
        for (int i = 0; i < drags; i++) {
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
        drags: 22,
      );
      await visitAndScrollToBottom(
        const Key('hub_tree_anticoagulation'),
        const Key('anticoag_tree_list'),
        drags: 22,
      );
      await visitAndScrollToBottom(
        const Key('hub_tree_blood_pressure'),
        const Key('bp_tree_list'),
        drags: 18,
      );
      await visitAndScrollToBottom(
        const Key('hub_tree_hyperlipidemia'),
        const Key('lipid_tree_list'),
        drags: 18,
      );
      await visitAndScrollToBottom(
        const Key('hub_tree_glycemic'),
        const Key('glycemic_tree_list'),
        drags: 18,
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

  test('Guideline metadata constants and engine glucose rationale include all v1.2.0 DOIs and §4.5.1', () {
    expect(kAha2026Metadata.doi, '10.1161/STR.0000000000000513');
    expect(kIch2022Metadata.doi, '10.1161/STR.0000000000000407');
    expect(kSecPrev2021Metadata.doi, '10.1161/STR.0000000000000375');
    expect(kPriPrev2024Metadata.doi, '10.1161/STR.0000000000000475');
    expect(kHtn2025Metadata.doi, '10.1161/CIR.0000000000001356');
    expect(kDyslipidemia2026Metadata.doi, contains('10.1161/CIR.0000000000001423'));
    expect(kDyslipidemia2026Metadata.doi, contains('10.1016/j.jacc.2025.11.016'));

    const engine = StrokeDecisionEngine();
    final eval = engine.evaluate(
      pathwayMode: PathwayMode.adult,
      latestNihss: 8,
      window: LkwWindowCategory.under4_5h,
      state: const CaseDecisionState(glucoseChecked: false),
    );
    final glucoseCard = eval.nextSteps.firstWhere(
      (c) => c.title.contains('Blood Glucose'),
    );
    expect(glucoseCard.evidence.rationaleSummary, contains('<60 mg/dL'));
    expect(glucoseCard.evidence.rationaleSummary, contains('§4.5.1'));
    expect(glucoseCard.evidence.rationaleSummary, contains('140–180 mg/dL'));
    expect(glucoseCard.evidence.rationaleSummary, contains('SHINE'));
  });

  test('Offline legal documents include all 6 guideline DOIs, non-affiliation, file_picker/URL disclosures, and no FDA 520(o) overclaim', () {
    final termsText = kTermsOfServiceDocument.sections
        .expand((s) => [s.heading, ...s.bullets, ...s.paragraphs])
        .join(' ');
    expect(termsText, contains('not a medical device, clinical service, diagnostic tool, or drug dosing calculator'));
    // All 6 authoritative guideline DOIs (P1-4)
    expect(termsText, contains('10.1161/STR.0000000000000513')); // 2026 AIS
    expect(termsText, contains('10.1161/CIR.0000000000001423')); // 2026 Dyslipidemia
    expect(termsText, contains('10.1016/j.jacc.2025.11.016')); // 2026 Dyslipidemia JACC
    expect(termsText, contains('10.1161/CIR.0000000000001356')); // 2025 HTN
    expect(termsText, contains('10.1161/STR.0000000000000475')); // 2024 PriPrev
    expect(termsText, contains('10.1161/STR.0000000000000407')); // 2022 ICH
    expect(termsText, contains('10.1161/STR.0000000000000375')); // 2021 SecPrev
    expect(termsText, contains('GNU General Public License v3.0'));
    // P0-9 explicit non-affiliation disclaimer
    expect(termsText, contains('NOT affiliated with, sponsored by, verified by, or endorsed by'));
    expect(termsText, contains('American College of Cardiology'));
    // P1-3 removal of FDA § 520(o)(1)(E) statutory overclaim
    expect(termsText, isNot(contains('520(o)(1)(E)')));
    expect(termsText, contains('no formal FDA regulatory classification claim'));

    final privacyText = kPrivacyPolicyDocument.sections
        .expand((s) => [s.heading, ...s.bullets, ...s.paragraphs])
        .join(' ');
    expect(privacyText, contains('not a medical device, clinical service, diagnostic tool, or drug dosing calculator'));
    expect(privacyText, contains('Zero Data Collected'));
    // P0-10 file_picker local sandbox & external browser URL disclosures
    expect(privacyText, contains('custom_nihss_plates/'));
    expect(privacyText, contains('file_picker'));
    expect(privacyText, contains('ninds.nih.gov'));
    expect(privacyText, contains('github.com'));
  });

  testWidgets(
    'P0-7: Stale ABCD2 >= 4 never overrides NIHSS > 3 or NIHSS > 5 in AntiplateletTreeBody',
    (tester) async {
      tester.view.physicalSize = const Size(390, 844);
      tester.view.devicePixelRatio = 1.0;
      addTearDown(tester.view.resetPhysicalSize);
      addTearDown(tester.view.resetDevicePixelRatio);

      await tester.pumpWidget(
        _wrapWithMediaQuery(
          child: const Scaffold(body: AntiplateletTreeBody()),
        ),
      );
      await tester.pumpAndSettle();

      final scroll = find.descendant(
        of: find.byKey(const Key('standalone_antiplatelet_scroll')),
        matching: find.byType(Scrollable),
      );

      // 1. Switch to TIA / No NIHSS and set ABCD2 >= 4: YES -> CHANCE/POINT DAPT
      await tester.tap(find.byKey(const Key('standalone_ap_nihss_tia')));
      await tester.pumpAndSettle();
      await tester.scrollUntilVisible(
        find.byKey(const Key('fig4_abcd2_yes')),
        200,
        scrollable: scroll,
      );
      await tester.tap(find.byKey(const Key('fig4_abcd2_yes')));
      await tester.pumpAndSettle();
      expect(find.byKey(const Key('fig4_terminal_chance_point')), findsOneWidget);

      // 2. Switch to NIHSS > 5 -> must clear/ignore ABCD2 >= 4 and route to SAPT
      await tester.scrollUntilVisible(
        find.byKey(const Key('standalone_ap_nihss_gt5')),
        -300,
        scrollable: scroll,
      );
      await tester.tap(find.byKey(const Key('standalone_ap_nihss_gt5')));
      await tester.pumpAndSettle();
      expect(find.byKey(const Key('fig4_abcd2_yes')), findsNothing);
      await tester.scrollUntilVisible(
        find.byKey(const Key('fig4_terminal_sapt_nihss_gt5')),
        250,
        scrollable: scroll,
      );
      expect(find.byKey(const Key('fig4_terminal_sapt_nihss_gt5')), findsOneWidget);
      expect(find.byKey(const Key('fig4_terminal_chance_point')), findsNothing);

      // 3. Switch to LKN >= 24 hr + Athero >50% + NIHSS > 5 -> ABCD2 chips hidden & SAPT
      await tester.scrollUntilVisible(
        find.byKey(const Key('standalone_ap_lkn_over24')),
        -300,
        scrollable: scroll,
      );
      await tester.tap(find.byKey(const Key('standalone_ap_lkn_over24')));
      await tester.pumpAndSettle();
      await tester.scrollUntilVisible(
        find.byKey(const Key('fig4_athero_yes')),
        250,
        scrollable: scroll,
      );
      await tester.tap(find.byKey(const Key('fig4_athero_yes')));
      await tester.pumpAndSettle();
      expect(find.byKey(const Key('fig4_late_abcd2_yes')), findsNothing);
      await tester.scrollUntilVisible(
        find.byKey(const Key('fig4_terminal_sapt_late')),
        250,
        scrollable: scroll,
      );
      expect(find.byKey(const Key('fig4_terminal_sapt_late')), findsOneWidget);
      expect(tester.takeException(), isNull);
    },
  );

  testWidgets(
    'P0-9, P1-11, P1-12, P2-3, P2-4: Zero endorsement/verbatim claims and clinical refinements verified across all 5 Flowsheets',
    (tester) async {
      tester.view.physicalSize = const Size(430, 932);
      tester.view.devicePixelRatio = 1.0;
      addTearDown(tester.view.resetPhysicalSize);
      addTearDown(tester.view.resetDevicePixelRatio);

      // Verify all 5 embeddable bodies have no "Verified Reference" / "Verbatim Reference"
      // and include the independent non-affiliation notice.
      final bodies = <(Widget, Key)>[
        (const AntiplateletTreeBody(), const Key('standalone_antiplatelet_scroll')),
        (const AnticoagulationTreeBody(), const Key('anticoag_tree_list')),
        (const BloodPressureTreeBody(), const Key('bp_tree_list')),
        (const HyperlipidemiaTreeBody(), const Key('lipid_tree_list')),
        (const GlycemicTreeBody(), const Key('glycemic_tree_list')),
      ];

      for (final (body, scrollKey) in bodies) {
        await tester.pumpWidget(_wrapWithMediaQuery(child: Scaffold(body: body)));
        await tester.pumpAndSettle();
        final scroll = find.descendant(
          of: find.byKey(scrollKey),
          matching: find.byType(Scrollable),
        );
        await tester.scrollUntilVisible(
          find.byType(FlowsheetIndependentFooterNote),
          350,
          scrollable: scroll,
        );
        expect(
          find.textContaining('not affiliated with or endorsed by AHA/ASA or ACC'),
          findsWidgets,
        );
        expect(find.textContaining('Verified Reference'), findsNothing);
        expect(find.textContaining('Verbatim Reference'), findsNothing);
        expect(find.textContaining('2026 AHA/ASA Verified'), findsNothing);
      }

      // Verify Hyperlipidemia P1-11 (no bare LOE B, inclisiran LOE C-LD)
      await tester.pumpWidget(
        _wrapWithMediaQuery(child: const Scaffold(body: HyperlipidemiaTreeBody())),
      );
      await tester.pumpAndSettle();
      final lipidScroll = find.descendant(
        of: find.byKey(const Key('lipid_tree_list')),
        matching: find.byType(Scrollable),
      );
      await tester.scrollUntilVisible(
        find.textContaining('Inclisiran (PCSK9 siRNA'),
        300,
        scrollable: lipidScroll,
      );
      expect(find.text('COR 2a · LOE C-LD'), findsOneWidget);
      await tester.scrollUntilVisible(
        find.byKey(const Key('lipid_filter_biomarkers')),
        -400,
        scrollable: lipidScroll,
      );
      await tester.tap(find.byKey(const Key('lipid_filter_biomarkers')));
      await tester.pumpAndSettle();
      expect(find.text('COR 1 · LOE B-NR'), findsOneWidget);
      expect(find.text('COR 1 · LOE B'), findsNothing);

      // Verify Glycemic P2-3 ("type 1 or type 2 diabetes")
      await tester.pumpWidget(
        _wrapWithMediaQuery(child: const Scaffold(body: GlycemicTreeBody())),
      );
      await tester.pumpAndSettle();
      await tester.tap(find.byKey(const Key('glycemic_filter_primaryPrev')));
      await tester.pumpAndSettle();
      expect(find.textContaining('type 1 or type 2 diabetes'), findsOneWidget);

      // Verify Anticoagulation P2-4 (bioprosthetic valve wording)
      await tester.pumpWidget(
        _wrapWithMediaQuery(child: const Scaffold(body: AnticoagulationTreeBody())),
      );
      await tester.pumpAndSettle();
      await tester.tap(find.byKey(const Key('anticoag_filter_specificIndications')));
      await tester.pumpAndSettle();
      expect(
        find.textContaining('history of ischemic stroke/TIA before valve replacement'),
        findsOneWidget,
      );
      expect(find.textContaining('long-term aspirin'), findsOneWidget);
      expect(tester.takeException(), isNull);
    },
  );

  testWidgets(
    'Dual-Screen Master-Detail Flowsheets embedding & >= 44pt filter chip touch targets',
    (tester) async {
      tester.view.physicalSize = const Size(820, 844);
      tester.view.devicePixelRatio = 1.0;
      addTearDown(tester.view.resetPhysicalSize);
      addTearDown(tester.view.resetDevicePixelRatio);

      FlowsheetTopic activeTopic = FlowsheetTopic.antiplatelet;

      await tester.pumpWidget(
        _wrapWithMediaQuery(
          child: StatefulBuilder(
            builder: (context, setState) {
              return Scaffold(
                body: Row(
                  children: [
                    SizedBox(
                      width: 340,
                      child: DecisionTreesHubBody(
                        selectedTopicId: activeTopic.id,
                        onSelectTopic: (topic) =>
                            setState(() => activeTopic = topic),
                      ),
                    ),
                    const VerticalDivider(width: 1),
                    Expanded(
                      child: KeyedSubtree(
                        key: ValueKey<String>(activeTopic.id),
                        child: activeTopic.buildBody(),
                      ),
                    ),
                  ],
                ),
              );
            },
          ),
        ),
      );
      await tester.pumpAndSettle();

      // Zero duplicate AppBars when embedding HubBody + *TreeBody side by side
      expect(find.byType(AppBar), findsNothing);
      expect(find.byType(AntiplateletTreeBody), findsOneWidget);

      // Verify filter chip touch targets meet >= 44pt floor
      final chipSize =
          tester.getSize(find.byKey(const Key('standalone_ap_nihss_le3')));
      expect(chipSize.height, greaterThanOrEqualTo(44.0));

      // Switch across all remaining 4 FlowsheetTopic items live in right pane
      await tester.tap(find.byKey(const Key('hub_tree_anticoagulation')));
      await tester.pumpAndSettle();
      expect(find.byType(AnticoagulationTreeBody), findsOneWidget);
      expect(
        tester.getSize(find.byKey(const Key('anticoag_filter_all'))).height,
        greaterThanOrEqualTo(44.0),
      );

      await tester.tap(find.byKey(const Key('hub_tree_blood_pressure')));
      await tester.pumpAndSettle();
      expect(find.byType(BloodPressureTreeBody), findsOneWidget);
      expect(
        tester.getSize(find.byKey(const Key('bp_filter_all'))).height,
        greaterThanOrEqualTo(44.0),
      );

      final leftHubScroll = find.descendant(
        of: find.byKey(const Key('decision_trees_hub_list')),
        matching: find.byType(Scrollable),
      );

      await tester.scrollUntilVisible(
        find.byKey(const Key('hub_tree_hyperlipidemia')),
        200,
        scrollable: leftHubScroll,
      );
      await tester.tap(find.byKey(const Key('hub_tree_hyperlipidemia')));
      await tester.pumpAndSettle();
      expect(find.byType(HyperlipidemiaTreeBody), findsOneWidget);

      await tester.scrollUntilVisible(
        find.byKey(const Key('hub_tree_glycemic')),
        200,
        scrollable: leftHubScroll,
      );
      await tester.tap(find.byKey(const Key('hub_tree_glycemic')));
      await tester.pumpAndSettle();
      expect(find.byType(GlycemicTreeBody), findsOneWidget);
      expect(tester.takeException(), isNull);
    },
  );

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
