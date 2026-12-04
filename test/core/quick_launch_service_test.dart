import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:stwoke/core/legal/legal_documents.dart';
import 'package:stwoke/core/media/local_plate_service.dart';
import 'package:stwoke/core/privacy/privacy_settings.dart';
import 'package:stwoke/core/services/quick_launch_service.dart';
import 'package:stwoke/core/speech/bedside_tts_service.dart';
import 'package:stwoke/data/repositories/case_repository.dart';
import 'package:stwoke/features/cases/case_workspace_screen.dart';
import 'package:stwoke/features/onboarding/hcp_gate_screen.dart';
import 'package:stwoke/main.dart';
import 'package:stwoke/state/app_providers.dart';

const MethodChannel _kQuickLaunchChannel =
    MethodChannel(QuickLaunchService.channelName);

/// Sends a simulated native -> Dart MethodCall over the default binary messenger.
Future<void> _simulateNativeCall(String method, dynamic arguments) async {
  final codec = const StandardMethodCodec();
  final byteData = codec.encodeMethodCall(MethodCall(method, arguments));
  await TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger
      .handlePlatformMessage(
    QuickLaunchService.channelName,
    byteData,
    (_) {},
  );
}

Future<({SharedPrefsCaseRepository repo, PrivacySettingsStore store})>
    _pumpStwokeApp(
  WidgetTester tester, {
  required bool acceptedTos,
  bool use24HourClock = true,
}) async {
  tester.view.physicalSize = const Size(390, 844);
  tester.view.devicePixelRatio = 1.0;
  addTearDown(tester.view.resetPhysicalSize);
  addTearDown(tester.view.resetDevicePixelRatio);

  SharedPreferences.setMockInitialValues({});
  final prefs = await SharedPreferences.getInstance();
  final store = PrivacySettingsStore(prefs);
  await store.save(
    PrivacySettings(
      hcpAttested: acceptedTos,
      acceptedTosVersion: acceptedTos ? kCurrentTosVersion : null,
      use24HourClock: use24HourClock,
    ),
  );
  final repo = SharedPrefsCaseRepository(prefs);

  await tester.pumpWidget(
    ProviderScope(
      overrides: [
        privacySettingsStoreProvider.overrideWithValue(store),
        caseRepositoryProvider.overrideWithValue(repo),
        bedsideTtsProvider.overrideWithValue(NoopBedsideTtsService()),
        localPlateServiceProvider.overrideWithValue(FakeLocalPlateService()),
      ],
      child: const StwokeApp(),
    ),
  );
  await tester.pumpAndSettle();
  return (repo: repo, store: store);
}

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  tearDown(() {
    TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger
        .setMockMethodCallHandler(_kQuickLaunchChannel, null);
  });

  group('QuickLaunchService unit tests', () {
    test('returns exact cold-start timestamp from getInitialCodeStrokeTrigger',
        () async {
      final expected = DateTime(2026, 4, 15, 3, 42, 19, 125);
      TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger
          .setMockMethodCallHandler(_kQuickLaunchChannel, (call) async {
        if (call.method == QuickLaunchService.getInitialTriggerMethod) {
          return expected.millisecondsSinceEpoch;
        }
        return null;
      });

      final service = QuickLaunchService();
      addTearDown(service.dispose);

      final actual = await service.getInitialTrigger();
      expect(actual, expected);
    });

    test('returns null cleanly when no native handler is registered', () async {
      final service = QuickLaunchService();
      addTearDown(service.dispose);

      final actual = await service.getInitialTrigger();
      expect(actual, isNull);
    });

    test('emits exact timestamp and fallback clock on warm onCodeStrokeTrigger',
        () async {
      final fallbackNow = DateTime(2026, 4, 15, 9, 0, 0);
      final service = QuickLaunchService(clock: () => fallbackNow);
      addTearDown(service.dispose);
      service.startListening();

      final received = <DateTime>[];
      final sub = service.onTrigger.listen(received.add);
      addTearDown(sub.cancel);

      final intStamp = DateTime(2026, 4, 15, 4, 11, 22, 333);
      final mapStamp = DateTime(2026, 4, 15, 5, 22, 33, 444);

      await _simulateNativeCall(
        QuickLaunchService.onTriggerMethod,
        intStamp.millisecondsSinceEpoch,
      );
      await _simulateNativeCall(
        QuickLaunchService.onTriggerMethod,
        {'pagedAtEpochMs': mapStamp.millisecondsSinceEpoch},
      );
      await _simulateNativeCall(QuickLaunchService.onTriggerMethod, null);

      expect(received, [intStamp, mapStamp, fallbackNow]);
    });
  });

  group('StwokeApp quick-launch end-to-end flow', () {
    testWidgets(
      'Cold-start widget launch stamps exact createdAt & pagedTime and opens Clock tab (Tab 0)',
      (tester) async {
        final tapTime = DateTime(2026, 4, 15, 3, 42, 19, 250);
        int? initialPayload = tapTime.millisecondsSinceEpoch;

        TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger
            .setMockMethodCallHandler(_kQuickLaunchChannel, (call) async {
          if (call.method == QuickLaunchService.getInitialTriggerMethod) {
            final value = initialPayload;
            initialPayload = null;
            return value;
          }
          return null;
        });

        final env = await _pumpStwokeApp(tester, acceptedTos: true);

        final cases = await env.repo.loadAllCases();
        expect(cases, hasLength(1));
        expect(cases.single.createdAt, tapTime);
        expect(cases.single.metrics.pagedTime, tapTime);

        expect(find.byType(CaseWorkspaceScreen), findsOneWidget);
        expect(find.byKey(const Key('clock_tab_list')), findsOneWidget);

        final navBar = tester.widget<NavigationBar>(find.byType(NavigationBar));
        expect(navBar.selectedIndex, 0);

        // Exact stamped Paged Time is shown and editable on the Clock tab.
        expect(find.textContaining('03:42'), findsOneWidget);
        expect(find.textContaining('Tap to adjust'), findsOneWidget);
      },
    );

    testWidgets(
      'Warm-start widget trigger creates new timestamped case and opens Clock tab (Tab 0)',
      (tester) async {
        TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger
            .setMockMethodCallHandler(_kQuickLaunchChannel, (call) async {
          if (call.method == QuickLaunchService.getInitialTriggerMethod) {
            return null;
          }
          return null;
        });

        final env = await _pumpStwokeApp(tester, acceptedTos: true);

        // Normal launch starts on Home with zero cases; switch to Flowsheets tab
        // first to ensure warm quick-launch resets root tab cleanly to Code Stroke.
        expect(find.byType(CaseWorkspaceScreen), findsNothing);
        expect(await env.repo.loadAllCases(), isEmpty);
        await tester.tap(find.byKey(const Key('home_nav_flowsheets')));
        await tester.pumpAndSettle();
        expect(
          tester
              .widget<NavigationBar>(find.byKey(const Key('home_bottom_nav')))
              .selectedIndex,
          1,
        );

        // First warm trigger from home/lock-screen widget.
        final firstTap = DateTime(2026, 4, 15, 14, 27, 5, 750);
        await _simulateNativeCall(
          QuickLaunchService.onTriggerMethod,
          firstTap.millisecondsSinceEpoch,
        );
        await tester.pumpAndSettle();

        var cases = await env.repo.loadAllCases();
        expect(cases, hasLength(1));
        expect(cases.single.createdAt, firstTap);
        expect(cases.single.metrics.pagedTime, firstTap);
        expect(find.byType(CaseWorkspaceScreen), findsOneWidget);
        expect(find.byKey(const Key('clock_tab_list')), findsOneWidget);
        expect(
          tester.widget<NavigationBar>(find.byType(NavigationBar)).selectedIndex,
          0,
        );
        expect(find.textContaining('14:27'), findsOneWidget);

        // Second warm trigger while already inside Case #1 opens Case #2 on Tab 0
        // cleanly without stacking workspaces.
        final secondTap = DateTime(2026, 4, 15, 15, 9, 44, 100);
        await _simulateNativeCall(
          QuickLaunchService.onTriggerMethod,
          secondTap.millisecondsSinceEpoch,
        );
        await tester.pumpAndSettle();

        cases = await env.repo.loadAllCases();
        expect(cases, hasLength(2));
        final newest = cases.firstWhere((c) => c.caseNumber == 2);
        expect(newest.createdAt, secondTap);
        expect(newest.metrics.pagedTime, secondTap);
        expect(find.text('Case #2'), findsOneWidget);
        expect(find.textContaining('15:09'), findsOneWidget);
        expect(
          tester.widget<NavigationBar>(find.byType(NavigationBar)).selectedIndex,
          0,
        );

        // Navigating back from quick-launched Case #2 lands cleanly on Code Stroke tab (index 0)
        await tester.pageBack();
        await tester.pumpAndSettle();
        expect(
          tester
              .widget<NavigationBar>(find.byKey(const Key('home_bottom_nav')))
              .selectedIndex,
          0,
        );
      },
    );

    testWidgets(
      'Mandatory ToS gate holds pending widget trigger with exact timestamp until accepted, then auto-launches Clock tab',
      (tester) async {
        final tapTimeBeforeTos = DateTime(2026, 4, 15, 6, 15, 30, 500);
        int? initialPayload = tapTimeBeforeTos.millisecondsSinceEpoch;

        TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger
            .setMockMethodCallHandler(_kQuickLaunchChannel, (call) async {
          if (call.method == QuickLaunchService.getInitialTriggerMethod) {
            final value = initialPayload;
            initialPayload = null;
            return value;
          }
          return null;
        });

        final env = await _pumpStwokeApp(tester, acceptedTos: false);

        // Must stay gated on HcpGateScreen with zero cases created yet.
        expect(find.byType(HcpGateScreen), findsOneWidget);
        expect(find.byType(CaseWorkspaceScreen), findsNothing);
        expect(await env.repo.loadAllCases(), isEmpty);

        // Accept mandatory ToS & HCP attestation.
        for (final key in const [
          Key('tos_checkbox_hcp_cert'),
          Key('tos_checkbox_zero_phi'),
          Key('tos_checkbox_terms_privacy'),
        ]) {
          final finder = find.byKey(key);
          await tester.ensureVisible(finder);
          await tester.tap(finder);
          await tester.pumpAndSettle();
        }

        final agreeBtn = find.byKey(const Key('tos_agree_enter_button'));
        await tester.ensureVisible(agreeBtn);
        await tester.tap(agreeBtn);
        await tester.pumpAndSettle();

        // Pending widget trigger automatically executes with exact pre-ToS tap timestamp!
        final cases = await env.repo.loadAllCases();
        expect(cases, hasLength(1));
        expect(cases.single.createdAt, tapTimeBeforeTos);
        expect(cases.single.metrics.pagedTime, tapTimeBeforeTos);

        expect(find.byType(HcpGateScreen), findsNothing);
        expect(find.byType(CaseWorkspaceScreen), findsOneWidget);
        expect(find.byKey(const Key('clock_tab_list')), findsOneWidget);
        expect(
          tester.widget<NavigationBar>(find.byType(NavigationBar)).selectedIndex,
          0,
        );
        expect(find.textContaining('06:15'), findsOneWidget);
      },
    );
  });
}
