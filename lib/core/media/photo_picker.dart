import 'package:image_picker/image_picker.dart';

enum PhotoSource { camera, gallery }

/// A photo the user picked, already downsized on the phone (≤ 2000 px, JPEG) to save data.
class PickedPhoto {
  const PickedPhoto({required this.bytes, required this.name});
  final List<int> bytes;
  final String name;
}

/// Picking a photo from the camera or the gallery; tests use a fake.
abstract class PhotoPicker {
  /// Null when the user backs out.
  Future<PickedPhoto?> pick(PhotoSource source);
}

class ImagePickerPhotoPicker implements PhotoPicker {
  final _picker = ImagePicker();

  @override
  Future<PickedPhoto?> pick(PhotoSource source) async {
    final file = await _picker.pickImage(
      source: source == PhotoSource.camera ? ImageSource.camera : ImageSource.gallery,
      maxWidth: 2000,
      maxHeight: 2000,
      imageQuality: 85,
    );
    if (file == null) return null;
    return PickedPhoto(bytes: await file.readAsBytes(), name: file.name);
  }
}
