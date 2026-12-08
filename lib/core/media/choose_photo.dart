import 'package:flutter/material.dart';

import '../di/injection.dart';
import 'photo_picker.dart';

/// Asks camera or gallery in a bottom sheet, then picks. Null when the user backs out at either step.
Future<PickedPhoto?> choosePhoto(BuildContext context) async {
  final source = await showModalBottomSheet<PhotoSource>(
    context: context,
    builder: (sheet) => SafeArea(
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          ListTile(
            leading: const Icon(Icons.photo_camera_outlined),
            title: const Text('Chụp ảnh'),
            onTap: () => Navigator.pop(sheet, PhotoSource.camera),
          ),
          ListTile(
            leading: const Icon(Icons.photo_library_outlined),
            title: const Text('Chọn từ thư viện'),
            onTap: () => Navigator.pop(sheet, PhotoSource.gallery),
          ),
        ],
      ),
    ),
  );
  if (source == null) return null;
  return sl<PhotoPicker>().pick(source);
}
