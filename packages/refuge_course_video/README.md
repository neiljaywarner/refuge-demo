# refuge_course_video

Tenant-neutral course video playback for Refuge apps. Each tenant supplies a
`CourseVideoTenantConfig` keyed by slug. Labels and colors stay generic.
`CourseVideoFeatureGate` builds no runtime when course video is disabled.

`CourseVideoSource` accepts a public `playbackId`, an optional HTTPS `videoUrl`,
and `durationSeconds`. Playback and thumbnail URLs are built from a sanitized
playback id. Missing or invalid ids fall back to an unkeyed offline stub so
tests and demos need no live secrets. Vendor playback hosts stay inside a
private adapter.

Publish to `pub.refugesite.com` is configured on this package. Live registry
publish is a later CI or operator step and is not part of the 0.1.0 source drop.
