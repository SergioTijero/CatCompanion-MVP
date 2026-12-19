import 'package:sqflite/sqflite.dart';

import 'app_database.dart';

class AppPreferences {
  AppPreferences(this._database);
  final AppDatabase _database;
  static const _welcomeKey = 'welcome_seen';

  Future<String?> read(String key) async {
    final rows = await _database.connection.query(
      'app_preferences',
      columns: ['value'],
      where: 'key = ?',
      whereArgs: [key],
      limit: 1,
    );
    return rows.isEmpty ? null : rows.first['value'] as String;
  }

  Future<void> write(String key, String value) async {
    await _database.connection.insert('app_preferences', {
      'key': key,
      'value': value,
    }, conflictAlgorithm: ConflictAlgorithm.replace);
  }

  Future<bool> hasSeenWelcome() async => await read(_welcomeKey) == 'true';
  Future<void> markWelcomeSeen() => write(_welcomeKey, 'true');
}
