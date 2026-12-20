import 'dart:typed_data';

/// No-op on non-web platforms (mobile/desktop use `OpenFilex`).
bool downloadBytesOnWeb({
  required Uint8List bytes,
  required String fileName,
  required String contentType,
}) {
  return false;
}
