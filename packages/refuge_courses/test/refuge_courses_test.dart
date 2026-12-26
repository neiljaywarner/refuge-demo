// Keep the Flutter SDK import for compatibility with older Flutter releases.
// ignore: deprecated_member_use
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
      for (final word in ['belong', 'bema', 'auxano', 'mux']) {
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
      expect(find.text('Start'), findsWidgets);
      expect(
        find.bySemanticsIdentifier(CourseCatalogView.cardSemanticsId('community-building-101')),
        findsOneWidget,
      );

      await tester.tap(find.text('Start').first);
      await tester.pump();
      expect(opened?.id, 'community-building-101');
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
