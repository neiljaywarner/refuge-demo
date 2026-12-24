import 'package:refuge_course_video/src/course_video_source.dart';
import 'package:refuge_course_video/src/course_video_tenant_config.dart';

/// Initialized course-video runtime for one enabled tenant.
class CourseVideoRuntime {
  /// Creates a runtime. Callers should use [CourseVideoFeatureGate.open].
  CourseVideoRuntime(this.config);

  /// Tenant configuration this runtime belongs to.
  final CourseVideoTenantConfig config;

  /// Resolves [source] with this tenant's hosts.
  CourseVideoPlayback resolve(CourseVideoSource source) => source.resolve(config);
}

/// Opens a [CourseVideoRuntime] only when course video is enabled.
class CourseVideoFeatureGate {
  /// Creates a gate. [createRuntime] runs only when [config] is enabled.
  const CourseVideoFeatureGate({required this.config, this.createRuntime});

  /// Tenant configuration, including the feature flag.
  final CourseVideoTenantConfig config;

  /// Builds the runtime. Unused when [CourseVideoTenantConfig.enabled] is false.
  final CourseVideoRuntime Function(CourseVideoTenantConfig config)? createRuntime;

  /// Returns a runtime, or null when course video is off.
  CourseVideoRuntime? open() {
    if (!config.enabled) {
      return null;
    }
    final factory = createRuntime;
    return factory == null ? CourseVideoRuntime(config) : factory(config);
  }
}
