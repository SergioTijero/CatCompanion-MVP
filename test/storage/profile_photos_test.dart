import 'dart:io';

import 'package:cat_companion/core/storage/profile_photos.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:image_picker/image_picker.dart';
import 'package:path/path.dart' as path;

void main() {
  test(
    'photo bytes are copied to durable storage and survive source removal',
    () async {
      final directory = await Directory.systemTemp.createTemp('cat-photos-');
      addTearDown(() => directory.delete(recursive: true));
      final source = File(path.join(directory.path, 'selected.jpg'));
      await source.writeAsBytes([1, 2, 3, 4]);
      final photos = ProfilePhotos(directoryProvider: () async => directory);
      final name = await photos.importPhoto(XFile(source.path));
      await source.delete();
      expect(path.isAbsolute(name), isFalse);
      expect(await (await photos.file(name)).readAsBytes(), [1, 2, 3, 4]);
      await photos.remove(name);
      expect(await (await photos.file(name)).exists(), isFalse);
      await expectLater(photos.file('../outside.jpg'), throwsArgumentError);
    },
  );
}
