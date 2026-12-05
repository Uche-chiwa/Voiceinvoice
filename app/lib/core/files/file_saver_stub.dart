import 'dart:typed_data';

import 'package:share_plus/share_plus.dart';

/// Phones: opens the share sheet with the file (save, WhatsApp, email…).
Future<void> saveFile(Uint8List bytes, String fileName, String mimeType) =>
    SharePlus.instance.share(
      ShareParams(
        files: [XFile.fromData(bytes, mimeType: mimeType, name: fileName)],
        fileNameOverrides: [fileName],
      ),
    );
