import 'dart:async';

// Keep the Flutter SDK import for compatibility with older Flutter releases.
// ignore: deprecated_member_use
import 'package:flutter/material.dart';
import 'package:refuge_course_video/src/course_video_surface.dart';
import 'package:video_player/video_player.dart';

/// Default playback surface backed by the Flutter `video_player` plugin.
class CourseVideoNetworkSurface extends StatefulWidget {
  /// Creates a network surface for [request].
  const CourseVideoNetworkSurface({required this.request, super.key});

  /// Playback URI and calm-media flags for this surface.
  final CourseVideoSurfaceRequest request;

  @override
  State<CourseVideoNetworkSurface> createState() => _CourseVideoNetworkSurfaceState();
}

class _CourseVideoNetworkSurfaceState extends State<CourseVideoNetworkSurface> {
  VideoPlayerController? _controller;
  var _failed = false;

  @override
  void initState() {
    super.initState();
    unawaited(_open());
  }

  @override
  void didUpdateWidget(CourseVideoNetworkSurface oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (oldWidget.request.playbackUri != widget.request.playbackUri) {
      unawaited(_reopen());
      return;
    }
    unawaited(_syncPlayback());
  }

  @override
  void dispose() {
    final controller = _controller;
    _controller = null;
    unawaited(controller?.dispose() ?? Future<void>.value());
    super.dispose();
  }

  Future<void> _reopen() async {
    final previous = _controller;
    _controller = null;
    _failed = false;
    await previous?.dispose();
    if (!mounted) {
      return;
    }
    await _open();
  }

  Future<void> _open() async {
    final controller = VideoPlayerController.networkUrl(widget.request.playbackUri);
    _controller = controller;
    try {
      await controller.initialize();
      if (!mounted || _controller != controller) {
        await controller.dispose();
        return;
      }
      await controller.setVolume(widget.request.muted ? 0 : 1);
      if (widget.request.playing) {
        await controller.play();
      }
      if (mounted) {
        setState(() {});
      }
    } on Exception {
      if (_controller == controller) {
        _controller = null;
      }
      await controller.dispose();
      if (mounted) {
        setState(() => _failed = true);
      }
    }
  }

  Future<void> _syncPlayback() async {
    final controller = _controller;
    if (controller == null || !controller.value.isInitialized) {
      return;
    }
    await controller.setVolume(widget.request.muted ? 0 : 1);
    if (widget.request.playing) {
      await controller.play();
    } else {
      await controller.pause();
    }
  }

  @override
  Widget build(BuildContext context) {
    final controller = _controller;
    if (_failed || controller == null || !controller.value.isInitialized) {
      return const ColoredBox(color: Color(0xFF1B1B1B));
    }
    return FittedBox(
      fit: .cover,
      child: SizedBox(
        width: controller.value.size.width,
        height: controller.value.size.height,
        child: VideoPlayer(controller),
      ),
    );
  }
}
