import 'package:flutter/foundation.dart';

import '../core/models/care_reminder.dart';
import '../core/services/notification_service.dart';
import '../core/storage/reminder_repository.dart';

class ReminderStore extends ChangeNotifier {
  ReminderStore(
    this.repository, {
    NotificationService? notifications,
    DateTime Function()? clock,
  }) : notifications = notifications ?? IosNotificationService(),
       _clock = clock ?? DateTime.now;

  final ReminderRepository repository;
  final NotificationService notifications;
  final DateTime Function() _clock;

  List<CareReminder> _reminders = [];
  NotificationPermissionStatus _permissionStatus =
      NotificationPermissionStatus.notDetermined;

  List<CareReminder> get reminders => List.unmodifiable(_reminders);
  NotificationPermissionStatus get permissionStatus => _permissionStatus;

  List<CareReminder> get upcomingReminders {
    final items = _reminders.where((r) => !r.completed).toList()
      ..sort((a, b) {
        final bySchedule = a.scheduledDateTime.compareTo(b.scheduledDateTime);
        return bySchedule != 0 ? bySchedule : (a.id ?? 0).compareTo(b.id ?? 0);
      });
    return List.unmodifiable(items);
  }

  List<CareReminder> get completedReminders {
    final items = _reminders.where((r) => r.completed).toList()
      ..sort((a, b) {
        final aTime = a.completedAt ?? a.scheduledDateTime;
        final bTime = b.completedAt ?? b.scheduledDateTime;
        final byCompleted = bTime.compareTo(aTime);
        return byCompleted != 0
            ? byCompleted
            : (b.id ?? 0).compareTo(a.id ?? 0);
      });
    return List.unmodifiable(items);
  }

  CareReminder? get nextReminder => upcomingReminders.firstOrNull;

  Future<void> load() async {
    _reminders = await repository.readReminders();
    _permissionStatus = await notifications.getPermissionStatus();
    notifyListeners();
  }

  Future<void> refreshPermission() async {
    _permissionStatus = await notifications.getPermissionStatus();
    notifyListeners();
  }

  Future<NotificationPermissionStatus> requestPermission() async {
    final granted = await notifications.requestPermission();
    _permissionStatus = await notifications.getPermissionStatus();
    if (granted && !_permissionStatus.isGranted) {
      _permissionStatus = NotificationPermissionStatus.authorized;
    }
    notifyListeners();
    return _permissionStatus;
  }

  Future<void> openNotificationSettings() => notifications.openSettings();

  Future<CareReminder> saveReminder(
    CareReminder reminder, {
    String? catName,
  }) async {
    final saved = await repository.saveReminder(reminder);
    _reminders = [..._reminders.where((r) => r.id != saved.id), saved];
    await _syncNotification(saved, catName: catName);
    notifyListeners();
    return saved;
  }

  Future<CareReminder> toggleCompleted(
    CareReminder reminder, {
    String? catName,
  }) async {
    final id = reminder.id;
    if (id == null) {
      throw StateError('No se puede actualizar un recordatorio sin id');
    }
    final nextCompleted = !reminder.completed;
    final updated = await repository.toggleCompleted(
      id,
      completed: nextCompleted,
      completedAt: nextCompleted ? _clock() : null,
    );
    _reminders = [..._reminders.where((r) => r.id != updated.id), updated];
    await _syncNotification(updated, catName: catName);
    notifyListeners();
    return updated;
  }

  Future<void> deleteReminder(int id) async {
    await repository.deleteReminder(id);
    _reminders = _reminders.where((r) => r.id != id).toList();
    await notifications.cancelReminder(id);
    notifyListeners();
  }

  Future<void> sendTestNotification({String? catName}) async {
    await notifications.sendTestNotification(catName: catName);
  }

  Future<void> _syncNotification(
    CareReminder reminder, {
    String? catName,
  }) async {
    final id = reminder.id;
    if (id == null) return;
    if (reminder.notifyDevice &&
        !reminder.completed &&
        reminder.scheduledDateTime.isAfter(_clock())) {
      await notifications.scheduleReminder(reminder, catName: catName);
    } else {
      await notifications.cancelReminder(id);
    }
  }
}
