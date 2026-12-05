// Serves the release web build for local use:
//   flutter build web && dart run tool/serve_web.dart [port]
//
// Every response says `Cache-Control: no-cache`, so the browser revalidates
// (cheap 304 via ETag) and always picks up a fresh build. The app polls
// main.dart.js's ETag and offers an "Update ready" banner when it changes.
import 'dart:io';

const _types = {
  '.html': 'text/html; charset=utf-8',
  '.js': 'application/javascript',
  '.mjs': 'application/javascript',
  '.json': 'application/json',
  '.wasm': 'application/wasm',
  '.png': 'image/png',
  '.ico': 'image/x-icon',
  '.otf': 'font/otf',
  '.ttf': 'font/ttf',
  '.css': 'text/css',
  '.map': 'application/json',
};

Future<void> main(List<String> args) async {
  final port = args.isEmpty ? 8080 : int.parse(args.first);
  final root = Directory('build/web').absolute;
  if (!root.existsSync()) {
    stderr.writeln('build/web not found. Run `flutter build web` first.');
    exit(1);
  }
  final server = await HttpServer.bind(InternetAddress.loopbackIPv4, port);
  // Dart sends X-Frame-Options: SAMEORIGIN by default; drop it so the
  // showcase page (localhost:8090) can show the app inside its phone frame.
  server.defaultResponseHeaders.remove('x-frame-options', 'SAMEORIGIN');
  stdout.writeln('Serving ${root.path} at http://localhost:$port');

  await for (final request in server) {
    try {
      await _handle(request, root);
    } catch (e) {
      request.response.statusCode = HttpStatus.internalServerError;
      await request.response.close();
    }
  }
}

Future<void> _handle(HttpRequest request, Directory root) async {
  final response = request.response;
  var path = Uri.decodeComponent(request.uri.path);
  if (path.endsWith('/')) path = '${path}index.html';

  final file = File('${root.path}$path');
  // Reject path traversal outside build/web.
  if (path.contains('..') || !await file.exists()) {
    response.statusCode = HttpStatus.notFound;
    await response.close();
    return;
  }

  final stat = await file.stat();
  final etag = '"${stat.size.toRadixString(16)}-'
      '${stat.modified.millisecondsSinceEpoch.toRadixString(16)}"';
  response.headers
    ..set(HttpHeaders.cacheControlHeader, 'no-cache')
    ..set(HttpHeaders.etagHeader, etag);

  if (request.headers.value(HttpHeaders.ifNoneMatchHeader) == etag) {
    response.statusCode = HttpStatus.notModified;
    await response.close();
    return;
  }

  final dot = path.lastIndexOf('.');
  final ext = dot == -1 ? '' : path.substring(dot);
  response.headers.contentType =
      ContentType.parse(_types[ext] ?? 'application/octet-stream');
  response.contentLength = stat.size;
  await response.addStream(file.openRead());
  await response.close();
}
