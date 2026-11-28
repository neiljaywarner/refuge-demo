import 'guest.dart';

/// Guest store used when the app is not running in a browser.
GuestStore createPlatformGuestStore() => MemoryGuestStore();
