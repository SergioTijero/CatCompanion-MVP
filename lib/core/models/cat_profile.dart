String dateKey(DateTime date) =>
    '${date.year.toString().padLeft(4, '0')}-${date.month.toString().padLeft(2, '0')}-${date.day.toString().padLeft(2, '0')}';

class CatProfile {
  const CatProfile({
    required this.name,
    this.birthDate,
    this.breed = '',
    this.photoName,
  });
  final String name;
  final DateTime? birthDate;
  final String breed;
  final String? photoName;

  Map<String, Object?> toMap() => {
    'id': 1,
    'name': name.trim(),
    'birth_date': birthDate == null ? null : dateKey(birthDate!),
    'breed': breed.trim(),
    'photo_name': photoName,
  };

  factory CatProfile.fromMap(Map<String, Object?> row) => CatProfile(
    name: row['name'] as String,
    birthDate: row['birth_date'] == null
        ? null
        : DateTime.parse(row['birth_date'] as String),
    breed: row['breed'] as String,
    photoName: row['photo_name'] as String?,
  );
}
