// Keep the Flutter SDK import for compatibility with older Flutter releases.
// ignore: deprecated_member_use
import 'package:flutter/material.dart';
import 'package:refuge_course_video/refuge_course_video.dart';
import 'package:refuge_courses/src/models/course_lesson.dart';
import 'package:refuge_courses/src/models/lesson_reflection.dart';
import 'package:refuge_courses/src/models/lesson_resource.dart';
import 'package:refuge_courses/src/repository/course_repository.dart';

/// Default tenant video settings for the lesson reader. Autoplay stays off.
CourseVideoTenantConfig defaultCourseVideoConfig() =>
    CourseVideoTenantConfig(tenantSlug: 'demo', enabled: true);

/// Lesson reader with optional video, resources, quiz, reflection, and completion.
class CourseLessonView extends StatefulWidget {
  /// Creates a reader for [lesson].
  const CourseLessonView({
    required this.lesson,
    required this.repository,
    this.hasNextLesson = false,
    this.videoConfig,
    this.surfaceBuilder,
    this.onCompleted,
    this.onOpenResource,
    super.key,
  });

  /// Lesson to render.
  final CourseLesson lesson;

  /// Progress and reflection store.
  final CourseRepository repository;

  /// Whether a later lesson exists in the outline.
  final bool hasNextLesson;

  /// Optional video tenant settings. Defaults to enabled generic demo settings.
  final CourseVideoTenantConfig? videoConfig;

  /// Optional playback surface for tests and offline wrappers.
  final CourseVideoSurfaceBuilder? surfaceBuilder;

  /// Called after the lesson is marked complete. [advance] is true for next.
  final void Function({required bool advance})? onCompleted;

  /// Optional resource opener. Defaults to showing the URL in a snack bar.
  final ValueChanged<LessonResource>? onOpenResource;

  /// Mark-complete button semantics identifier.
  static const markCompleteSemanticsId = 'mark_complete_button';

  /// Reflection field semantics identifier.
  static const reflectionSemanticsId = 'lesson_reflection_input';

  /// Reflection save button semantics identifier.
  static const reflectionSaveSemanticsId = 'lesson_reflection_save';

  /// Quiz option semantics identifier.
  static String quizOptionSemanticsId(String questionId, int index) =>
      'quiz_option_${questionId}_$index';

  /// Resource row semantics identifier.
  static String resourceSemanticsId(String title) => 'lesson_resource_$title';

  @override
  State<CourseLessonView> createState() => _CourseLessonViewState();
}

class _CourseLessonViewState extends State<CourseLessonView> {
  final _reflectionController = TextEditingController();
  final _quizAnswers = <String, int>{};
  var _completed = false;
  var _savingReflection = false;
  var _reflectionSaved = false;
  var _marking = false;

  @override
  void initState() {
    super.initState();
    _load();
  }

  @override
  void didUpdateWidget(CourseLessonView oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (oldWidget.lesson.id != widget.lesson.id || oldWidget.repository != widget.repository) {
      _quizAnswers.clear();
      _reflectionSaved = false;
      _load();
    }
  }

  @override
  void dispose() {
    _reflectionController.dispose();
    super.dispose();
  }

  Future<void> _load() async {
    final completed = await widget.repository.getCompletedLessonIds();
    final reflection = await widget.repository.getReflection(widget.lesson.id);
    if (!mounted) {
      return;
    }
    setState(() {
      _completed = completed.contains(widget.lesson.id);
      _reflectionController.text = reflection?.text ?? '';
    });
  }

  Future<void> _saveReflection() async {
    setState(() {
      _savingReflection = true;
      _reflectionSaved = false;
    });
    await widget.repository.saveReflection(
      LessonReflection(
        lessonId: widget.lesson.id,
        text: _reflectionController.text.trim(),
        updatedAt: DateTime.now().toUtc(),
      ),
    );
    if (!mounted) {
      return;
    }
    setState(() {
      _savingReflection = false;
      _reflectionSaved = true;
    });
  }

  Future<void> _markComplete({required bool advance}) async {
    setState(() => _marking = true);
    await widget.repository.setLessonCompleted(widget.lesson.id, completed: true);
    if (!mounted) {
      return;
    }
    setState(() {
      _completed = true;
      _marking = false;
    });
    widget.onCompleted?.call(advance: advance);
  }

  void _openResource(LessonResource resource) {
    final opener = widget.onOpenResource;
    if (opener != null) {
      opener(resource);
      return;
    }
    ScaffoldMessenger.maybeOf(context)?.showSnackBar(SnackBar(content: Text(resource.url)));
  }

  @override
  Widget build(BuildContext context) {
    final lesson = widget.lesson;
    final theme = Theme.of(context);
    final videoId = lesson.videoPlaybackId;

    return ListView(
      padding: const .all(16),
      children: [
        Text(lesson.title, style: theme.textTheme.headlineSmall, softWrap: true),
        if (lesson.summary.isNotEmpty) ...[
          const SizedBox(height: 8),
          Text(lesson.summary, style: theme.textTheme.bodyLarge, softWrap: true),
        ],
        if (videoId != null) ...[
          const SizedBox(height: 16),
          CourseVideoPlayer(
            config: widget.videoConfig ?? defaultCourseVideoConfig(),
            source: CourseVideoSource(playbackId: videoId, durationSeconds: lesson.videoDuration),
            lessonTitle: lesson.title,
            surfaceBuilder: widget.surfaceBuilder,
          ),
        ],
        if (lesson.markdownContent.isNotEmpty) ...[
          const SizedBox(height: 16),
          _LessonBody(content: lesson.markdownContent),
        ],
        if (lesson.resources.isNotEmpty) ...[
          const SizedBox(height: 16),
          Text('Resources', style: theme.textTheme.titleMedium),
          const SizedBox(height: 8),
          for (final resource in lesson.resources)
            Semantics(
              identifier: CourseLessonView.resourceSemanticsId(resource.title),
              button: true,
              label: resource.title,
              child: ListTile(
                contentPadding: .zero,
                leading: Icon(_resourceIcon(resource.kind)),
                title: Text(resource.title),
                subtitle: Text(resource.url, softWrap: true),
                onTap: () => _openResource(resource),
              ),
            ),
        ],
        if (lesson.quiz.isNotEmpty) ...[
          const SizedBox(height: 16),
          Text('Knowledge check', style: theme.textTheme.titleMedium),
          for (final question in lesson.quiz) ...[
            const SizedBox(height: 8),
            Text(question.prompt, style: theme.textTheme.bodyLarge, softWrap: true),
            for (var index = 0; index < question.options.length; index++)
              Semantics(
                identifier: CourseLessonView.quizOptionSemanticsId(question.id, index),
                button: true,
                label: question.options[index],
                child: ListTile(
                  contentPadding: .zero,
                  leading: Icon(
                    _quizAnswers[question.id] == index
                        ? Icons.radio_button_checked
                        : Icons.radio_button_off,
                  ),
                  title: Text(question.options[index], softWrap: true),
                  onTap: _quizAnswers.containsKey(question.id)
                      ? null
                      : () => setState(() => _quizAnswers[question.id] = index),
                ),
              ),
            if (_quizAnswers[question.id] != null)
              Text(
                _quizAnswers[question.id] == question.correctIndex
                    ? 'Correct.'
                    : 'Not quite. The answer is ${question.options[question.correctIndex]}.',
                style: theme.textTheme.bodyMedium,
              ),
          ],
        ],
        if (lesson.reflectionPrompt != null) ...[
          const SizedBox(height: 16),
          Text('Reflection', style: theme.textTheme.titleMedium),
          const SizedBox(height: 8),
          Text(lesson.reflectionPrompt!, style: theme.textTheme.bodyMedium, softWrap: true),
          const SizedBox(height: 8),
          Semantics(
            identifier: CourseLessonView.reflectionSemanticsId,
            textField: true,
            label: 'Private lesson notes',
            child: TextField(
              controller: _reflectionController,
              minLines: 3,
              maxLines: 6,
              decoration: const InputDecoration(
                border: OutlineInputBorder(),
                hintText: 'Write a private note',
              ),
            ),
          ),
          const SizedBox(height: 8),
          Align(
            alignment: .centerLeft,
            child: Semantics(
              identifier: CourseLessonView.reflectionSaveSemanticsId,
              button: true,
              label: 'Save reflection',
              child: OutlinedButton(
                onPressed: _savingReflection ? null : _saveReflection,
                child: Text(_savingReflection ? 'Saving…' : 'Save reflection'),
              ),
            ),
          ),
          if (_reflectionSaved) Text('Reflection saved.', style: theme.textTheme.bodySmall),
        ],
        const SizedBox(height: 24),
        Semantics(
          identifier: CourseLessonView.markCompleteSemanticsId,
          button: true,
          label: widget.hasNextLesson ? 'Mark complete and next lesson' : 'Mark complete',
          child: FilledButton(
            onPressed: _marking || _completed
                ? null
                : () => _markComplete(advance: widget.hasNextLesson),
            child: Text(
              _completed
                  ? 'Completed'
                  : widget.hasNextLesson
                  ? 'Mark complete & next lesson'
                  : 'Mark complete',
            ),
          ),
        ),
      ],
    );
  }
}

class _LessonBody extends StatelessWidget {
  const _LessonBody({required this.content});

  final String content;

  @override
  Widget build(BuildContext context) {
    final blocks = content.split(RegExp(r'\n\s*\n'));
    return Column(
      crossAxisAlignment: .stretch,
      children: [
        for (final block in blocks) ...[
          _LessonBlock(block: block.trim()),
          const SizedBox(height: 8),
        ],
      ],
    );
  }
}

class _LessonBlock extends StatelessWidget {
  const _LessonBlock({required this.block});

  final String block;

  @override
  Widget build(BuildContext context) {
    final lines = block.split('\n');
    final bullets = lines.where((line) => line.trimLeft().startsWith('- ')).toList();
    if (bullets.length == lines.length && bullets.isNotEmpty) {
      return Column(
        crossAxisAlignment: .stretch,
        children: [
          for (final line in bullets)
            Padding(
              padding: const .only(bottom: 4),
              child: Text('• ${line.trimLeft().substring(2)}', softWrap: true),
            ),
        ],
      );
    }
    return Text(block, style: Theme.of(context).textTheme.bodyMedium, softWrap: true);
  }
}

IconData _resourceIcon(LessonResourceKind kind) => switch (kind) {
  .pdf => Icons.picture_as_pdf_outlined,
  .document => Icons.description_outlined,
  .image => Icons.image_outlined,
  .link => Icons.link,
};
