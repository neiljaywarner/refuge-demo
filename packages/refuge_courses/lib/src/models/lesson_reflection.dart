import 'package:flutter/foundation.dart';
import 'package:refuge_courses/src/json.dart';

/// Private learner notes for one lesson.
@immutable
class LessonReflection {
  /// Creates a reflection record.
  const LessonReflection({required this.lessonId, required this.text, required this.updatedAt});

  /// Parses a reflection from JSON.
  factory LessonReflection.fromJson(Object? json) {
    final map = jsonMap(json);
    return LessonReflection(
      lessonId: jsonString(map, 'lessonId'),
      text: jsonOptionalString(map, 'text') ?? '',
      updatedAt: jsonDateTime(map, 'updatedAt'),
    );
  }

  /// Lesson this reflection belongs to.
  final String lessonId;

  /// Learner-authored notes. Private to the learner by default.
  final String text;

  /// Last save time.
  final DateTime updatedAt;

  /// JSON map for storage or import.
  Map<String, Object?> toJson() => {
    'lessonId': lessonId,
    'text': text,
    'updatedAt': updatedAt.toUtc().toIso8601String(),
  };

  @override
  bool operator ==(Object other) =>
      identical(this, other) ||
      other is LessonReflection &&
          lessonId == other.lessonId &&
          text == other.text &&
          updatedAt == other.updatedAt;

  @override
  int get hashCode => Object.hash(lessonId, text, updatedAt);
}
