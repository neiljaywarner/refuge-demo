/// JSON helpers shared by course models. Unknown keys are ignored.
library;

/// Casts [value] to a JSON object map.
Map<String, Object?> jsonMap(Object? value) {
  if (value is Map<String, Object?>) {
    return value;
  }
  if (value is Map) {
    return value.map((key, item) => MapEntry(key.toString(), item));
  }
  throw const FormatException('Expected a JSON object');
}

/// Reads a required non-empty string.
String jsonString(Map<String, Object?> json, String key) {
  final value = json[key];
  if (value is String && value.isNotEmpty) {
    return value;
  }
  throw FormatException('Missing $key');
}

/// Reads an optional string. Empty values become `null`.
String? jsonOptionalString(Map<String, Object?> json, String key) {
  final value = json[key];
  if (value == null) {
    return null;
  }
  if (value is String) {
    return value.isEmpty ? null : value;
  }
  throw FormatException('Invalid $key');
}

/// Reads a required int.
int jsonInt(Map<String, Object?> json, String key) {
  final value = json[key];
  if (value is int) {
    return value;
  }
  if (value is num) {
    return value.toInt();
  }
  throw FormatException('Missing $key');
}

/// Reads an optional int.
int? jsonOptionalInt(Map<String, Object?> json, String key) {
  final value = json[key];
  if (value == null) {
    return null;
  }
  if (value is int) {
    return value;
  }
  if (value is num) {
    return value.toInt();
  }
  throw FormatException('Invalid $key');
}

/// Reads a bool, defaulting when the key is absent.
bool jsonBool(Map<String, Object?> json, String key, {bool fallback = false}) {
  final value = json[key];
  if (value == null) {
    return fallback;
  }
  if (value is bool) {
    return value;
  }
  throw FormatException('Invalid $key');
}

/// Reads a JSON list, defaulting to empty.
List<Object?> jsonList(Map<String, Object?> json, String key) {
  final value = json[key];
  if (value == null) {
    return const [];
  }
  if (value is List) {
    return value.cast<Object?>();
  }
  throw FormatException('Invalid $key');
}

/// Reads a required ISO-8601 timestamp.
DateTime jsonDateTime(Map<String, Object?> json, String key) {
  final raw = jsonString(json, key);
  final parsed = DateTime.tryParse(raw);
  if (parsed == null) {
    throw FormatException('Invalid $key');
  }
  return parsed.toUtc();
}

/// Reads an optional ISO-8601 timestamp.
DateTime? jsonOptionalDateTime(Map<String, Object?> json, String key) {
  final raw = jsonOptionalString(json, key);
  if (raw == null) {
    return null;
  }
  final parsed = DateTime.tryParse(raw);
  if (parsed == null) {
    throw FormatException('Invalid $key');
  }
  return parsed.toUtc();
}
