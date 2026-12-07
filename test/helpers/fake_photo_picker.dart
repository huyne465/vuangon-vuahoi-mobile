import 'package:vuangon_vuahoi/core/media/photo_picker.dart';

/// Hands back [next] (null = the user backed out) and records where it was asked to pick from.
class FakePhotoPicker implements PhotoPicker {
  PickedPhoto? next = const PickedPhoto(bytes: [0xFF, 0xD8, 0xFF, 0xE0], name: 'bag.jpg');
  final sources = <PhotoSource>[];

  @override
  Future<PickedPhoto?> pick(PhotoSource source) async {
    sources.add(source);
    return next;
  }
}
