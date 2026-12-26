// Keep the Flutter SDK import for compatibility with older Flutter releases.
// ignore: deprecated_member_use
import 'package:flutter/material.dart';
import 'package:refuge_courses/refuge_courses.dart';

void main() => runApp(const CoursesExampleApp());

/// Minimal app that opens the generic sample catalog.
class CoursesExampleApp extends StatelessWidget {
  /// Creates the example app.
  const CoursesExampleApp({super.key});

  @override
  Widget build(BuildContext context) => MaterialApp(
    title: 'Courses example',
    home: CoursesExampleHome(repository: InMemoryCourseRepository(courses: genericSampleCourses)),
  );
}

/// Switches between the catalog and the course player.
class CoursesExampleHome extends StatefulWidget {
  /// Creates the home flow for [repository].
  const CoursesExampleHome({required this.repository, super.key});

  /// Offline course store used by the example.
  final InMemoryCourseRepository repository;

  @override
  State<CoursesExampleHome> createState() => _CoursesExampleHomeState();
}

class _CoursesExampleHomeState extends State<CoursesExampleHome> {
  Course? _open;

  @override
  Widget build(BuildContext context) {
    final course = _open;
    if (course == null) {
      return Scaffold(
        appBar: AppBar(title: const Text('Courses')),
        body: CourseCatalogView(
          repository: widget.repository,
          onOpenCourse: (selected) => setState(() => _open = selected),
        ),
      );
    }
    return CoursePlayerShell(
      course: course,
      repository: widget.repository,
      onClose: () => setState(() => _open = null),
    );
  }
}
