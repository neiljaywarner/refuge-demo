import 'dart:async';

// Keep the Flutter SDK import for compatibility with older Flutter releases.
// ignore: deprecated_member_use
import 'package:flutter/material.dart';
import 'package:refuge_courses/src/models/course.dart';
import 'package:refuge_courses/src/repository/course_repository.dart';

/// Catalog of courses with progress and a start or continue action.
class CourseCatalogView extends StatefulWidget {
  /// Creates a catalog backed by [repository].
  const CourseCatalogView({required this.repository, required this.onOpenCourse, super.key});

  /// Course and progress source.
  final CourseRepository repository;

  /// Called when the learner starts or continues a course.
  final ValueChanged<Course> onOpenCourse;

  /// Semantics prefix for a course card.
  static String cardSemanticsId(String courseId) => 'course_card_$courseId';

  /// Semantics prefix for a course action.
  static String actionSemanticsId(String courseId) => 'course_action_$courseId';

  /// Catalog progress bar semantics identifier.
  static const progressSemanticsId = 'course_catalog_progress';

  @override
  State<CourseCatalogView> createState() => _CourseCatalogViewState();
}

class _CourseCatalogViewState extends State<CourseCatalogView> {
  var _reloadGeneration = 0;
  var _listenGeneration = 0;
  var _loading = true;
  Object? _error;
  List<Course> _courses = const [];
  Map<String, Set<String>> _completed = const {};
  StreamSubscription<Set<String>>? _progressSub;

  @override
  void initState() {
    super.initState();
    _listen();
    _reload();
  }

  @override
  void didUpdateWidget(CourseCatalogView oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (oldWidget.repository != widget.repository) {
      _listen();
      setState(() {
        _loading = true;
        _error = null;
      });
      _reload();
    }
  }

  @override
  void dispose() {
    _unlisten();
    super.dispose();
  }

  void _listen() {
    final generation = ++_listenGeneration;
    final repository = widget.repository;
    unawaited(_progressSub?.cancel());
    _progressSub = repository.watchProgress().listen(
      (_) {
        if (!_ownsListen(generation, repository)) {
          return;
        }
        _reload();
      },
      onError: (Object error) {
        if (!_ownsListen(generation, repository)) {
          return;
        }
        setState(() {
          _loading = false;
          _error = error;
        });
      },
    );
  }

  void _unlisten() {
    _listenGeneration++;
    unawaited(_progressSub?.cancel());
    _progressSub = null;
  }

  bool _ownsListen(int generation, CourseRepository repository) =>
      mounted && generation == _listenGeneration && identical(repository, widget.repository);

  bool _ownsReload(int generation, CourseRepository repository) =>
      mounted && generation == _reloadGeneration && identical(repository, widget.repository);

  void _retry() {
    _listen();
    setState(() {
      _loading = true;
      _error = null;
    });
    unawaited(_reload());
  }

  Future<void> _reload() async {
    final generation = ++_reloadGeneration;
    final repository = widget.repository;
    try {
      final courses = await repository.getCourses();
      if (!_ownsReload(generation, repository)) {
        return;
      }
      final completed = <String, Set<String>>{};
      for (final course in courses) {
        completed[course.id] = await repository.getCompletedLessonIds(courseId: course.id);
        if (!_ownsReload(generation, repository)) {
          return;
        }
      }
      if (!_ownsReload(generation, repository)) {
        return;
      }
      setState(() {
        _courses = courses;
        _completed = completed;
        _loading = false;
        _error = null;
      });
    } catch (error) {
      if (!_ownsReload(generation, repository)) {
        return;
      }
      setState(() {
        _loading = false;
        _error = error;
      });
    }
  }

  @override
  Widget build(BuildContext context) {
    if (_loading) {
      return const Center(child: CircularProgressIndicator());
    }
    if (_error != null) {
      return Center(
        child: Column(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            Text('Could not load courses.', style: Theme.of(context).textTheme.bodyLarge),
            const SizedBox(height: 16),
            FilledButton(onPressed: _retry, child: const Text('Retry')),
          ],
        ),
      );
    }
    if (_courses.isEmpty) {
      return Center(
        child: SingleChildScrollView(
          padding: const .all(24),
          child: ConstrainedBox(
            constraints: const BoxConstraints(maxWidth: 420),
            child: Card(
              elevation: 0,
              shape: RoundedRectangleBorder(
                borderRadius: .circular(16),
                side: BorderSide(color: Theme.of(context).colorScheme.outlineVariant),
              ),
              child: const Padding(
                padding: .all(24),
                child: Column(
                  mainAxisSize: .min,
                  children: [
                    Icon(Icons.menu_book_outlined, size: 32),
                    SizedBox(height: 12),
                    Text('No courses yet.'),
                  ],
                ),
              ),
            ),
          ),
        ),
      );
    }
    return Align(
      alignment: .topCenter,
      child: ConstrainedBox(
        constraints: const BoxConstraints(maxWidth: 720),
        child: ListView.separated(
          padding: const .all(16),
          itemCount: _courses.length,
          separatorBuilder: (context, index) => const SizedBox(height: 12),
          itemBuilder: (context, index) {
            final course = _courses[index];
            return _CourseCard(
              course: course,
              completedCount: _completed[course.id]?.length ?? 0,
              onOpen: () => widget.onOpenCourse(course),
            );
          },
        ),
      ),
    );
  }
}

class _CourseCard extends StatelessWidget {
  const _CourseCard({required this.course, required this.completedCount, required this.onOpen});

  final Course course;
  final int completedCount;
  final VoidCallback onOpen;

  @override
  Widget build(BuildContext context) {
    final total = course.totalLessons;
    final progress = total == 0 ? 0.0 : completedCount / total;
    final action = completedCount == 0
        ? 'Start'
        : completedCount >= total
        ? 'Review'
        : 'Continue';
    final theme = Theme.of(context);

    return Semantics(
      identifier: CourseCatalogView.cardSemanticsId(course.id),
      container: true,
      explicitChildNodes: true,
      label: '${course.title}, $completedCount of $total lessons complete',
      child: Card(
        child: Padding(
          padding: const .all(16),
          child: Column(
            crossAxisAlignment: .stretch,
            children: [
              Text(course.title, style: theme.textTheme.titleMedium, softWrap: true),
              if (course.description.isNotEmpty) ...[
                const SizedBox(height: 8),
                Text(course.description, style: theme.textTheme.bodyMedium, softWrap: true),
              ],
              const SizedBox(height: 8),
              Wrap(
                alignment: .spaceBetween,
                crossAxisAlignment: .center,
                spacing: 8,
                runSpacing: 4,
                children: [
                  Text(
                    '${course.sections.length} sections · $total lessons',
                    style: theme.textTheme.bodySmall,
                  ),
                  Text(
                    '$completedCount of $total lessons complete',
                    style: theme.textTheme.bodySmall?.copyWith(fontWeight: FontWeight.w600),
                  ),
                ],
              ),
              const SizedBox(height: 8),
              Semantics(
                identifier: CourseCatalogView.progressSemanticsId,
                label: '$completedCount of $total lessons complete',
                child: LinearProgressIndicator(
                  value: progress,
                  minHeight: 8,
                  borderRadius: .circular(6),
                ),
              ),
              const SizedBox(height: 12),
              Align(
                alignment: .centerLeft,
                child: Semantics(
                  identifier: CourseCatalogView.actionSemanticsId(course.id),
                  button: true,
                  label: '$action ${course.title}',
                  child: FilledButton(onPressed: onOpen, child: Text(action)),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
