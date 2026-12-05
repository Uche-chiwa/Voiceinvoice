import 'dart:typed_data';

import 'package:flutter/material.dart';
import 'package:image_picker/image_picker.dart';

import '../../l10n/gen/app_localizations.dart';
import '../theme/app_theme.dart';
import 'ui.dart';

class PickedPhoto {
  const PickedPhoto(this.bytes, this.mimeType);

  final Uint8List bytes;
  final String mimeType;
}

/// Opens the gallery (or file chooser on web). Images are downscaled so the
/// local database stays small.
Future<PickedPhoto?> pickPhoto() async {
  final file = await ImagePicker().pickImage(
    source: ImageSource.gallery,
    maxWidth: 1600,
    maxHeight: 1600,
    imageQuality: 80,
  );
  if (file == null) return null;
  return PickedPhoto(await file.readAsBytes(), file.mimeType ?? 'image/jpeg');
}

/// Row with a thumbnail, title, hint and an "Add" / "Change" action.
class PhotoPickerTile extends StatelessWidget {
  const PhotoPickerTile({
    super.key,
    required this.title,
    required this.hint,
    required this.icon,
    required this.bytes,
    required this.onPicked,
  });

  final String title;
  final String hint;

  /// Shown in the thumbnail until a photo is chosen.
  final IconData icon;
  final Uint8List? bytes;
  final ValueChanged<PickedPhoto> onPicked;

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    final text = Theme.of(context).textTheme;
    final image = bytes;

    Future<void> pick() async {
      final photo = await pickPhoto();
      if (photo != null) onPicked(photo);
    }

    return Material(
      color: AppColors.fill,
      borderRadius: BorderRadius.circular(AppRadius.tile),
      clipBehavior: Clip.antiAlias,
      child: InkWell(
        onTap: pick,
        child: Padding(
          padding: const EdgeInsets.all(AppSpace.md),
          child: Row(
            children: [
              if (image == null)
                IconTile(icon: icon, size: 56, background: AppColors.fillStrong)
              else
                ClipRRect(
                  borderRadius: BorderRadius.circular(AppRadius.tile),
                  child: Image.memory(
                    image,
                    width: 56,
                    height: 56,
                    fit: BoxFit.cover,
                  ),
                ),
              const SizedBox(width: AppSpace.lg),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(title, style: text.titleMedium),
                    const SizedBox(height: AppSpace.xs),
                    Text(hint, style: text.bodyMedium),
                  ],
                ),
              ),
              const SizedBox(width: AppSpace.sm),
              Text(
                image == null ? l10n.addPhoto : l10n.changePhoto,
                style: text.labelMedium?.copyWith(color: AppColors.brand),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
