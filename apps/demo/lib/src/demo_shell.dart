import 'dart:async';
import 'dart:convert';

import 'package:flutter/material.dart';
import 'package:refuge_core/refuge_core.dart';

import 'browser_storage_stub.dart'
    if (dart.library.js_interop) 'browser_storage_web.dart'
    as browser_storage;
import 'demo_keys.dart';

/// Persistence adapter for visitor-created demo items across browser reloads.
class DemoLocalStore {
  /// Uses browser `localStorage` on web and fallback memory storage elsewhere.
  DemoLocalStore.browser() : _backing = null;

  /// Uses an isolated in-memory map so widget tests stay deterministic.
  DemoLocalStore.memory([Map<String, String>? initial])
    : _backing = initial ?? <String, String>{};

  static const _postsKey = 'refuge_demo_posts_v1';

  final Map<String, String>? _backing;

  String? _read(String key) {
    final map = _backing;
    if (map != null) return map[key];
    return browser_storage.readStorageValue(key);
  }

  void _write(String key, String value) {
    final map = _backing;
    if (map != null) {
      map[key] = value;
      return;
    }
    browser_storage.writeStorageValue(key, value);
  }

  /// Loads visitor-authored posts saved in this store.
  List<DemoPost> loadVisitorPosts() {
    final raw = _read(_postsKey);
    if (raw == null || raw.isEmpty) return const [];
    try {
      final decoded = jsonDecode(raw);
      if (decoded is! List<dynamic>) return const [];
      return [
        for (final item in decoded.whereType<Map<String, dynamic>>())
          DemoPost.fromJson(item),
      ];
    } catch (_) {
      return const [];
    }
  }

  /// Persists visitor-authored posts cleanly as JSON.
  void saveVisitorPosts(List<DemoPost> posts) {
    final encoded = jsonEncode([
      for (final post in posts)
        <String, Object?>{
          'id': post.id,
          'authorId': post.authorId,
          'authorName': post.authorName,
          'authorHandle': post.authorHandle,
          'spaceName': post.spaceName,
          'title': post.title,
          'body': post.body,
          'createdAt': post.createdAt.toUtc().toIso8601String(),
        },
    ]);
    _write(_postsKey, encoded);
  }
}

/// Neutral web shell for the maker-collective demo.
///
/// BEMA colors, church framing, and production data stay out of this app.
class DemoApp extends StatelessWidget {
  /// Creates the shell. [client] and [store] are optional overrides for tests.
  const DemoApp({super.key, this.client, this.store});

  /// Snapshot client. Null means this app owns a same-origin client.
  final RefugeDemoApiClient? client;

  /// Persistence adapter for visitor-authored posts. Null uses browser storage.
  final DemoLocalStore? store;

  @override
  Widget build(BuildContext context) {
    return MaterialApp(
      title: DemoFlavor.demo.communityName,
      debugShowCheckedModeBanner: false,
      theme: ThemeData(
        colorScheme: ColorScheme.fromSeed(seedColor: const Color(0xFF0F766E)),
        useMaterial3: true,
      ),
      home: DemoShell(client: client, store: store),
    );
  }
}

/// Home, feed, and profile shell for the neutral demo.
class DemoShell extends StatefulWidget {
  /// Creates the shell around optional [client] and [store] overrides.
  const DemoShell({super.key, this.client, this.store});

  /// Optional injected API client.
  final RefugeDemoApiClient? client;

  /// Optional persistence store for reload survival across tests or web runs.
  final DemoLocalStore? store;

  @override
  State<DemoShell> createState() => _DemoShellState();
}

enum _Section { home, feed, profile }

class _DemoShellState extends State<DemoShell> {
  late final RefugeDemoApiClient _client;
  late final bool _ownsClient;
  late final DemoLocalStore _store;
  late final TextEditingController _postController;
  late DemoSnapshot _snapshot;
  List<DemoPost> _visitorPosts = const [];
  _Section _section = _Section.home;

  @override
  void initState() {
    super.initState();
    _ownsClient = widget.client == null;
    _client =
        widget.client ??
        RefugeDemoApiClient(baseUrl: '', flavor: DemoFlavor.demo);
    _store = widget.store ?? DemoLocalStore.browser();
    _postController = TextEditingController();
    _visitorPosts = _store.loadVisitorPosts();
    // Show the fixture space and post first, then replace them if the server
    // returns live rows while keeping visitor-authored posts pinned on top.
    _snapshot = _withVisitorPosts(fallbackSnapshot(DemoFlavor.demo));
    unawaited(_loadSnapshot());
  }

  DemoSnapshot _withVisitorPosts(DemoSnapshot base) {
    final existingIds = {for (final post in _visitorPosts) post.id};
    final mergedPosts = <DemoPost>[
      ..._visitorPosts,
      for (final post in base.posts)
        if (!existingIds.contains(post.id)) post,
    ];
    return DemoSnapshot(
      flavor: base.flavor,
      displayName: base.displayName,
      personas: base.personas,
      posts: mergedPosts,
      calls: base.calls,
      isOfflineFallback: base.isOfflineFallback,
    );
  }

  Future<void> _loadSnapshot() async {
    final next = await _client.fetchSnapshot();
    if (!mounted) return;
    setState(() => _snapshot = _withVisitorPosts(next));
  }

  void _submitVisitorPost() {
    final text = _postController.text.trim();
    if (text.isEmpty) return;
    final newPost = DemoPost(
      id: 'visitor-${DateTime.now().microsecondsSinceEpoch}',
      authorId: 'visitor',
      authorName: 'Demo Visitor',
      authorHandle: '@visitor',
      spaceName: 'Show & Tell',
      title: text,
      body: 'Shared in Show & Tell · saved in this browser.',
      createdAt: DateTime.now().toUtc(),
    );
    final updatedVisitorPosts = [newPost, ..._visitorPosts];
    _store.saveVisitorPosts(updatedVisitorPosts);
    _postController.clear();
    setState(() {
      _visitorPosts = updatedVisitorPosts;
      _snapshot = _snapshot.prependPost(newPost);
    });
  }

  @override
  void dispose() {
    _postController.dispose();
    if (_ownsClient) {
      _client.dispose();
    }
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: const Text(
          'Northstar Maker Collective',
          key: DemoKeys.collectiveTitle,
        ),
      ),
      body: _sectionBody(_snapshot),
      bottomNavigationBar: NavigationBar(
        selectedIndex: _section.index,
        onDestinationSelected: (index) {
          setState(() => _section = _Section.values[index]);
        },
        destinations: const [
          NavigationDestination(
            icon: Icon(Icons.home_outlined, key: DemoKeys.homeTab),
            label: 'Home',
          ),
          NavigationDestination(
            icon: Icon(Icons.dynamic_feed_outlined, key: DemoKeys.feedTab),
            label: 'Feed',
          ),
          NavigationDestination(
            icon: Icon(Icons.person_outline, key: DemoKeys.profileTab),
            label: 'Profile',
          ),
        ],
      ),
    );
  }

  Widget _sectionBody(DemoSnapshot data) {
    switch (_section) {
      case _Section.home:
        return _Home(
          snapshot: data,
          postController: _postController,
          onSubmitPost: _submitVisitorPost,
        );
      case _Section.feed:
        return _Feed(snapshot: data);
      case _Section.profile:
        return _Profile(snapshot: data);
    }
  }
}

class _Home extends StatelessWidget {
  const _Home({
    required this.snapshot,
    required this.postController,
    required this.onSubmitPost,
  });

  final DemoSnapshot snapshot;
  final TextEditingController postController;
  final VoidCallback onSubmitPost;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final call = snapshot.calls.isEmpty ? null : snapshot.calls.first;
    final spaceOrder = <String>[];
    for (final post in snapshot.posts) {
      if (!spaceOrder.contains(post.spaceName)) {
        spaceOrder.add(post.spaceName);
      }
    }
    if (spaceOrder.remove('Show & Tell')) {
      spaceOrder.insert(0, 'Show & Tell');
    }
    final postsBySpace = <String, List<DemoPost>>{};
    for (final post in snapshot.posts) {
      postsBySpace.putIfAbsent(post.spaceName, () => []).add(post);
    }

    return SingleChildScrollView(
      padding: const EdgeInsets.fromLTRB(16, 10, 16, 16),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Card(
            elevation: 0,
            color: theme.colorScheme.primaryContainer.withValues(alpha: 0.35),
            child: Padding(
              padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 10),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Wrap(
                    spacing: 8,
                    runSpacing: 4,
                    crossAxisAlignment: WrapCrossAlignment.center,
                    children: [
                      Text(
                        snapshot.displayName,
                        style: theme.textTheme.titleLarge,
                      ),
                      if (snapshot.isOfflineFallback)
                        Container(
                          padding: const EdgeInsets.symmetric(
                            horizontal: 8,
                            vertical: 2,
                          ),
                          decoration: BoxDecoration(
                            color: theme.colorScheme.surfaceContainerHighest,
                            borderRadius: BorderRadius.circular(999),
                          ),
                          child: Text(
                            'Offline preview',
                            style: theme.textTheme.labelSmall,
                          ),
                        ),
                    ],
                  ),
                  if (snapshot.isOfflineFallback) ...[
                    const SizedBox(height: 2),
                    Text(
                      'Sample data, saved in this browser only.',
                      style: theme.textTheme.bodySmall,
                    ),
                  ],
                  const SizedBox(height: 4),
                  const Text(
                    'A calm place for fictional maker demos. No real members.',
                  ),
                ],
              ),
            ),
          ),
          const SizedBox(height: 10),
          Card(
            elevation: 0,
            shape: RoundedRectangleBorder(
              borderRadius: BorderRadius.circular(12),
              side: BorderSide(color: theme.colorScheme.outlineVariant),
            ),
            child: Padding(
              padding: const EdgeInsets.all(12),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  TextField(
                    key: DemoKeys.postInput,
                    controller: postController,
                    minLines: 1,
                    maxLines: 2,
                    textInputAction: TextInputAction.send,
                    onSubmitted: (_) => onSubmitPost(),
                    decoration: const InputDecoration(
                      isDense: true,
                      labelText: 'Share a note in Show & Tell',
                      hintText: 'Share a quick build note...',
                      border: OutlineInputBorder(),
                    ),
                  ),
                  const SizedBox(height: 8),
                  Align(
                    alignment: Alignment.centerRight,
                    child: FilledButton.icon(
                      key: DemoKeys.postSubmit,
                      onPressed: onSubmitPost,
                      icon: const Icon(Icons.send_outlined),
                      label: const Text('Post update'),
                    ),
                  ),
                ],
              ),
            ),
          ),
          if (snapshot.personas.isNotEmpty) ...[
            const SizedBox(height: 12),
            Text('Members', style: theme.textTheme.titleSmall),
            const SizedBox(height: 6),
            SingleChildScrollView(
              scrollDirection: Axis.horizontal,
              child: Row(
                children: [
                  for (final persona in snapshot.personas) ...[
                    Padding(
                      padding: const EdgeInsets.only(right: 12),
                      child: Column(
                        mainAxisSize: MainAxisSize.min,
                        children: [
                          CircleAvatar(child: Text(persona.initials)),
                          const SizedBox(height: 4),
                          Text(
                            persona.displayName,
                            style: theme.textTheme.labelSmall,
                          ),
                        ],
                      ),
                    ),
                  ],
                ],
              ),
            ),
          ],
          for (final spaceName in spaceOrder) ...[
            const SizedBox(height: 12),
            Row(
              children: [
                Icon(
                  Icons.forum_outlined,
                  size: 18,
                  color: theme.colorScheme.primary,
                ),
                const SizedBox(width: 8),
                Expanded(
                  child: Text(spaceName, style: theme.textTheme.titleMedium),
                ),
              ],
            ),
            const SizedBox(height: 6),
            for (final post in postsBySpace[spaceName] ?? const <DemoPost>[])
              _PostCard(post: post),
          ],
          if (call != null) ...[
            const SizedBox(height: 8),
            _CallCard(call: call),
          ],
        ],
      ),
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
        for (final post in snapshot.posts)
          _PostCard(post: post, showSpaceName: true),
      ],
    );
  }
}

class _Profile extends StatelessWidget {
  const _Profile({required this.snapshot});

  final DemoSnapshot snapshot;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    return ListView(
      padding: const EdgeInsets.all(16),
      children: [
        for (final persona in snapshot.personas)
          Card(
            margin: const EdgeInsets.only(bottom: 12),
            child: Padding(
              padding: const EdgeInsets.all(14),
              child: Row(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  CircleAvatar(child: Text(persona.initials)),
                  const SizedBox(width: 12),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          persona.displayName,
                          style: theme.textTheme.titleSmall,
                        ),
                        Text(persona.handle),
                        Text(
                          persona.roleLabel,
                          style: theme.textTheme.labelMedium?.copyWith(
                            color: theme.colorScheme.primary,
                          ),
                        ),
                        const SizedBox(height: 4),
                        Text(persona.bio),
                      ],
                    ),
                  ),
                ],
              ),
            ),
          ),
      ],
    );
  }
}

class _PostCard extends StatelessWidget {
  const _PostCard({required this.post, this.showSpaceName = false});

  final DemoPost post;
  final bool showSpaceName;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    return Card(
      key: DemoKeys.postCard(post.id),
      margin: const EdgeInsets.only(bottom: 8),
      clipBehavior: Clip.antiAlias,
      child: InkWell(
        onTap: () {
          Navigator.of(context).push(
            MaterialPageRoute<void>(builder: (_) => _PostDetail(post: post)),
          );
        },
        child: Padding(
          padding: const EdgeInsets.all(12),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              if (showSpaceName) ...[
                Text(
                  post.spaceName,
                  style: theme.textTheme.labelMedium?.copyWith(
                    color: theme.colorScheme.primary,
                  ),
                ),
                const SizedBox(height: 4),
              ],
              Text(post.title, style: theme.textTheme.titleSmall),
              const SizedBox(height: 4),
              Text(post.body),
              const SizedBox(height: 6),
              Text(
                '${post.authorName} · ${post.authorHandle}',
                style: theme.textTheme.bodySmall?.copyWith(
                  color: theme.colorScheme.onSurfaceVariant,
                ),
              ),
            ],
          ),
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
    return Card(
      key: DemoKeys.callCard(call.id),
      clipBehavior: Clip.antiAlias,
      child: ListTile(
        dense: true,
        leading: const Icon(Icons.videocam_outlined),
        title: Text(call.title),
        subtitle: Text(call.hostName),
        onTap: () {
          Navigator.of(context).push(
            MaterialPageRoute<void>(builder: (_) => _CallDetail(call: call)),
          );
        },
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
