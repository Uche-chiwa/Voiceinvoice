import 'package:web/web.dart' as web;

/// The server sends `Cache-Control: no-cache`, so a plain reload fetches
/// the new build.
void reloadPage() => web.window.location.reload();
