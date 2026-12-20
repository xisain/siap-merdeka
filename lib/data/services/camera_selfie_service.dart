import 'package:flutter/foundation.dart';
import 'package:image_picker/image_picker.dart';

class SelfieFileData {
  const SelfieFileData({
    required this.path,
    required this.fileName,
    required this.sizeBytes,
    this.bytes,
    this.isLivenessVerified = false,
  });

  final String path;
  final String fileName;
  final int sizeBytes;
  final Uint8List? bytes;
  final bool isLivenessVerified;

  double get sizeMb => sizeBytes / (1024 * 1024);
}

class SelfieException implements Exception {
  const SelfieException(this.message);

  final String message;

  @override
  String toString() => 'SelfieException($message)';
}

abstract class CameraSelfieService {
  /// Captures a live selfie from the front camera.
  /// Returns `null` if the user cancels the camera screen.
  Future<SelfieFileData?> captureLiveSelfie();
}

class ImagePickerSelfieService implements CameraSelfieService {
  ImagePickerSelfieService({ImagePicker? picker})
      : _picker = picker ?? ImagePicker();

  static const int maxBytes = 2 * 1024 * 1024; // 2 MB
  final ImagePicker _picker;

  @override
  Future<SelfieFileData?> captureLiveSelfie() async {
    final picked = await _picker.pickImage(
      source: ImageSource.camera,
      preferredCameraDevice: CameraDevice.front,
      imageQuality: 80,
      maxWidth: 1080,
    );

    if (picked == null) {
      return null;
    }

    final bytes = kIsWeb ? await picked.readAsBytes() : null;
    final sizeBytes = bytes?.length ?? await picked.length();
    if (sizeBytes > maxBytes) {
      throw const SelfieException(
        'Ukuran foto selfie melebihi batas 2 MB. Silakan ambil ulang foto.',
      );
    }

    return SelfieFileData(
      path: picked.path,
      fileName: picked.name.isNotEmpty ? picked.name : 'selfie.jpg',
      sizeBytes: sizeBytes,
      bytes: bytes,
    );
  }
}
