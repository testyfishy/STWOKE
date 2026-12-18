import 'dart:async';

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

/// Scrubbed sentinel timestamp (epoch midnight UTC) used to strip exact
/// clinical encounter date/clock metadata from `CasePackage.createdAt`.
final DateTime kScrubbedCreatedAtSentinel = DateTime.utc(1970, 1, 1);

/// Must be overridden in ProviderScope at startup.
final caseRepositoryProvider = Provider<CaseRepository>((ref) {
  throw UnimplementedError('caseRepositoryProvider must be overridden');
});

/// Must be overridden in ProviderScope at startup.
final privacySettingsStoreProvider = Provider<PrivacySettingsStore>((ref) {
  throw UnimplementedError('privacySettingsStoreProvider must be overridden');
});

/// Offline on-device TTS service for multilingual bedside NIHSS prompts.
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
    if (ref.read(casesProvider).hasValue) {
      await ref.read(casesProvider.notifier).runPrivacySweep();
    }
  }

  Future<void> setAutoPurgeDays(int days) async {
    state = state.copyWith(autoPurgeDays: days);
    await ref.read(privacySettingsStoreProvider).save(state);
    if (ref.read(casesProvider).hasValue) {
      await ref.read(casesProvider.notifier).runPrivacySweep();
    }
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
    final nextState = state.copyWith(customSceneImagePath: trimmed);
    // Persist new path BEFORE deleting old plate so save failure never loses data.
    await ref.read(privacySettingsStoreProvider).save(nextState);
    state = nextState;
    if (previous != null && previous != trimmed) {
      await ref.read(localPlateServiceProvider).deleteLocalPlate(previous);
    }
  }

  Future<void> setCustomNamingImagePath(String? path) async {
    final trimmed = path?.trim();
    if (trimmed == null || trimmed.isEmpty) {
      await clearCustomNamingImage();
      return;
    }
    final previous = state.customNamingImagePath;
    final nextState = state.copyWith(customNamingImagePath: trimmed);
    // Persist new path BEFORE deleting old plate so save failure never loses data.
    await ref.read(privacySettingsStoreProvider).save(nextState);
    state = nextState;
    if (previous != null && previous != trimmed) {
      await ref.read(localPlateServiceProvider).deleteLocalPlate(previous);
    }
  }

  Future<void> clearCustomSceneImage() async {
    final previous = state.customSceneImagePath;
    final nextState = state.copyWith(clearCustomSceneImagePath: true);
    await ref.read(privacySettingsStoreProvider).save(nextState);
    state = nextState;
    if (previous != null) {
      await ref.read(localPlateServiceProvider).deleteLocalPlate(previous);
    }
  }

  Future<void> clearCustomNamingImage() async {
    final previous = state.customNamingImagePath;
    final nextState = state.copyWith(clearCustomNamingImagePath: true);
    await ref.read(privacySettingsStoreProvider).save(nextState);
    state = nextState;
    if (previous != null) {
      await ref.read(localPlateServiceProvider).deleteLocalPlate(previous);
    }
  }
}

final privacySettingsProvider = NotifierProvider<PrivacySettingsNotifier, PrivacySettings>(
  PrivacySettingsNotifier.new,
);

class CasesNotifier extends AsyncNotifier<List<CasePackage>> {
  /// Lightweight FIFO mutation queue ensuring sequential repository writes and
  /// eliminating lost-update races across rapid bedside edits.
  Future<void> _mutationQueue = Future<void>.value();

  Future<T> _serialize<T>(Future<T> Function() task) {
    final completer = Completer<T>();
    _mutationQueue = _mutationQueue.then((_) async {
      try {
        completer.complete(await task());
      } catch (e, st) {
        completer.completeError(e, st);
      }
    });
    return completer.future;
  }

  @override
  Future<List<CasePackage>> build() async {
    final repo = ref.watch(caseRepositoryProvider);
    final loaded = await repo.loadAllCases();
    final settings = ref.read(privacySettingsProvider);
    return _applyAutoPrivacySweep(loaded, settings, repo);
  }

  /// Runs the auto-scrub / auto-purge privacy sweep against the currently
  /// loaded cases. Safe to invoke on `AppLifecycleState.resumed` and whenever
  /// `autoScrubHours` / `autoPurgeDays` settings change.
  Future<void> runPrivacySweep({DateTime? now}) {
    return _serialize(() async {
      final current = state.value;
      if (current == null) return;
      final repo = ref.read(caseRepositoryProvider);
      final settings = ref.read(privacySettingsProvider);
      final swept = await _applyAutoPrivacySweep(
        current,
        settings,
        repo,
        nowOverride: now,
      );
      _sortCases(swept);
      state = AsyncData(swept);
    });
  }

  Future<List<CasePackage>> _applyAutoPrivacySweep(
    List<CasePackage> cases,
    PrivacySettings settings,
    CaseRepository repo, {
    DateTime? nowOverride,
  }) async {
    final now = nowOverride ?? DateTime.now();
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
      createdAt: kScrubbedCreatedAtSentinel,
      metrics: scrubbedMetrics,
      nihssHistory: scrubbedNihss,
    );
  }

  Future<CasePackage> createNewCase({
    PathwayMode pathwayMode = PathwayMode.adult,
    DateTime? pagedAt,
  }) {
    return _serialize(() async {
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
    });
  }

  static void _sortCases(List<CasePackage> list) {
    list.sort((a, b) {
      if (a.isArchived != b.isArchived) return a.isArchived ? 1 : -1;
      if (!a.isArchived && a.isPinned != b.isPinned) return a.isPinned ? -1 : 1;
      return b.updatedAt.compareTo(a.updatedAt);
    });
  }

  /// Persists an updated [CasePackage]. Updates in-memory state synchronously
  /// (optimistic update) and serializes persistence so concurrent calls never
  /// interleave or drop updates. Set [preserveUpdatedAt] to `true` when
  /// scrubbing timestamps so auto-purge retention timers are not reset.
  Future<void> updateCase(
    CasePackage updated, {
    bool preserveUpdatedAt = false,
  }) {
    final stamped = preserveUpdatedAt
        ? updated
        : updated.copyWith(updatedAt: DateTime.now());

    // Synchronous optimistic update for smooth UI & Dismissible safety.
    final optimistic = List<CasePackage>.from(state.value ?? const []);
    final idx = optimistic.indexWhere((c) => c.id == stamped.id);
    final previous = idx >= 0 ? optimistic[idx] : null;
    if (idx >= 0) {
      optimistic[idx] = stamped;
    } else {
      optimistic.insert(0, stamped);
    }
    _sortCases(optimistic);
    state = AsyncData(optimistic);

    return _serialize(() async {
      final repo = ref.read(caseRepositoryProvider);
      try {
        await repo.saveCase(stamped);
      } catch (_) {
        // Revert optimistic entry if persistence fails.
        final rollback = List<CasePackage>.from(state.value ?? const []);
        final curIdx = rollback.indexWhere((c) => c.id == stamped.id);
        if (previous != null) {
          if (curIdx >= 0) {
            rollback[curIdx] = previous;
          } else {
            rollback.add(previous);
          }
        } else if (curIdx >= 0) {
          rollback.removeAt(curIdx);
        }
        _sortCases(rollback);
        state = AsyncData(rollback);
        rethrow;
      }
    });
  }

  /// Restores an exact snapshot of a case (used for Undo after swipe Archive/Delete).
  Future<void> restoreCase(CasePackage snapshot) {
    final optimistic = List<CasePackage>.from(state.value ?? const []);
    final idx = optimistic.indexWhere((c) => c.id == snapshot.id);
    if (idx >= 0) {
      optimistic[idx] = snapshot;
    } else {
      optimistic.add(snapshot);
    }
    _sortCases(optimistic);
    state = AsyncData(optimistic);

    return _serialize(() async {
      final repo = ref.read(caseRepositoryProvider);
      await repo.saveCase(snapshot);
    });
  }

  Future<void> togglePin(String caseId) {
    final current = List<CasePackage>.from(state.value ?? const []);
    final idx = current.indexWhere((c) => c.id == caseId);
    if (idx < 0) return Future<void>.value();

    final pkg = current[idx];
    final next = pkg.copyWith(isPinned: !pkg.isPinned);
    current[idx] = next;
    _sortCases(current);
    state = AsyncData(current);

    return _serialize(() async {
      final repo = ref.read(caseRepositoryProvider);
      // Re-read the latest in-memory version in case another edit landed.
      final latestList = state.value ?? const [];
      final latestIdx = latestList.indexWhere((c) => c.id == caseId);
      final toSave = latestIdx >= 0 ? latestList[latestIdx] : next;
      try {
        await repo.saveCase(toSave);
      } catch (_) {
        final rollback = List<CasePackage>.from(state.value ?? const []);
        final rbIdx = rollback.indexWhere((c) => c.id == caseId);
        if (rbIdx >= 0) {
          rollback[rbIdx] = pkg;
          _sortCases(rollback);
          state = AsyncData(rollback);
        }
        rethrow;
      }
    });
  }

  Future<NihssAssessment?> addSerialNihss(String caseId, String stageLabel) async {
    final current = state.value ?? const [];
    final idx = current.indexWhere((c) => c.id == caseId);
    if (idx < 0) return null;

    final pkg = current[idx];
    final now = DateTime.now();
    final offsetMins = pkg.metrics.isTimeScrubbed
        ? (pkg.nihssHistory.isNotEmpty
            ? pkg.nihssHistory.last.relativeMinutesFromStart
            : 0)
        : now.difference(pkg.createdAt).inMinutes.clamp(0, 100000);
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
    return newExam;
  }

  Future<void> scrubCaseTimestamps(String caseId) {
    final current = state.value ?? const [];
    final idx = current.indexWhere((c) => c.id == caseId);
    if (idx < 0) return Future<void>.value();

    final pkg = current[idx];
    final scrubbed = _scrubCase(pkg, DateTime.now());
    return updateCase(scrubbed, preserveUpdatedAt: true);
  }

  Future<void> toggleArchive(String caseId, {bool scrubOnArchive = true}) {
    final current = state.value ?? const [];
    final idx = current.indexWhere((c) => c.id == caseId);
    if (idx < 0) return Future<void>.value();

    final pkg = current[idx];
    final nextArchived = !pkg.isArchived;
    var next = pkg.copyWith(
      isArchived: nextArchived,
      isPinned: nextArchived ? false : pkg.isPinned,
    );
    if (next.isArchived && scrubOnArchive) {
      next = _scrubCase(next, DateTime.now());
    }
    return updateCase(next);
  }

  Future<void> deleteCase(String caseId) {
    // Synchronously remove from state BEFORE awaiting SQLite so Dismissible
    // never crashes on mid-I/O rebuilds.
    final previous = List<CasePackage>.from(state.value ?? const []);
    final idx = previous.indexWhere((c) => c.id == caseId);
    if (idx >= 0) {
      final next = List<CasePackage>.from(previous)..removeAt(idx);
      state = AsyncData(next);
    }

    return _serialize(() async {
      final repo = ref.read(caseRepositoryProvider);
      try {
        await repo.deleteCase(caseId);
      } catch (_) {
        if (idx >= 0) {
          final restored = List<CasePackage>.from(state.value ?? const []);
          if (!restored.any((c) => c.id == caseId)) {
            restored.add(previous[idx]);
            _sortCases(restored);
            state = AsyncData(restored);
          }
        }
        rethrow;
      }
    });
  }

  Future<void> wipeAllCases() {
    final previous = List<CasePackage>.from(state.value ?? const []);
    state = const AsyncData([]);
    return _serialize(() async {
      final repo = ref.read(caseRepositoryProvider);
      try {
        await repo.deleteAllCases();
      } catch (_) {
        state = AsyncData(previous);
        rethrow;
      }
    });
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
/// Uses `.select(...)` so mutations to unrelated cases do not trigger rebuilds.
final caseByIdProvider = Provider.family<CasePackage?, String>((ref, id) {
  return ref.watch(
    casesProvider.select((asyncCases) {
      final cases = asyncCases.value;
      if (cases == null) return null;
      for (final c in cases) {
        if (c.id == id) return c;
      }
      return null;
    }),
  );
});
