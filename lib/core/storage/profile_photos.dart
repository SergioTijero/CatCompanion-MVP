import 'dart:io';

import 'package:image_picker/image_picker.dart';
import 'package:path/path.dart' as path;
import 'package:path_provider/path_provider.dart';

class ProfilePhotos {
  ProfilePhotos({Future<Directory> Function()? directoryProvider})
    : _directoryProvider =
          directoryProvider ?? getApplicationDocumentsDirectory;
  final Future<Directory> Function() _directoryProvider;

  Future<File> file(String name) async {
    if (name != path.basename(name) || !name.startsWith('cat_photo_')) {
      throw ArgumentError('Nombre de foto inválido');
    }
    return File(
      path.join((await _directoryProvider()).path, 'profile_photos', name),
    );
  }

  Future<String> importPhoto(XFile source) async {
    final extension = path.extension(source.path).toLowerCase();
    final name =
        'cat_photo_${DateTime.now().microsecondsSinceEpoch}${['.jpg', '.jpeg', '.png', '.heic'].contains(extension) ? extension : '.jpg'}';
    final target = await file(name);
    await target.parent.create(recursive: true);
    await target.writeAsBytes(await source.readAsBytes(), flush: true);
    return name;
  }

  Future<void> remove(String? name) async {
    if (name == null) return;
    final target = await file(name);
    if (await target.exists()) await target.delete();
  }
}
