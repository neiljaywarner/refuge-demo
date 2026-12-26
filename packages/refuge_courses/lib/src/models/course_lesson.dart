import 'package:flutter/foundation.dart';
import 'package:refuge_courses/src/json.dart';
import 'package:refuge_courses/src/models/lesson_quiz_question.dart';
import 'package:refuge_courses/src/models/lesson_resource.dart';

/// One lesson inside a [CourseSection].
@immutable
class CourseLesson {
  /// Creates a lesson. [resources] and [quiz] are stored as unmodifiable copies.
  factory CourseLesson({
    required String id,
    required String sectionId,
    required String title,
    required int order,
    String summary = '',
    String markdownContent = '',
    String? videoPlaybackId,
    int? videoDuration,
    List<LessonResource> resources = const [],
    String? reflectionPrompt,
    List<LessonQuizQuestion> quiz = const [],
  }) => CourseLesson._(
    id: id,
    sectionId: sectionId,
    title: title,
    order: order,
    summary: summary,
    markdownContent: markdownContent,
    videoPlaybackId: videoPlaybackId,
    videoDuration: videoDuration,
    resources: List.unmodifiable(resources),
    reflectionPrompt: reflectionPrompt,
    quiz: List.unmodifiable(quiz),
  );

  const CourseLesson._({
    required this.id,
    required this.sectionId,
    required this.title,
    required this.order,
    required this.summary,
    required this.markdownContent,
    required this.videoPlaybackId,
    required this.videoDuration,
    required this.resources,
    required this.reflectionPrompt,
    required this.quiz,
  });

  /// Parses a lesson from JSON.
  factory CourseLesson.fromJson(Object? json) {
    final map = jsonMap(json);
    return CourseLesson(
      id: jsonString(map, 'id'),
      sectionId: jsonString(map, 'sectionId'),
      title: jsonString(map, 'title'),
      order: jsonInt(map, 'order'),
      summary: jsonOptionalString(map, 'summary') ?? '',
      markdownContent:
          jsonOptionalString(map, 'markdownContent') ?? jsonOptionalString(map, 'body') ?? '',
      videoPlaybackId: jsonOptionalString(map, 'videoPlaybackId'),
      videoDuration: jsonOptionalInt(map, 'videoDuration'),
      resources: [for (final item in jsonList(map, 'resources')) LessonResource.fromJson(item)],
      reflectionPrompt: jsonOptionalString(map, 'reflectionPrompt'),
      quiz: [for (final item in jsonList(map, 'quiz')) LessonQuizQuestion.fromJson(item)],
    );
  }

  /// Stable lesson id.
  final String id;

  /// Parent section id.
  final String sectionId;

  /// Lesson title.
  final String title;

  /// Display order within the section.
  final int order;

  /// Short summary shown above the body.
  final String summary;

  /// Lesson body. Plain text or simple Markdown.
  final String markdownContent;

  /// Optional public playback id for `refuge_course_video`.
  final String? videoPlaybackId;

  /// Optional runtime in seconds.
  final int? videoDuration;

  /// Downloadable or linkable materials.
  final List<LessonResource> resources;

  /// Optional private reflection prompt.
  final String? reflectionPrompt;

  /// Optional knowledge-check questions.
  final List<LessonQuizQuestion> quiz;

  /// JSON map for storage or import.
  Map<String, Object?> toJson() => {
    'id': id,
    'sectionId': sectionId,
    'title': title,
    'order': order,
    'summary': summary,
    'markdownContent': markdownContent,
    'videoPlaybackId': videoPlaybackId,
    'videoDuration': videoDuration,
    'resources': [for (final resource in resources) resource.toJson()],
    'reflectionPrompt': reflectionPrompt,
    'quiz': [for (final question in quiz) question.toJson()],
  };

  @override
  bool operator ==(Object other) =>
      identical(this, other) ||
      other is CourseLesson &&
          id == other.id &&
          sectionId == other.sectionId &&
          title == other.title &&
          order == other.order &&
          summary == other.summary &&
          markdownContent == other.markdownContent &&
          videoPlaybackId == other.videoPlaybackId &&
          videoDuration == other.videoDuration &&
          reflectionPrompt == other.reflectionPrompt &&
          listEquals(resources, other.resources) &&
          listEquals(quiz, other.quiz);

  @override
  int get hashCode => Object.hash(
    id,
    sectionId,
    title,
    order,
    summary,
    markdownContent,
    videoPlaybackId,
    videoDuration,
    reflectionPrompt,
    Object.hashAll(resources),
    Object.hashAll(quiz),
  );
}
