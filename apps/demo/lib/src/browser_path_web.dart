import 'dart:js_interop';

@JS('window.history')
external HistoryApi get _history;

/// An interface to the browser's history API.
extension type HistoryApi._(JSObject _) implements JSObject {
  /// Calls replaceState to update the browser URL.
  external void replaceState(JSObject? data, JSString? title, JSString? url);
}

/// Replaces the browser path with the provided [path] using JS interop.
void replaceBrowserPath(String path) {
  try {
    _history.replaceState(null, ''.toJS, path.toJS);
  } catch (_) {
    // Ignore errors during path replacement.
  }
}
