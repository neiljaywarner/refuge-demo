// Keep the Flutter SDK import for compatibility with older Flutter releases.
// ignore: deprecated_member_use
import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:refuge_course_video/refuge_course_video.dart';
import 'package:refuge_courses/refuge_courses.dart';

void main() {
  Course sampleCourse() => genericSampleCourses.first;

  InMemoryCourseRepository repo() => InMemoryCourseRepository(courses: genericSampleCourses);

  Widget fakeSurface(BuildContext context, CourseVideoSurfaceRequest request) => ColoredBox(
    key: const Key('course_video_test_surface'),
    color: const Color(0xFF000000),
    child: Text(request.playbackUri.toString()),
  );

  Future<void> setSurface(WidgetTester tester, Size size) async {
    tester.view.physicalSize = size;
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.resetPhysicalSize);
    addTearDown(tester.view.resetDevicePixelRatio);
  }

  group('models and JSON', () {
    test('course JSON round-trip is lossless', () {
      final course = sampleCourse();
      final restored = Course.fromJson(course.toJson());
      expect(restored, course);
      expect(restored.totalLessons, 3);
      expect(restored.orderedLessons.map((lesson) => lesson.id), [
        'cb-welcome',
        'cb-norms',
        'cb-gathering',
      ]);
    });

    test('lesson accepts body as an alias for markdownContent', () {
      final lesson = CourseLesson.fromJson({
        'id': 'l1',
        'sectionId': 's1',
        'title': 'Alias',
        'order': 1,
        'body': 'Imported body',
      });
      expect(lesson.markdownContent, 'Imported body');
    });

    test('lesson stores unmodifiable copies of resources and quiz', () {
      final resources = <LessonResource>[
        const LessonResource(title: 'Checklist', url: 'https://example.com/checklist', kind: .pdf),
      ];
      final quiz = <LessonQuizQuestion>[
        LessonQuizQuestion(id: 'q1', prompt: 'Ready?', options: ['No', 'Yes'], correctIndex: 1),
      ];
      final lesson = CourseLesson(
        id: 'l1',
        sectionId: 's1',
        title: 'Copy',
        order: 1,
        resources: resources,
        quiz: quiz,
      );
      resources.add(
        const LessonResource(title: 'Later', url: 'https://example.com/later', kind: .link),
      );
      quiz.clear();
      expect(lesson.resources, hasLength(1));
      expect(lesson.quiz, hasLength(1));
      expect(
        () => lesson.resources.add(
          const LessonResource(title: 'Nope', url: 'https://example.com/nope', kind: .link),
        ),
        throwsUnsupportedError,
      );
    });

    test('progress and reflection JSON round-trip', () {
      final progress = LessonProgress(
        lessonId: 'cb-welcome',
        completed: true,
        completedAt: DateTime.utc(2026, 12, 25, 12),
      );
      final reflection = LessonReflection(
        lessonId: 'cb-norms',
        text: 'Keep two norms.',
        updatedAt: DateTime.utc(2026, 12, 25, 13),
      );
      expect(LessonProgress.fromJson(progress.toJson()), progress);
      expect(LessonReflection.fromJson(reflection.toJson()), reflection);
    });

    test('public sample copy stays generic', () {
      final blob = genericSampleCourses
          .expand(
            (course) => [
              course.title,
              course.description,
              ...course.orderedLessons.map((lesson) => lesson.title),
            ],
          )
          .join(' ')
          .toLowerCase();
      for (final word in ['belong', 'bema', 'mux', 'acme']) {
        expect(blob.contains(word), isFalse, reason: word);
      }
    });
  });

  group('InMemoryCourseRepository', () {
    test('tracks completion and reflections', () async {
      final repository = repo();
      addTearDown(repository.dispose);

      expect(await repository.getCourses(), hasLength(2));
      expect(await repository.getCourse('missing'), isNull);
      expect(await repository.getCompletedLessonIds(courseId: 'community-building-101'), isEmpty);

      await repository.setLessonCompleted('cb-welcome', completed: true);
      expect(await repository.getCompletedLessonIds(courseId: 'community-building-101'), {
        'cb-welcome',
      });

      final reflection = LessonReflection(
        lessonId: 'cb-norms',
        text: 'Start on time.',
        updatedAt: DateTime.utc(2026, 12, 25, 14),
      );
      await repository.saveReflection(reflection);
      expect(await repository.getReflection('cb-norms'), reflection);

      await repository.setLessonCompleted('cb-welcome', completed: false);
      expect(await repository.getCompletedLessonIds(), isEmpty);
    });

    test('watchProgress emits after a completion change', () async {
      final repository = repo();
      addTearDown(repository.dispose);
      final events = <Set<String>>[];
      final sub = repository.watchProgress(courseId: 'community-building-101').listen(events.add);
      addTearDown(sub.cancel);
      await Future<void>.delayed(Duration.zero);
      await repository.setLessonCompleted('cb-welcome', completed: true);
      await Future<void>.delayed(Duration.zero);
      expect(events.last, {'cb-welcome'});
    });

    test('watchProgress hears a change made immediately after listen', () async {
      final repository = repo();
      addTearDown(repository.dispose);
      final events = <Set<String>>[];
      final sub = repository.watchProgress(courseId: 'community-building-101').listen(events.add);
      addTearDown(sub.cancel);
      await repository.setLessonCompleted('cb-welcome', completed: true);
      await Future<void>.delayed(Duration.zero);
      expect(events.last, {'cb-welcome'});
    });
  });

  group('widgets', () {
    testWidgets('catalog shows title, counts, progress, and start', (tester) async {
      final repository = repo();
      addTearDown(repository.dispose);
      Course? opened;
      await tester.pumpWidget(
        MaterialApp(
          home: Scaffold(
            body: CourseCatalogView(
              repository: repository,
              onOpenCourse: (course) => opened = course,
            ),
          ),
        ),
      );
      await tester.pumpAndSettle();

      expect(find.text('Community Building 101'), findsOneWidget);
      expect(find.text('Product Craft Basics'), findsOneWidget);
      expect(find.text('2 sections · 3 lessons'), findsOneWidget);
      expect(find.text('0 of 3 lessons complete'), findsOneWidget);
      expect(find.text('Start'), findsWidgets);
      expect(
        find.bySemanticsIdentifier(CourseCatalogView.cardSemanticsId('community-building-101')),
        findsOneWidget,
      );

      await tester.tap(find.text('Start').first);
      await tester.pump();
      expect(opened?.id, 'community-building-101');
    });

    testWidgets('catalog centers cards at maxWidth 720 and wraps empty state in a Card', (
      tester,
    ) async {
      await setSurface(tester, const Size(1280, 900));
      final repository = repo();
      addTearDown(repository.dispose);
      await tester.pumpWidget(
        MaterialApp(
          home: Scaffold(
            body: CourseCatalogView(repository: repository, onOpenCourse: (_) {}),
          ),
        ),
      );
      await tester.pumpAndSettle();

      final listWidth = tester.getSize(find.byType(ListView)).width;
      expect(listWidth, lessThanOrEqualTo(720));

      final emptyRepo = InMemoryCourseRepository(courses: const []);
      addTearDown(emptyRepo.dispose);
      await tester.pumpWidget(
        MaterialApp(
          home: Scaffold(
            body: CourseCatalogView(repository: emptyRepo, onOpenCourse: (_) {}),
          ),
        ),
      );
      await tester.pumpAndSettle();
      expect(find.text('No courses yet.'), findsOneWidget);
      expect(find.byType(Card), findsOneWidget);

      await setSurface(tester, const Size(320, 120));
      await tester.pumpAndSettle();
      expect(tester.takeException(), isNull);
    });

    testWidgets('player shell navigates lessons and updates the progress bar', (tester) async {
      await setSurface(tester, const Size(1200, 900));
      final repository = repo();
      addTearDown(repository.dispose);
      await tester.pumpWidget(
        MaterialApp(
          home: CoursePlayerShell(
            course: sampleCourse(),
            repository: repository,
            surfaceBuilder: fakeSurface,
          ),
        ),
      );
      await tester.pumpAndSettle();

      expect(find.text('Course outline'), findsOneWidget);
      expect(find.text('0 of 3 lessons complete'), findsOneWidget);
      expect(find.bySemanticsIdentifier(CoursePlayerShell.progressSemanticsId), findsOneWidget);
      expect(find.text('Welcome'), findsWidgets);

      await tester.tap(find.bySemanticsIdentifier(CoursePlayerShell.lessonSemanticsId('cb-norms')));
      await tester.pumpAndSettle();
      expect(find.text('Shared norms'), findsWidgets);

      await tester.tap(find.bySemanticsIdentifier(CourseLessonView.markCompleteSemanticsId));
      await tester.pumpAndSettle();
      expect(find.text('1 of 3 lessons complete'), findsOneWidget);
      expect(find.text('Host a first gathering'), findsWidgets);
    });

    testWidgets('player shell follows progress from a repository that is not Listenable', (
      tester,
    ) async {
      await setSurface(tester, const Size(1200, 900));
      final inner = repo();
      addTearDown(inner.dispose);
      final repository = StreamOnlyCourseRepository(inner);
      await tester.pumpWidget(
        MaterialApp(
          home: CoursePlayerShell(
            course: sampleCourse(),
            repository: repository,
            surfaceBuilder: fakeSurface,
          ),
        ),
      );
      await tester.pumpAndSettle();
      expect(find.text('0 of 3 lessons complete'), findsOneWidget);

      await tester.tap(find.bySemanticsIdentifier(CoursePlayerShell.lessonSemanticsId('cb-norms')));
      await tester.pumpAndSettle();
      await tester.tap(find.bySemanticsIdentifier(CourseLessonView.markCompleteSemanticsId));
      await tester.pumpAndSettle();
      expect(find.text('1 of 3 lessons complete'), findsOneWidget);
    });

    testWidgets('catalog follows progress from a repository that is not Listenable', (
      tester,
    ) async {
      final inner = repo();
      addTearDown(inner.dispose);
      final repository = StreamOnlyCourseRepository(inner);
      await tester.pumpWidget(
        MaterialApp(
          home: Scaffold(
            body: CourseCatalogView(repository: repository, onOpenCourse: (_) {}),
          ),
        ),
      );
      await tester.pumpAndSettle();
      expect(find.text('Start'), findsWidgets);

      await inner.setLessonCompleted('cb-welcome', completed: true);
      await tester.pumpAndSettle();
      expect(find.text('Continue'), findsOneWidget);
    });

    testWidgets('player shell retries a progress-read failure', (tester) async {
      await setSurface(tester, const Size(1200, 900));
      final inner = repo();
      addTearDown(inner.dispose);
      final repository = StreamOnlyCourseRepository(inner)..failProgress = StateError('progress');
      await tester.pumpWidget(
        MaterialApp(
          home: CoursePlayerShell(
            course: sampleCourse(),
            repository: repository,
            surfaceBuilder: fakeSurface,
          ),
        ),
      );
      await tester.pumpAndSettle();
      expect(find.text('Could not load progress.'), findsOneWidget);

      repository.failProgress = null;
      await tester.tap(find.bySemanticsIdentifier(CoursePlayerShell.progressRetrySemanticsId));
      await tester.pumpAndSettle();
      expect(find.text('Could not load progress.'), findsNothing);
      expect(find.text('0 of 3 lessons complete'), findsOneWidget);
    });

    testWidgets('player shell ignores progress from a previous course', (tester) async {
      await setSurface(tester, const Size(1200, 900));
      final inner = InMemoryCourseRepository(courses: genericSampleCourses);
      addTearDown(inner.dispose);
      final repository = ScriptedProgressRepository(inner);
      addTearDown(repository.close);

      await tester.pumpWidget(
        MaterialApp(
          home: CoursePlayerShell(
            course: genericSampleCourses.first,
            repository: repository,
            surfaceBuilder: fakeSurface,
          ),
        ),
      );
      await tester.pump();
      repository.emit('community-building-101', {'cb-welcome'});
      await tester.pump();
      expect(find.text('1 of 3 lessons complete'), findsOneWidget);

      await tester.pumpWidget(
        MaterialApp(
          home: CoursePlayerShell(
            course: genericSampleCourses.last,
            repository: repository,
            surfaceBuilder: fakeSurface,
          ),
        ),
      );
      await tester.pump();
      repository.emit('product-craft-basics', {});
      await tester.pump();
      expect(find.text('0 of 1 lessons complete'), findsOneWidget);

      repository.emit('community-building-101', {'cb-welcome', 'cb-norms'});
      await tester.pump();
      expect(find.text('0 of 1 lessons complete'), findsOneWidget);
      expect(find.text('2 of 3 lessons complete'), findsNothing);
    });

    testWidgets('empty course keeps the catalog action', (tester) async {
      final repository = repo();
      addTearDown(repository.dispose);
      var closed = false;
      await tester.pumpWidget(
        MaterialApp(
          home: CoursePlayerShell(
            course: Course(id: 'empty-course', title: 'Empty course'),
            repository: repository,
            onClose: () => closed = true,
          ),
        ),
      );
      await tester.pumpAndSettle();
      expect(find.text('This course has no lessons yet.'), findsOneWidget);
      await tester.tap(find.byTooltip('Back to catalog'));
      expect(closed, isTrue);
    });

    testWidgets('narrow shell closes its own drawer after a lesson tap', (tester) async {
      await setSurface(tester, const Size(390, 844));
      final repository = repo();
      addTearDown(repository.dispose);
      await tester.pumpWidget(
        MaterialApp(
          home: CoursePlayerShell(
            course: sampleCourse(),
            repository: repository,
            surfaceBuilder: fakeSurface,
          ),
        ),
      );
      await tester.pumpAndSettle();
      await tester.tap(find.bySemanticsIdentifier(CoursePlayerShell.outlineButtonSemanticsId));
      await tester.pumpAndSettle();
      expect(find.text('Course outline'), findsOneWidget);
      await tester.tap(
        find.bySemanticsIdentifier(CoursePlayerShell.lessonSemanticsId('cb-gathering')),
      );
      await tester.pumpAndSettle();
      expect(find.text('Course outline'), findsNothing);
      expect(find.text('Host a first gathering'), findsWidgets);
    });

    testWidgets('narrow shell opens the outline drawer', (tester) async {
      await setSurface(tester, const Size(390, 844));
      final repository = repo();
      addTearDown(repository.dispose);
      await tester.pumpWidget(
        MaterialApp(
          home: CoursePlayerShell(
            course: sampleCourse(),
            repository: repository,
            surfaceBuilder: fakeSurface,
          ),
        ),
      );
      await tester.pumpAndSettle();

      expect(find.text('Course outline'), findsNothing);
      await tester.tap(find.bySemanticsIdentifier(CoursePlayerShell.outlineButtonSemanticsId));
      await tester.pumpAndSettle();
      expect(find.text('Course outline'), findsOneWidget);
      await tester.tap(
        find.bySemanticsIdentifier(CoursePlayerShell.lessonSemanticsId('cb-gathering')),
      );
      await tester.pumpAndSettle();
      expect(find.text('Host a first gathering'), findsWidgets);
    });

    testWidgets('lesson reader embeds course video without autoplay', (tester) async {
      final repository = repo();
      addTearDown(repository.dispose);
      final lesson = sampleCourse().orderedLessons.first;
      await tester.pumpWidget(
        MaterialApp(
          home: Scaffold(
            body: CourseLessonView(
              lesson: lesson,
              repository: repository,
              surfaceBuilder: fakeSurface,
            ),
          ),
        ),
      );
      await tester.pumpAndSettle();

      expect(find.byType(CourseVideoPlayer), findsOneWidget);
      expect(find.bySemanticsIdentifier(CourseVideoPlayer.cardSemanticsId), findsOneWidget);
      expect(find.text('Play'), findsOneWidget);
      expect(find.byKey(const Key('course_video_test_surface')), findsNothing);
    });

    testWidgets('quiz gives immediate feedback and locks the choice', (tester) async {
      final repository = repo();
      addTearDown(repository.dispose);
      final lesson = sampleCourse().orderedLessons[1];
      await tester.pumpWidget(
        MaterialApp(
          home: Scaffold(
            body: CourseLessonView(lesson: lesson, repository: repository),
          ),
        ),
      );
      await tester.pumpAndSettle();

      await tester.tap(find.text('A short agenda and shared norms'));
      await tester.pump();
      expect(find.text('Correct.'), findsOneWidget);

      await tester.tap(find.text('A private attendee list'));
      await tester.pump();
      expect(find.text('Correct.'), findsOneWidget);
    });

    testWidgets('reflection save writes a private note', (tester) async {
      await setSurface(tester, const Size(800, 1600));
      final repository = repo();
      addTearDown(repository.dispose);
      final lesson = sampleCourse().orderedLessons[1];
      await tester.pumpWidget(
        MaterialApp(
          home: Scaffold(
            body: CourseLessonView(lesson: lesson, repository: repository),
          ),
        ),
      );
      await tester.pumpAndSettle();

      await tester.enterText(
        find.bySemanticsIdentifier(CourseLessonView.reflectionSemanticsId),
        'Keep two norms.',
      );
      await tester.tap(find.bySemanticsIdentifier(CourseLessonView.reflectionSaveSemanticsId));
      await tester.pumpAndSettle();
      expect(find.text('Reflection saved.'), findsOneWidget);
      expect((await repository.getReflection('cb-norms'))?.text, 'Keep two norms.');

      await tester.enterText(
        find.bySemanticsIdentifier(CourseLessonView.reflectionSemanticsId),
        'Keep two norms and start on time.',
      );
      await tester.pump();
      expect(find.text('Reflection saved.'), findsNothing);
    });

    testWidgets('repository failures stay retryable and keep the draft', (tester) async {
      await setSurface(tester, const Size(800, 1600));
      final inner = repo();
      addTearDown(inner.dispose);
      final repository = ControllableCourseRepository(inner)
        ..failSave = StateError('save failed')
        ..failComplete = StateError('complete failed');
      final lesson = sampleCourse().orderedLessons[1];
      await tester.pumpWidget(
        MaterialApp(
          home: Scaffold(
            body: CourseLessonView(lesson: lesson, repository: repository),
          ),
        ),
      );
      await tester.pumpAndSettle();

      await tester.enterText(
        find.bySemanticsIdentifier(CourseLessonView.reflectionSemanticsId),
        'Keep two norms.',
      );
      await tester.tap(find.bySemanticsIdentifier(CourseLessonView.reflectionSaveSemanticsId));
      await tester.pumpAndSettle();
      expect(find.text('Keep two norms.'), findsOneWidget);
      expect(find.text('Reflection saved.'), findsNothing);
      expect(find.text('Could not save the reflection. Try again.'), findsOneWidget);
      expect(
        tester
            .widget<OutlinedButton>(
              find.descendant(
                of: find.bySemanticsIdentifier(CourseLessonView.reflectionSaveSemanticsId),
                matching: find.byType(OutlinedButton),
              ),
            )
            .onPressed,
        isNotNull,
      );

      await tester.tap(find.bySemanticsIdentifier(CourseLessonView.markCompleteSemanticsId));
      await tester.pumpAndSettle();
      expect(find.text('Completed'), findsNothing);
      expect(find.text('Could not mark the lesson complete. Try again.'), findsOneWidget);
      expect(
        tester
            .widget<FilledButton>(
              find.descendant(
                of: find.bySemanticsIdentifier(CourseLessonView.markCompleteSemanticsId),
                matching: find.byType(FilledButton),
              ),
            )
            .onPressed,
        isNotNull,
      );
    });

    testWidgets('load failure shows a retryable error', (tester) async {
      final inner = repo();
      addTearDown(inner.dispose);
      final repository = ControllableCourseRepository(inner)..failLoad = StateError('load failed');
      final lesson = sampleCourse().orderedLessons[1];
      await tester.pumpWidget(
        MaterialApp(
          home: Scaffold(
            body: CourseLessonView(lesson: lesson, repository: repository),
          ),
        ),
      );
      await tester.pumpAndSettle();
      expect(find.text('Could not load this lesson.'), findsOneWidget);
      expect(find.text('Retry'), findsOneWidget);

      repository.failLoad = null;
      await tester.tap(find.text('Retry'));
      await tester.pumpAndSettle();
      expect(find.text('Shared norms'), findsWidgets);
      expect(find.text('Could not load this lesson.'), findsNothing);
    });

    testWidgets('stale lesson operations do not update the next lesson', (tester) async {
      await setSurface(tester, const Size(800, 1600));
      final inner = repo();
      addTearDown(inner.dispose);
      await inner.saveReflection(
        LessonReflection(
          lessonId: 'cb-norms',
          text: 'Lesson A note',
          updatedAt: DateTime.utc(2026, 12, 25, 15),
        ),
      );
      final repository = ControllableCourseRepository(inner);
      final lessonA = sampleCourse().orderedLessons[1];
      final lessonB = sampleCourse().orderedLessons.last;
      var completedAdvance = false;

      await tester.pumpWidget(
        MaterialApp(
          home: Scaffold(
            body: CourseLessonView(
              lesson: lessonA,
              repository: repository,
              hasNextLesson: true,
              onCompleted: ({required advance}) => completedAdvance = advance,
            ),
          ),
        ),
      );
      await tester.pumpAndSettle();
      expect(find.text('Lesson A note'), findsOneWidget);

      repository.completeGate = Completer<void>();
      await tester.tap(find.bySemanticsIdentifier(CourseLessonView.markCompleteSemanticsId));
      await tester.pump();

      await tester.pumpWidget(
        MaterialApp(
          home: Scaffold(
            body: CourseLessonView(
              lesson: lessonB,
              repository: repository,
              onCompleted: ({required advance}) => completedAdvance = advance,
            ),
          ),
        ),
      );
      await tester.pump();
      repository.completeGate!.complete();
      await tester.pumpAndSettle();

      expect(find.text('Host a first gathering'), findsWidgets);
      expect(find.text('Completed'), findsNothing);
      expect(completedAdvance, isFalse);
      expect(await inner.getCompletedLessonIds(), {'cb-norms'});
    });

    testWidgets('stale reflection save does not confirm on the next lesson', (tester) async {
      await setSurface(tester, const Size(800, 1600));
      final inner = repo();
      addTearDown(inner.dispose);
      final repository = ControllableCourseRepository(inner);
      final lessonA = sampleCourse().orderedLessons[1];
      final lessonB = sampleCourse().orderedLessons.last;

      await tester.pumpWidget(
        MaterialApp(
          home: Scaffold(
            body: CourseLessonView(lesson: lessonA, repository: repository),
          ),
        ),
      );
      await tester.pumpAndSettle();
      await tester.enterText(
        find.bySemanticsIdentifier(CourseLessonView.reflectionSemanticsId),
        'Lesson A draft',
      );

      repository.saveGate = Completer<void>();
      await tester.tap(find.bySemanticsIdentifier(CourseLessonView.reflectionSaveSemanticsId));
      await tester.pump();

      await tester.pumpWidget(
        MaterialApp(
          home: Scaffold(
            body: CourseLessonView(lesson: lessonB, repository: repository),
          ),
        ),
      );
      await tester.pump();
      repository.saveGate!.complete();
      await tester.pumpAndSettle();

      expect(find.text('Host a first gathering'), findsWidgets);
      expect(find.text('Lesson A draft'), findsNothing);
      expect(find.text('Reflection saved.'), findsNothing);
    });

    testWidgets('catalog ignores a superseded repository reload', (tester) async {
      final innerA = InMemoryCourseRepository(courses: [genericSampleCourses.first]);
      final innerB = InMemoryCourseRepository(courses: [genericSampleCourses.last]);
      addTearDown(innerA.dispose);
      addTearDown(innerB.dispose);
      final repositoryA = ControllableCourseRepository(innerA)..coursesGate = Completer<void>();
      final repositoryB = ControllableCourseRepository(innerB);

      await tester.pumpWidget(
        MaterialApp(
          home: Scaffold(
            body: CourseCatalogView(repository: repositoryA, onOpenCourse: (_) {}),
          ),
        ),
      );
      await tester.pump();

      await tester.pumpWidget(
        MaterialApp(
          home: Scaffold(
            body: CourseCatalogView(repository: repositoryB, onOpenCourse: (_) {}),
          ),
        ),
      );
      await tester.pumpAndSettle();
      expect(find.text('Product Craft Basics'), findsOneWidget);
      expect(find.text('Community Building 101'), findsNothing);

      repositoryA.coursesGate!.complete();
      await tester.pumpAndSettle();
      expect(find.text('Product Craft Basics'), findsOneWidget);
      expect(find.text('Community Building 101'), findsNothing);
    });

    testWidgets('empty and malformed playback ids keep the offline stub', (tester) async {
      final repository = repo();
      addTearDown(repository.dispose);
      const fallback = 'Video is unavailable until a playback source is configured.';

      Future<void> pumpLesson(String playbackId) async {
        await tester.pumpWidget(
          MaterialApp(
            home: Scaffold(
              body: CourseLessonView(
                lesson: CourseLesson(
                  id: 'video-check',
                  sectionId: 's1',
                  title: 'Video check',
                  order: 1,
                  videoPlaybackId: playbackId,
                ),
                repository: repository,
              ),
            ),
          ),
        );
        await tester.pumpAndSettle();
      }

      await pumpLesson('');
      expect(find.byType(CourseVideoPlayer), findsOneWidget);
      expect(find.bySemanticsIdentifier(CourseVideoPlayer.fallbackSemanticsId), findsOneWidget);
      expect(find.text(fallback), findsOneWidget);
      expect(find.text('Play'), findsNothing);

      await pumpLesson('../secret');
      expect(find.byType(CourseVideoPlayer), findsOneWidget);
      expect(find.bySemanticsIdentifier(CourseVideoPlayer.fallbackSemanticsId), findsOneWidget);
      expect(find.text(fallback), findsOneWidget);
      expect(tester.takeException(), isNull);
    });

    testWidgets('lesson switch clears state and gates save until load', (tester) async {
      await setSurface(tester, const Size(800, 1600));
      final inner = repo();
      addTearDown(inner.dispose);
      await inner.saveReflection(
        LessonReflection(
          lessonId: 'cb-norms',
          text: 'Lesson A note',
          updatedAt: DateTime.utc(2026, 12, 25, 16),
        ),
      );
      final repository = ControllableCourseRepository(inner);
      final lessonA = sampleCourse().orderedLessons[1];
      final lessonB = sampleCourse().orderedLessons.last;

      await tester.pumpWidget(
        MaterialApp(
          home: Scaffold(
            body: CourseLessonView(lesson: lessonA, repository: repository),
          ),
        ),
      );
      await tester.pumpAndSettle();
      expect(find.text('Lesson A note'), findsOneWidget);

      repository.loadGate = Completer<void>();
      await tester.pumpWidget(
        MaterialApp(
          home: Scaffold(
            body: CourseLessonView(lesson: lessonB, repository: repository),
          ),
        ),
      );
      await tester.pump();

      expect(find.text('Lesson A note'), findsNothing);
      expect(find.text('Completed'), findsNothing);
      expect(find.byType(CircularProgressIndicator), findsOneWidget);
      expect(find.bySemanticsIdentifier(CourseLessonView.reflectionSaveSemanticsId), findsNothing);

      repository.loadGate!.complete();
      await tester.pumpAndSettle();
      expect(find.text('Host a first gathering'), findsWidgets);
      expect(
        tester
            .widget<OutlinedButton>(
              find.descendant(
                of: find.bySemanticsIdentifier(CourseLessonView.reflectionSaveSemanticsId),
                matching: find.byType(OutlinedButton),
              ),
            )
            .onPressed,
        isNotNull,
      );
    });

    testWidgets('unsaved reflection survives a completion progress update', (tester) async {
      await setSurface(tester, const Size(1200, 1600));
      final repository = repo();
      addTearDown(repository.dispose);
      await tester.pumpWidget(
        MaterialApp(
          home: CoursePlayerShell(
            course: sampleCourse(),
            repository: repository,
            initialLessonId: 'cb-gathering',
            surfaceBuilder: fakeSurface,
          ),
        ),
      );
      await tester.pumpAndSettle();

      await tester.enterText(
        find.bySemanticsIdentifier(CourseLessonView.reflectionSemanticsId),
        'Unsaved gathering note',
      );
      await tester.pump();
      await tester.tap(find.bySemanticsIdentifier(CourseLessonView.markCompleteSemanticsId));
      await tester.pumpAndSettle();

      expect(find.text('Unsaved gathering note'), findsOneWidget);
      expect(find.text('1 of 3 lessons complete'), findsOneWidget);
      expect(find.text('Completed'), findsOneWidget);
    });

    testWidgets('pending reflection save keeps the draft and blocks advance', (tester) async {
      await setSurface(tester, const Size(1200, 1600));
      final inner = repo();
      addTearDown(inner.dispose);
      final repository = ControllableCourseRepository(inner);
      await tester.pumpWidget(
        MaterialApp(
          home: CoursePlayerShell(
            course: sampleCourse(),
            repository: repository,
            initialLessonId: 'cb-norms',
            surfaceBuilder: fakeSurface,
          ),
        ),
      );
      await tester.pumpAndSettle();

      await tester.enterText(
        find.bySemanticsIdentifier(CourseLessonView.reflectionSemanticsId),
        'Draft while saving',
      );
      repository.saveGate = Completer<void>();
      await tester.tap(find.bySemanticsIdentifier(CourseLessonView.reflectionSaveSemanticsId));
      await tester.pump();

      expect(
        tester
            .widget<FilledButton>(
              find.descendant(
                of: find.bySemanticsIdentifier(CourseLessonView.markCompleteSemanticsId),
                matching: find.byType(FilledButton),
              ),
            )
            .onPressed,
        isNull,
      );

      await tester.tap(find.bySemanticsIdentifier(CourseLessonView.markCompleteSemanticsId));
      await tester.pump();
      expect(find.text('Which two norms would you keep for a first gathering?'), findsOneWidget);
      expect(find.text('What is one thing you will prepare before hosting?'), findsNothing);
      expect(find.text('Draft while saving'), findsOneWidget);

      repository.saveGate!.complete();
      await tester.pumpAndSettle();
      expect(find.text('Draft while saving'), findsOneWidget);
      expect(find.text('Reflection saved.'), findsOneWidget);
      expect(find.text('Which two norms would you keep for a first gathering?'), findsOneWidget);
    });

    testWidgets('newer reflection edits survive an in-flight save', (tester) async {
      await setSurface(tester, const Size(800, 1600));
      final inner = repo();
      addTearDown(inner.dispose);
      final repository = ControllableCourseRepository(inner);
      final lesson = sampleCourse().orderedLessons[1];
      await tester.pumpWidget(
        MaterialApp(
          home: Scaffold(
            body: CourseLessonView(lesson: lesson, repository: repository),
          ),
        ),
      );
      await tester.pumpAndSettle();

      await tester.enterText(
        find.bySemanticsIdentifier(CourseLessonView.reflectionSemanticsId),
        'First draft',
      );
      repository.saveGate = Completer<void>();
      await tester.tap(find.bySemanticsIdentifier(CourseLessonView.reflectionSaveSemanticsId));
      await tester.pump();

      await tester.enterText(
        find.bySemanticsIdentifier(CourseLessonView.reflectionSemanticsId),
        'Newer unsaved draft',
      );
      await tester.pump();
      repository.saveGate!.complete();
      await tester.pumpAndSettle();

      expect(find.text('Newer unsaved draft'), findsOneWidget);
      expect(find.text('First draft'), findsNothing);
      expect(find.text('Reflection saved.'), findsNothing);
      expect((await inner.getReflection('cb-norms'))?.text, 'First draft');
    });

    testWidgets('unsaved reflection survives resizing across 840px', (tester) async {
      await setSurface(tester, const Size(900, 1600));
      final repository = repo();
      addTearDown(repository.dispose);
      await tester.pumpWidget(
        MaterialApp(
          home: CoursePlayerShell(
            course: sampleCourse(),
            repository: repository,
            initialLessonId: 'cb-norms',
            surfaceBuilder: fakeSurface,
          ),
        ),
      );
      await tester.pumpAndSettle();

      await tester.tap(find.text('A short agenda and shared norms'));
      await tester.pump();
      await tester.enterText(
        find.bySemanticsIdentifier(CourseLessonView.reflectionSemanticsId),
        'Keep this draft across resize',
      );
      await tester.pump();
      expect(find.text('Correct.'), findsOneWidget);

      Future<void> resize(Size size) async {
        tester.view.physicalSize = size;
        await tester.pumpAndSettle();
      }

      await resize(const Size(700, 1600));
      expect(find.text('Keep this draft across resize'), findsOneWidget);
      expect(find.text('Correct.'), findsOneWidget);

      await resize(const Size(900, 1600));
      expect(find.text('Keep this draft across resize'), findsOneWidget);
      expect(find.text('Correct.'), findsOneWidget);
      expect(find.text('Course outline'), findsOneWidget);
    });

    testWidgets('catalog retries a course-load failure', (tester) async {
      final inner = repo();
      addTearDown(inner.dispose);
      final repository = ControllableCourseRepository(inner)..failCourses = StateError('catalog');
      await tester.pumpWidget(
        MaterialApp(
          home: Scaffold(
            body: CourseCatalogView(repository: repository, onOpenCourse: (_) {}),
          ),
        ),
      );
      await tester.pumpAndSettle();
      expect(find.text('Could not load courses.'), findsOneWidget);
      expect(find.text('Retry'), findsOneWidget);

      repository.failCourses = null;
      await tester.tap(find.text('Retry'));
      await tester.pumpAndSettle();
      expect(find.text('Could not load courses.'), findsNothing);
      expect(find.text('Community Building 101'), findsOneWidget);
    });

    testWidgets('resources render and invoke the opener', (tester) async {
      final repository = repo();
      addTearDown(repository.dispose);
      LessonResource? opened;
      final lesson = sampleCourse().orderedLessons.last;
      await tester.pumpWidget(
        MaterialApp(
          home: Scaffold(
            body: CourseLessonView(
              lesson: lesson,
              repository: repository,
              onOpenResource: (resource) => opened = resource,
            ),
          ),
        ),
      );
      await tester.pumpAndSettle();

      expect(find.text('Gathering checklist'), findsOneWidget);
      await tester.tap(find.text('Gathering checklist'));
      await tester.pump();
      expect(opened?.title, 'Gathering checklist');
    });
  });
}

/// Repository that exposes progress only through [watchProgress].
class StreamOnlyCourseRepository implements CourseRepository {
  StreamOnlyCourseRepository(this.inner);

  final InMemoryCourseRepository inner;
  Object? failProgress;

  @override
  Future<List<Course>> getCourses() => inner.getCourses();

  @override
  Future<Course?> getCourse(String courseId) => inner.getCourse(courseId);

  @override
  Future<Set<String>> getCompletedLessonIds({String? courseId}) =>
      inner.getCompletedLessonIds(courseId: courseId);

  @override
  Future<List<LessonProgress>> getProgress({String? courseId}) =>
      inner.getProgress(courseId: courseId);

  @override
  Stream<Set<String>> watchProgress({String? courseId}) {
    final error = failProgress;
    if (error != null) {
      return Stream<Set<String>>.error(error);
    }
    return inner.watchProgress(courseId: courseId);
  }

  @override
  Future<void> setLessonCompleted(String lessonId, {required bool completed}) =>
      inner.setLessonCompleted(lessonId, completed: completed);

  @override
  Future<LessonReflection?> getReflection(String lessonId) => inner.getReflection(lessonId);

  @override
  Future<void> saveReflection(LessonReflection reflection) => inner.saveReflection(reflection);
}

/// Repository whose progress streams are driven by the test.
class ScriptedProgressRepository implements CourseRepository {
  ScriptedProgressRepository(this.inner);

  final InMemoryCourseRepository inner;
  final _controllers = <String, StreamController<Set<String>>>{};

  StreamController<Set<String>> _controller(String courseId) =>
      _controllers.putIfAbsent(courseId, StreamController.broadcast);

  void emit(String courseId, Set<String> completed) => _controller(courseId).add(completed);

  Future<void> close() async {
    for (final controller in _controllers.values) {
      await controller.close();
    }
  }

  @override
  Future<List<Course>> getCourses() => inner.getCourses();

  @override
  Future<Course?> getCourse(String courseId) => inner.getCourse(courseId);

  @override
  Future<Set<String>> getCompletedLessonIds({String? courseId}) =>
      inner.getCompletedLessonIds(courseId: courseId);

  @override
  Future<List<LessonProgress>> getProgress({String? courseId}) =>
      inner.getProgress(courseId: courseId);

  @override
  Stream<Set<String>> watchProgress({String? courseId}) => _controller(courseId ?? '').stream;

  @override
  Future<void> setLessonCompleted(String lessonId, {required bool completed}) =>
      inner.setLessonCompleted(lessonId, completed: completed);

  @override
  Future<LessonReflection?> getReflection(String lessonId) => inner.getReflection(lessonId);

  @override
  Future<void> saveReflection(LessonReflection reflection) => inner.saveReflection(reflection);
}

/// Test double that can delay or fail repository calls.
class ControllableCourseRepository implements CourseRepository {
  ControllableCourseRepository(this.inner);

  final InMemoryCourseRepository inner;
  Completer<void>? coursesGate;
  Completer<void>? loadGate;
  Completer<void>? saveGate;
  Completer<void>? completeGate;
  Object? failCourses;
  Object? failLoad;
  Object? failSave;
  Object? failComplete;

  Future<void> _wait(Completer<void>? gate) async {
    if (gate != null) {
      await gate.future;
    }
  }

  @override
  Future<List<Course>> getCourses() async {
    await _wait(coursesGate);
    final error = failCourses;
    if (error != null) {
      throw error;
    }
    return inner.getCourses();
  }

  @override
  Future<Course?> getCourse(String courseId) => inner.getCourse(courseId);

  @override
  Future<Set<String>> getCompletedLessonIds({String? courseId}) async {
    await _wait(loadGate);
    final error = failLoad;
    if (error != null) {
      throw error;
    }
    return inner.getCompletedLessonIds(courseId: courseId);
  }

  @override
  Future<List<LessonProgress>> getProgress({String? courseId}) =>
      inner.getProgress(courseId: courseId);

  @override
  Stream<Set<String>> watchProgress({String? courseId}) => inner.watchProgress(courseId: courseId);

  @override
  Future<void> setLessonCompleted(String lessonId, {required bool completed}) async {
    await _wait(completeGate);
    final error = failComplete;
    if (error != null) {
      throw error;
    }
    await inner.setLessonCompleted(lessonId, completed: completed);
  }

  @override
  Future<LessonReflection?> getReflection(String lessonId) async {
    await _wait(loadGate);
    final error = failLoad;
    if (error != null) {
      throw error;
    }
    return inner.getReflection(lessonId);
  }

  @override
  Future<void> saveReflection(LessonReflection reflection) async {
    await _wait(saveGate);
    final error = failSave;
    if (error != null) {
      throw error;
    }
    await inner.saveReflection(reflection);
  }
}
