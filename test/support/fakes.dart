import 'package:cat_companion/core/models/assistant_models.dart';
import 'package:cat_companion/core/models/care_record.dart';
import 'package:cat_companion/core/models/care_reminder.dart';
import 'package:cat_companion/core/models/cat_profile.dart';
import 'package:cat_companion/core/services/assistant_service.dart';
import 'package:cat_companion/core/services/notification_service.dart';
import 'package:cat_companion/core/storage/app_preferences.dart';
import 'package:cat_companion/core/storage/assistant_repository.dart';
import 'package:cat_companion/core/storage/cat_repository.dart';
import 'package:cat_companion/core/storage/reminder_repository.dart';

class MemoryPreferences implements AppPreferences {
  bool seen = false;
  bool failWrites = false;
  final values = <String, String>{};
  @override
  Future<String?> read(String key) async => values[key];
  @override
  Future<void> write(String key, String value) async {
    values[key] = value;
  }

  @override
  Future<bool> hasSeenWelcome() async => seen;
  @override
  Future<void> markWelcomeSeen() async {
    if (failWrites) throw StateError('Unavailable');
    seen = true;
  }
}

class MemoryCatRepository implements CatRepository {
  CatProfile? profile;
  final records = <CareRecord>[];
  bool failWrites = false;
  int nextId = 1;
  @override
  Future<CatProfile?> readProfile() async => profile;
  @override
  Future<CatProfile> saveProfile(CatProfile profile) async {
    if (failWrites) throw StateError('Unavailable');
    return this.profile = profile;
  }

  @override
  Future<List<CareRecord>> readRecords({CareKind? kind}) async =>
      records.where((r) => kind == null || r.kind == kind).toList();
  @override
  Future<CareRecord> saveRecord(CareRecord record) async {
    if (failWrites) throw StateError('Unavailable');
    final saved = CareRecord.fromMap({
      ...record.toMap(),
      'id': record.id ?? nextId++,
    });
    records.removeWhere((r) => r.id == saved.id);
    records.add(saved);
    return saved;
  }
}

class MemoryReminderRepository implements ReminderRepository {
  final reminders = <CareReminder>[];
  bool failWrites = false;
  int nextId = 1;

  @override
  Future<List<CareReminder>> readReminders() async => List.of(reminders);

  @override
  Future<CareReminder> saveReminder(CareReminder reminder) async {
    if (failWrites) throw StateError('Unavailable');
    final saved = CareReminder.fromMap({
      ...reminder.toMap(),
      'id': reminder.id ?? nextId++,
    });
    reminders.removeWhere((r) => r.id == saved.id);
    reminders.add(saved);
    return saved;
  }

  @override
  Future<CareReminder> toggleCompleted(
    int id, {
    required bool completed,
    DateTime? completedAt,
  }) async {
    if (failWrites) throw StateError('Unavailable');
    final index = reminders.indexWhere((r) => r.id == id);
    if (index == -1) throw StateError('Missing');
    final updated = reminders[index].copyWith(
      completed: completed,
      completedAt: completed ? (completedAt ?? DateTime.now()) : null,
      clearCompletedAt: !completed,
    );
    reminders[index] = updated;
    return updated;
  }

  @override
  Future<void> deleteReminder(int id) async {
    if (failWrites) throw StateError('Unavailable');
    reminders.removeWhere((r) => r.id == id);
  }
}

class MemoryNotificationService implements NotificationService {
  NotificationPermissionStatus status =
      NotificationPermissionStatus.notDetermined;
  bool grantOnRequest = true;
  final scheduled = <int, CareReminder>{};
  final cancelledIds = <int>[];
  int testNotificationsSent = 0;
  int settingsOpenedCount = 0;

  @override
  Future<NotificationPermissionStatus> getPermissionStatus() async => status;

  @override
  Future<bool> requestPermission() async {
    status = grantOnRequest
        ? NotificationPermissionStatus.authorized
        : NotificationPermissionStatus.denied;
    return grantOnRequest;
  }

  @override
  Future<void> scheduleReminder(
    CareReminder reminder, {
    String? catName,
  }) async {
    if (reminder.id != null) {
      scheduled[reminder.id!] = reminder;
    }
  }

  @override
  Future<void> cancelReminder(int reminderId) async {
    scheduled.remove(reminderId);
    cancelledIds.add(reminderId);
  }

  @override
  Future<void> sendTestNotification({String? catName}) async {
    testNotificationsSent++;
  }

  @override
  Future<List<int>> getPendingReminderIds() async => scheduled.keys.toList();

  @override
  Future<void> openSettings() async {
    settingsOpenedCount++;
  }
}

class MemoryAssistantRepository implements AssistantRepository {
  AssistantConversation? conversation;
  final messages = <AssistantMessage>[];
  bool failWrites = false;
  int nextMessageId = 1;

  @override
  Future<AssistantConversation> readOrCreateActiveConversation({
    int? catId,
  }) async {
    return conversation ??= AssistantConversation(
      id: 1,
      catId: catId,
      title: 'Consulta de cuidado felino',
      createdAt: DateTime(2026, 11, 1),
    );
  }

  @override
  Future<List<AssistantMessage>> readMessages(int conversationId) async =>
      messages.where((m) => m.conversationId == conversationId).toList();

  @override
  Future<AssistantMessage> saveMessage(AssistantMessage message) async {
    if (failWrites) throw StateError('Unavailable');
    final saved = AssistantMessage.fromMap({
      ...message.toMap(),
      'id': message.id ?? nextMessageId++,
    });
    messages.add(saved);
    return saved;
  }

  @override
  Future<void> clearConversation(int conversationId) async {
    messages.removeWhere((m) => m.conversationId == conversationId);
  }
}

class MemoryAssistantEngine implements AssistantEngine {
  AssistantAvailability availability = AssistantAvailability.available;
  String nextReply =
      'Mantén hidratado a tu gato y anota cualquier cambio para comentarlo con tu veterinario.';
  bool failGeneration = false;
  String? lastInstructions;
  String? lastPrompt;

  @override
  Future<AssistantAvailability> checkAvailability() async => availability;

  @override
  Future<String> generateReply({
    required String instructions,
    required String prompt,
  }) async {
    lastInstructions = instructions;
    lastPrompt = prompt;
    if (failGeneration) throw StateError('Engine failed');
    return nextReply;
  }
}
