# refuge_courses

Tenant-neutral course catalog, outline, and lesson reader for Refuge apps.
Labels stay generic. Downstream apps plug in storage through `CourseRepository`.

`InMemoryCourseRepository` works offline out of the box. Progress and
reflections stay on the repository so PowerSync, Postgres, SQLite, or REST
adapters can replace it later without changing UI code.

When a lesson sets `videoPlaybackId`, `CourseLessonView` embeds
`CourseVideoPlayer` from `refuge_course_video`. Playback stays poster-first
with autoplay off. Missing or invalid ids keep that package's offline stub.
The workspace resolves the sibling `refuge_course_video` package locally.

Publish to `pub.refugesite.com` is configured on this package. Live registry
publish is a later CI or operator step and is not part of the 0.1.0 source drop.

See `example/` for a thin wrapper that runs catalog, outline, video, resources,
quiz, reflection, and mark-complete.
