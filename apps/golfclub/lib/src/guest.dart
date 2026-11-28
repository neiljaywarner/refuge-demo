import 'dart:math';

/// Browser storage for the made-up golf guest.
abstract class GuestStore {
  /// Reads [key], or null when it has never been written.
  String? read(String key);

  /// Stores [value] at [key].
  void write(String key, String value);
}

/// In-memory [GuestStore] for widget tests and non-web runs.
class MemoryGuestStore implements GuestStore {
  final Map<String, String> _values = {};

  @override
  String? read(String key) => _values[key];

  @override
  void write(String key, String value) => _values[key] = value;
}

/// localStorage key for the guest token.
const golfClientIdKey = 'refuge.golf.clientId';

/// localStorage key for the made-up display name.
const golfDisplayNameKey = 'refuge.golf.displayName';

/// A guest identity that lives in the browser, not in an account.
class GolfGuest {
  /// Creates a guest.
  const GolfGuest({required this.clientId, required this.displayName});

  /// Stable token sent as `clientId`.
  final String clientId;

  /// Made-up name sent as `displayName`.
  final String displayName;
}

/// Loads the guest from [store], creating one the first time.
GolfGuest loadGolfGuest(GuestStore store) {
  var clientId = store.read(golfClientIdKey);
  if (clientId == null || clientId.isEmpty) {
    clientId = _newClientId();
    store.write(golfClientIdKey, clientId);
  }
  var displayName = store.read(golfDisplayNameKey);
  if (displayName == null || displayName.trim().isEmpty) {
    displayName = _guestName(clientId);
    store.write(golfDisplayNameKey, displayName);
  }
  return GolfGuest(clientId: clientId, displayName: displayName);
}

String _newClientId() {
  final random = Random.secure();
  final bytes = List<int>.generate(8, (_) => random.nextInt(256));
  return 'golf-${bytes.map((byte) => byte.toRadixString(16).padLeft(2, '0')).join()}';
}

String _guestName(String clientId) {
  const names = [
    'Guest Birch',
    'Guest Cedar',
    'Guest Maple',
    'Guest Brook',
    'Guest Pines',
    'Guest Lark',
  ];
  final hash = clientId.codeUnits.fold<int>(0, (sum, unit) => sum + unit);
  return names[hash % names.length];
}
