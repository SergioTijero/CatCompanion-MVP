import 'dart:io';

import 'package:cat_companion/app/reminder_store.dart';
import 'package:cat_companion/core/models/care_record.dart';
import 'package:cat_companion/core/models/care_reminder.dart';
import 'package:cat_companion/core/models/cat_profile.dart';
import 'package:cat_companion/core/storage/app_database.dart';
import 'package:cat_companion/core/storage/cat_repository.dart';
import 'package:cat_companion/core/storage/reminder_repository.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:path/path.dart' as path;
import 'package:sqflite_common_ffi/sqflite_ffi.dart';

import '../support/fakes.dart';

void main() {
  sqfliteFfiInit();
  late Directory directory;
  late String location;
  AppDatabase? database;

  setUp(() async {
    directory = await Directory.systemTemp.createTemp('cat-reminders-');
    location = path.join(directory.path, 'cat.db');
  });

  tearDown(() async {
    await database?.close();
    database = null;
    await directory.delete(recursive: true);
  });

  test(
    'reminders persist across reopen, toggle completion, edit and delete',
    () async {
      database = await AppDatabase.open(
        factory: databaseFactoryFfi,
        databasePath: location,
      );
      await SqliteCatRepository(database!)
          .saveProfile(const CatProfile(name: 'Napoleón'));

      final repo = SqliteReminderRepository(database!);
      final notifications = MemoryNotificationService();
      final now = DateTime(2026, 11, 1, 10, 0);
      var store = ReminderStore(
        repo,
        notifications: notifications,
        clock: () => now,
      );
      await store.load();

      final vaccine = await store.saveReminder(
        CareReminder(
          title: 'Vacuna triple felina',
          kind: CareKind.vaccine,
          scheduledDate: DateTime(2026, 11, 5),
          scheduledHour: 9,
          scheduledMinute: 30,
          notes: 'Clínica Norte',
          createdAt: now,
        ),
        catName: 'Napoleón',
      );
      final pastReminder = await store.saveReminder(
        CareReminder(
          title: 'Control de peso pasado',
          kind: CareKind.weight,
          scheduledDate: DateTime(2026, 10, 20),
          scheduledHour: 8,
          scheduledMinute: 0,
          createdAt: now,
        ),
        catName: 'Napoleón',
      );

      expect(notifications.scheduled.containsKey(vaccine.id), isTrue);
      expect(notifications.scheduled.containsKey(pastReminder.id), isFalse);
      expect(store.upcomingReminders, hasLength(2));
      expect(store.nextReminder?.id, pastReminder.id);

      await store.toggleCompleted(vaccine, catName: 'Napoleón');
      expect(notifications.scheduled.containsKey(vaccine.id), isFalse);
      expect(notifications.cancelledIds, contains(vaccine.id));
      expect(store.upcomingReminders, hasLength(1));
      expect(store.completedReminders, hasLength(1));

      await store.saveReminder(
        pastReminder.copyWith(
          title: 'Control de peso actualizado',
          scheduledDate: DateTime(2026, 11, 10),
          scheduledHour: 11,
          scheduledMinute: 15,
        ),
        catName: 'Napoleón',
      );
      expect(notifications.scheduled.containsKey(pastReminder.id), isTrue);

      store.dispose();
      await database!.close();

      database = await AppDatabase.open(
        factory: databaseFactoryFfi,
        databasePath: location,
      );
      store = ReminderStore(
        SqliteReminderRepository(database!),
        notifications: notifications,
        clock: () => now,
      );
      await store.load();

      expect(
        store.upcomingReminders.single.title,
        'Control de peso actualizado',
      );
      expect(store.completedReminders.single.title, 'Vacuna triple felina');

      await store.deleteReminder(vaccine.id!);
      expect(store.reminders, hasLength(1));
      store.dispose();
    },
  );

  test('rejects invalid reminder title, hour or minute', () async {
    database = await AppDatabase.open(
      factory: databaseFactoryFfi,
      databasePath: location,
    );
    await SqliteCatRepository(database!)
        .saveProfile(const CatProfile(name: 'Napoleón'));
    final repo = SqliteReminderRepository(database!);

    await expectLater(
      repo.saveReminder(
        CareReminder(
          title: '   ',
          kind: CareKind.event,
          scheduledDate: DateTime(2026, 11, 5),
          scheduledHour: 9,
          scheduledMinute: 0,
          createdAt: DateTime(2026, 11, 1),
        ),
      ),
      throwsArgumentError,
    );

    await expectLater(
      repo.saveReminder(
        CareReminder(
          title: 'Hora inválida',
          kind: CareKind.event,
          scheduledDate: DateTime(2026, 11, 5),
          scheduledHour: 25,
          scheduledMinute: 0,
          createdAt: DateTime(2026, 11, 1),
        ),
      ),
      throwsArgumentError,
    );
  });
}
