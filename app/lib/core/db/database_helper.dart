import 'dart:io';

import 'package:flutter/foundation.dart';
import 'package:path/path.dart';
import 'package:sqflite/sqflite.dart';

import '../models/media_item.dart';

class DatabaseHelper {
  static final DatabaseHelper instance = DatabaseHelper._init();
  static Database? _database;
  static Future<Database>? _openingDatabase;
  static Future<void>? _closingDatabase;
  static String _dbPathOverride = 'media_library.db';

  DatabaseHelper._init();

  Future<Database> get database async {
    if (_closingDatabase != null) {
      await _closingDatabase;
    }
    if (_database != null && _database!.isOpen) return _database!;
    if (_openingDatabase != null) return await _openingDatabase!;
    _openingDatabase = _initDB(_dbPathOverride);
    try {
      _database = await _openingDatabase!;
      return _database!;
    } finally {
      _openingDatabase = null;
    }
  }

  /// Resets the singleton database handle and optionally overrides the path
  /// (e.g. [inMemoryDatabasePath]) for isolated test execution.
  @visibleForTesting
  Future<void> resetForTesting({String? path}) async {
    await close();
    _dbPathOverride = path ?? 'media_library.db';
  }

  Future<Database> _initDB(String filePath) async {
    final bool isInMemory =
        filePath == inMemoryDatabasePath || filePath == ':memory:';
    final String path;
    if (isInMemory || isAbsolute(filePath)) {
      path = filePath;
    } else {
      final dbPath = await getDatabasesPath();
      path = join(dbPath, filePath);
    }

    return await openDatabase(
      path,
      version: 1,
      singleInstance: !isInMemory,
      onConfigure: (db) async {
        await db.execute('PRAGMA busy_timeout = 5000;');
        if (!isInMemory) {
          try {
            await db.execute('PRAGMA journal_mode = WAL;');
          } catch (_) {}
        }
      },
      onCreate: _createDB,
    );
  }

  Future<void> _createDB(Database db, int version) async {
    const idType = 'INTEGER PRIMARY KEY AUTOINCREMENT';
    const textType = 'TEXT NOT NULL';
    const boolType = 'BOOLEAN NOT NULL';
    const integerType = 'INTEGER NOT NULL';

    await db.execute('''
CREATE TABLE media_items (
  _id $idType,
  path $textType UNIQUE,
  name $textType,
  parentFolder $textType,
  sizeBytes $integerType,
  durationMs $integerType,
  lastPositionMs $integerType,
  lastPlayed $integerType,
  isFavorite $boolType
)
''');
  }

  Future<void> insertOrUpdateItem(MediaItem item) async {
    final db = await instance.database;
    await db.insert(
      'media_items',
      _toMap(item),
      conflictAlgorithm: ConflictAlgorithm.replace,
    );
  }

  Future<void> insertBatch(List<MediaItem> items) async {
    final db = await instance.database;
    Batch batch = db.batch();
    for (var item in items) {
      batch.insert(
        'media_items',
        _toMap(item),
        conflictAlgorithm: ConflictAlgorithm.replace,
      );
    }
    await batch.commit(noResult: true);
  }

  Future<List<MediaItem>> getAllItems() async {
    final db = await instance.database;
    final orderBy = 'name ASC';
    final result = await db.query('media_items', orderBy: orderBy);
    return result.map((json) => _fromMap(json)).toList();
  }

  Future<MediaItem?> getItemByPath(String path) async {
    final db = await instance.database;
    final result = await db.query(
      'media_items',
      where: 'path = ?',
      whereArgs: [path],
      limit: 1,
    );
    if (result.isNotEmpty) {
      return _fromMap(result.first);
    }
    return null;
  }

  Future<List<MediaItem>> getItemsByFolder(String folder) async {
    final db = await instance.database;
    final result = await db.query(
      'media_items',
      where: 'parentFolder = ?',
      whereArgs: [folder],
      orderBy: 'name ASC',
    );
    return result.map((json) => _fromMap(json)).toList();
  }

  Future<void> deleteItem(String path) async {
    final db = await instance.database;
    await db.delete('media_items', where: 'path = ?', whereArgs: [path]);
  }

  Future<void> deleteBatch(List<String> paths) async {
    if (paths.isEmpty) return;
    final db = await instance.database;
    final batch = db.batch();
    for (var path in paths) {
      batch.delete('media_items', where: 'path = ?', whereArgs: [path]);
    }
    await batch.commit(noResult: true);
  }

  /// Prunes phantom records from the database for files that no longer exist on disk.
  Future<int> pruneMissingItems() async {
    final db = await instance.database;
    final result = await db.query('media_items');
    final allItems = result.map((json) => _fromMap(json)).toList();

    final missingPaths = <String>[];
    for (final item in allItems) {
      try {
        final file = File(item.path);
        if (!file.existsSync()) {
          missingPaths.add(item.path);
        }
      } catch (_) {
        missingPaths.add(item.path);
      }
    }

    if (missingPaths.isNotEmpty) {
      await deleteBatch(missingPaths);
    }
    return missingPaths.length;
  }

  /// Deletes all records from media_items (useful for cache clearing and testing)
  Future<void> clearAll() async {
    final db = await instance.database;
    await db.delete('media_items');
  }

  Future<void> close() async {
    if (_closingDatabase != null) {
      await _closingDatabase;
      return;
    }
    final closing = () async {
      if (_openingDatabase != null) {
        try {
          await _openingDatabase;
        } catch (_) {}
      }
      final db = _database;
      _database = null;
      if (db != null && db.isOpen) {
        await db.close();
      }
    }();
    _closingDatabase = closing;
    try {
      await closing;
    } finally {
      _closingDatabase = null;
    }
  }

  Map<String, Object?> _toMap(MediaItem item) {
    return {
      'path': item.path,
      'name': item.name,
      'parentFolder': item.parentFolder,
      'sizeBytes': item.sizeBytes,
      'durationMs': item.durationMs,
      'lastPositionMs': item.lastPositionMs,
      'lastPlayed': item.lastPlayed.millisecondsSinceEpoch,
      'isFavorite': item.isFavorite ? 1 : 0,
    };
  }

  MediaItem _fromMap(Map<String, Object?> map) {
    return MediaItem(
      path: map['path'] as String,
      name: map['name'] as String,
      parentFolder: map['parentFolder'] as String,
      sizeBytes: map['sizeBytes'] as int,
      durationMs: map['durationMs'] as int,
      lastPositionMs: map['lastPositionMs'] as int,
      lastPlayed: DateTime.fromMillisecondsSinceEpoch(map['lastPlayed'] as int),
      isFavorite: (map['isFavorite'] as int) == 1,
    );
  }
}
