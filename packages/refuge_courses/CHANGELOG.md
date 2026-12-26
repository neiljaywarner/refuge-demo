# Changelog

## 0.1.0

- Tenant-neutral `Course`, `CourseSection`, and `CourseLesson` models with JSON round-trip.
- `LessonResource`, `LessonQuizQuestion`, `LessonProgress`, and `LessonReflection` records.
- Storage-agnostic `CourseRepository` plus offline `InMemoryCourseRepository`.
- Catalog, outline shell, and lesson reader widgets with Semantics identifiers.
- Lesson reader embeds `refuge_course_video` with poster-first playback and no autoplay.
