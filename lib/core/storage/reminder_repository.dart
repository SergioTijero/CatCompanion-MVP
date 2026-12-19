import '../models/care_reminder.dart';
import 'app_database.dart';

abstract interface class ReminderRepository {
  Future<List<CareReminder>> readReminders();
  Future<CareReminder> saveReminder(CareReminder reminder);
  Future<CareReminder> toggleCompleted(
    int id, {
    required bool completed,
    DateTime? completedAt,
  });
  Future<void> deleteReminder(int id);
}

class SqliteReminderRepository implements ReminderRepository {
  SqliteReminderRepository(this.database);
  final AppDatabase database;

  @override
  Future<List<CareReminder>> readReminders() async {
    final rows = await database.connection.query(
      'reminders',
      where: 'cat_id = ?',
      whereArgs: [1],
      orderBy: 'completed ASC, scheduled_date ASC, scheduled_time ASC, id ASC',
    );
    return rows.map(CareReminder.fromMap).toList();
  }

  @override
  Future<CareReminder> saveReminder(CareReminder reminder) async {
    if (reminder.title.trim().isEmpty || reminder.title.trim().length > 120) {
      throw ArgumentError('Título inválido');
    }
    if (reminder.scheduledHour < 0 ||
        reminder.scheduledHour > 23 ||
        reminder.scheduledMinute < 0 ||
        reminder.scheduledMinute > 59) {
      throw ArgumentError('Hora inválida');
    }
    if (reminder.notes.length > 2000) {
      throw ArgumentError('Notas demasiado largas');
    }
    final row = reminder.toMap();
    if (reminder.id == null) {
      row['id'] = await database.connection.insert('reminders', row);
    } else {
      final changed = await database.connection.update(
        'reminders',
        row,
        where: 'id = ? AND cat_id = ?',
        whereArgs: [reminder.id, 1],
      );
      if (changed != 1) throw StateError('El recordatorio ya no existe');
    }
    return CareReminder.fromMap(row);
  }

  @override
  Future<CareReminder> toggleCompleted(
    int id, {
    required bool completed,
    DateTime? completedAt,
  }) async {
    final timestamp = completed ? (completedAt ?? DateTime.now()) : null;
    final changed = await database.connection.update(
      'reminders',
      {
        'completed': completed ? 1 : 0,
        'completed_at': timestamp?.toIso8601String(),
      },
      where: 'id = ? AND cat_id = ?',
      whereArgs: [id, 1],
    );
    if (changed != 1) throw StateError('El recordatorio ya no existe');
    final rows = await database.connection.query(
      'reminders',
      where: 'id = ?',
      whereArgs: [id],
      limit: 1,
    );
    return CareReminder.fromMap(rows.single);
  }

  @override
  Future<void> deleteReminder(int id) async {
    final deleted = await database.connection.delete(
      'reminders',
      where: 'id = ? AND cat_id = ?',
      whereArgs: [id, 1],
    );
    if (deleted != 1) throw StateError('El recordatorio ya no existe');
  }
}
