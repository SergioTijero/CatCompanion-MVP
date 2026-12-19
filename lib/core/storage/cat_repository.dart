import '../models/care_record.dart';
import '../models/cat_profile.dart';
import 'app_database.dart';

abstract interface class CatRepository {
  Future<CatProfile?> readProfile();
  Future<CatProfile> saveProfile(CatProfile profile);
  Future<List<CareRecord>> readRecords({CareKind? kind});
  Future<CareRecord> saveRecord(CareRecord record);
}

class SqliteCatRepository implements CatRepository {
  SqliteCatRepository(this.database);
  final AppDatabase database;

  @override
  Future<CatProfile?> readProfile() async {
    final rows = await database.connection.query(
      'cats',
      where: 'id = ?',
      whereArgs: [1],
    );
    return rows.isEmpty ? null : CatProfile.fromMap(rows.single);
  }

  @override
  Future<CatProfile> saveProfile(CatProfile profile) async {
    if (profile.name.trim().isEmpty || profile.name.trim().length > 80) {
      throw ArgumentError('Nombre inválido');
    }
    if (profile.birthDate != null &&
        dateKey(profile.birthDate!).compareTo(dateKey(DateTime.now())) > 0) {
      throw ArgumentError('Nacimiento futuro');
    }
    if (profile.breed.length > 80) throw ArgumentError('Raza inválida');
    final row = profile.toMap();
    // UPDATE rather than REPLACE: REPLACE would cascade-delete the cat's history.
    await database.connection.transaction((tx) async {
      final updated = await tx.update(
        'cats',
        row,
        where: 'id = ?',
        whereArgs: [1],
      );
      if (updated == 0) await tx.insert('cats', row);
    });
    return CatProfile.fromMap(row);
  }

  @override
  Future<List<CareRecord>> readRecords({CareKind? kind}) async {
    final rows = await database.connection.query(
      'care_records',
      where: kind == null ? 'cat_id = ?' : 'cat_id = ? AND kind = ?',
      whereArgs: [1, if (kind != null) kind.value],
      orderBy: 'date DESC, id DESC',
    );
    return rows.map(CareRecord.fromMap).toList();
  }

  @override
  Future<CareRecord> saveRecord(CareRecord record) async {
    if (record.title.trim().isEmpty || record.title.trim().length > 120) {
      throw ArgumentError('Título inválido');
    }
    if (record.notes.length > 2000) {
      throw ArgumentError('Notas demasiado largas');
    }
    if (record.kind == CareKind.weight) {
      final weight = record.weightKg;
      if (weight == null || !weight.isFinite || weight <= 0) {
        throw ArgumentError('Peso inválido');
      }
    } else if (record.weightKg != null) {
      throw ArgumentError('Solo un registro de peso admite kilogramos');
    }
    final row = record.toMap();
    if (record.id == null) {
      row['id'] = await database.connection.insert('care_records', row);
    } else {
      final changed = await database.connection.update(
        'care_records',
        row,
        where: 'id = ? AND cat_id = ?',
        whereArgs: [record.id, 1],
      );
      if (changed != 1) throw StateError('El registro ya no existe');
    }
    return CareRecord.fromMap(row);
  }
}
