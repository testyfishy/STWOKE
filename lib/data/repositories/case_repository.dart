import 'dart:async';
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

Map<String, dynamic>? _tryDecodeJsonMap(Object? raw) {
  if (raw is Map<String, dynamic>) return raw;
  if (raw is Map) {
    return raw.map((k, v) => MapEntry(k.toString(), v));
  }
  if (raw is String && raw.isNotEmpty) {
    final decoded = jsonDecode(raw);
    if (decoded is Map<String, dynamic>) return decoded;
    if (decoded is Map) {
      return decoded.map((k, v) => MapEntry(k.toString(), v));
    }
  }
  return null;
}

List<dynamic>? _tryDecodeJsonList(Object? raw) {
  if (raw is List<dynamic>) return raw;
  if (raw is String && raw.isNotEmpty) {
    final decoded = jsonDecode(raw);
    if (decoded is List<dynamic>) return decoded;
  }
  return null;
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
      try {
        final caseId = row['case_id'];
        final id = row['id'];
        final stageLabel = row['stage_label'];
        if (caseId is! String || id is! String || stageLabel is! String) {
          continue;
        }
        final decodedScores = _tryDecodeJsonMap(row['scores_json']) ?? const {};
        final scoresMap = <String, int>{};
        for (final entry in decodedScores.entries) {
          final v = entry.value;
          if (v is num) {
            scoresMap[entry.key] = v.toInt();
          }
        }
        final decodedUntestable =
            _tryDecodeJsonList(row['untestable_json']) ?? const [];
        final untestable = decodedUntestable.map((e) => e.toString()).toSet();
        final recordedRaw = row['recorded_at'];
        final item = NihssAssessment(
          id: id,
          caseId: caseId,
          stageLabel: stageLabel,
          recordedAt:
              recordedRaw is String ? DateTime.tryParse(recordedRaw) : null,
          relativeMinutesFromStart:
              (row['relative_minutes'] as num?)?.toInt() ?? 0,
          isPediatric: ((row['is_pediatric'] as num?)?.toInt() ?? 0) == 1,
          scores: scoresMap,
          untestableItems: untestable,
        );
        nihssByCase.putIfAbsent(caseId, () => []).add(item);
      } catch (_) {
        // Skip corrupted NIHSS row so remaining clinical cases load cleanly.
      }
    }

    final fallbackStamp = DateTime.fromMillisecondsSinceEpoch(0, isUtc: true);
    final cases = <CasePackage>[];
    for (final row in caseRows) {
      try {
        final id = row['id'];
        final caseNumberRaw = row['case_number'];
        if (id is! String || caseNumberRaw is! num) {
          continue;
        }
        final metricsMap = _tryDecodeJsonMap(row['metrics_json']);
        final decisionMap = _tryDecodeJsonMap(row['decision_json']);
        if (metricsMap == null || decisionMap == null) {
          continue;
        }
        final createdRaw = row['created_at'];
        final updatedRaw = row['updated_at'];
        final createdAt =
            (createdRaw is String ? DateTime.tryParse(createdRaw) : null) ??
                fallbackStamp;
        final updatedAt =
            (updatedRaw is String ? DateTime.tryParse(updatedRaw) : null) ??
                createdAt;

        cases.add(
          CasePackage(
            id: id,
            caseNumber: caseNumberRaw.toInt(),
            pathwayMode: PathwayMode.fromStorage(row['pathway_mode'] as String?),
            isPinned: ((row['is_pinned'] as num?)?.toInt() ?? 0) == 1,
            isArchived: ((row['is_archived'] as num?)?.toInt() ?? 0) == 1,
            createdAt: createdAt,
            updatedAt: updatedAt,
            metrics: CaseMetrics.fromJson(metricsMap),
            decisionState: CaseDecisionState.fromJson(decisionMap),
            nihssHistory: nihssByCase[id] ?? const [],
          ),
        );
      } catch (_) {
        // Skip only corrupted case rows so the app and 1-tap widget quick launch
        // remain operational.
      }
    }
    return cases;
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
      final caseValues = {
        'id': pkg.id,
        'case_number': pkg.caseNumber,
        'pathway_mode': pkg.pathwayMode.name,
        'is_pinned': pkg.isPinned ? 1 : 0,
        'is_archived': pkg.isArchived ? 1 : 0,
        'created_at': pkg.createdAt.toIso8601String(),
        'updated_at': pkg.updatedAt.toIso8601String(),
        'metrics_json': jsonEncode(pkg.metrics.toJson()),
        'decision_json': jsonEncode(pkg.decisionState.toJson()),
      };

      // Use UPDATE-then-INSERT instead of ConflictAlgorithm.replace so
      // ON DELETE CASCADE is never triggered on child tables.
      final updatedCount = await txn.update(
        'case_packages',
        caseValues,
        where: 'id = ?',
        whereArgs: [pkg.id],
      );
      if (updatedCount == 0) {
        await txn.insert('case_packages', caseValues);
      }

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

  /// Serializes read-modify-write mutations to prevent lost updates under
  /// concurrent `saveCase` / `deleteCase` calls.
  Future<void> _writeQueue = Future<void>.value();

  Future<T> _enqueue<T>(Future<T> Function() op) {
    final completer = Completer<T>();
    _writeQueue = _writeQueue.then((_) async {
      try {
        completer.complete(await op());
      } catch (e, st) {
        completer.completeError(e, st);
      }
    });
    return completer.future;
  }

  @override
  Future<List<CasePackage>> loadAllCases() async {
    final raw = _prefs.getString(_kCasesKey);
    if (raw == null || raw.isEmpty) return [];

    List<dynamic> list;
    try {
      final decoded = jsonDecode(raw);
      if (decoded is! List<dynamic>) return [];
      list = decoded;
    } catch (_) {
      // Recover safely from malformed top-level JSON rather than locking out the app.
      return [];
    }

    final fallbackStamp = DateTime.fromMillisecondsSinceEpoch(0, isUtc: true);
    final cases = <CasePackage>[];
    for (final entry in list) {
      try {
        final m = _tryDecodeJsonMap(entry);
        if (m == null) continue;
        final id = m['id'];
        final caseNumberRaw = m['caseNumber'];
        if (id is! String || caseNumberRaw is! num) continue;

        final metricsMap = _tryDecodeJsonMap(m['metrics']);
        final decisionMap = _tryDecodeJsonMap(m['decisionState']);
        if (metricsMap == null || decisionMap == null) continue;

        final createdRaw = m['createdAt'];
        final updatedRaw = m['updatedAt'];
        final createdAt =
            (createdRaw is String ? DateTime.tryParse(createdRaw) : null) ??
                fallbackStamp;
        final updatedAt =
            (updatedRaw is String ? DateTime.tryParse(updatedRaw) : null) ??
                createdAt;

        final nihssList = <NihssAssessment>[];
        final rawHistory = m['nihssHistory'];
        if (rawHistory is List) {
          for (final item in rawHistory) {
            try {
              final itemMap = _tryDecodeJsonMap(item);
              if (itemMap != null) {
                nihssList.add(NihssAssessment.fromJson(itemMap));
              }
            } catch (_) {
              // Skip corrupted NIHSS entry.
            }
          }
        }

        cases.add(
          CasePackage(
            id: id,
            caseNumber: caseNumberRaw.toInt(),
            pathwayMode: PathwayMode.fromStorage(m['pathwayMode'] as String?),
            isPinned: m['isPinned'] as bool? ?? false,
            isArchived: m['isArchived'] as bool? ?? false,
            createdAt: createdAt,
            updatedAt: updatedAt,
            metrics: CaseMetrics.fromJson(metricsMap),
            decisionState: CaseDecisionState.fromJson(decisionMap),
            nihssHistory: nihssList,
          ),
        );
      } catch (_) {
        // Skip corrupted case entry.
      }
    }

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
  Future<int> nextCaseNumber() => _enqueue(() async {
        final all = await loadAllCases();
        if (all.isEmpty) return 1;
        final maxNum = all.map((e) => e.caseNumber).reduce((a, b) => a > b ? a : b);
        return maxNum + 1;
      });

  @override
  Future<void> saveCase(CasePackage pkg) => _enqueue(() async {
        final all = await loadAllCases();
        final idx = all.indexWhere((c) => c.id == pkg.id);
        if (idx >= 0) {
          all[idx] = pkg;
        } else {
          all.add(pkg);
        }
        await _writeAll(all);
      });

  @override
  Future<void> deleteCase(String caseId) => _enqueue(() async {
        final all = await loadAllCases();
        all.removeWhere((c) => c.id == caseId);
        await _writeAll(all);
      });

  @override
  Future<void> deleteAllCases() => _enqueue(() async {
        await _prefs.remove(_kCasesKey);
      });
}
