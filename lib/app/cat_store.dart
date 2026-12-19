import 'package:flutter/foundation.dart';

import '../core/models/care_record.dart';
import '../core/models/cat_profile.dart';
import '../core/storage/cat_repository.dart';
import '../core/storage/profile_photos.dart';

class CatStore extends ChangeNotifier {
  CatStore(this.repository, {ProfilePhotos? photos})
    : photos = photos ?? ProfilePhotos();
  final CatRepository repository;
  final ProfilePhotos photos;
  CatProfile? profile;
  List<CareRecord> _records = [];
  List<CareRecord> get records => List.unmodifiable(_records);
  CareRecord? get latestWeight =>
      _records.where((r) => r.kind == CareKind.weight).firstOrNull;

  Future<void> load() async {
    final cat = await repository.readProfile();
    final entries = await repository.readRecords();
    profile = cat;
    _records = entries;
    notifyListeners();
  }

  Future<void> saveProfile(CatProfile profile) async {
    this.profile = await repository.saveProfile(profile);
    notifyListeners();
  }

  Future<void> saveRecord(CareRecord record) async {
    final saved = await repository.saveRecord(record);
    _records = [..._records.where((r) => r.id != saved.id), saved]
      ..sort((a, b) {
        final byDate = b.date.compareTo(a.date);
        return byDate != 0 ? byDate : b.id!.compareTo(a.id!);
      });
    notifyListeners();
  }
}
