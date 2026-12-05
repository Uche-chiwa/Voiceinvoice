import 'package:web/web.dart' as web;

/// Moves this tab to [url]. Unlike `window.open` (what url_launcher uses),
/// changing the location isn't treated as a pop-up, so mobile browsers
/// don't silently block it when it runs after an `await`.
void goToUrl(String url) => web.window.location.assign(url);

/// Removes `?…` from the address bar without reloading (e.g. the reset-link
/// marker, so a refresh doesn't ask for a new password again).
void dropQuery() {
  final location = web.window.location;
  if (location.search.isEmpty) return;
  web.window.history.replaceState(
    null,
    '',
    '${location.origin}${location.pathname}${location.hash}',
  );
}
