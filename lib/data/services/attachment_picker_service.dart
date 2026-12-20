import 'dart:io';

import 'package:file_picker/file_picker.dart';
import 'package:flutter/foundation.dart';

class AttachmentFileData {
  const AttachmentFileData({
    required this.path,
    required this.fileName,
    required this.sizeBytes,
    this.bytes,
  });

  final String path;
  final String fileName;
  final int sizeBytes;
  final Uint8List? bytes;

  double get sizeMb => sizeBytes / (1024 * 1024);
}

class AttachmentException implements Exception {
  const AttachmentException(this.message);

  final String message;

  @override
  String toString() => 'AttachmentException($message)';
}

abstract class AttachmentPickerService {
  Future<AttachmentFileData?> pickAttachment();
}

class FilePickerAttachmentService implements AttachmentPickerService {
  const FilePickerAttachmentService();

  static const int maxBytes = 2 * 1024 * 1024; // 2 MB
  static const List<String> allowedExtensions = ['pdf', 'jpg', 'jpeg', 'png'];

  @override
  Future<AttachmentFileData?> pickAttachment() async {
    final file = await FilePicker.pickFile(
      type: FileType.custom,
      allowedExtensions: allowedExtensions,
    );

    if (file == null) {
      return null;
    }

    if (kIsWeb) {
      final bytes = await file.xFile.readAsBytes();
      if (bytes.isEmpty) {
        throw const AttachmentException(
          'File tidak dapat dibaca dari browser. Silakan pilih file lain.',
        );
      }
      if (bytes.length > maxBytes) {
        throw const AttachmentException(
          'Ukuran file lampiran melebihi batas maksimal 2 MB.',
        );
      }
      return AttachmentFileData(
        path: '',
        fileName: file.name.isNotEmpty ? file.name : 'lampiran',
        sizeBytes: bytes.length,
        bytes: bytes,
      );
    }

    final path = file.path;
    if (path == null || path.isEmpty) {
      throw const AttachmentException(
        'File tidak dapat dibaca dari perangkat. Silakan pilih file lain.',
      );
    }

    final sizeBytes = await File(path).length();
    if (sizeBytes > maxBytes) {
      throw const AttachmentException(
        'Ukuran file lampiran melebihi batas maksimal 2 MB.',
      );
    }

    return AttachmentFileData(
      path: path,
      fileName: file.name.isNotEmpty ? file.name : 'lampiran',
      sizeBytes: sizeBytes,
    );
  }
}
