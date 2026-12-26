import 'package:flutter/foundation.dart';
import 'package:refuge_courses/src/json.dart';

/// Completion state for one lesson.
@immutable
class LessonProgress {
  /// Creates a progress record.
  const LessonProgress({required this.lessonId, this.completed = false, this.completedAt});

  /// Parses progress from JSON.
  factory LessonProgress.fromJson(Object? json) {
    final map = jsonMap(json);
    return LessonProgress(
      lessonId: jsonString(map, 'lessonId'),
      completed: jsonBool(map, 'completed'),
      completedAt: jsonOptionalDateTime(map, 'completedAt'),
    );
  }

  /// Lesson this record belongs to.
  final String lessonId;

  /// Whether the learner marked the lesson complete.
  final bool completed;

  /// When the lesson was marked complete, if known.
  final DateTime? completedAt;

  /// JSON map for storage or import.
  Map<String, Object?> toJson() => {
    'lessonId': lessonId,
    'completed': completed,
    'completedAt': completedAt?.toUtc().toIso8601String(),
  };

  @override
  bool operator ==(Object other) =>
      identical(this, other) ||
      other is LessonProgress &&
          lessonId == other.lessonId &&
          completed == other.completed &&
          completedAt == other.completedAt;

  @override
  int get hashCode => Object.hash(lessonId, completed, completedAt);
}
