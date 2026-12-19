import 'dart:io';

import 'package:flutter/cupertino.dart';

import '../../core/storage/profile_photos.dart';
import '../../core/theme/app_theme.dart';

class CatAvatar extends StatelessWidget {
  const CatAvatar({
    required this.photos,
    this.photoName,
    this.size = 88,
    this.label = 'Foto del gato',
    super.key,
  });
  final ProfilePhotos photos;
  final String? photoName;
  final double size;
  final String label;

  @override
  Widget build(BuildContext context) {
    final fallback = Icon(
      CupertinoIcons.paw,
      color: AppColors.purple,
      size: size * .42,
    );
    return Semantics(
      image: true,
      label: label,
      child: ExcludeSemantics(
        child: Container(
          width: size,
          height: size,
          decoration: const BoxDecoration(
            color: AppColors.selection,
            shape: BoxShape.circle,
          ),
          clipBehavior: Clip.antiAlias,
          child: photoName == null
              ? fallback
              : FutureBuilder<File>(
                  future: photos.file(photoName!),
                  builder: (context, snapshot) {
                    if (!snapshot.hasData) return fallback;
                    return Image.file(
                      snapshot.data!,
                      fit: BoxFit.cover,
                      errorBuilder: (_, _, _) => fallback,
                    );
                  },
                ),
        ),
      ),
    );
  }
}
