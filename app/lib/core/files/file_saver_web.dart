import 'dart:js_interop';
import 'dart:typed_data';

import 'package:web/web.dart' as web;

/// The web: downloads the file (into Downloads, or the phone's Files app).
Future<void> saveFile(Uint8List bytes, String fileName, String mimeType) async {
  final blob = web.Blob([bytes.toJS].toJS, web.BlobPropertyBag(type: mimeType));
  final url = web.URL.createObjectURL(blob);
  final link = web.document.createElement('a') as web.HTMLAnchorElement
    ..href = url
    ..download = fileName
    ..style.display = 'none';
  web.document.body!.append(link);
  link.click();
  link.remove();
  // Give the browser a moment to start the download before freeing it.
  await Future<void>.delayed(const Duration(seconds: 1));
  web.URL.revokeObjectURL(url);
}
