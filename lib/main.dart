import 'package:flutter/foundation.dart' show kIsWeb;
import 'package:material_ui/material_ui.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:shared_preferences/shared_preferences.dart';

import 'app/theme/app_theme.dart';
import 'core/privacy/privacy_settings.dart';
import 'data/database/app_database.dart';
import 'data/repositories/case_repository.dart';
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

class StwokeApp extends ConsumerWidget {
  const StwokeApp({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final settings = ref.watch(privacySettingsProvider);

    return MaterialApp(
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
        return MediaQuery(
          data: mediaQuery.copyWith(
            textScaler: TextScaler.linear(settings.textScaleFactor),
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
