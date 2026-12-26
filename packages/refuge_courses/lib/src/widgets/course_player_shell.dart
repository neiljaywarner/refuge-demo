import 'dart:async';

// Keep the Flutter SDK import for compatibility with older Flutter releases.
// ignore: deprecated_member_use
import 'package:flutter/material.dart';
import 'package:refuge_course_video/refuge_course_video.dart';
import 'package:refuge_courses/src/models/course.dart';
import 'package:refuge_courses/src/models/course_lesson.dart';
import 'package:refuge_courses/src/repository/course_repository.dart';
import 'package:refuge_courses/src/widgets/course_lesson_view.dart';

/// Responsive course outline plus lesson reader.
class CoursePlayerShell extends StatefulWidget {
  /// Creates a player for [course].
  const CoursePlayerShell({
    required this.course,
    required this.repository,
    this.initialLessonId,
    this.videoConfig,
    this.surfaceBuilder,
    this.onClose,
    super.key,
  });

  /// Course to play.
  final Course course;

  /// Progress and reflection store.
  final CourseRepository repository;

  /// Optional lesson to open first.
  final String? initialLessonId;

  /// Optional video tenant settings.
  final CourseVideoTenantConfig? videoConfig;

  /// Optional playback surface for tests.
  final CourseVideoSurfaceBuilder? surfaceBuilder;

  /// Optional back action to the catalog.
  final VoidCallback? onClose;

  /// Wide-layout breakpoint in logical pixels.
  static const wideBreakpoint = 840.0;

  /// Outline progress bar semantics identifier.
  static const progressSemanticsId = 'course_outline_progress';

  /// Outline drawer button semantics identifier.
  static const outlineButtonSemanticsId = 'course_outline_button';

  /// Progress retry button semantics identifier.
  static const progressRetrySemanticsId = 'course_outline_progress_retry';

  /// Lesson row semantics identifier.
  static String lessonSemanticsId(String lessonId) => 'lesson_row_$lessonId';

  @override
  State<CoursePlayerShell> createState() => _CoursePlayerShellState();
}

class _CoursePlayerShellState extends State<CoursePlayerShell> {
  final _scaffoldKey = GlobalKey<ScaffoldState>();
  late String _lessonId;
  Set<String> _completed = {};
  Object? _progressError;
  StreamSubscription<Set<String>>? _progressSub;
  var _progressGeneration = 0;

  List<CourseLesson> get _lessons => widget.course.orderedLessons;

  CourseLesson get _lesson =>
      _lessons.firstWhere((lesson) => lesson.id == _lessonId, orElse: () => _lessons.first);

  @override
  void initState() {
    super.initState();
    _lessonId = _initialLessonId();
    _subscribeProgress();
  }

  @override
  void didUpdateWidget(CoursePlayerShell oldWidget) {
    super.didUpdateWidget(oldWidget);
    final repositoryChanged = oldWidget.repository != widget.repository;
    final courseChanged = oldWidget.course.id != widget.course.id;
    if (courseChanged) {
      _lessonId = _initialLessonId();
      _completed = {};
      _progressError = null;
    }
    if (repositoryChanged || courseChanged) {
      _subscribeProgress();
    }
  }

  @override
  void dispose() {
    _progressGeneration++;
    unawaited(_progressSub?.cancel());
    super.dispose();
  }

  String _initialLessonId() {
    final requested = widget.initialLessonId;
    if (requested != null && _lessons.any((lesson) => lesson.id == requested)) {
      return requested;
    }
    return _lessons.isEmpty ? '' : _lessons.first.id;
  }

  void _subscribeProgress() {
    final generation = ++_progressGeneration;
    final repository = widget.repository;
    final courseId = widget.course.id;
    unawaited(_progressSub?.cancel());
    _progressSub = repository
        .watchProgress(courseId: courseId)
        .listen(
          (completed) {
            if (!_ownsProgress(generation, repository, courseId)) {
              return;
            }
            setState(() {
              _completed = completed;
              _progressError = null;
            });
          },
          onError: (Object error) {
            if (!_ownsProgress(generation, repository, courseId)) {
              return;
            }
            setState(() => _progressError = error);
          },
        );
  }

  bool _ownsProgress(int generation, CourseRepository repository, String courseId) =>
      mounted &&
      generation == _progressGeneration &&
      identical(repository, widget.repository) &&
      courseId == widget.course.id;

  void _selectLesson(String lessonId) {
    setState(() => _lessonId = lessonId);
    _scaffoldKey.currentState?.closeDrawer();
  }

  void _onCompleted({required bool advance}) {
    if (!advance) {
      return;
    }
    final index = _lessons.indexWhere((lesson) => lesson.id == _lessonId);
    if (index >= 0 && index + 1 < _lessons.length) {
      setState(() => _lessonId = _lessons[index + 1].id);
    }
  }

  @override
  Widget build(BuildContext context) {
    if (_lessons.isEmpty) {
      return Scaffold(
        key: _scaffoldKey,
        appBar: AppBar(
          title: Text(widget.course.title),
          leading: widget.onClose == null
              ? null
              : IconButton(
                  tooltip: 'Back to catalog',
                  onPressed: widget.onClose,
                  icon: const Icon(Icons.arrow_back),
                ),
        ),
        body: const Center(child: Text('This course has no lessons yet.')),
      );
    }

    return LayoutBuilder(
      builder: (context, constraints) {
        final wide = constraints.maxWidth >= CoursePlayerShell.wideBreakpoint;
        final outline = _CourseOutline(
          course: widget.course,
          selectedLessonId: _lessonId,
          completed: _completed,
          progressError: _progressError,
          onRetryProgress: _subscribeProgress,
          onSelect: _selectLesson,
        );
        final reader = CourseLessonView(
          key: ValueKey(_lesson.id),
          lesson: _lesson,
          repository: widget.repository,
          hasNextLesson: _lessons.last.id != _lesson.id,
          videoConfig: widget.videoConfig,
          surfaceBuilder: widget.surfaceBuilder,
          onCompleted: _onCompleted,
        );

        return Scaffold(
          key: _scaffoldKey,
          appBar: AppBar(
            title: Text(widget.course.title),
            leading: widget.onClose == null
                ? null
                : IconButton(
                    tooltip: 'Back to catalog',
                    onPressed: widget.onClose,
                    icon: const Icon(Icons.arrow_back),
                  ),
            actions: [
              if (!wide)
                Semantics(
                  identifier: CoursePlayerShell.outlineButtonSemanticsId,
                  button: true,
                  label: 'Open course outline',
                  child: Builder(
                    builder: (context) => IconButton(
                      tooltip: 'Course outline',
                      onPressed: () => Scaffold.of(context).openDrawer(),
                      icon: const Icon(Icons.menu),
                    ),
                  ),
                ),
            ],
          ),
          drawer: wide ? null : Drawer(child: SafeArea(child: outline)),
          body: Row(
            crossAxisAlignment: .stretch,
            children: [
              if (wide)
                SizedBox(key: const ValueKey('course_outline_pane'), width: 280, child: outline),
              if (wide) const VerticalDivider(key: ValueKey('course_outline_divider'), width: 1),
              Expanded(key: const ValueKey('course_lesson_pane'), child: reader),
            ],
          ),
        );
      },
    );
  }
}

class _CourseOutline extends StatelessWidget {
  const _CourseOutline({
    required this.course,
    required this.selectedLessonId,
    required this.completed,
    required this.progressError,
    required this.onRetryProgress,
    required this.onSelect,
  });

  final Course course;
  final String selectedLessonId;
  final Set<String> completed;
  final Object? progressError;
  final VoidCallback onRetryProgress;
  final ValueChanged<String> onSelect;

  @override
  Widget build(BuildContext context) {
    final total = course.totalLessons;
    final done = completed.length;
    final progress = total == 0 ? 0.0 : done / total;
    final theme = Theme.of(context);

    return ListView(
      padding: const .all(12),
      children: [
        Text('Course outline', style: theme.textTheme.titleMedium),
        const SizedBox(height: 8),
        Semantics(
          identifier: CoursePlayerShell.progressSemanticsId,
          label: '$done of $total lessons complete',
          child: LinearProgressIndicator(value: progress),
        ),
        const SizedBox(height: 4),
        Text('$done of $total lessons complete', style: theme.textTheme.bodySmall),
        if (progressError != null) ...[
          const SizedBox(height: 8),
          Text('Could not load progress.', style: theme.textTheme.bodyMedium),
          Align(
            alignment: .centerLeft,
            child: Semantics(
              identifier: CoursePlayerShell.progressRetrySemanticsId,
              button: true,
              label: 'Retry progress',
              child: TextButton(onPressed: onRetryProgress, child: const Text('Retry')),
            ),
          ),
        ],
        const SizedBox(height: 12),
        for (final section in course.sections) ...[
          Padding(
            padding: const .symmetric(vertical: 8),
            child: Text(section.title, style: theme.textTheme.titleSmall),
          ),
          for (final lesson in section.lessons)
            Semantics(
              identifier: CoursePlayerShell.lessonSemanticsId(lesson.id),
              button: true,
              selected: lesson.id == selectedLessonId,
              label: completed.contains(lesson.id) ? '${lesson.title}, completed' : lesson.title,
              child: ListTile(
                selected: lesson.id == selectedLessonId,
                leading: Icon(
                  completed.contains(lesson.id) ? Icons.check_circle : Icons.radio_button_unchecked,
                ),
                title: Text(lesson.title, softWrap: true),
                onTap: () => onSelect(lesson.id),
              ),
            ),
        ],
      ],
    );
  }
}
