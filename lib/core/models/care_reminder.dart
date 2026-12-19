import 'care_record.dart';
import 'cat_profile.dart';

class CareReminder {
  const CareReminder({
    this.id,
    required this.title,
    required this.kind,
    required this.scheduledDate,
    required this.scheduledHour,
    required this.scheduledMinute,
    this.notifyDevice = true,
    this.completed = false,
    this.completedAt,
    this.notes = '',
    required this.createdAt,
  });

  final int? id;
  final String title;
  final CareKind kind;
  final DateTime scheduledDate;
  final int scheduledHour;
  final int scheduledMinute;
  final bool notifyDevice;
  final bool completed;
  final DateTime? completedAt;
  final String notes;
  final DateTime createdAt;

  DateTime get scheduledDateTime => DateTime(
    scheduledDate.year,
    scheduledDate.month,
    scheduledDate.day,
    scheduledHour,
    scheduledMinute,
  );

  String get timeKey =>
      '${scheduledHour.toString().padLeft(2, '0')}:${scheduledMinute.toString().padLeft(2, '0')}';

  bool isOverdue(DateTime now) => !completed && scheduledDateTime.isBefore(now);

  CareReminder copyWith({
    int? id,
    String? title,
    CareKind? kind,
    DateTime? scheduledDate,
    int? scheduledHour,
    int? scheduledMinute,
    bool? notifyDevice,
    bool? completed,
    DateTime? completedAt,
    bool clearCompletedAt = false,
    String? notes,
    DateTime? createdAt,
  }) => CareReminder(
    id: id ?? this.id,
    title: title ?? this.title,
    kind: kind ?? this.kind,
    scheduledDate: scheduledDate ?? this.scheduledDate,
    scheduledHour: scheduledHour ?? this.scheduledHour,
    scheduledMinute: scheduledMinute ?? this.scheduledMinute,
    notifyDevice: notifyDevice ?? this.notifyDevice,
    completed: completed ?? this.completed,
    completedAt: clearCompletedAt ? null : (completedAt ?? this.completedAt),
    notes: notes ?? this.notes,
    createdAt: createdAt ?? this.createdAt,
  );

  Map<String, Object?> toMap() => {
    if (id != null) 'id': id,
    'cat_id': 1,
    'title': title.trim(),
    'kind': kind.value,
    'scheduled_date': dateKey(scheduledDate),
    'scheduled_time': timeKey,
    'notify_device': notifyDevice ? 1 : 0,
    'completed': completed ? 1 : 0,
    'completed_at': completedAt?.toIso8601String(),
    'notes': notes.trim(),
    'created_at': createdAt.toIso8601String(),
  };

  factory CareReminder.fromMap(Map<String, Object?> row) {
    final parts = (row['scheduled_time'] as String).split(':');
    final hour = int.parse(parts[0]);
    final minute = int.parse(parts[1]);
    return CareReminder(
      id: row['id'] as int,
      title: row['title'] as String,
      kind: CareKind.values.firstWhere((k) => k.value == row['kind']),
      scheduledDate: DateTime.parse(row['scheduled_date'] as String),
      scheduledHour: hour,
      scheduledMinute: minute,
      notifyDevice: (row['notify_device'] as int) == 1,
      completed: (row['completed'] as int) == 1,
      completedAt: row['completed_at'] == null
          ? null
          : DateTime.parse(row['completed_at'] as String),
      notes: row['notes'] as String,
      createdAt: DateTime.parse(row['created_at'] as String),
    );
  }
}
