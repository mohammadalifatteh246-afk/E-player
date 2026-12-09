import 'dart:async';

import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:sqflite/sqflite.dart';
import 'package:sqflite_common_ffi/sqflite_ffi.dart';
import 'package:app/core/db/database_helper.dart';
import 'package:app/core/models/media_item.dart';
import 'package:app/features/trash/domain/trash_service.dart';

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();
  sqfliteFfiInit();
  databaseFactory = databaseFactoryFfi;

  group('DatabaseHelper Isolation, Busy Timeout & Lifecycle Tests', () {
    tearDown(() async {
      await DatabaseHelper.instance.close();
    });

    test(
      '1. resetForTesting isolates DB in memory with busy_timeout configured',
      () async {
        await DatabaseHelper.instance.resetForTesting(
          path: inMemoryDatabasePath,
        );
        final db = await DatabaseHelper.instance.database;

        final busyResult = await db.rawQuery('PRAGMA busy_timeout;');
        expect(Sqflite.firstIntValue(busyResult), greaterThanOrEqualTo(5000));

        final item = MediaItem(
          path: '/virtual/isolated_clip.mp4',
          name: 'isolated_clip.mp4',
          parentFolder: '/virtual',
          sizeBytes: 1024,
          durationMs: 5000,
          lastPositionMs: 0,
          lastPlayed: DateTime.fromMillisecondsSinceEpoch(1700000000000),
        );
        await DatabaseHelper.instance.insertOrUpdateItem(item);
        final fetched = await DatabaseHelper.instance.getItemByPath(item.path);
        expect(fetched?.name, 'isolated_clip.mp4');
      },
    );

    test('2. close resets singleton handle so subsequent database access reopens cleanly', () async {
      await DatabaseHelper.instance.resetForTesting(path: inMemoryDatabasePath);
      final first = await DatabaseHelper.instance.database;
      expect(first.isOpen, isTrue);

      await DatabaseHelper.instance.close();
      expect(first.isOpen, isFalse);

      final second = await DatabaseHelper.instance.database;
      expect(second.isOpen, isTrue);
    });

    test('3. concurrent database getter calls share single initialization without lock error', () async {
      await DatabaseHelper.instance.resetForTesting(path: inMemoryDatabasePath);
      final dbs = await Future.wait<Database>([
        DatabaseHelper.instance.database,
        DatabaseHelper.instance.database,
        DatabaseHelper.instance.database,
      ]);
      expect(dbs.every((d) => identical(d, dbs.first)), isTrue);
    });

    test('4. MediaItem.fromMap/fromJson and TrashService handle ints and malformed JSON safely', () async {
      final fromIntMap = MediaItem.fromMap(<String, dynamic>{
        'path': '/a.mp4',
        'isFavorite': 1,
        'lastPlayed': 1700000000000,
      });
      expect(fromIntMap.isFavorite, isTrue);
      expect(() => MediaItem.fromJson('["not_a_map"]'), throwsFormatException);

      final parsedTrash = TrashItem.fromJson(<String, dynamic>{
        'originalPath': null,
        'trashPath': 123,
        'deletedAt': 'not-a-date',
        'sizeBytes': 'bad',
      });
      expect(parsedTrash.originalPath, '');
      expect(parsedTrash.trashPath, '123');
      expect(parsedTrash.sizeBytes, 0);

      SharedPreferences.setMockInitialValues(<String, Object>{
        'trash_items': '{corrupt_json',
      });
      final errors = <Object>[];
      await runZonedGuarded(() async {
        final trashService = TrashService();
        await Future<void>.delayed(const Duration(milliseconds: 50));
        expect(trashService.items, isEmpty);
        trashService.dispose();
      }, (e, _) => errors.add(e));
      expect(errors, isEmpty);
    });
  });
}
