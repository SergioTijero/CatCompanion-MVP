import 'package:flutter/services.dart';

import '../models/care_reminder.dart';

enum NotificationPermissionStatus {
  notDetermined,
  authorized,
  provisional,
  denied;

  bool get isGranted => this == authorized || this == provisional;
}

abstract interface class NotificationService {
  Future<NotificationPermissionStatus> getPermissionStatus();
  Future<bool> requestPermission();
  Future<void> scheduleReminder(CareReminder reminder, {String? catName});
  Future<void> cancelReminder(int reminderId);
  Future<void> sendTestNotification({String? catName});
  Future<List<int>> getPendingReminderIds();
  Future<void> openSettings();
}

class IosNotificationService implements NotificationService {
  static const _channel = MethodChannel(
    'com.sergiotijero.catCompanion/notifications',
  );

  @override
  Future<NotificationPermissionStatus> getPermissionStatus() async {
    try {
      final raw = await _channel.invokeMethod<String>('getAuthorizationStatus');
      return switch (raw) {
        'authorized' => NotificationPermissionStatus.authorized,
        'provisional' => NotificationPermissionStatus.provisional,
        'denied' => NotificationPermissionStatus.denied,
        _ => NotificationPermissionStatus.notDetermined,
      };
    } on MissingPluginException {
      return NotificationPermissionStatus.notDetermined;
    }
  }

  @override
  Future<bool> requestPermission() async {
    try {
      return await _channel.invokeMethod<bool>('requestPermission') ?? false;
    } on MissingPluginException {
      return false;
    }
  }

  @override
  Future<void> scheduleReminder(
    CareReminder reminder, {
    String? catName,
  }) async {
    final id = reminder.id;
    if (id == null) return;
    final prefix = catName == null || catName.trim().isEmpty
        ? ''
        : '${catName.trim()} · ';
    final body = reminder.notes.trim().isEmpty
        ? '$prefix${reminder.kind.label} programado en Cat Companion'
        : '$prefix${reminder.notes.trim()}';
    try {
      await _channel.invokeMethod<void>('schedule', {
        'id': id,
        'title': reminder.title.trim(),
        'body': body,
        'year': reminder.scheduledDate.year,
        'month': reminder.scheduledDate.month,
        'day': reminder.scheduledDate.day,
        'hour': reminder.scheduledHour,
        'minute': reminder.scheduledMinute,
      });
    } on MissingPluginException {
      // Tests and non-iOS hosts ignore native scheduling safely.
    }
  }

  @override
  Future<void> cancelReminder(int reminderId) async {
    try {
      await _channel.invokeMethod<void>('cancel', {'id': reminderId});
    } on MissingPluginException {
      // Safe no-op without native bridge.
    }
  }

  @override
  Future<void> sendTestNotification({String? catName}) async {
    final body = catName == null || catName.trim().isEmpty
        ? 'Las notificaciones de Cat Companion funcionan correctamente.'
        : 'Los avisos para ${catName.trim()} están activos en este dispositivo.';
    try {
      await _channel.invokeMethod<void>('sendTestNotification', {
        'title': 'Aviso de prueba · Cat Companion',
        'body': body,
      });
    } on MissingPluginException {
      // Safe no-op without native bridge.
    }
  }

  @override
  Future<List<int>> getPendingReminderIds() async {
    try {
      final ids = await _channel.invokeListMethod<int>('getPendingIds');
      return ids ?? const [];
    } on MissingPluginException {
      return const [];
    }
  }

  @override
  Future<void> openSettings() async {
    try {
      await _channel.invokeMethod<void>('openSettings');
    } on MissingPluginException {
      // Safe no-op without native bridge.
    }
  }
}
