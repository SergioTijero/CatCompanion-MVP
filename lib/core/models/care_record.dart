import 'cat_profile.dart';

enum CareKind {
  weight('weight', 'Peso'),
  vaccine('vaccine', 'Vacuna'),
  medication('medication', 'Medicamento'),
  event('event', 'Evento');

  const CareKind(this.value, this.label);
  final String value;
  final String label;
}

class CareRecord {
  const CareRecord({
    this.id,
    required this.kind,
    required this.title,
    required this.date,
    this.weightKg,
    this.notes = '',
  });
  final int? id;
  final CareKind kind;
  final String title;
  final DateTime date;
  final double? weightKg;
  final String notes;

  Map<String, Object?> toMap() => {
    if (id != null) 'id': id,
    'cat_id': 1,
    'kind': kind.value,
    'title': title.trim(),
    'date': dateKey(date),
    'weight_kg': weightKg,
    'notes': notes.trim(),
  };

  factory CareRecord.fromMap(Map<String, Object?> row) => CareRecord(
    id: row['id'] as int,
    kind: CareKind.values.firstWhere((kind) => kind.value == row['kind']),
    title: row['title'] as String,
    date: DateTime.parse(row['date'] as String),
    weightKg: (row['weight_kg'] as num?)?.toDouble(),
    notes: row['notes'] as String,
  );
}
