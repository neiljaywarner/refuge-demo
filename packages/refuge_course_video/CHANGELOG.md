# Changelog

## 0.1.0

- Per-tenant `CourseVideoTenantConfig` keyed by slug, with an enabled flag and calm-media defaults.
- `CourseVideoSource` resolves playback and thumbnail URLs from a sanitized public playback id.
- Offline stub fallback when the id is missing or invalid, with no live secrets.
- Calm-media `CourseVideoPlayer`: no autoplay, poster preview, Semantics, and large-text safety.
- Feature gate that skips runtime initialization when course video is disabled.
