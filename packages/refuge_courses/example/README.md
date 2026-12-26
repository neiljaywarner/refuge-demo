# refuge_courses example

Thin wrapper around `refuge_courses` and `refuge_course_video`.

```yaml
dependencies:
  refuge_courses:
    path: ../refuge_courses
  refuge_course_video:
    path: ../refuge_course_video
```

```dart
final repository = InMemoryCourseRepository(courses: genericSampleCourses);

CourseCatalogView(
  repository: repository,
  onOpenCourse: (course) {
    Navigator.of(context).push(
      MaterialPageRoute<void>(
        builder: (_) => CoursePlayerShell(course: course, repository: repository),
      ),
    );
  },
);
```

The sample catalog uses generic titles such as Community Building 101 and
Product Craft Basics. Lesson video uses the same public demo playback id as
`refuge_course_video` tests. Playback stays poster-first with autoplay off.

From this directory:

```bash
flutter pub get
flutter run
```
