import 'dart:convert';
import 'dart:typed_data';

import 'package:file_picker/file_picker.dart';

/// Cross-platform image helper storing images as portable base64 data URIs
/// so they work identically across Windows, Android, Web, and JSON backups.
class MediaStorage {
  static Future<String?> pickImageAsDataUri() async {
    final file = await FilePicker.pickFile(
      dialogTitle: '选择照片',
      type: FileType.image,
    );
    if (file == null) return null;
    final bytes = await file.readAsBytes();
    if (bytes.isEmpty) return null;

    final ext = (file.extension ?? 'png').toLowerCase();
    final mime = switch (ext) {
      'jpg' || 'jpeg' => 'image/jpeg',
      'webp' => 'image/webp',
      'gif' => 'image/gif',
      _ => 'image/png',
    };
    return 'data:$mime;base64,${base64Encode(bytes)}';
  }

  static Uint8List? decodeDataUri(String? dataUri) {
    if (dataUri == null || dataUri.isEmpty) return null;
    try {
      final commaIdx = dataUri.indexOf(',');
      final base64Part =
          commaIdx >= 0 ? dataUri.substring(commaIdx + 1) : dataUri;
      return base64Decode(base64Part);
    } catch (_) {
      return null;
    }
  }
}
