import 'dart:io' show Platform;

import 'package:flutter/foundation.dart' show kIsWeb;
import 'package:path/path.dart' as p;
import 'package:path_provider/path_provider.dart';
import 'package:sqflite_common_ffi/sqflite_ffi.dart';

class AppDatabase {
  AppDatabase._(this.db);

  final Database db;

  static bool _ffiInitialized = false;

  static void _ensureFfiInitialized() {
    if (_ffiInitialized) return;
    sqfliteFfiInit();
    databaseFactory = databaseFactoryFfi;
    _ffiInitialized = true;
  }

  static Future<AppDatabase> openLocal() async {
    if (kIsWeb) {
      throw UnsupportedError('SQLite file DB is not used directly on Web.');
    }

    if (Platform.isWindows || Platform.isLinux || Platform.isMacOS) {
      _ensureFfiInitialized();
      final dir = await getApplicationSupportDirectory();
      final dbPath = p.join(dir.path, 'stwoke_local_v1.db');
      final db = await openDatabase(
        dbPath,
        version: 2,
        onConfigure: _onConfigure,
        onCreate: _onCreate,
        onUpgrade: _onUpgrade,
      );
      return AppDatabase._(db);
    }

    final databasesPath = await getDatabasesPath();
    final dbPath = p.join(databasesPath, 'stwoke_local_v1.db');
    final db = await openDatabase(
      dbPath,
      version: 2,
      onConfigure: _onConfigure,
      onCreate: _onCreate,
      onUpgrade: _onUpgrade,
    );
    return AppDatabase._(db);
  }

  static Future<AppDatabase> openInMemoryForTest() async {
    _ensureFfiInitialized();
    final db = await databaseFactoryFfi.openDatabase(
      inMemoryDatabasePath,
      options: OpenDatabaseOptions(
        version: 2,
        onConfigure: _onConfigure,
        onCreate: _onCreate,
        onUpgrade: _onUpgrade,
      ),
    );
    return AppDatabase._(db);
  }

  static Future<void> _onConfigure(Database db) async {
    await db.execute('PRAGMA foreign_keys = ON');
  }

  static Future<void> _onUpgrade(
    Database db,
    int oldVersion,
    int newVersion,
  ) async {
    if (oldVersion < 2) {
      await db.execute(
        'ALTER TABLE case_packages ADD COLUMN is_pinned INTEGER NOT NULL DEFAULT 0',
      );
    }
  }

  static Future<void> _onCreate(Database db, int version) async {
    await db.execute('''
      CREATE TABLE case_packages (
        id TEXT PRIMARY KEY,
        case_number INTEGER NOT NULL,
        pathway_mode TEXT NOT NULL,
        is_pinned INTEGER NOT NULL DEFAULT 0,
        is_archived INTEGER NOT NULL DEFAULT 0,
        created_at TEXT NOT NULL,
        updated_at TEXT NOT NULL,
        metrics_json TEXT NOT NULL,
        decision_json TEXT NOT NULL
      )
    ''');

    await db.execute('''
      CREATE TABLE nihss_assessments (
        id TEXT PRIMARY KEY,
        case_id TEXT NOT NULL,
        sort_order INTEGER NOT NULL DEFAULT 0,
        stage_label TEXT NOT NULL,
        recorded_at TEXT,
        relative_minutes INTEGER NOT NULL DEFAULT 0,
        is_pediatric INTEGER NOT NULL DEFAULT 0,
        scores_json TEXT NOT NULL,
        untestable_json TEXT NOT NULL,
        FOREIGN KEY (case_id) REFERENCES case_packages(id) ON DELETE CASCADE
      )
    ''');

    await db.execute(
      'CREATE INDEX idx_nihss_case_id ON nihss_assessments(case_id, sort_order)',
    );
  }

  Future<void> close() => db.close();
}
