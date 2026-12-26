import 'package:flutter/foundation.dart';
import 'package:refuge_courses/src/json.dart';
import 'package:refuge_courses/src/models/course_lesson.dart';

/// Ordered group of lessons inside a course.
@immutable
class CourseSection {
  /// Creates a section. Lessons are stored in [order], then title.
  factory CourseSection({
    required String id,
    required String title,
    required int order,
    List<CourseLesson> lessons = const [],
  }) {
    final sorted = [...lessons]
      ..sort((a, b) {
        final byOrder = a.order.compareTo(b.order);
        return byOrder != 0 ? byOrder : a.title.compareTo(b.title);
      });
    return CourseSection._(id: id, title: title, order: order, lessons: List.unmodifiable(sorted));
  }

  const CourseSection._({
    required this.id,
    required this.title,
    required this.order,
    required this.lessons,
  });

  /// Parses a section from JSON.
  factory CourseSection.fromJson(Object? json) {
    final map = jsonMap(json);
    return CourseSection(
      id: jsonString(map, 'id'),
      title: jsonString(map, 'title'),
      order: jsonInt(map, 'order'),
      lessons: [for (final item in jsonList(map, 'lessons')) CourseLesson.fromJson(item)],
    );
  }

  /// Stable section id.
  final String id;

  /// Section title.
  final String title;

  /// Display order within the course.
  final int order;

  /// Lessons in display order.
  final List<CourseLesson> lessons;

  /// JSON map for storage or import.
  Map<String, Object?> toJson() => {
    'id': id,
    'title': title,
    'order': order,
    'lessons': [for (final lesson in lessons) lesson.toJson()],
  };

  @override
  bool operator ==(Object other) =>
      identical(this, other) ||
      other is CourseSection &&
          id == other.id &&
          title == other.title &&
          order == other.order &&
          listEquals(lessons, other.lessons);

  @override
  int get hashCode => Object.hash(id, title, order, Object.hashAll(lessons));
}
