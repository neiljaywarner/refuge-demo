import 'dart:async';
import 'dart:convert';

import 'package:demo/main.dart' as entry;
import 'package:demo/src/demo_keys.dart';
import 'package:demo/src/demo_shell.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:http/http.dart' as http;
import 'package:http/testing.dart';
import 'package:patrol_finders/patrol_finders.dart';
import 'package:refuge_core/refuge_core.dart';

void main() {
  patrolWidgetTest('Scenario: Shell shows the maker collective', ($) async {
    await $.pumpWidgetAndSettle(const DemoApp());

    expect($('Northstar Maker Collective'), findsWidgets);
    expect($('Offline preview'), findsOneWidget);
    expect($('Saturday Maker Show & Tell'), findsOneWidget);
    expect(find.textContaining('BEMA'), findsNothing);
    expect(find.textContaining('Discipleship'), findsNothing);
  });

  patrolWidgetTest('Scenario: Home shows a space and a post', ($) async {
    await $.pumpWidgetAndSettle(const DemoApp());

    expect($('Show & Tell'), findsOneWidget);
    expect($('Quiet workspace setup for weekend electronics projects'), findsOneWidget);
    expect(find.text('Loading the maker collective'), findsNothing);
  });

  patrolWidgetTest('Scenario: Home shows two spaces and three seeded people on first paint', (
    $,
  ) async {
    await $.pumpWidgetAndSettle(const DemoApp());

    expect($('Show & Tell'), findsOneWidget);
    expect($('Workshop Notes'), findsOneWidget);
    expect($('Checklist for organizing shared shop benches'), findsOneWidget);
    expect(find.text('Maya Chen'), findsAtLeastNWidgets(1));
    expect(find.text('Alex Rivera'), findsAtLeastNWidgets(1));
    expect(find.text('Priya Nair'), findsAtLeastNWidgets(1));
  });

  testWidgets('shows a space and a post before the snapshot returns', (tester) async {
    final client = RefugeDemoApiClient(
      baseUrl: 'https://demo.refugesite.com',
      flavor: .demo,
      httpClient: MockClient((request) => Completer<http.Response>().future),
    );
    addTearDown(client.dispose);

    await tester.pumpWidget(DemoApp(client: client));
    await tester.pump();

    expect(find.text('Show & Tell'), findsOneWidget);
    expect(find.text('Quiet workspace setup for weekend electronics projects'), findsOneWidget);
    expect(find.text('Loading the maker collective'), findsNothing);

    await tester.pump(const Duration(seconds: 5));
  });

  patrolWidgetTest('Scenario: Feed shows a placeholder post', ($) async {
    await $.pumpWidgetAndSettle(const DemoApp());
    await $('Feed').tap();

    expect($('Quiet workspace setup for weekend electronics projects'), findsOneWidget);
    expect($('Show & Tell'), findsOneWidget);
  });

  patrolWidgetTest('Scenario: Profile shows a placeholder member', ($) async {
    await $.pumpWidgetAndSettle(const DemoApp());
    await $('Profile').tap();

    expect($('Maya Chen'), findsOneWidget);
    expect($('@maya_builds'), findsOneWidget);
    expect($('Alex Rivera'), findsOneWidget);
  });

  testWidgets('shows the maker collective before the snapshot arrives', (tester) async {
    await tester.pumpWidget(const DemoApp());
    expect(find.text('Loading the maker collective'), findsNothing);
    expect(find.text('Northstar Maker Collective'), findsWidgets);
    expect(find.text('Show & Tell'), findsOneWidget);
    await tester.pumpAndSettle();
    expect(find.text('Show & Tell'), findsOneWidget);
  });

  testWidgets('renders a live snapshot without the offline banner', (tester) async {
    final client = RefugeDemoApiClient(
      baseUrl: 'https://demo.refugesite.com',
      flavor: .demo,
      httpClient: MockClient((request) async {
        expect(request.url.toString(), 'https://demo.refugesite.com/api/v1/snapshot');
        return http.Response(jsonEncode(_liveBody), 200);
      }),
    );
    addTearDown(client.dispose);

    await tester.pumpWidget(DemoApp(client: client));
    await tester.pumpAndSettle();

    expect(find.text('Live Demo'), findsOneWidget);
    expect(find.text('Offline preview'), findsNothing);
    expect(find.text('Weekly Meetup'), findsOneWidget);
    expect(find.text('Taylor Reed'), findsAtLeastNWidgets(1));

    await tester.tap(find.text('Feed'));
    await tester.pumpAndSettle();
    expect(find.text('Hello from the live shell'), findsOneWidget);

    await tester.tap(find.text('Profile'));
    await tester.pumpAndSettle();
    expect(find.text('@tester'), findsOneWidget);

    await tester.tap(find.text('Home'));
    await tester.pumpAndSettle();
    expect(find.text('Weekly Meetup'), findsOneWidget);

    final context = tester.element(find.text('Northstar Maker Collective').first);
    final primary = Theme.of(context).colorScheme.primary;
    expect(primary, isNot(const Color(0xFFDC2626)));
    expect(primary, isNot(const Color(0xFF222222)));
  });

  testWidgets('main boots the neutral shell', (tester) async {
    entry.main();
    await tester.pump();
    await tester.pumpAndSettle();
    expect(find.text('Northstar Maker Collective'), findsWidgets);
  });

  testWidgets('welcome copy does not ask visitors to sign in as a persona', (tester) async {
    await tester.pumpWidget(const DemoApp());
    await tester.pumpAndSettle();

    expect(find.text('Offline preview'), findsOneWidget);
    expect(find.text('Sample data, saved in this browser only.'), findsOneWidget);
    expect(find.textContaining('Sign in as any fictional persona'), findsNothing);
    expect(find.textContaining('There is no sign-in yet'), findsOneWidget);
  });

  testWidgets('tapping a fixture post opens a detail view', (tester) async {
    await tester.pumpWidget(const DemoApp());
    await tester.pumpAndSettle();

    final postTitle = find.text('Quiet workspace setup for weekend electronics projects');
    await tester.ensureVisible(postTitle);
    await tester.tap(postTitle);
    await tester.pumpAndSettle();

    expect(find.text('@maya_builds'), findsOneWidget);
    expect(find.text('Maya Chen'), findsOneWidget);
    expect(find.textContaining('There is no sign-in yet'), findsOneWidget);
    expect(find.textContaining('Sign in as any fictional persona'), findsNothing);
  });

  patrolWidgetTest('Scenario: Visitor writes a post in Show & Tell and keeps it after reload', (
    $,
  ) async {
    final store = DemoLocalStore.memory();
    await $.pumpWidgetAndSettle(DemoApp(key: const ValueKey('session-1'), store: store));

    final input = find.byKey(const ValueKey('composer.postInput'));
    expect(input, findsOneWidget);

    // Blank/whitespace input is ignored without adding empty cards.
    await $.tester.enterText(input, '   ');
    await $(const ValueKey('composer.postSubmit')).tap();
    expect(store.loadVisitorPosts(), isEmpty);

    await $.tester.enterText(input, 'Weekend CNC enclosure test fit');
    await $(const ValueKey('composer.postSubmit')).tap();

    expect($('Weekend CNC enclosure test fit'), findsOneWidget);
    expect($('Quiet workspace setup for weekend electronics projects'), findsOneWidget);

    // Simulate full page reload with an async server snapshot arriving late.
    final lateClient = RefugeDemoApiClient(
      baseUrl: 'https://demo.refugesite.com',
      flavor: .demo,
      httpClient: MockClient((_) async => http.Response(jsonEncode(_liveBody), 200)),
    );
    addTearDown(lateClient.dispose);

    await $.pumpWidgetAndSettle(
      DemoApp(key: const ValueKey('session-2'), client: lateClient, store: store),
    );
    expect($('Weekend CNC enclosure test fit'), findsOneWidget);
    expect($('Show & Tell'), findsOneWidget);

    // Feed also lists the persisted visitor post after reload.
    await $('Feed').tap();
    expect($('Weekend CNC enclosure test fit'), findsOneWidget);
  });

  patrolWidgetTest(
    'Scenario: Visitor sends a direct message to a seeded person and keeps it after reload',
    ($) async {
      final store = DemoLocalStore.memory();
      await $.pumpWidgetAndSettle(DemoApp(key: const ValueKey('dm-session-1'), store: store));

      await $(DemoKeys.dmRecipient('demo-p2')).scrollTo();
      await $(DemoKeys.dmRecipient('demo-p2')).tap();
      await $(DemoKeys.dmInput).scrollTo();
      await $.tester.enterText(
        find.byKey(DemoKeys.dmInput),
        'Can I borrow the laser jig on Saturday?',
      );
      await $(DemoKeys.dmSubmit).scrollTo();
      await $(DemoKeys.dmSubmit).tap();

      expect($('Can I borrow the laser jig on Saturday?'), findsOneWidget);
      expect(find.text('To Alex Rivera'), findsAtLeastNWidgets(1));

      await $.pumpWidgetAndSettle(DemoApp(key: const ValueKey('dm-session-2'), store: store));
      await $(DemoKeys.dmSubmit).scrollTo();
      expect($('Can I borrow the laser jig on Saturday?'), findsOneWidget);
      expect(find.text('To Alex Rivera'), findsAtLeastNWidgets(1));
      expect(store.loadDirectMessages().single.body, contains('laser jig'));
    },
  );

  testWidgets('recovers cleanly from malformed storage and narrow mobile width', (tester) async {
    tester.view.physicalSize = const Size(360, 800);
    tester.view.devicePixelRatio = 1.0;
    addTearDown(tester.view.reset);

    final store = DemoLocalStore.memory({'refuge_demo_posts_v1': '{corrupt-json'});
    expect(store.loadVisitorPosts(), isEmpty);

    await tester.pumpWidget(DemoApp(store: store));
    await tester.pumpAndSettle();

    expect(tester.takeException(), isNull);
    expect(find.text('Show & Tell'), findsOneWidget);
    expect(find.byKey(const ValueKey('composer.postInput')), findsOneWidget);
  });

  patrolWidgetTest('Scenario: Disabled tenant features stay hidden in the UI', ($) async {
    final gatedBody = {
      ..._liveBody,
      'flavor': 'bemademo',
      'features': {
        'community': true,
        'directMessages': false,
        'calls': false,
        'clubs': false,
        'courses': true,
      },
    };
    final client = RefugeDemoApiClient(
      baseUrl: 'https://demo.refugesite.com',
      flavor: .bemademo,
      httpClient: MockClient((_) async => http.Response(jsonEncode(gatedBody), 200)),
    );
    addTearDown(client.dispose);

    await $.pumpWidgetAndSettle(DemoApp(key: const ValueKey('gated-session'), client: client));

    expect($('Hello from the live shell'), findsOneWidget);
    expect($(DemoKeys.postInput), findsOneWidget);
    expect($('Direct Messages'), findsNothing);
    expect($(DemoKeys.dmInput), findsNothing);
    expect($('Weekly Meetup'), findsNothing);
  });

  patrolWidgetTest('Scenario: Demo shows proposed pricing and Coming soon pilot CTA', ($) async {
    $.tester.view.physicalSize = const Size(360, 800);
    $.tester.view.devicePixelRatio = 1.0;
    addTearDown($.tester.view.resetPhysicalSize);
    addTearDown($.tester.view.resetDevicePixelRatio);

    await $.pumpWidgetAndSettle(const DemoApp(key: ValueKey('proposed-offer-narrow')));

    expect(find.textContaining(ProposedOffer.priceLabel), findsOneWidget);
    expect($(ProposedOffer.disclaimer), findsOneWidget);
    await $(DemoKeys.pilotCta).scrollTo().tap();
    await $.pump();
    expect($(ProposedOffer.comingSoonSnackbar), findsOneWidget);
    expect($.tester.takeException(), isNull);
  });
}

const _liveBody = {
  'flavor': 'demo',
  'displayName': 'Live Demo',
  'personas': [
    {
      'id': 'p1',
      'handle': '@tester',
      'displayName': 'Taylor Reed',
      'roleLabel': 'Member',
      'avatarColor': '#0F766E',
      'bio': 'Fictional bio',
    },
  ],
  'posts': [
    {
      'id': 'post-1',
      'authorId': 'p1',
      'authorName': 'Taylor Reed',
      'authorHandle': '@tester',
      'spaceName': 'General',
      'title': 'Hello from the live shell',
      'body': 'Live DB post',
      'createdAt': '2026-11-27T20:00:00Z',
    },
  ],
  'calls': [
    {
      'id': 'call-1',
      'title': 'Weekly Meetup',
      'hostName': 'Taylor Reed',
      'startsAt': '2026-11-30T19:00:00Z',
      'roomCode': 'room-1',
    },
  ],
};
