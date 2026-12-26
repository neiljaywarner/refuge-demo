import 'package:refuge_courses/src/models/course.dart';
import 'package:refuge_courses/src/models/lesson_progress.dart';
import 'package:refuge_courses/src/models/lesson_reflection.dart';

/// Storage-agnostic course, progress, and reflection access.
abstract class CourseRepository {
  /// Returns every course available to the current learner.
  Future<List<Course>> getCourses();

  /// Returns one course, or `null` when [courseId] is unknown.
  Future<Course?> getCourse(String courseId);

  /// Completed lesson ids, optionally limited to [courseId].
  Future<Set<String>> getCompletedLessonIds({String? courseId});

  /// Progress records, optionally limited to [courseId].
  Future<List<LessonProgress>> getProgress({String? courseId});

  /// Emits completed lesson ids whenever progress changes.
  Stream<Set<String>> watchProgress({String? courseId});

  /// Marks [lessonId] complete or incomplete.
  Future<void> setLessonCompleted(String lessonId, {required bool completed});

  /// Returns the learner's reflection for [lessonId], if any.
  Future<LessonReflection?> getReflection(String lessonId);

  /// Saves a private learner reflection.
  Future<void> saveReflection(LessonReflection reflection);
}
