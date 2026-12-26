import 'dart:async';

// Keep the Flutter SDK import for compatibility with older Flutter releases.
// ignore: deprecated_member_use
import 'package:flutter/foundation.dart';
import 'package:refuge_courses/src/models/course.dart';
import 'package:refuge_courses/src/models/lesson_progress.dart';
import 'package:refuge_courses/src/models/lesson_reflection.dart';
import 'package:refuge_courses/src/repository/course_repository.dart';

/// Offline [CourseRepository] for demos, tests, and first-run wrappers.
class InMemoryCourseRepository extends ChangeNotifier implements CourseRepository {
  /// Creates a repository seeded with [courses].
  InMemoryCourseRepository({List<Course> courses = const []})
    : _courses = {for (final course in courses) course.id: course};

  final Map<String, Course> _courses;
  final Map<String, LessonProgress> _progress = {};
  final Map<String, LessonReflection> _reflections = {};
  final StreamController<void> _changes = StreamController<void>.broadcast();

  /// Replaces the in-memory catalog. Progress and reflections stay put.
  void replaceCourses(Iterable<Course> courses) {
    _courses
      ..clear()
      ..addEntries(courses.map((course) => MapEntry(course.id, course)));
    _emit();
  }

  @override
  Future<List<Course>> getCourses() async => List.unmodifiable(_courses.values);

  @override
  Future<Course?> getCourse(String courseId) async => _courses[courseId];

  @override
  Future<Set<String>> getCompletedLessonIds({String? courseId}) async =>
      _completedIds(courseId: courseId);

  @override
  Future<List<LessonProgress>> getProgress({String? courseId}) async {
    final ids = _lessonIds(courseId);
    return [
      for (final entry in _progress.entries)
        if (ids == null || ids.contains(entry.key)) entry.value,
    ];
  }

  @override
  Stream<Set<String>> watchProgress({String? courseId}) {
    late final StreamController<Set<String>> controller;
    StreamSubscription<void>? changes;
    controller = StreamController<Set<String>>(
      onListen: () {
        changes = _changes.stream.listen((_) {
          if (!controller.isClosed) {
            controller.add(_completedIds(courseId: courseId));
          }
        });
        controller.add(_completedIds(courseId: courseId));
      },
      onCancel: () => changes?.cancel(),
    );
    return controller.stream;
  }

  @override
  Future<void> setLessonCompleted(String lessonId, {required bool completed}) async {
    _progress[lessonId] = LessonProgress(
      lessonId: lessonId,
      completed: completed,
      completedAt: completed ? DateTime.now().toUtc() : null,
    );
    _emit();
  }

  @override
  Future<LessonReflection?> getReflection(String lessonId) async => _reflections[lessonId];

  @override
  Future<void> saveReflection(LessonReflection reflection) async {
    _reflections[reflection.lessonId] = reflection;
    _emit();
  }

  /// Releases the progress stream.
  @override
  void dispose() {
    unawaited(_changes.close());
    super.dispose();
  }

  Set<String>? _lessonIds(String? courseId) {
    if (courseId == null) {
      return null;
    }
    final course = _courses[courseId];
    if (course == null) {
      return <String>{};
    }
    return {for (final lesson in course.orderedLessons) lesson.id};
  }

  Set<String> _completedIds({String? courseId}) {
    final ids = _lessonIds(courseId);
    return {
      for (final entry in _progress.entries)
        if (entry.value.completed && (ids == null || ids.contains(entry.key))) entry.key,
    };
  }

  void _emit() {
    notifyListeners();
    if (!_changes.isClosed) {
      _changes.add(null);
    }
  }
}
