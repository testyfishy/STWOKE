import 'dart:convert';

import 'package:shared_preferences/shared_preferences.dart';
import 'package:sqflite/sqflite.dart';

import '../../domain/models/case_metrics.dart';
import '../../domain/models/case_package.dart';
import '../../domain/models/clinical_enums.dart';
import '../../domain/models/nihss_models.dart';
import '../database/app_database.dart';

abstract class CaseRepository {
  Future<List<CasePackage>> loadAllCases();
  Future<int> nextCaseNumber();
  Future<void> saveCase(CasePackage pkg);
  Future<void> deleteCase(String caseId);
  Future<void> deleteAllCases();
}

class SqliteCaseRepository implements CaseRepository {
  SqliteCaseRepository(this._appDb);

  final AppDatabase _appDb;
  Database get _db => _appDb.db;

  @override
  Future<List<CasePackage>> loadAllCases() async {
    final caseRows = await _db.query(
      'case_packages',
      orderBy: 'is_archived ASC, is_pinned DESC, updated_at DESC',
    );
    if (caseRows.isEmpty) return [];

    final nihssRows = await _db.query(
      'nihss_assessments',
      orderBy: 'sort_order ASC',
    );
    final nihssByCase = <String, List<NihssAssessment>>{};
    for (final row in nihssRows) {
      final caseId = row['case_id'] as String;
      final scoresMap = (jsonDecode(row['scores_json'] as String) as Map<String, dynamic>)
          .map((k, v) => MapEntry(k, (v as num).toInt()));
      final untestable = (jsonDecode(row['untestable_json'] as String) as List<dynamic>)
          .map((e) => e.toString())
          .toSet();
      final item = NihssAssessment(
        id: row['id'] as String,
        caseId: caseId,
        stageLabel: row['stage_label'] as String,
        recordedAt: row['recorded_at'] != null ? DateTime.tryParse(row['recorded_at'] as String) : null,
        relativeMinutesFromStart: (row['relative_minutes'] as num).toInt(),
        isPediatric: (row['is_pediatric'] as num).toInt() == 1,
        scores: scoresMap,
        untestableItems: untestable,
      );
      nihssByCase.putIfAbsent(caseId, () => []).add(item);
    }

    return caseRows.map((row) {
      final id = row['id'] as String;
      return CasePackage(
        id: id,
        caseNumber: (row['case_number'] as num).toInt(),
        pathwayMode: PathwayMode.fromStorage(row['pathway_mode'] as String?),
        isPinned: ((row['is_pinned'] as num?)?.toInt() ?? 0) == 1,
        isArchived: (row['is_archived'] as num).toInt() == 1,
        createdAt: DateTime.parse(row['created_at'] as String),
        updatedAt: DateTime.parse(row['updated_at'] as String),
        metrics: CaseMetrics.fromJson(
          jsonDecode(row['metrics_json'] as String) as Map<String, dynamic>,
        ),
        decisionState: CaseDecisionState.fromJson(
          jsonDecode(row['decision_json'] as String) as Map<String, dynamic>,
        ),
        nihssHistory: nihssByCase[id] ?? const [],
      );
    }).toList();
  }

  @override
  Future<int> nextCaseNumber() async {
    final result = await _db.rawQuery('SELECT MAX(case_number) AS max_num FROM case_packages');
    final maxNum = (result.first['max_num'] as num?)?.toInt() ?? 0;
    return maxNum + 1;
  }

  @override
  Future<void> saveCase(CasePackage pkg) async {
    await _db.transaction((txn) async {
      await txn.insert(
        'case_packages',
        {
          'id': pkg.id,
          'case_number': pkg.caseNumber,
          'pathway_mode': pkg.pathwayMode.name,
          'is_pinned': pkg.isPinned ? 1 : 0,
          'is_archived': pkg.isArchived ? 1 : 0,
          'created_at': pkg.createdAt.toIso8601String(),
          'updated_at': pkg.updatedAt.toIso8601String(),
          'metrics_json': jsonEncode(pkg.metrics.toJson()),
          'decision_json': jsonEncode(pkg.decisionState.toJson()),
        },
        conflictAlgorithm: ConflictAlgorithm.replace,
      );

      await txn.delete('nihss_assessments', where: 'case_id = ?', whereArgs: [pkg.id]);
      for (var i = 0; i < pkg.nihssHistory.length; i++) {
        final item = pkg.nihssHistory[i];
        await txn.insert(
          'nihss_assessments',
          {
            'id': item.id,
            'case_id': pkg.id,
            'sort_order': i,
            'stage_label': item.stageLabel,
            'recorded_at': item.recordedAt?.toIso8601String(),
            'relative_minutes': item.relativeMinutesFromStart,
            'is_pediatric': item.isPediatric ? 1 : 0,
            'scores_json': jsonEncode(item.scores),
            'untestable_json': jsonEncode(item.untestableItems.toList()),
          },
          conflictAlgorithm: ConflictAlgorithm.replace,
        );
      }
    });
  }

  @override
  Future<void> deleteCase(String caseId) async {
    await _db.delete('case_packages', where: 'id = ?', whereArgs: [caseId]);
  }

  @override
  Future<void> deleteAllCases() async {
    await _db.delete('case_packages');
  }
}

/// Web-compatible fallback repository backed by local browser storage.
class SharedPrefsCaseRepository implements CaseRepository {
  SharedPrefsCaseRepository(this._prefs);

  final SharedPreferences _prefs;
  static const _kCasesKey = 'stwoke_web_cases_v1';

  @override
  Future<List<CasePackage>> loadAllCases() async {
    final raw = _prefs.getString(_kCasesKey);
    if (raw == null || raw.isEmpty) return [];
    final list = jsonDecode(raw) as List<dynamic>;
    final cases = list.map((entry) {
      final m = entry as Map<String, dynamic>;
      return CasePackage(
        id: m['id'] as String,
        caseNumber: (m['caseNumber'] as num).toInt(),
        pathwayMode: PathwayMode.fromStorage(m['pathwayMode'] as String?),
        isPinned: m['isPinned'] as bool? ?? false,
        isArchived: m['isArchived'] as bool? ?? false,
        createdAt: DateTime.parse(m['createdAt'] as String),
        updatedAt: DateTime.parse(m['updatedAt'] as String),
        metrics: CaseMetrics.fromJson(m['metrics'] as Map<String, dynamic>),
        decisionState: CaseDecisionState.fromJson(m['decisionState'] as Map<String, dynamic>),
        nihssHistory: (m['nihssHistory'] as List<dynamic>? ?? [])
            .map((e) => NihssAssessment.fromJson(e as Map<String, dynamic>))
            .toList(),
      );
    }).toList();
    cases.sort((a, b) {
      if (a.isArchived != b.isArchived) return a.isArchived ? 1 : -1;
      if (!a.isArchived && a.isPinned != b.isPinned) return a.isPinned ? -1 : 1;
      return b.updatedAt.compareTo(a.updatedAt);
    });
    return cases;
  }

  Future<void> _writeAll(List<CasePackage> cases) async {
    final payload = cases
        .map((c) => {
              'id': c.id,
              'caseNumber': c.caseNumber,
              'pathwayMode': c.pathwayMode.name,
              'isPinned': c.isPinned,
              'isArchived': c.isArchived,
              'createdAt': c.createdAt.toIso8601String(),
              'updatedAt': c.updatedAt.toIso8601String(),
              'metrics': c.metrics.toJson(),
              'decisionState': c.decisionState.toJson(),
              'nihssHistory': c.nihssHistory.map((e) => e.toJson()).toList(),
            })
        .toList();
    await _prefs.setString(_kCasesKey, jsonEncode(payload));
  }

  @override
  Future<int> nextCaseNumber() async {
    final all = await loadAllCases();
    if (all.isEmpty) return 1;
    final maxNum = all.map((e) => e.caseNumber).reduce((a, b) => a > b ? a : b);
    return maxNum + 1;
  }

  @override
  Future<void> saveCase(CasePackage pkg) async {
    final all = await loadAllCases();
    final idx = all.indexWhere((c) => c.id == pkg.id);
    if (idx >= 0) {
      all[idx] = pkg;
    } else {
      all.add(pkg);
    }
    await _writeAll(all);
  }

  @override
  Future<void> deleteCase(String caseId) async {
    final all = await loadAllCases();
    all.removeWhere((c) => c.id == caseId);
    await _writeAll(all);
  }

  @override
  Future<void> deleteAllCases() async {
    await _prefs.remove(_kCasesKey);
  }
}
