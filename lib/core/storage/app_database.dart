import 'package:path/path.dart' as path;
import 'package:sqflite/sqflite.dart';

/// Owns SQLite. A factory and path can be injected for real database tests.
class AppDatabase {
  AppDatabase._(this.connection);
  static const schemaVersion = 5;
  final Database connection;

  static Future<AppDatabase> open({
    DatabaseFactory? factory,
    String? databasePath,
  }) async {
    final driver = factory ?? databaseFactory;
    final location =
        databasePath ??
        path.join(await driver.getDatabasesPath(), 'cat_companion.db');
    final database = await driver.openDatabase(
      location,
      options: OpenDatabaseOptions(
        version: schemaVersion,
        onConfigure: (db) => db.execute('PRAGMA foreign_keys = ON'),
        onCreate: (db, version) async {
          await db.execute(
            'CREATE TABLE app_preferences (key TEXT PRIMARY KEY NOT NULL, value TEXT NOT NULL)',
          );
          await _createProfiles(db);
          await _createRecords(db);
          await _createReminders(db);
          await _createAssistantTables(db);
        },
        onUpgrade: (db, oldVersion, newVersion) async {
          if (oldVersion < 2) await _createProfiles(db);
          if (oldVersion < 3) await _createRecords(db);
          if (oldVersion < 4) await _createReminders(db);
          if (oldVersion < 5) await _createAssistantTables(db);
        },
      ),
    );
    return AppDatabase._(database);
  }

  Future<void> close() => connection.close();

  static Future<void> _createProfiles(Database db) => db.execute('''
    CREATE TABLE cats (
      id INTEGER PRIMARY KEY CHECK(id = 1),
      name TEXT NOT NULL CHECK(length(trim(name)) > 0),
      birth_date TEXT,
      breed TEXT NOT NULL DEFAULT '',
      photo_name TEXT
    )
  ''');

  static Future<void> _createRecords(Database db) async {
    await db.execute('''
      CREATE TABLE care_records (
        id INTEGER PRIMARY KEY AUTOINCREMENT,
        cat_id INTEGER NOT NULL REFERENCES cats(id) ON DELETE CASCADE,
        kind TEXT NOT NULL CHECK(kind IN ('weight', 'vaccine', 'medication', 'event')),
        title TEXT NOT NULL CHECK(length(trim(title)) > 0),
        date TEXT NOT NULL,
        weight_kg REAL,
        notes TEXT NOT NULL DEFAULT '',
        CHECK((kind = 'weight' AND weight_kg IS NOT NULL AND weight_kg > 0) OR (kind <> 'weight' AND weight_kg IS NULL))
      )
    ''');
    await db.execute(
      'CREATE INDEX care_records_date ON care_records(cat_id, date DESC, id DESC)',
    );
  }

  static Future<void> _createReminders(Database db) async {
    await db.execute('''
      CREATE TABLE reminders (
        id INTEGER PRIMARY KEY AUTOINCREMENT,
        cat_id INTEGER NOT NULL REFERENCES cats(id) ON DELETE CASCADE,
        title TEXT NOT NULL CHECK(length(trim(title)) > 0),
        kind TEXT NOT NULL CHECK(kind IN ('weight', 'vaccine', 'medication', 'event')),
        scheduled_date TEXT NOT NULL,
        scheduled_time TEXT NOT NULL,
        notify_device INTEGER NOT NULL DEFAULT 1 CHECK(notify_device IN (0, 1)),
        completed INTEGER NOT NULL DEFAULT 0 CHECK(completed IN (0, 1)),
        completed_at TEXT,
        notes TEXT NOT NULL DEFAULT '',
        created_at TEXT NOT NULL
      )
    ''');
    await db.execute(
      'CREATE INDEX reminders_schedule ON reminders(cat_id, completed ASC, scheduled_date ASC, scheduled_time ASC, id ASC)',
    );
  }

  static Future<void> _createAssistantTables(Database db) async {
    await db.execute('''
      CREATE TABLE ai_conversations (
        id INTEGER PRIMARY KEY AUTOINCREMENT,
        cat_id INTEGER REFERENCES cats(id) ON DELETE SET NULL,
        title TEXT NOT NULL CHECK(length(trim(title)) > 0),
        created_at TEXT NOT NULL
      )
    ''');
    await db.execute('''
      CREATE TABLE ai_messages (
        id INTEGER PRIMARY KEY AUTOINCREMENT,
        conversation_id INTEGER NOT NULL REFERENCES ai_conversations(id) ON DELETE CASCADE,
        sender TEXT NOT NULL CHECK(sender IN ('user', 'assistant')),
        content TEXT NOT NULL CHECK(length(trim(content)) > 0),
        shared_context_summary TEXT NOT NULL DEFAULT '',
        engine TEXT NOT NULL DEFAULT 'apple_foundation_models',
        sent_at TEXT NOT NULL
      )
    ''');
    await db.execute(
      'CREATE INDEX ai_messages_conv ON ai_messages(conversation_id, sent_at ASC, id ASC)',
    );
  }
}
