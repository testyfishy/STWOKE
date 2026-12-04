import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:stwoke/core/privacy/privacy_settings.dart';
import 'package:stwoke/data/database/app_database.dart';
import 'package:stwoke/data/repositories/case_repository.dart';
import 'package:stwoke/domain/models/case_metrics.dart';
import 'package:stwoke/domain/models/case_package.dart';
import 'package:stwoke/domain/models/clinical_enums.dart';
import 'package:stwoke/domain/models/nihss_models.dart';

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
}
