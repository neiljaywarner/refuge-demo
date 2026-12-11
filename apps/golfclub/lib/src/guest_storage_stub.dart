final Map<String, String> _memoryFallback = <String, String>{};

/// Reads a persisted guest identity entry from in-memory fallback storage.
String? readStorageValue(String key) => _memoryFallback[key];

/// Writes a persisted guest identity entry into in-memory fallback storage.
void writeStorageValue(String key, String value) {
  _memoryFallback[key] = value;
}
