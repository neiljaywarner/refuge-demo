import 'package:demo/src/demo_keys.dart';
import 'package:demo/src/demo_shell.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:patrol_finders/patrol_finders.dart';

/// Shared page object for the neutral demo shell.
///
/// Widget tests and on-device Patrol tests both pass their `$` tester here.
/// [PatrolIntegrationTester] extends [PatrolTester], so one robot serves both.
class DemoShellRobot {
  /// Binds the robot to [tester].
  DemoShellRobot(this.tester);

  /// Finder used for taps, text entry, and assertions.
  final PatrolTester tester;

  /// Home, the featured post, then the sample gathering.
  Future<void> readFeaturedPost() async {
    expect($(DemoKeys.collectiveTitle), findsOneWidget);
    expect($('Show & Tell'), findsOneWidget);
    expect($('Offline preview'), findsOneWidget);
    expect(
      $('Quiet workspace setup for weekend electronics projects'),
      findsOneWidget,
    );

    await $(DemoKeys.postCard('demo-post-1')).scrollTo();
    await $(DemoKeys.postCard('demo-post-1')).tap();
    expect($('Maya Chen'), findsOneWidget);
    expect($('@maya_builds'), findsOneWidget);
    expect(find.textContaining('There is no sign-in yet'), findsOneWidget);
    await goBack();

    await $(DemoKeys.callCard('demo-call-1')).scrollTo();
    await $(DemoKeys.callCard('demo-call-1')).tap();
    expect(
      $(
        'This is a sample upcoming gathering. Video calls are not in this demo yet.',
      ),
      findsOneWidget,
    );
    await goBack();
    expect($(DemoKeys.collectiveTitle), findsOneWidget);
  }

  /// Feed, the workshop post, profile, then home.
  Future<void> walkFeedAndProfile() async {
    await $(DemoKeys.feedTab).tap();
    expect($('Workshop Notes'), findsOneWidget);
    expect($('Checklist for organizing shared shop benches'), findsOneWidget);
    expect(
      $('Quiet workspace setup for weekend electronics projects'),
      findsOneWidget,
    );

    await $(DemoKeys.postCard('demo-post-2')).tap();
    expect($('Alex Rivera'), findsOneWidget);
    expect($('@alex_river'), findsOneWidget);
    await goBack();

    await $(DemoKeys.profileTab).tap();
    expect($('Maya Chen'), findsOneWidget);
    expect($('Alex Rivera'), findsOneWidget);
    expect($('Priya Nair'), findsOneWidget);
    expect($('@maya_builds'), findsOneWidget);
    expect($('@alex_river'), findsOneWidget);

    await $(DemoKeys.homeTab).tap();
    expect($(DemoKeys.postInput), findsOneWidget);
    expect($('Share a note in Show & Tell'), findsOneWidget);
  }

  /// Writes [note], posts it, and reads it again from a fresh shell.
  Future<void> postNoteAndReload(String note) async {
    final store = DemoLocalStore.memory();
    await tester.pumpWidgetAndSettle(
      DemoApp(key: const ValueKey<String>('journey-session-1'), store: store),
    );
    await $(DemoKeys.postInput).enterText(note);
    await $(DemoKeys.postSubmit).tap();
    expect($(note), findsOneWidget);
    expect(
      $('Quiet workspace setup for weekend electronics projects'),
      findsOneWidget,
    );

    await tester.pumpWidgetAndSettle(
      DemoApp(key: const ValueKey<String>('journey-session-2'), store: store),
    );
    expect($(note), findsOneWidget);
    expect(
      $('Quiet workspace setup for weekend electronics projects'),
      findsOneWidget,
    );
    expect($('Show & Tell'), findsOneWidget);
  }

  /// Pops the current detail route.
  Future<void> goBack() => $(find.byType(BackButton)).tap();

  /// Patrol `$` selector for [matching].
  PatrolFinder $(dynamic matching) => tester(matching);
}
