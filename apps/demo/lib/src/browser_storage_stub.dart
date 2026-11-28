final Map<String, String> _memoryFallback = <String, String>{};

/// Reads a persisted demo entry from in-memory fallback storage on non-web targets.
String? readStorageValue(String key) => _memoryFallback[key];

/// Writes a persisted demo entry to in-memory fallback storage on non-web targets.
void writeStorageValue(String key, String value) {
  _memoryFallback[key] = value;
}
