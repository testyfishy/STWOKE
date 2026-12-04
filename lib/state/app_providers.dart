import 'package:material_ui/material_ui.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:uuid/uuid.dart';

import '../core/legal/legal_documents.dart';
import '../core/media/local_plate_service.dart';
import '../core/privacy/privacy_settings.dart';
import '../core/services/quick_launch_service.dart';
import '../core/speech/bedside_tts_service.dart';
import '../data/repositories/case_repository.dart';
import '../domain/models/case_metrics.dart';
import '../domain/models/case_package.dart';
import '../domain/models/clinical_enums.dart';
import '../domain/models/nihss_models.dart';

const _uuid = Uuid();

/// Must be overridden in ProviderScope at startup.
final caseRepositoryProvider = Provider<CaseRepository>((ref) {
  throw UnimplementedError('caseRepositoryProvider must be overridden');
});

/// Must be overridden in ProviderScope at startup.
final privacySettingsStoreProvider = Provider<PrivacySettingsStore>((ref) {
  throw UnimplementedError('privacySettingsStoreProvider must be overridden');
});

/// Offline on-device TTS service for Spanish bedside NIHSS prompts.
/// Overridable with [NoopBedsideTtsService] in unit/widget tests.
final bedsideTtsProvider = Provider<BedsideTtsService>((ref) {
  final service = FlutterBedsideTtsService();
  ref.onDispose(() {
    service.dispose();
  });
  return service;
});

/// Local on-device custom NIHSS visual plate picker/storage & external URL launcher.
/// Overridable with [FakeLocalPlateService] in unit/widget tests.
final localPlateServiceProvider = Provider<LocalPlateService>((ref) {
  return DeviceLocalPlateService();
});

/// Native home/lock-screen widget & deep-link quick-launch bridge.
final quickLaunchServiceProvider = Provider<QuickLaunchService>((ref) {
  final service = QuickLaunchService();
  ref.onDispose(service.dispose);
  return service;
});

class PrivacySettingsNotifier extends Notifier<PrivacySettings> {
  @override
  PrivacySettings build() {
    return ref.watch(privacySettingsStoreProvider).load();
  }

  Future<void> attestHcp() => acceptTermsAndAttestHcp();

  Future<void> acceptTermsAndAttestHcp() async {
    state = state.copyWith(
      hcpAttested: true,
      acceptedTosVersion: kCurrentTosVersion,
    );
    await ref.read(privacySettingsStoreProvider).save(state);
  }

  Future<void> revokeTosAcceptance() async {
    state = state.copyWith(
      hcpAttested: false,
      clearAcceptedTosVersion: true,
    );
    await ref.read(privacySettingsStoreProvider).save(state);
  }

  Future<void> setAutoScrubHours(int hours) async {
    state = state.copyWith(autoScrubHours: hours);
    await ref.read(privacySettingsStoreProvider).save(state);
  }

  Future<void> setAutoPurgeDays(int days) async {
    state = state.copyWith(autoPurgeDays: days);
    await ref.read(privacySettingsStoreProvider).save(state);
  }

  Future<void> setUse24HourClock(bool use24h) async {
    state = state.copyWith(use24HourClock: use24h);
    await ref.read(privacySettingsStoreProvider).save(state);
  }

  Future<void> setThemeMode(ThemeMode mode) async {
    state = state.copyWith(themeMode: mode);
    await ref.read(privacySettingsStoreProvider).save(state);
  }

  Future<void> setHighContrastMode(bool enabled) async {
    state = state.copyWith(highContrastMode: enabled);
    await ref.read(privacySettingsStoreProvider).save(state);
  }

  Future<void> setColorBlindMode(ColorBlindMode mode) async {
    state = state.copyWith(colorBlindMode: mode);
    await ref.read(privacySettingsStoreProvider).save(state);
  }

  Future<void> setTextScaleFactor(double scale) async {
    state = state.copyWith(textScaleFactor: scale);
    await ref.read(privacySettingsStoreProvider).save(state);
  }

  Future<void> setEnablePediatricSection(bool enabled) async {
    state = state.copyWith(enablePediatricSection: enabled);
    await ref.read(privacySettingsStoreProvider).save(state);
  }

  Future<void> setSwipeRightAction(SwipeCaseAction action) async {
    state = state.copyWith(swipeRightAction: action);
    await ref.read(privacySettingsStoreProvider).save(state);
  }

  Future<void> setSwipeLeftAction(SwipeCaseAction action) async {
    state = state.copyWith(swipeLeftAction: action);
    await ref.read(privacySettingsStoreProvider).save(state);
  }

  Future<void> setCustomSceneImagePath(String? path) async {
    final trimmed = path?.trim();
    if (trimmed == null || trimmed.isEmpty) {
      await clearCustomSceneImage();
      return;
    }
    final previous = state.customSceneImagePath;
    if (previous != null && previous != trimmed) {
      await ref.read(localPlateServiceProvider).deleteLocalPlate(previous);
    }
    state = state.copyWith(customSceneImagePath: trimmed);
    await ref.read(privacySettingsStoreProvider).save(state);
  }

  Future<void> setCustomNamingImagePath(String? path) async {
    final trimmed = path?.trim();
    if (trimmed == null || trimmed.isEmpty) {
      await clearCustomNamingImage();
      return;
    }
    final previous = state.customNamingImagePath;
    if (previous != null && previous != trimmed) {
      await ref.read(localPlateServiceProvider).deleteLocalPlate(previous);
    }
    state = state.copyWith(customNamingImagePath: trimmed);
    await ref.read(privacySettingsStoreProvider).save(state);
  }

  Future<void> clearCustomSceneImage() async {
    final previous = state.customSceneImagePath;
    state = state.copyWith(clearCustomSceneImagePath: true);
    await ref.read(privacySettingsStoreProvider).save(state);
    if (previous != null) {
      await ref.read(localPlateServiceProvider).deleteLocalPlate(previous);
    }
  }

  Future<void> clearCustomNamingImage() async {
    final previous = state.customNamingImagePath;
    state = state.copyWith(clearCustomNamingImagePath: true);
    await ref.read(privacySettingsStoreProvider).save(state);
    if (previous != null) {
      await ref.read(localPlateServiceProvider).deleteLocalPlate(previous);
    }
  }
}

final privacySettingsProvider = NotifierProvider<PrivacySettingsNotifier, PrivacySettings>(
  PrivacySettingsNotifier.new,
);

class CasesNotifier extends AsyncNotifier<List<CasePackage>> {
  @override
  Future<List<CasePackage>> build() async {
    final repo = ref.watch(caseRepositoryProvider);
    final loaded = await repo.loadAllCases();
    final settings = ref.read(privacySettingsProvider);
    return _applyAutoPrivacySweep(loaded, settings, repo);
  }

  Future<List<CasePackage>> _applyAutoPrivacySweep(
    List<CasePackage> cases,
    PrivacySettings settings,
    CaseRepository repo,
  ) async {
    final now = DateTime.now();
    final result = <CasePackage>[];

    for (final c in cases) {
      if (settings.autoPurgeDays > 0 &&
          c.isArchived &&
          now.difference(c.updatedAt).inDays >= settings.autoPurgeDays) {
        await repo.deleteCase(c.id);
        continue;
      }

      if (settings.autoScrubHours > 0 &&
          !c.metrics.isTimeScrubbed &&
          now.difference(c.updatedAt).inHours >= settings.autoScrubHours) {
        final scrubbed = _scrubCase(c, now);
        await repo.saveCase(scrubbed);
        result.add(scrubbed);
      } else {
        result.add(c);
      }
    }
    return result;
  }

  CasePackage _scrubCase(CasePackage c, DateTime refTime) {
    final scrubbedMetrics = c.metrics.scrubExactTimestamps(refTime);
    final scrubbedNihss = c.nihssHistory
        .map((n) => n.copyWith(clearRecordedAt: true))
        .toList();
    return c.copyWith(
      metrics: scrubbedMetrics,
      nihssHistory: scrubbedNihss,
    );
  }

  Future<CasePackage> createNewCase({
    PathwayMode pathwayMode = PathwayMode.adult,
    DateTime? pagedAt,
  }) async {
    final repo = ref.read(caseRepositoryProvider);
    final stamp = pagedAt ?? DateTime.now();
    final number = await repo.nextCaseNumber();
    final caseId = _uuid.v4();

    final initialNihss = NihssAssessment(
      id: _uuid.v4(),
      caseId: caseId,
      stageLabel: 'Baseline',
      scores: const {},
      recordedAt: stamp,
      relativeMinutesFromStart: 0,
      isPediatric: pathwayMode == PathwayMode.pediatric,
    );

    final pkg = CasePackage(
      id: caseId,
      caseNumber: number,
      pathwayMode: pathwayMode,
      createdAt: stamp,
      updatedAt: stamp,
      metrics: CaseMetrics(pagedTime: stamp),
      nihssHistory: [initialNihss],
    );

    await repo.saveCase(pkg);
    final current = List<CasePackage>.from(state.value ?? const []);
    current.add(pkg);
    _sortCases(current);
    state = AsyncData(current);
    return pkg;
  }

  static void _sortCases(List<CasePackage> list) {
    list.sort((a, b) {
      if (a.isArchived != b.isArchived) return a.isArchived ? 1 : -1;
      if (!a.isArchived && a.isPinned != b.isPinned) return a.isPinned ? -1 : 1;
      return b.updatedAt.compareTo(a.updatedAt);
    });
  }

  Future<void> updateCase(CasePackage updated) async {
    final repo = ref.read(caseRepositoryProvider);
    final stamped = updated.copyWith(updatedAt: DateTime.now());
    await repo.saveCase(stamped);

    final current = List<CasePackage>.from(state.value ?? const []);
    final idx = current.indexWhere((c) => c.id == stamped.id);
    if (idx >= 0) {
      current[idx] = stamped;
    } else {
      current.insert(0, stamped);
    }
    _sortCases(current);
    state = AsyncData(current);
  }

  /// Restores an exact snapshot of a case (used for Undo after swipe Archive/Delete).
  Future<void> restoreCase(CasePackage snapshot) async {
    final repo = ref.read(caseRepositoryProvider);
    await repo.saveCase(snapshot);
    final current = List<CasePackage>.from(state.value ?? const []);
    final idx = current.indexWhere((c) => c.id == snapshot.id);
    if (idx >= 0) {
      current[idx] = snapshot;
    } else {
      current.add(snapshot);
    }
    _sortCases(current);
    state = AsyncData(current);
  }

  Future<void> togglePin(String caseId) async {
    final current = state.value ?? const [];
    final pkg = current.firstWhere((c) => c.id == caseId);
    final next = pkg.copyWith(isPinned: !pkg.isPinned);
    final repo = ref.read(caseRepositoryProvider);
    await repo.saveCase(next);
    final updated = List<CasePackage>.from(current);
    final idx = updated.indexWhere((c) => c.id == caseId);
    if (idx >= 0) updated[idx] = next;
    _sortCases(updated);
    state = AsyncData(updated);
  }

  Future<void> addSerialNihss(String caseId, String stageLabel) async {
    final current = state.value ?? const [];
    final pkg = current.firstWhere((c) => c.id == caseId);
    final now = DateTime.now();
    final offsetMins = now.difference(pkg.createdAt).inMinutes.clamp(0, 100000);
    final newExam = NihssAssessment(
      id: _uuid.v4(),
      caseId: caseId,
      stageLabel: stageLabel,
      scores: const {},
      recordedAt: pkg.metrics.isTimeScrubbed ? null : now,
      relativeMinutesFromStart: offsetMins,
      isPediatric: pkg.pathwayMode == PathwayMode.pediatric,
    );
    await updateCase(
      pkg.copyWith(nihssHistory: [...pkg.nihssHistory, newExam]),
    );
  }

  Future<void> scrubCaseTimestamps(String caseId) async {
    final current = state.value ?? const [];
    final pkg = current.firstWhere((c) => c.id == caseId);
    final scrubbed = _scrubCase(pkg, DateTime.now());
    await updateCase(scrubbed);
  }

  Future<void> toggleArchive(String caseId, {bool scrubOnArchive = true}) async {
    final current = state.value ?? const [];
    final pkg = current.firstWhere((c) => c.id == caseId);
    final nextArchived = !pkg.isArchived;
    var next = pkg.copyWith(
      isArchived: nextArchived,
      isPinned: nextArchived ? false : pkg.isPinned,
    );
    if (next.isArchived && scrubOnArchive) {
      next = _scrubCase(next, DateTime.now());
    }
    await updateCase(next);
  }

  Future<void> deleteCase(String caseId) async {
    final repo = ref.read(caseRepositoryProvider);
    await repo.deleteCase(caseId);
    final current = (state.value ?? const []).where((c) => c.id != caseId).toList();
    state = AsyncData(current);
  }

  Future<void> wipeAllCases() async {
    final repo = ref.read(caseRepositoryProvider);
    await repo.deleteAllCases();
    state = const AsyncData([]);
  }
}

final casesProvider = AsyncNotifierProvider<CasesNotifier, List<CasePackage>>(
  CasesNotifier.new,
);

/// Active root Home tab index: 0 = Code Stroke, 1 = Flowsheets.
class HomeTabIndexNotifier extends Notifier<int> {
  @override
  int build() => 0;

  void selectTab(int index) {
    state = index.clamp(0, 1);
  }
}

final homeTabIndexProvider = NotifierProvider<HomeTabIndexNotifier, int>(
  HomeTabIndexNotifier.new,
);

/// Convenience selector for a single active CasePackage by ID.
final caseByIdProvider = Provider.family<CasePackage?, String>((ref, id) {
  final cases = ref.watch(casesProvider).value;
  if (cases == null) return null;
  for (final c in cases) {
    if (c.id == id) return c;
  }
  return null;
});
