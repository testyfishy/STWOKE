import 'dart:async';

import 'package:flutter/foundation.dart' show kIsWeb;
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';
import 'package:shared_preferences/shared_preferences.dart';

import 'app/theme/app_theme.dart';
import 'core/privacy/privacy_settings.dart';
import 'data/database/app_database.dart';
import 'data/repositories/case_repository.dart';
import 'domain/models/clinical_enums.dart';
import 'features/cases/case_workspace_screen.dart';
import 'features/cases/cases_home_screen.dart';
import 'features/onboarding/hcp_gate_screen.dart';
import 'state/app_providers.dart';

Future<void> main() async {
  WidgetsFlutterBinding.ensureInitialized();

  final prefs = await SharedPreferences.getInstance();
  final settingsStore = PrivacySettingsStore(prefs);

  late final CaseRepository repository;
  if (kIsWeb) {
    repository = SharedPrefsCaseRepository(prefs);
  } else {
    final db = await AppDatabase.openLocal();
    repository = SqliteCaseRepository(db);
  }

  runApp(
    ProviderScope(
      overrides: [
        privacySettingsStoreProvider.overrideWithValue(settingsStore),
        caseRepositoryProvider.overrideWithValue(repository),
      ],
      child: const StwokeApp(),
    ),
  );
}

class StwokeApp extends ConsumerStatefulWidget {
  const StwokeApp({super.key});

  @override
  ConsumerState<StwokeApp> createState() => _StwokeAppState();
}

class _StwokeAppState extends ConsumerState<StwokeApp>
    with WidgetsBindingObserver {
  final GlobalKey<NavigatorState> _navigatorKey = GlobalKey<NavigatorState>();
  StreamSubscription<DateTime>? _quickLaunchSub;
  DateTime? _pendingTriggerTime;
  bool _isHandlingTrigger = false;

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addObserver(this);
    final quickLaunch = ref.read(quickLaunchServiceProvider);
    quickLaunch.startListening();
    _quickLaunchSub = quickLaunch.onTrigger.listen(_enqueueQuickLaunchTrigger);

    WidgetsBinding.instance.addPostFrameCallback((_) {
      unawaited(_checkInitialQuickLaunch());
    });
  }

  @override
  void dispose() {
    WidgetsBinding.instance.removeObserver(this);
    _quickLaunchSub?.cancel();
    super.dispose();
  }

  @override
  void didChangeAppLifecycleState(AppLifecycleState state) {
    if (state == AppLifecycleState.resumed) {
      unawaited(ref.read(casesProvider.notifier).runPrivacySweep());
    }
  }

  Future<void> _checkInitialQuickLaunch() async {
    final initialTrigger =
        await ref.read(quickLaunchServiceProvider).getInitialTrigger();
    if (!mounted || initialTrigger == null) return;
    _enqueueQuickLaunchTrigger(initialTrigger);
  }

  void _enqueueQuickLaunchTrigger(DateTime pagedAt) {
    _pendingTriggerTime = pagedAt;
    unawaited(_tryConsumePendingTrigger());
  }

  Future<void> _tryConsumePendingTrigger() async {
    if (!mounted || _isHandlingTrigger || _pendingTriggerTime == null) return;

    // Respect the mandatory ToS / HCP gate: preserve the exact tap timestamp
    // and execute automatically once the user accepts the current ToS.
    final settings = ref.read(privacySettingsProvider);
    if (!settings.hasAcceptedCurrentTos) return;

    final triggerTime = _pendingTriggerTime!;
    _pendingTriggerTime = null;
    _isHandlingTrigger = true;

    try {
      // Ensure existing local cases finish loading before creating a new case.
      await ref.read(casesProvider.future);
      if (!mounted) return;

      final pkg = await ref.read(casesProvider.notifier).createNewCase(
            pathwayMode: PathwayMode.adult,
            pagedAt: triggerTime,
          );
      if (!mounted) return;

      _openNewCaseClockTab(pkg.id);
    } finally {
      _isHandlingTrigger = false;
      if (mounted && _pendingTriggerTime != null) {
        unawaited(_tryConsumePendingTrigger());
      }
    }
  }

  void _openNewCaseClockTab(String caseId) {
    void pushWorkspace() {
      if (!mounted) return;
      final nav = _navigatorKey.currentState;
      if (nav == null) return;
      // Ensure the root Home shell is positioned on Code Stroke (Tab 0) with the
      // newly launched case selected in Dual-Screen Master–Detail mode behind it.
      ref.read(homeTabIndexProvider.notifier).selectTab(0);
      ref.read(selectedHomeCaseIdProvider.notifier).select(caseId);
      nav.popUntil((route) => route.isFirst);
      nav.push(
        MaterialPageRoute<void>(
          builder: (_) => CaseWorkspaceScreen(
            caseId: caseId,
            initialTabIndex: 0,
          ),
        ),
      );
    }

    if (_navigatorKey.currentState != null) {
      pushWorkspace();
    } else {
      WidgetsBinding.instance.addPostFrameCallback((_) => pushWorkspace());
    }
  }

  @override
  Widget build(BuildContext context) {
    final settings = ref.watch(privacySettingsProvider);

    ref.listen<PrivacySettings>(privacySettingsProvider, (previous, next) {
      final wasAccepted = previous?.hasAcceptedCurrentTos ?? false;
      if (!wasAccepted &&
          next.hasAcceptedCurrentTos &&
          _pendingTriggerTime != null) {
        WidgetsBinding.instance.addPostFrameCallback((_) {
          unawaited(_tryConsumePendingTrigger());
        });
      }
    });

    return MaterialApp(
      navigatorKey: _navigatorKey,
      title: 'STWOKE — Acute Stroke & NIHSS',
      debugShowCheckedModeBanner: false,
      theme: AppTheme.build(
        brightness: Brightness.light,
        highContrast: settings.highContrastMode,
        colorBlindMode: settings.colorBlindMode,
      ),
      darkTheme: AppTheme.build(
        brightness: Brightness.dark,
        highContrast: settings.highContrastMode,
        colorBlindMode: settings.colorBlindMode,
      ),
      themeMode: settings.themeMode,
      builder: (context, child) {
        final mediaQuery = MediaQuery.of(context);
        final osScale = mediaQuery.textScaler.scale(1.0);
        final effectiveScale =
            (osScale * settings.textScaleFactor).clamp(0.85, 1.5);
        return MediaQuery(
          data: mediaQuery.copyWith(
            textScaler: TextScaler.linear(effectiveScale),
          ),
          child: child ?? const SizedBox.shrink(),
        );
      },
      home: settings.hasAcceptedCurrentTos
          ? const CasesHomeScreen()
          : const HcpGateScreen(),
    );
  }
}
