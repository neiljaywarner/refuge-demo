import 'package:flutter/foundation.dart';
import 'package:refuge_courses/src/json.dart';

/// One multiple-choice knowledge check.
@immutable
class LessonQuizQuestion {
  /// Creates a quiz question. [correctIndex] must point at an option.
  factory LessonQuizQuestion({
    required String id,
    required String prompt,
    required List<String> options,
    required int correctIndex,
  }) {
    if (options.length < 2) {
      throw ArgumentError.value(options, 'options', 'need at least two options');
    }
    if (correctIndex < 0 || correctIndex >= options.length) {
      throw ArgumentError.value(correctIndex, 'correctIndex', 'out of range');
    }
    return LessonQuizQuestion._(
      id: id,
      prompt: prompt,
      options: List.unmodifiable(options),
      correctIndex: correctIndex,
    );
  }

  const LessonQuizQuestion._({
    required this.id,
    required this.prompt,
    required this.options,
    required this.correctIndex,
  });

  /// Parses a quiz question from JSON.
  factory LessonQuizQuestion.fromJson(Object? json) {
    final map = jsonMap(json);
    return LessonQuizQuestion(
      id: jsonString(map, 'id'),
      prompt: jsonString(map, 'prompt'),
      options: [for (final option in jsonList(map, 'options')) option.toString()],
      correctIndex: jsonInt(map, 'correctIndex'),
    );
  }

  /// Stable question id.
  final String id;

  /// Question prompt.
  final String prompt;

  /// Answer choices in display order.
  final List<String> options;

  /// Index of the correct option.
  final int correctIndex;

  /// JSON map for storage or import.
  Map<String, Object?> toJson() => {
    'id': id,
    'prompt': prompt,
    'options': options,
    'correctIndex': correctIndex,
  };

  @override
  bool operator ==(Object other) =>
      identical(this, other) ||
      other is LessonQuizQuestion &&
          id == other.id &&
          prompt == other.prompt &&
          correctIndex == other.correctIndex &&
          listEquals(options, other.options);

  @override
  int get hashCode => Object.hash(id, prompt, Object.hashAll(options), correctIndex);
}
