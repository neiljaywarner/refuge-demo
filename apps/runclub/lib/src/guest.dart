import 'dart:math';

/// Browser storage for the made-up run club guest.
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
const runClubClientIdKey = 'refuge.runclub.clientId';

/// localStorage key for the made-up display name.
const runClubDisplayNameKey = 'refuge.runclub.displayName';

/// A guest identity that lives in the browser, not in an account.
class RunClubGuest {
  /// Creates a guest.
  const RunClubGuest({required this.clientId, required this.displayName});

  /// Stable token sent as `clientId`.
  final String clientId;

  /// Made-up name sent as `displayName`.
  final String displayName;
}

/// Loads the guest from [store], creating one the first time.
RunClubGuest loadRunClubGuest(GuestStore store) {
  var clientId = store.read(runClubClientIdKey);
  if (clientId == null || clientId.isEmpty) {
    clientId = _newClientId();
    store.write(runClubClientIdKey, clientId);
  }
  var displayName = store.read(runClubDisplayNameKey);
  if (displayName == null || displayName.trim().isEmpty) {
    displayName = _guestName(clientId);
    store.write(runClubDisplayNameKey, displayName);
  }
  return RunClubGuest(clientId: clientId, displayName: displayName);
}

String _newClientId() {
  final random = Random.secure();
  final bytes = List<int>.generate(8, (_) => random.nextInt(256));
  return 'run-${bytes.map((byte) => byte.toRadixString(16).padLeft(2, '0')).join()}';
}

String _guestName(String clientId) {
  const names = [
    'Guest Willow',
    'Guest Aspen',
    'Guest Rowan',
    'Guest Fern',
    'Guest Brook',
    'Guest Lark',
  ];
  final hash = clientId.codeUnits.fold<int>(0, (sum, unit) => sum + unit);
  return names[hash % names.length];
}
