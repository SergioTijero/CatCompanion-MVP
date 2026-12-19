import 'dart:io';

import 'package:cat_companion/core/storage/app_database.dart';
import 'package:cat_companion/core/storage/app_preferences.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:path/path.dart' as path;
import 'package:sqflite_common_ffi/sqflite_ffi.dart';

void main() {
  sqfliteFfiInit();

  test(
    'a preference survives closing and reopening a real SQLite file',
    () async {
      final directory = await Directory.systemTemp.createTemp('cat-companion-');
      final location = path.join(directory.path, 'preferences.db');
      AppDatabase? openDatabase;
      addTearDown(() async {
        await openDatabase?.close();
        await directory.delete(recursive: true);
      });

      openDatabase = await AppDatabase.open(
        factory: databaseFactoryFfi,
        databasePath: location,
      );
      var preferences = AppPreferences(openDatabase);
      expect(await preferences.hasSeenWelcome(), isFalse);
      await preferences.markWelcomeSeen();
      await preferences.write(
        'sample',
        "Napoleón: cuidado de hoy, mañana y 'siempre'",
      );
      await openDatabase.close();

      openDatabase = await AppDatabase.open(
        factory: databaseFactoryFfi,
        databasePath: location,
      );
      preferences = AppPreferences(openDatabase);
      expect(await preferences.hasSeenWelcome(), isTrue);
      expect(
        await preferences.read('sample'),
        "Napoleón: cuidado de hoy, mañana y 'siempre'",
      );
      expect(
        await openDatabase.connection.getVersion(),
        AppDatabase.schemaVersion,
      );
    },
  );

  test(
    'writing the same key replaces its value without duplicate rows',
    () async {
      final database = await AppDatabase.open(
        factory: databaseFactoryFfi,
        databasePath: inMemoryDatabasePath,
      );
      addTearDown(database.close);
      final preferences = AppPreferences(database);
      expect(await preferences.read('missing'), isNull);
      await preferences.write('note', 'primera');
      await preferences.write('note', 'actualizada');
      expect(await preferences.read('note'), 'actualizada');
      expect(await database.connection.query('app_preferences'), hasLength(1));
    },
  );
}
