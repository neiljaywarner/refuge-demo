import 'package:flutter/foundation.dart';
import 'package:refuge_courses/src/json.dart';

/// Kind of downloadable or linkable lesson material.
enum LessonResourceKind {
  /// Portable document.
  pdf,

  /// Generic document.
  document,

  /// Image file.
  image,

  /// External or in-app link.
  link,
}

/// Parses a resource kind. Unknown values become [LessonResourceKind.link].
LessonResourceKind lessonResourceKindFromName(String? name) => switch (name) {
  'pdf' => .pdf,
  'document' => .document,
  'image' => .image,
  _ => .link,
};

/// One lesson handout or link.
@immutable
class LessonResource {
  /// Creates a lesson resource.
  const LessonResource({required this.title, required this.url, this.kind = .link});

  /// Parses a resource from JSON.
  factory LessonResource.fromJson(Object? json) {
    final map = jsonMap(json);
    return LessonResource(
      title: jsonString(map, 'title'),
      url: jsonString(map, 'url'),
      kind: lessonResourceKindFromName(jsonOptionalString(map, 'kind')),
    );
  }

  /// Display title.
  final String title;

  /// HTTPS or app URL. Callers decide how to open it.
  final String url;

  /// Material kind.
  final LessonResourceKind kind;

  /// JSON map for storage or import.
  Map<String, Object?> toJson() => {'title': title, 'url': url, 'kind': kind.name};

  @override
  bool operator ==(Object other) =>
      identical(this, other) ||
      other is LessonResource && title == other.title && url == other.url && kind == other.kind;

  @override
  int get hashCode => Object.hash(title, url, kind);
}
