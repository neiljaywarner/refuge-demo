import 'dart:async';

import 'package:flutter/material.dart';
import 'package:refuge_core/refuge_core.dart';

/// Neutral web shell for the maker-collective demo.
///
/// BEMA colors, church framing, and production data stay out of this app.
class DemoApp extends StatelessWidget {
  /// Creates the shell. [client] is for tests; otherwise the app uses same-origin.
  const DemoApp({super.key, this.client});

  /// Snapshot client. Null means this app owns a same-origin client.
  final RefugeDemoApiClient? client;

  @override
  Widget build(BuildContext context) {
    return MaterialApp(
      title: DemoFlavor.demo.communityName,
      theme: ThemeData(
        colorScheme: ColorScheme.fromSeed(seedColor: const Color(0xFF0F766E)),
        useMaterial3: true,
      ),
      home: DemoShell(client: client),
    );
  }
}

/// Home, placeholder feed, and placeholder profile for the neutral demo.
class DemoShell extends StatefulWidget {
  /// Creates the shell around [client], or a same-origin client when omitted.
  const DemoShell({super.key, this.client});

  /// Optional injected API client.
  final RefugeDemoApiClient? client;

  @override
  State<DemoShell> createState() => _DemoShellState();
}

enum _Section { home, feed, profile }

class _DemoShellState extends State<DemoShell> {
  late final RefugeDemoApiClient _client;
  late final bool _ownsClient;
  late DemoSnapshot _snapshot;
  _Section _section = _Section.home;

  @override
  void initState() {
    super.initState();
    _ownsClient = widget.client == null;
    _client =
        widget.client ??
        RefugeDemoApiClient(baseUrl: '', flavor: DemoFlavor.demo);
    // The empty live snapshot used to leave this screen on the loading line.
    // Show the fixture space and post first, then replace them if the server
    // has rows.
    _snapshot = fallbackSnapshot(DemoFlavor.demo);
    unawaited(_loadSnapshot());
  }

  Future<void> _loadSnapshot() async {
    final next = await _client.fetchSnapshot();
    if (!mounted) return;
    setState(() => _snapshot = next);
  }

  @override
  void dispose() {
    if (_ownsClient) {
      _client.dispose();
    }
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: const Text('Northstar Maker Collective')),
      body: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          if (_snapshot.isOfflineFallback)
            const Padding(
              padding: EdgeInsets.all(12),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text('Offline preview'),
                  Text('Sample data, nothing is saved.'),
                ],
              ),
            ),
          Expanded(child: _sectionBody(_snapshot)),
        ],
      ),
      bottomNavigationBar: NavigationBar(
        selectedIndex: _section.index,
        onDestinationSelected: (index) {
          setState(() => _section = _Section.values[index]);
        },
        destinations: const [
          NavigationDestination(icon: Icon(Icons.home_outlined), label: 'Home'),
          NavigationDestination(
            icon: Icon(Icons.dynamic_feed_outlined),
            label: 'Feed',
          ),
          NavigationDestination(
            icon: Icon(Icons.person_outline),
            label: 'Profile',
          ),
        ],
      ),
    );
  }

  Widget _sectionBody(DemoSnapshot data) {
    switch (_section) {
      case _Section.home:
        return _Home(snapshot: data);
      case _Section.feed:
        return _Feed(snapshot: data);
      case _Section.profile:
        return _Profile(snapshot: data);
    }
  }
}

class _Home extends StatelessWidget {
  const _Home({required this.snapshot});

  final DemoSnapshot snapshot;

  @override
  Widget build(BuildContext context) {
    final call = snapshot.calls.isEmpty ? null : snapshot.calls.first;
    final post = snapshot.posts.isEmpty ? null : snapshot.posts.first;
    return ListView(
      padding: const EdgeInsets.all(16),
      children: [
        Text(
          snapshot.displayName,
          style: Theme.of(context).textTheme.headlineSmall,
        ),
        const SizedBox(height: 8),
        const Text('A calm place for fictional maker demos. No real members.'),
        if (post != null) ...[
          const SizedBox(height: 16),
          _PostCard(post: post),
        ],
        if (call != null) ...[
          const SizedBox(height: 16),
          _CallCard(call: call),
        ],
      ],
    );
  }
}

class _Feed extends StatelessWidget {
  const _Feed({required this.snapshot});

  final DemoSnapshot snapshot;

  @override
  Widget build(BuildContext context) {
    return ListView(
      padding: const EdgeInsets.all(16),
      children: [
        for (final post in snapshot.posts) ...[
          _PostCard(post: post),
          const SizedBox(height: 12),
        ],
      ],
    );
  }
}

class _Profile extends StatelessWidget {
  const _Profile({required this.snapshot});

  final DemoSnapshot snapshot;

  @override
  Widget build(BuildContext context) {
    return ListView(
      padding: const EdgeInsets.all(16),
      children: [
        for (final persona in snapshot.personas) ...[
          Text(persona.displayName),
          Text(persona.handle),
          Text(persona.roleLabel),
          Text(persona.bio),
          const SizedBox(height: 12),
        ],
      ],
    );
  }
}

class _PostCard extends StatelessWidget {
  const _PostCard({required this.post});

  final DemoPost post;

  @override
  Widget build(BuildContext context) {
    return InkWell(
      onTap: () {
        Navigator.of(context).push(
          MaterialPageRoute<void>(builder: (_) => _PostDetail(post: post)),
        );
      },
      child: Padding(
        padding: const EdgeInsets.symmetric(vertical: 4),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(
              post.spaceName,
              style: Theme.of(context).textTheme.titleMedium,
            ),
            Text(post.title),
            Text(post.body),
          ],
        ),
      ),
    );
  }
}

class _CallCard extends StatelessWidget {
  const _CallCard({required this.call});

  final DemoCall call;

  @override
  Widget build(BuildContext context) {
    return InkWell(
      onTap: () {
        Navigator.of(context).push(
          MaterialPageRoute<void>(builder: (_) => _CallDetail(call: call)),
        );
      },
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [Text(call.title), Text(call.hostName)],
      ),
    );
  }
}

class _PostDetail extends StatelessWidget {
  const _PostDetail({required this.post});

  final DemoPost post;

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: Text(post.spaceName)),
      body: ListView(
        padding: const EdgeInsets.all(16),
        children: [
          Text(post.title, style: Theme.of(context).textTheme.titleLarge),
          const SizedBox(height: 8),
          Text(post.authorName),
          Text(post.authorHandle),
          const SizedBox(height: 16),
          Text(post.body),
        ],
      ),
    );
  }
}

class _CallDetail extends StatelessWidget {
  const _CallDetail({required this.call});

  final DemoCall call;

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: const Text('Upcoming gathering')),
      body: ListView(
        padding: const EdgeInsets.all(16),
        children: [
          Text(call.title, style: Theme.of(context).textTheme.titleLarge),
          const SizedBox(height: 8),
          Text(call.hostName),
          Text('Starts ${call.startsAt.toUtc().toIso8601String()}'),
          const SizedBox(height: 16),
          const Text(
            'This is a sample upcoming gathering. Video calls are not in this demo yet.',
          ),
        ],
      ),
    );
  }
}
