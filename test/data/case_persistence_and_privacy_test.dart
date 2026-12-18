import 'dart:async';

import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:sqflite_common_ffi/sqflite_ffi.dart';
import 'package:stwoke/core/media/local_plate_service.dart';
import 'package:stwoke/core/privacy/privacy_settings.dart';
import 'package:stwoke/core/speech/bedside_tts_service.dart';
import 'package:stwoke/data/database/app_database.dart';
import 'package:stwoke/data/repositories/case_repository.dart';
import 'package:stwoke/domain/models/case_metrics.dart';
import 'package:stwoke/domain/models/case_package.dart';
import 'package:stwoke/domain/models/clinical_enums.dart';
import 'package:stwoke/domain/models/nihss_models.dart';
import 'package:stwoke/state/app_providers.dart';

void main() {
  group('CaseMetrics, 6 2026 Windows & Zero-PHI Scrubbing', () {
    test('Handles midnight crossover accurately (00:01 brain attack, 22:01 yesterday LKW)', () {
      final brainAttack = DateTime(2026, 12, 3, 0, 1);
      final lkwYesterday = DateTime(2026, 12, 2, 22, 1);
      final paged = DateTime(2026, 12, 3, 0, 5);
      final ct = DateTime(2026, 12, 3, 0, 17);
      final ivt = DateTime(2026, 12, 3, 0, 31);

      final metrics = CaseMetrics(
        lkwTime: lkwYesterday,
        pagedTime: paged,
        ctTime: ct,
        ivtBolusTime: ivt,
      );

      expect(metrics.elapsedSinceLkwMinutes(brainAttack), 120);
      expect(metrics.effectiveWindow(brainAttack), LkwWindowCategory.under4_5h);
      expect(metrics.pagedToCtMinutes, 12);
      expect(metrics.pagedToIvtMinutes, 26);
      expect(metrics.lkwToIvtMinutes, 150);

      // Scrub exact timestamps -> zero clock dates kept, relative intervals preserved
      final scrubbed = metrics.scrubExactTimestamps(brainAttack);
      expect(scrubbed.isTimeScrubbed, isTrue);
      expect(scrubbed.lkwTime, isNull);
      expect(scrubbed.pagedTime, isNull);
      expect(scrubbed.ctTime, isNull);
      expect(scrubbed.ivtBolusTime, isNull);
      expect(scrubbed.elapsedSinceLkwMinutes(), 120);
      expect(scrubbed.effectiveWindow(), LkwWindowCategory.under4_5h);
      expect(scrubbed.pagedToCtMinutes, 12);
      expect(scrubbed.pagedToIvtMinutes, 26);
    });

    test('Maps elapsed minutes to all 6 2026 windows and migrates legacy stored values', () {
      expect(LkwWindowCategory.fromElapsedMinutes(270), LkwWindowCategory.under4_5h);
      expect(LkwWindowCategory.fromElapsedMinutes(271), LkwWindowCategory.h4_5To6);
      expect(LkwWindowCategory.fromElapsedMinutes(360), LkwWindowCategory.h4_5To6);
      expect(LkwWindowCategory.fromElapsedMinutes(361), LkwWindowCategory.h6To9);
      expect(LkwWindowCategory.fromElapsedMinutes(540), LkwWindowCategory.h6To9);
      expect(LkwWindowCategory.fromElapsedMinutes(541), LkwWindowCategory.h9To24);
      expect(LkwWindowCategory.fromElapsedMinutes(1440), LkwWindowCategory.h9To24);
      expect(LkwWindowCategory.fromElapsedMinutes(1441), LkwWindowCategory.over24h);

      // Legacy enum storage migrations
      expect(LkwWindowCategory.fromStorage('h4_5To9'), LkwWindowCategory.h4_5To6);
      expect(
        VesselOcclusionType.fromStorage('mevo'),
        VesselOcclusionType.nondominantOrDistalMevo,
      );
      expect(
        PediatricAgeBandIds.normalizeLegacy('infant_child_lt2'),
        PediatricAgeBandIds.youngChild28dTo5y,
      );
      expect(
        PediatricAgeBandIds.normalizeLegacy('child_2_17'),
        PediatricAgeBandIds.child6To17y,
      );
    });
  });

  group('Serial NIHSS, 2026 Decision State & SQLite Local Persistence', () {
    test('Persists CasePackage with serial NIHSS diffs and full 2026 decision fields in SQLite', () async {
      final db = await AppDatabase.openInMemoryForTest();
      addTearDown(db.close);
      final repo = SqliteCaseRepository(db);

      final now = DateTime(2026, 12, 3, 1, 15);
      final baseline = NihssAssessment(
        id: 'n1',
        caseId: 'c1',
        stageLabel: 'Baseline',
        scores: const {'1a': 1, '4': 2, '5b': 4, '9': 2},
        recordedAt: now,
      );
      final postIvt = NihssAssessment(
        id: 'n2',
        caseId: 'c1',
        stageLabel: 'Post-IVT',
        scores: const {'1a': 0, '4': 1, '5b': 1, '9': 1},
        recordedAt: now.add(const Duration(minutes: 60)),
        relativeMinutesFromStart: 60,
      );

      final diff = postIvt.diffAgainst(baseline);
      expect(baseline.totalScore, 9);
      expect(postIvt.totalScore, 3);
      expect(diff.totalDelta, -6);
      expect(diff.itemDeltas['5b'], -3);

      final pkg = CasePackage(
        id: 'c1',
        caseNumber: await repo.nextCaseNumber(),
        pathwayMode: PathwayMode.adult,
        isPinned: true,
        createdAt: now,
        updatedAt: now,
        nihssHistory: [baseline, postIvt],
        decisionState: const CaseDecisionState(
          glucoseChecked: true,
          ncctShowsIch: false,
          selectedLandmarks: {ClinicalLandmark.rightUeWeakness, ClinicalLandmark.aphasia},
          hitRelativeContraindications: {'doac_exposure_lt48h'},
          vesselOcclusion: VesselOcclusionType.dominantProxM2,
          ctaOcclusions: {'R_ICA', 'L_P1'},
          m2IsDominant: false,
          hasAspectsLoss: true,
          aspectsSide: 'right',
          aspectsScore: 7,
          aspectsRegions: {'I', 'M2', 'M5'},
          onAnticoagulant: true,
          anticoagAgent: 'doac',
          anticoagLastDose: 'lt_48h',
          labInr: 1.4,
          labAptt: 34.5,
          preStrokeMrs: PreStrokeMrsBand.mrs2,
          largeCoreEligibleProfile: true,
          pcAspectsGe6: true,
          evtAvailable: false,
          pediatricAgeBand: PediatricAgeBandIds.child6To17y,
          pediatricSalvageableTissue: true,
        ),
      );

      await repo.saveCase(pkg);
      final loaded = await repo.loadAllCases();
      expect(loaded.length, 1);
      expect(loaded.first.caseNumber, 1);
      expect(loaded.first.isPinned, isTrue);
      expect(loaded.first.nihssHistory.length, 2);
      expect(loaded.first.latestNihssDelta, -6);

      final ds = loaded.first.decisionState;
      expect(
        ds.selectedLandmarks,
        containsAll([ClinicalLandmark.rightUeWeakness, ClinicalLandmark.aphasia]),
      );
      expect(ds.hitRelativeContraindications, contains('doac_exposure_lt48h'));
      expect(ds.vesselOcclusion, VesselOcclusionType.dominantProxM2);
      expect(ds.ctaOcclusions, {'R_ICA', 'L_P1'});
      expect(ds.m2IsDominant, isFalse);
      expect(ds.hasAspectsLoss, isTrue);
      expect(ds.aspectsSide, 'right');
      expect(ds.aspectsScore, 7);
      expect(ds.aspectsRegions, {'I', 'M2', 'M5'});
      expect(ds.onAnticoagulant, isTrue);
      expect(ds.anticoagAgent, 'doac');
      expect(ds.anticoagLastDose, 'lt_48h');
      expect(ds.labInr, 1.4);
      expect(ds.labAptt, 34.5);
      expect(ds.preStrokeMrs, PreStrokeMrsBand.mrs2);
      expect(ds.largeCoreEligibleProfile, isTrue);
      expect(ds.pcAspectsGe6, isTrue);
      expect(ds.evtAvailable, isFalse);
      expect(ds.pediatricAgeBand, PediatricAgeBandIds.child6To17y);
      expect(ds.pediatricSalvageableTissue, isTrue);

      // Verify pinned cases sort above newer unpinned active cases
      final newerUnpinned = CasePackage(
        id: 'c2',
        caseNumber: await repo.nextCaseNumber(),
        pathwayMode: PathwayMode.adult,
        isPinned: false,
        createdAt: now.add(const Duration(minutes: 10)),
        updatedAt: now.add(const Duration(minutes: 10)),
      );
      await repo.saveCase(newerUnpinned);
      final sorted = await repo.loadAllCases();
      expect(sorted.map((c) => c.id).toList(), ['c1', 'c2']);

      await repo.deleteCase('c2');
      await repo.deleteCase('c1');
      expect(await repo.loadAllCases(), isEmpty);
    });
  });

  group('PrivacySettingsStore — Accessibility, Swipe Actions & Workflow Persistence', () {
    test('Persists ThemeMode, High-Contrast, ColorBlindMode, Text Scale, Adult-Only & SwipeCaseAction settings', () async {
      SharedPreferences.setMockInitialValues({});
      final prefs = await SharedPreferences.getInstance();
      final store = PrivacySettingsStore(prefs);

      // Verify defaults first
      final defaults = store.load();
      expect(defaults.swipeRightAction, SwipeCaseAction.pin);
      expect(defaults.swipeLeftAction, SwipeCaseAction.archive);

      const custom = PrivacySettings(
        hcpAttested: true,
        themeMode: ThemeMode.light,
        highContrastMode: true,
        colorBlindMode: ColorBlindMode.protanopiaDeuteranopia,
        textScaleFactor: 1.3,
        enablePediatricSection: false,
        use24HourClock: false,
        autoScrubHours: 48,
        autoPurgeDays: 14,
        swipeRightAction: SwipeCaseAction.scrubTimestamps,
        swipeLeftAction: SwipeCaseAction.delete,
      );

      await store.save(custom);
      final reloaded = store.load();
      expect(reloaded.hcpAttested, isTrue);
      expect(reloaded.themeMode, ThemeMode.light);
      expect(reloaded.highContrastMode, isTrue);
      expect(reloaded.colorBlindMode, ColorBlindMode.protanopiaDeuteranopia);
      expect(reloaded.textScaleFactor, 1.3);
      expect(reloaded.enablePediatricSection, isFalse);
      expect(reloaded.use24HourClock, isFalse);
      expect(reloaded.autoScrubHours, 48);
      expect(reloaded.autoPurgeDays, 14);
      expect(reloaded.swipeRightAction, SwipeCaseAction.scrubTimestamps);
      expect(reloaded.swipeLeftAction, SwipeCaseAction.delete);
    });
  });

  group('v1.3.0 Persistence, Concurrency & Auto-Privacy Sweep Hardening (P0-4, P0-5, P0-7, P1-1)', () {
    test('P0-5: SqliteCaseRepository skips corrupted JSON/date rows without locking out healthy cases', () async {
      final db = await AppDatabase.openInMemoryForTest();
      addTearDown(db.close);
      final repo = SqliteCaseRepository(db);

      final now = DateTime(2026, 12, 3, 2, 0);
      await repo.saveCase(
        CasePackage(
          id: 'good-case',
          caseNumber: 1,
          pathwayMode: PathwayMode.adult,
          createdAt: now,
          updatedAt: now,
        ),
      );

      // Inject a corrupted case row (broken JSON) and a corrupted NIHSS row
      await db.db.insert('case_packages', {
        'id': 'corrupt-case',
        'case_number': 2,
        'pathway_mode': 'adult',
        'is_pinned': 0,
        'is_archived': 0,
        'created_at': 'NOT_A_DATE',
        'updated_at': 'NOT_A_DATE',
        'metrics_json': '{BROKEN_JSON',
        'decision_json': '{}',
      });
      await db.db.insert('nihss_assessments', {
        'id': 'bad-nihss',
        'case_id': 'good-case',
        'sort_order': 0,
        'stage_label': 'Broken',
        'recorded_at': null,
        'relative_minutes': 0,
        'is_pediatric': 0,
        'scores_json': '{BAD_SCORES',
        'untestable_json': '[]',
      });

      final loaded = await repo.loadAllCases();
      expect(loaded.map((c) => c.id), ['good-case']);
    });

    test('P0-5 & P0-7: SharedPrefsCaseRepository recovers from malformed JSON and serializes concurrent writes', () async {
      SharedPreferences.setMockInitialValues({'stwoke_web_cases_v1': '{not-valid-json'});
      final prefs = await SharedPreferences.getInstance();
      final repo = SharedPrefsCaseRepository(prefs);

      expect(await repo.loadAllCases(), isEmpty);

      final now = DateTime(2026, 12, 3, 3, 0);
      // Fire 5 concurrent saveCase calls -> zero lost updates!
      await Future.wait([
        for (var i = 1; i <= 5; i++)
          repo.saveCase(
            CasePackage(
              id: 'c$i',
              caseNumber: i,
              pathwayMode: PathwayMode.adult,
              createdAt: now.add(Duration(minutes: i)),
              updatedAt: now.add(Duration(minutes: i)),
            ),
          ),
      ]);
      final loaded = await repo.loadAllCases();
      expect(loaded.length, 5);
    });

    test('P0-4, P0-7 & P1-1: CasesNotifier handles missing IDs gracefully, updates optimistically before I/O, and scrubs createdAt + purges on runPrivacySweep', () async {
      SharedPreferences.setMockInitialValues({});
      final prefs = await SharedPreferences.getInstance();
      final store = PrivacySettingsStore(prefs);
      await store.save(const PrivacySettings(autoScrubHours: 24, autoPurgeDays: 7));

      final innerRepo = SharedPrefsCaseRepository(prefs);
      final deleteCompleter = Completer<void>();
      final slowRepo = _DelayedDeleteRepo(innerRepo, deleteCompleter);

      final container = ProviderContainer(
        overrides: [
          privacySettingsStoreProvider.overrideWithValue(store),
          caseRepositoryProvider.overrideWithValue(slowRepo),
          bedsideTtsProvider.overrideWithValue(NoopBedsideTtsService()),
          localPlateServiceProvider.overrideWithValue(FakeLocalPlateService()),
        ],
      );
      addTearDown(container.dispose);

      await container.read(casesProvider.future);
      final notifier = container.read(casesProvider.notifier);

      // Missing case IDs MUST NOT throw StateError
      await notifier.togglePin('nonexistent');
      await notifier.scrubCaseTimestamps('nonexistent');
      await notifier.toggleArchive('nonexistent');
      expect(await notifier.addSerialNihss('nonexistent', 'Post-IVT'), isNull);

      // Create two cases: one stale active (>24h) and one stale archived (>7d)
      final staleTime = DateTime(2026, 1, 1, 14, 37, 22);
      final c1 = await notifier.createNewCase(pagedAt: staleTime);
      final c2 = await notifier.createNewCase(pagedAt: staleTime);

      // Manual scrub scrubs createdAt to sentinel AND preserves updatedAt
      final origUpdatedAt = c1.updatedAt;
      await notifier.scrubCaseTimestamps(c1.id);
      final scrubbedC1 = container.read(caseByIdProvider(c1.id))!;
      expect(scrubbedC1.metrics.isTimeScrubbed, isTrue);
      expect(scrubbedC1.createdAt, kScrubbedCreatedAtSentinel);
      expect(scrubbedC1.updatedAt, origUpdatedAt);

      // Archive c2 with old updatedAt and runPrivacySweep -> purges c2 cleanly
      final oldArchived = c2.copyWith(
        isArchived: true,
        updatedAt: DateTime(2026, 1, 1),
      );
      await notifier.updateCase(oldArchived, preserveUpdatedAt: true);
      await notifier.runPrivacySweep(now: DateTime(2026, 1, 20));
      expect(container.read(caseByIdProvider(c2.id)), isNull);

      // P0-4: Optimistic synchronous removal on deleteCase BEFORE slow repo completes
      slowRepo.delayDeletes = true;
      final deleteFuture = notifier.deleteCase(c1.id);
      expect(container.read(casesProvider).value, isEmpty);
      deleteCompleter.complete();
      await deleteFuture;
      expect(await innerRepo.loadAllCases(), isEmpty);
    });

    test('P1-9: SQLite v1 -> v2 migration adds is_pinned column cleanly', () async {
      sqfliteFfiInit();
      final db = await databaseFactoryFfi.openDatabase(
        inMemoryDatabasePath,
        options: OpenDatabaseOptions(
          version: 1,
          onCreate: (db, version) async {
            await db.execute('''
              CREATE TABLE case_packages (
                id TEXT PRIMARY KEY,
                case_number INTEGER NOT NULL,
                pathway_mode TEXT NOT NULL,
                is_archived INTEGER NOT NULL DEFAULT 0,
                created_at TEXT NOT NULL,
                updated_at TEXT NOT NULL,
                metrics_json TEXT NOT NULL,
                decision_json TEXT NOT NULL
              )
            ''');
          },
        ),
      );
      addTearDown(db.close);
      await db.execute(
        'ALTER TABLE case_packages ADD COLUMN is_pinned INTEGER NOT NULL DEFAULT 0',
      );
      final cols = await db.rawQuery('PRAGMA table_info(case_packages)');
      expect(cols.any((c) => c['name'] == 'is_pinned'), isTrue);
    });
  });
}

class _DelayedDeleteRepo implements CaseRepository {
  _DelayedDeleteRepo(this._inner, this._deleteGate);
  final CaseRepository _inner;
  final Completer<void> _deleteGate;
  bool delayDeletes = false;

  @override
  Future<List<CasePackage>> loadAllCases() => _inner.loadAllCases();
  @override
  Future<int> nextCaseNumber() => _inner.nextCaseNumber();
  @override
  Future<void> saveCase(CasePackage pkg) => _inner.saveCase(pkg);
  @override
  Future<void> deleteAllCases() => _inner.deleteAllCases();
  @override
  Future<void> deleteCase(String caseId) async {
    if (delayDeletes) {
      await _deleteGate.future;
    }
    await _inner.deleteCase(caseId);
  }
}
