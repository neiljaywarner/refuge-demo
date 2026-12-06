import 'dart:convert';

import 'package:http/http.dart' as http;

import 'models.dart';

/// Lightweight HTTP client for the Refuge Demo Serverpod 4 `/status` and
/// `/api/v1/snapshot` endpoints, with safe fixture fallback for offline UI tests.
class RefugeDemoApiClient {
  /// Creates a [RefugeDemoApiClient] targeting [baseUrl].
  RefugeDemoApiClient({
    required this.baseUrl,
    required this.flavor,
    http.Client? httpClient,
  }) : _httpClient = httpClient ?? http.Client();

  /// Base HTTP origin (e.g. `https://demo.refugesite.com` or empty for same-origin web).
  final String baseUrl;

  /// Target demo flavor.
  final DemoFlavor flavor;

  final http.Client _httpClient;

  Uri _endpoint(String path) {
    final trimmed = baseUrl.endsWith('/')
        ? baseUrl.substring(0, baseUrl.length - 1)
        : baseUrl;
    return Uri.parse('$trimmed$path');
  }

  /// Fetches the live server snapshot, falling back cleanly to local demo data
  /// when running standalone in widget tests or before backend seeding.
  Future<DemoSnapshot> fetchSnapshot() async {
    try {
      final response = await _httpClient
          .get(_endpoint('/api/v1/snapshot'))
          .timeout(const Duration(seconds: 4));
      if (response.statusCode == 200) {
        final decoded = jsonDecode(response.body) as Map<String, dynamic>;
        final snapshot = DemoSnapshot.fromJson(decoded);
        if (snapshot.personas.isNotEmpty) {
          return snapshot;
        }
      }
    } catch (_) {
      // WHY: Widget tests and cold local web previews run without requiring a
      // live Postgres container; fall back deterministically to fictional data.
    }
    return fallbackSnapshot(flavor);
  }

  /// Releases the underlying HTTP client when owned by this instance.
  void dispose() => _httpClient.close();
}

/// Returns obviously fictional, flavor-appropriate demo fixtures.
DemoSnapshot fallbackSnapshot(DemoFlavor flavor) {
  if (flavor == DemoFlavor.bemademo) {
    const personas = [
      DemoPersona(
        id: 'bema-p1',
        handle: '@devon_notes',
        displayName: 'Devon Mercer',
        roleLabel: 'Discussion Host',
        avatarHex: '#DC2626',
        bio: 'Fictional demo facilitator sharing weekly reading prompts.',
      ),
      DemoPersona(
        id: 'bema-p2',
        handle: '@naomi_k',
        displayName: 'Naomi K.',
        roleLabel: 'Study Member',
        avatarHex: '#2EA4F9',
        bio: 'Fictional participant testing dark-mode study discussions.',
      ),
    ];
    return DemoSnapshot(
      flavor: flavor,
      displayName: 'BEMA-Styled Refuge Demo (Unofficial)',
      personas: personas,
      posts: [
        DemoPost(
          id: 'bema-post-1',
          authorId: personas[0].id,
          authorName: personas[0].displayName,
          authorHandle: personas[0].handle,
          spaceName: 'Weekly Reading',
          title: 'Welcome to the Text & Context Study Group Preview',
          body:
              'This preview uses clearly fictional study personas on an '
              'unofficial dark/red fan palette.',
          createdAt: DateTime.utc(2026, 11, 27, 18, 0),
        ),
        DemoPost(
          id: 'bema-post-2',
          authorId: personas[1].id,
          authorName: personas[1].displayName,
          authorHandle: personas[1].handle,
          spaceName: 'Historical Context',
          title: 'Notes on reading ancient poetry alongside narrative',
          body:
              'Sharing a placeholder reflection for walkthrough testing. '
              'Rows reset cleanly every night.',
          createdAt: DateTime.utc(2026, 11, 27, 17, 15),
        ),
      ],
      calls: [
        DemoCall(
          id: 'bema-call-1',
          title: 'Thursday Evening Reading Roundtable',
          hostName: 'Devon Mercer',
          startsAt: DateTime.utc(2026, 12, 3, 19, 30),
          roomCode: 'study-roundtable-demo',
        ),
      ],
      isOfflineFallback: true,
    );
  }

  const personas = [
    DemoPersona(
      id: 'demo-p1',
      handle: '@maya_builds',
      displayName: 'Maya Chen',
      roleLabel: 'Community Host',
      avatarHex: '#0F766E',
      bio: 'Fictional hardware tinkerer hosting weekly maker demos.',
    ),
    DemoPersona(
      id: 'demo-p2',
      handle: '@alex_river',
      displayName: 'Alex Rivera',
      roleLabel: 'Member',
      avatarHex: '#2563EB',
      bio: 'Fictional woodworker testing calm community spaces.',
    ),
    DemoPersona(
      id: 'demo-p3',
      handle: '@priya_makes',
      displayName: 'Priya Nair',
      roleLabel: 'Member',
      avatarHex: '#7C3AED',
      bio: 'Fictional textile maker sharing loom and dye experiments.',
    ),
  ];
  return DemoSnapshot(
    flavor: flavor,
    displayName: 'Northstar Maker Collective (Demo)',
    personas: personas,
    posts: [
      DemoPost(
        id: 'demo-post-1',
        authorId: personas[0].id,
        authorName: personas[0].displayName,
        authorHandle: personas[0].handle,
        spaceName: 'Show & Tell',
        title: 'Quiet workspace setup for weekend electronics projects',
        body:
            'Welcome to the neutral Refuge demo. This is sample data so you '
            'can see a space and a post. There is no sign-in yet, and nothing '
            'you do here is saved.',
        createdAt: DateTime.utc(2026, 11, 27, 18, 0),
      ),
      DemoPost(
        id: 'demo-post-2',
        authorId: personas[1].id,
        authorName: personas[1].displayName,
        authorHandle: personas[1].handle,
        spaceName: 'Workshop Notes',
        title: 'Checklist for organizing shared shop benches',
        body:
            'Sample discussion thread demonstrating isolated database storage '
            'and scheduled nightly resets.',
        createdAt: DateTime.utc(2026, 11, 27, 16, 45),
      ),
    ],
    calls: [
      DemoCall(
        id: 'demo-call-1',
        title: 'Saturday Maker Show & Tell',
        hostName: 'Maya Chen',
        startsAt: DateTime.utc(2026, 11, 29, 17, 0),
        roomCode: 'maker-showcase-demo',
      ),
    ],
    isOfflineFallback: true,
  );
}
