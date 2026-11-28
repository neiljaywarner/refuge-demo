import 'package:web/web.dart';

import 'guest.dart';

/// Guest store backed by the browser's localStorage.
GuestStore createPlatformGuestStore() => _WebGuestStore();

class _WebGuestStore implements GuestStore {
  @override
  String? read(String key) => window.localStorage.getItem(key);

  @override
  void write(String key, String value) {
    window.localStorage.setItem(key, value);
  }
}
