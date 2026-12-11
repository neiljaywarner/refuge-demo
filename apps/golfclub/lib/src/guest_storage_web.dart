import 'dart:js_interop';

@JS('window.localStorage')
external _JSStorage? get _localStorage;

extension type _JSStorage(JSObject _) implements JSObject {
  external JSString? getItem(JSString key);
  external void setItem(JSString key, JSString value);
}

/// Reads a persisted guest identity entry from browser `window.localStorage`.
String? readStorageValue(String key) {
  try {
    return _localStorage?.getItem(key.toJS)?.toDart;
  } catch (_) {
    return null;
  }
}

/// Writes a persisted guest identity entry into browser `window.localStorage`.
void writeStorageValue(String key, String value) {
  try {
    _localStorage?.setItem(key.toJS, value.toJS);
  } catch (_) {
    // Ignore storage quota or restricted private-browsing errors cleanly.
  }
}
