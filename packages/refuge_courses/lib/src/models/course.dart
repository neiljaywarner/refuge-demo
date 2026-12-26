import 'package:flutter/foundation.dart';
import 'package:refuge_courses/src/json.dart';
import 'package:refuge_courses/src/models/course_lesson.dart';
import 'package:refuge_courses/src/models/course_section.dart';

/// A tenant-neutral course with ordered sections and lessons.
@immutable
class Course {
  /// Creates a course. Sections are stored in [order], then title.
  factory Course({
    required String id,
    required String title,
    String description = '',
    String? coverImageUrl,
    List<CourseSection> sections = const [],
  }) {
    final sorted = [...sections]
      ..sort((a, b) {
        final byOrder = a.order.compareTo(b.order);
        return byOrder != 0 ? byOrder : a.title.compareTo(b.title);
      });
    return Course._(
      id: id,
      title: title,
      description: description,
      coverImageUrl: coverImageUrl,
      sections: List.unmodifiable(sorted),
    );
  }

  const Course._({
    required this.id,
    required this.title,
    required this.description,
    required this.coverImageUrl,
    required this.sections,
  });

  /// Parses a course from JSON.
  factory Course.fromJson(Object? json) {
    final map = jsonMap(json);
    return Course(
      id: jsonString(map, 'id'),
      title: jsonString(map, 'title'),
      description: jsonOptionalString(map, 'description') ?? '',
      coverImageUrl: jsonOptionalString(map, 'coverImageUrl'),
      sections: [for (final item in jsonList(map, 'sections')) CourseSection.fromJson(item)],
    );
  }

  /// Stable course id.
  final String id;

  /// Course title.
  final String title;

  /// Short catalog description.
  final String description;

  /// Optional cover image URL.
  final String? coverImageUrl;

  /// Sections in display order.
  final List<CourseSection> sections;

  /// Total lessons across every section.
  int get totalLessons => sections.fold(0, (sum, section) => sum + section.lessons.length);

  /// Lessons flattened in section then lesson order.
  List<CourseLesson> get orderedLessons => [for (final section in sections) ...section.lessons];

  /// JSON map for storage or import.
  Map<String, Object?> toJson() => {
    'id': id,
    'title': title,
    'description': description,
    'coverImageUrl': coverImageUrl,
    'sections': [for (final section in sections) section.toJson()],
  };

  @override
  bool operator ==(Object other) =>
      identical(this, other) ||
      other is Course &&
          id == other.id &&
          title == other.title &&
          description == other.description &&
          coverImageUrl == other.coverImageUrl &&
          listEquals(sections, other.sections);

  @override
  int get hashCode => Object.hash(id, title, description, coverImageUrl, Object.hashAll(sections));
}
