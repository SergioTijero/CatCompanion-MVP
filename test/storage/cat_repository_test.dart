import 'dart:io';

import 'package:cat_companion/app/cat_store.dart';
import 'package:cat_companion/core/models/care_record.dart';
import 'package:cat_companion/core/models/cat_profile.dart';
import 'package:cat_companion/core/storage/app_database.dart';
import 'package:cat_companion/core/storage/app_preferences.dart';
import 'package:cat_companion/core/storage/cat_repository.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:path/path.dart' as path;
import 'package:sqflite_common_ffi/sqflite_ffi.dart';

void main() {
  sqfliteFfiInit();
  late Directory directory;
  late String location;
  AppDatabase? database;
  setUp(() async {
    directory = await Directory.systemTemp.createTemp('cat-records-');
    location = path.join(directory.path, 'cat.db');
  });
  tearDown(() async {
    await database?.close();
    database = null;
    await directory.delete(recursive: true);
  });

  test('migrates week06 database without losing preferences', () async {
    final legacy = await databaseFactoryFfi.openDatabase(
      location,
      options: OpenDatabaseOptions(
        version: 1,
        onCreate: (db, _) async {
          await db.execute(
            'CREATE TABLE app_preferences (key TEXT PRIMARY KEY NOT NULL, value TEXT NOT NULL)',
          );
          await db.insert('app_preferences', {
            'key': 'welcome_seen',
            'value': 'true',
          });
        },
      ),
    );
    await legacy.close();
    database = await AppDatabase.open(
      factory: databaseFactoryFfi,
      databasePath: location,
    );
    expect(await AppPreferences(database!).hasSeenWelcome(), isTrue);
    expect(await SqliteCatRepository(database!).readProfile(), isNull);
    expect(await SqliteCatRepository(database!).readRecords(), isEmpty);
    expect(await database!.connection.getVersion(), AppDatabase.schemaVersion);
  });

  test(
    'migrates week08 v3 database to v5 without losing profile or records',
    () async {
      final legacy = await databaseFactoryFfi.openDatabase(
        location,
        options: OpenDatabaseOptions(
          version: 3,
          onConfigure: (db) => db.execute('PRAGMA foreign_keys = ON'),
          onCreate: (db, _) async {
            await db.execute(
              'CREATE TABLE app_preferences (key TEXT PRIMARY KEY NOT NULL, value TEXT NOT NULL)',
            );
            await db.execute('''
            CREATE TABLE cats (
              id INTEGER PRIMARY KEY CHECK(id = 1),
              name TEXT NOT NULL CHECK(length(trim(name)) > 0),
              birth_date TEXT,
              breed TEXT NOT NULL DEFAULT '',
              photo_name TEXT
            )
          ''');
            await db.execute('''
            CREATE TABLE care_records (
              id INTEGER PRIMARY KEY AUTOINCREMENT,
              cat_id INTEGER NOT NULL REFERENCES cats(id) ON DELETE CASCADE,
              kind TEXT NOT NULL CHECK(kind IN ('weight', 'vaccine', 'medication', 'event')),
              title TEXT NOT NULL CHECK(length(trim(title)) > 0),
              date TEXT NOT NULL,
              weight_kg REAL,
              notes TEXT NOT NULL DEFAULT ''
            )
          ''');
            await db.insert('app_preferences', {
              'key': 'welcome_seen',
              'value': 'true',
            });
            await db.insert('cats', {
              'id': 1,
              'name': 'Napoleón',
              'birth_date': '2022-04-15',
              'breed': 'Atigrado naranja',
              'photo_name': null,
            });
            await db.insert('care_records', {
              'cat_id': 1,
              'kind': 'weight',
              'title': 'Peso registrado',
              'date': '2026-10-23',
              'weight_kg': 4.4,
              'notes': 'Control previo',
            });
          },
        ),
      );
      await legacy.close();

      database = await AppDatabase.open(
        factory: databaseFactoryFfi,
        databasePath: location,
      );
      final repo = SqliteCatRepository(database!);
      expect(
        await database!.connection.getVersion(),
        AppDatabase.schemaVersion,
      );
      expect((await repo.readProfile())?.name, 'Napoleón');
      final records = await repo.readRecords();
      expect(records, hasLength(1));
      expect(records.single.weightKg, 4.4);
    },
  );

  test(
    'profile and every care kind persist, filter and survive profile edits',
    () async {
      database = await AppDatabase.open(
        factory: databaseFactoryFfi,
        databasePath: location,
      );
      var repository = SqliteCatRepository(database!);
      await repository.saveProfile(
        CatProfile(
          name: ' Napoleón ',
          birthDate: DateTime(2022, 4, 15),
          breed: 'Mestizo',
          photoName: 'cat_photo_example.jpg',
        ),
      );
      for (final kind in CareKind.values) {
        await repository.saveRecord(
          CareRecord(
            kind: kind,
            title: 'Registro ${kind.label}',
            date: DateTime(2026, 10, 20),
            weightKg: kind == CareKind.weight ? 4.25 : null,
            notes: "Nota con 'comillas', ñ y tildes",
          ),
        );
      }
      await repository.saveProfile(
        CatProfile(
          name: 'Napo',
          birthDate: DateTime(2022, 4, 15),
          breed: 'Atigrado',
        ),
      );
      expect(await repository.readRecords(), hasLength(4));
      await database!.close();
      database = await AppDatabase.open(
        factory: databaseFactoryFfi,
        databasePath: location,
      );
      repository = SqliteCatRepository(database!);
      expect((await repository.readProfile())?.name, 'Napo');
      expect(
        (await repository.readProfile())?.birthDate,
        DateTime(2022, 4, 15),
      );
      for (final kind in CareKind.values) {
        final records = await repository.readRecords(kind: kind);
        expect(records, hasLength(1));
        expect(records.single.kind, kind);
        expect(records.single.notes, "Nota con 'comillas', ñ y tildes");
      }
      final store = CatStore(repository);
      await store.load();
      expect(store.latestWeight?.weightKg, 4.25);
      store.dispose();
    },
  );

  test(
    'sorts by date then insertion and editing does not add a duplicate',
    () async {
      database = await AppDatabase.open(
        factory: databaseFactoryFfi,
        databasePath: location,
      );
      final repository = SqliteCatRepository(database!);
      await repository.saveProfile(const CatProfile(name: 'Napoleón'));
      final newest = await repository.saveRecord(
        CareRecord(
          kind: CareKind.weight,
          title: 'Peso',
          date: DateTime(2026, 10, 22),
          weightKg: 4.2,
        ),
      );
      await repository.saveRecord(
        CareRecord(
          kind: CareKind.weight,
          title: 'Peso anterior',
          date: DateTime(2026, 10, 1),
          weightKg: 4,
        ),
      );
      final sameDay = await repository.saveRecord(
        CareRecord(
          kind: CareKind.event,
          title: 'Control',
          date: DateTime(2026, 10, 22),
        ),
      );
      expect((await repository.readRecords()).map((r) => r.id), [
        sameDay.id,
        newest.id,
        2,
      ]);
      final store = CatStore(repository);
      await store.load();
      await store.saveRecord(
        CareRecord(
          id: newest.id,
          kind: CareKind.weight,
          title: 'Peso',
          date: newest.date,
          weightKg: 4.4,
        ),
      );
      expect(store.records, hasLength(3));
      expect(store.latestWeight?.weightKg, 4.4);
      expect(await repository.readRecords(), hasLength(3));
      store.dispose();
    },
  );

  test(
    'rejects empty names, future births, invalid weights and orphan records',
    () async {
      database = await AppDatabase.open(
        factory: databaseFactoryFfi,
        databasePath: location,
      );
      final repository = SqliteCatRepository(database!);
      await expectLater(
        repository.saveProfile(const CatProfile(name: '  ')),
        throwsArgumentError,
      );
      await expectLater(
        repository.saveProfile(
          CatProfile(
            name: 'Gato',
            birthDate: DateTime.now().add(const Duration(days: 2)),
          ),
        ),
        throwsArgumentError,
      );
      await expectLater(
        repository.saveRecord(
          CareRecord(
            kind: CareKind.event,
            title: 'Huérfano',
            date: DateTime.now(),
          ),
        ),
        throwsA(isA<DatabaseException>()),
      );
      await repository.saveProfile(const CatProfile(name: 'Napoleón'));
      for (final weight in [0.0, -1.0, double.nan, double.infinity]) {
        await expectLater(
          repository.saveRecord(
            CareRecord(
              kind: CareKind.weight,
              title: 'Peso',
              date: DateTime.now(),
              weightKg: weight,
            ),
          ),
          throwsArgumentError,
        );
      }
      await expectLater(
        repository.saveRecord(
          CareRecord(
            kind: CareKind.vaccine,
            title: 'Vacuna',
            date: DateTime.now(),
            weightKg: 4,
          ),
        ),
        throwsArgumentError,
      );
      expect(await repository.readRecords(), isEmpty);
    },
  );
}
