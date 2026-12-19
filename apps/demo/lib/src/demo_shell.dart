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
  DemoLocalStore.memory([Map<String, String>? initial]) : _backing = initial ?? <String, String>{};

  static const _postsKey = 'refuge_demo_posts_v1';
  static const _dmsKey = 'refuge_demo_dms_v1';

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
        for (final item in decoded.whereType<Map<String, dynamic>>()) DemoPost.fromJson(item),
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

  /// Loads visitor-authored direct messages saved in this store.
  List<DemoDirectMessage> loadDirectMessages() {
    final raw = _read(_dmsKey);
    if (raw == null || raw.isEmpty) return const [];
    try {
      final decoded = jsonDecode(raw);
      if (decoded is! List<dynamic>) return const [];
      return [
        for (final item in decoded.whereType<Map<String, dynamic>>())
          DemoDirectMessage.fromJson(item),
      ];
    } catch (_) {
      return const [];
    }
  }

  /// Persists visitor-authored direct messages cleanly as JSON.
  void saveDirectMessages(List<DemoDirectMessage> messages) {
    final encoded = jsonEncode([for (final message in messages) message.toJson()]);
    _write(_dmsKey, encoded);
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
  Widget build(BuildContext context) => MaterialApp(
    title: DemoFlavor.demo.communityName,
    debugShowCheckedModeBanner: false,
    theme: ThemeData(
      colorScheme: ColorScheme.fromSeed(seedColor: const Color(0xFF0F766E)),
      useMaterial3: true,
    ),
    home: DemoShell(client: client, store: store),
  );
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
  late final TextEditingController _dmController;
  late DemoSnapshot _snapshot;
  List<DemoPost> _visitorPosts = const [];
  List<DemoDirectMessage> _directMessages = const [];
  String? _dmRecipientId;
  _Section _section = .home;

  @override
  void initState() {
    super.initState();
    _ownsClient = widget.client == null;
    _client = widget.client ?? RefugeDemoApiClient(baseUrl: '', flavor: .demo);
    _store = widget.store ?? DemoLocalStore.browser();
    _postController = TextEditingController();
    _dmController = TextEditingController();
    _visitorPosts = _store.loadVisitorPosts();
    _directMessages = _store.loadDirectMessages();
    // Show the fixture space and post first, then replace them if the server
    // returns live rows while keeping visitor-authored posts pinned on top.
    _snapshot = _withVisitorPosts(fallbackSnapshot(.demo));
    if (_snapshot.personas.isNotEmpty) {
      _dmRecipientId = _snapshot.personas.first.id;
    }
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
      features: base.features,
    );
  }

  Future<void> _loadSnapshot() async {
    final next = await _client.fetchSnapshot();
    if (!mounted) return;
    setState(() {
      _snapshot = _withVisitorPosts(next);
      if (_dmRecipientId == null && _snapshot.personas.isNotEmpty) {
        _dmRecipientId = _snapshot.personas.first.id;
      }
    });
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

  void _submitDirectMessage() {
    final body = _dmController.text.trim();
    final recipientId = _dmRecipientId;
    if (body.isEmpty || recipientId == null) return;
    final recipient = _snapshot.personas.firstWhere((persona) => persona.id == recipientId);
    final message = DemoDirectMessage(
      id: 'dm-${DateTime.now().microsecondsSinceEpoch}',
      recipientId: recipient.id,
      recipientName: recipient.displayName,
      body: body,
      createdAt: DateTime.now().toUtc(),
    );
    final updated = [message, ..._directMessages];
    _store.saveDirectMessages(updated);
    _dmController.clear();
    setState(() => _directMessages = updated);
  }

  @override
  void dispose() {
    _postController.dispose();
    _dmController.dispose();
    if (_ownsClient) {
      _client.dispose();
    }
    super.dispose();
  }

  @override
  Widget build(BuildContext context) => Scaffold(
    appBar: AppBar(title: const Text('Northstar Maker Collective', key: DemoKeys.collectiveTitle)),
    body: _sectionBody(_snapshot),
    bottomNavigationBar: NavigationBar(
      selectedIndex: _section.index,
      onDestinationSelected: (index) => setState(() => _section = _Section.values[index]),
      destinations: [
        NavigationDestination(
          icon: Semantics(
            identifier: DemoKeys.navHomeId,
            label: 'Home',
            button: true,
            child: const Icon(Icons.home_outlined, key: DemoKeys.homeTab),
          ),
          label: 'Home',
        ),
        NavigationDestination(
          icon: Semantics(
            identifier: DemoKeys.navFeedId,
            label: 'Feed',
            button: true,
            child: const Icon(Icons.dynamic_feed_outlined, key: DemoKeys.feedTab),
          ),
          label: 'Feed',
        ),
        NavigationDestination(
          icon: Semantics(
            identifier: DemoKeys.navProfileId,
            label: 'Profile',
            button: true,
            child: const Icon(Icons.person_outline, key: DemoKeys.profileTab),
          ),
          label: 'Profile',
        ),
      ],
    ),
  );

  Widget _sectionBody(DemoSnapshot data) => switch (_section) {
    .home => _Home(
      snapshot: data,
      postController: _postController,
      onSubmitPost: _submitVisitorPost,
      dmController: _dmController,
      directMessages: _directMessages,
      dmRecipientId: _dmRecipientId,
      onDmRecipientChanged: (id) => setState(() => _dmRecipientId = id),
      onSubmitDirectMessage: _submitDirectMessage,
    ),
    .feed => _Feed(snapshot: data),
    .profile => _Profile(snapshot: data),
  };
}

class _Home extends StatelessWidget {
  const _Home({
    required this.snapshot,
    required this.postController,
    required this.onSubmitPost,
    required this.dmController,
    required this.directMessages,
    required this.dmRecipientId,
    required this.onDmRecipientChanged,
    required this.onSubmitDirectMessage,
  });

  final DemoSnapshot snapshot;
  final TextEditingController postController;
  final VoidCallback onSubmitPost;
  final TextEditingController dmController;
  final List<DemoDirectMessage> directMessages;
  final String? dmRecipientId;
  final ValueChanged<String> onDmRecipientChanged;
  final VoidCallback onSubmitDirectMessage;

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
      padding: const .fromLTRB(16, 10, 16, 16),
      child: Column(
        crossAxisAlignment: .stretch,
        children: [
          Card(
            elevation: 0,
            color: theme.colorScheme.primaryContainer.withValues(alpha: 0.35),
            child: Padding(
              padding: const .symmetric(horizontal: 14, vertical: 10),
              child: Column(
                crossAxisAlignment: .start,
                children: [
                  Wrap(
                    spacing: 8,
                    runSpacing: 4,
                    crossAxisAlignment: .center,
                    children: [
                      Text(snapshot.displayName, style: theme.textTheme.titleLarge),
                      if (snapshot.isOfflineFallback)
                        Container(
                          padding: const .symmetric(horizontal: 8, vertical: 2),
                          decoration: BoxDecoration(
                            color: theme.colorScheme.surfaceContainerHighest,
                            borderRadius: .circular(999),
                          ),
                          child: Text('Offline preview', style: theme.textTheme.labelSmall),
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
                  const Text('A calm place for fictional maker demos. No real members.'),
                ],
              ),
            ),
          ),
          const SizedBox(height: 10),
          if (snapshot.features.community) ...[
            Card(
              elevation: 0,
              shape: RoundedRectangleBorder(
                borderRadius: .circular(12),
                side: BorderSide(color: theme.colorScheme.outlineVariant),
              ),
              child: Padding(
                padding: const .all(12),
                child: Column(
                  crossAxisAlignment: .stretch,
                  children: [
                    Semantics(
                      identifier: DemoKeys.composerInputId,
                      textField: true,
                      label: 'Share a note in Show & Tell',
                      child: TextField(
                        key: DemoKeys.postInput,
                        controller: postController,
                        minLines: 1,
                        maxLines: 2,
                        textInputAction: .send,
                        onSubmitted: (_) => onSubmitPost(),
                        decoration: const InputDecoration(
                          isDense: true,
                          labelText: 'Share a note in Show & Tell',
                          hintText: 'Share a quick build note...',
                          border: OutlineInputBorder(),
                        ),
                      ),
                    ),
                    const SizedBox(height: 8),
                    Align(
                      alignment: .centerRight,
                      child: Semantics(
                        identifier: DemoKeys.composerSubmitId,
                        button: true,
                        label: 'Post update',
                        child: FilledButton.icon(
                          key: DemoKeys.postSubmit,
                          onPressed: onSubmitPost,
                          icon: const Icon(Icons.send_outlined),
                          label: const Text('Post update'),
                        ),
                      ),
                    ),
                  ],
                ),
              ),
            ),
          ],
          if (snapshot.personas.isNotEmpty) ...[
            const SizedBox(height: 12),
            Text('Members', style: theme.textTheme.titleSmall),
            const SizedBox(height: 6),
            SingleChildScrollView(
              scrollDirection: .horizontal,
              child: Row(
                children: [
                  for (final persona in snapshot.personas) ...[
                    Padding(
                      padding: const .only(right: 12),
                      child: Column(
                        mainAxisSize: .min,
                        children: [
                          CircleAvatar(child: Text(persona.initials)),
                          const SizedBox(height: 4),
                          Text(persona.displayName, style: theme.textTheme.labelSmall),
                        ],
                      ),
                    ),
                  ],
                ],
              ),
            ),
            if (snapshot.features.directMessagesEnabled) ...[
              const SizedBox(height: 10),
              Card(
                elevation: 0,
                shape: RoundedRectangleBorder(
                  borderRadius: .circular(12),
                  side: BorderSide(color: theme.colorScheme.outlineVariant),
                ),
                child: Padding(
                  padding: const .all(12),
                  child: Column(
                    crossAxisAlignment: .stretch,
                    children: [
                      Text('Direct Messages', style: theme.textTheme.titleSmall),
                      const SizedBox(height: 6),
                      Text('Write a direct message', style: theme.textTheme.bodySmall),
                      const SizedBox(height: 8),
                      Wrap(
                        spacing: 6,
                        runSpacing: 6,
                        children: [
                          for (final persona in snapshot.personas)
                            ChoiceChip(
                              key: DemoKeys.dmRecipient(persona.id),
                              label: Text('To ${persona.displayName}'),
                              selected: dmRecipientId == persona.id,
                              onSelected: (_) => onDmRecipientChanged(persona.id),
                            ),
                        ],
                      ),
                      const SizedBox(height: 8),
                      Semantics(
                        identifier: DemoKeys.dmInputId,
                        textField: true,
                        label: 'Message',
                        child: TextField(
                          key: DemoKeys.dmInput,
                          controller: dmController,
                          minLines: 1,
                          maxLines: 2,
                          textInputAction: .send,
                          onSubmitted: (_) => onSubmitDirectMessage(),
                          decoration: const InputDecoration(
                            isDense: true,
                            labelText: 'Message',
                            hintText: 'Say hello to a fictional member...',
                            border: OutlineInputBorder(),
                          ),
                        ),
                      ),
                      const SizedBox(height: 8),
                      Align(
                        alignment: .centerRight,
                        child: Semantics(
                          identifier: DemoKeys.dmSubmitId,
                          button: true,
                          label: 'Send message',
                          child: FilledButton.icon(
                            key: DemoKeys.dmSubmit,
                            onPressed: onSubmitDirectMessage,
                            icon: const Icon(Icons.mail_outline),
                            label: const Text('Send message'),
                          ),
                        ),
                      ),
                      for (final message in directMessages) ...[
                        const SizedBox(height: 8),
                        ListTile(
                          contentPadding: .zero,
                          dense: true,
                          title: Text(message.body),
                          subtitle: Text('To ${message.recipientName}'),
                        ),
                      ],
                    ],
                  ),
                ),
              ),
            ],
          ],
          if (snapshot.features.community)
            for (final spaceName in spaceOrder) ...[
              const SizedBox(height: 12),
              Row(
                children: [
                  Icon(Icons.forum_outlined, size: 18, color: theme.colorScheme.primary),
                  const SizedBox(width: 8),
                  Expanded(child: Text(spaceName, style: theme.textTheme.titleMedium)),
                ],
              ),
              const SizedBox(height: 6),
              for (final post in postsBySpace[spaceName] ?? const <DemoPost>[])
                _PostCard(post: post),
            ],
          if (snapshot.features.calls && call != null) ...[
            const SizedBox(height: 8),
            _CallCard(call: call),
          ],
          const SizedBox(height: 10),
          const _ProposedOfferCard(),
        ],
      ),
    );
  }
}

class _Feed extends StatelessWidget {
  const _Feed({required this.snapshot});

  final DemoSnapshot snapshot;

  @override
  Widget build(BuildContext context) => snapshot.features.community
      ? ListView(
          padding: const .all(16),
          children: [for (final post in snapshot.posts) _PostCard(post: post, showSpaceName: true)],
        )
      : const Center(child: Text('Community feed is disabled for this tenant.'));
}

class _Profile extends StatelessWidget {
  const _Profile({required this.snapshot});

  final DemoSnapshot snapshot;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    return ListView(
      padding: const .all(16),
      children: [
        for (final persona in snapshot.personas)
          Card(
            margin: const .only(bottom: 12),
            child: Padding(
              padding: const .all(14),
              child: Row(
                crossAxisAlignment: .start,
                children: [
                  CircleAvatar(child: Text(persona.initials)),
                  const SizedBox(width: 12),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: .start,
                      children: [
                        Text(persona.displayName, style: theme.textTheme.titleSmall),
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
      margin: const .only(bottom: 8),
      clipBehavior: .antiAlias,
      child: InkWell(
        onTap: () => Navigator.of(
          context,
        ).push(MaterialPageRoute<void>(builder: (_) => _PostDetail(post: post))),
        child: Padding(
          padding: const .all(12),
          child: Column(
            crossAxisAlignment: .start,
            children: [
              if (showSpaceName) ...[
                Text(
                  post.spaceName,
                  style: theme.textTheme.labelMedium?.copyWith(color: theme.colorScheme.primary),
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
  Widget build(BuildContext context) => Card(
    key: DemoKeys.callCard(call.id),
    clipBehavior: .antiAlias,
    child: ListTile(
      dense: true,
      leading: const Icon(Icons.videocam_outlined),
      title: Text(call.title),
      subtitle: Text(call.hostName),
      onTap: () => Navigator.of(
        context,
      ).push(MaterialPageRoute<void>(builder: (_) => _CallDetail(call: call))),
    ),
  );
}

class _ProposedOfferCard extends StatelessWidget {
  const _ProposedOfferCard();

  @override
  Widget build(BuildContext context) => Card(
    child: Padding(
      padding: const .all(14),
      child: Column(
        crossAxisAlignment: .start,
        children: [
          Row(
            children: [
              const Icon(Icons.auto_awesome_outlined, size: 18),
              const SizedBox(width: 8),
              Expanded(
                child: Text(ProposedOffer.headline, style: Theme.of(context).textTheme.titleSmall),
              ),
            ],
          ),
          const SizedBox(height: 6),
          const Text(ProposedOffer.disclaimer),
          const SizedBox(height: 10),
          Semantics(
            identifier: DemoKeys.pilotCtaId,
            button: true,
            label: ProposedOffer.pilotCtaLabel,
            child: FilledButton.tonal(
              key: DemoKeys.pilotCta,
              onPressed: () => ScaffoldMessenger.of(context)
                ..hideCurrentSnackBar()
                ..showSnackBar(const SnackBar(content: Text(ProposedOffer.comingSoonSnackbar))),
              child: const Text(ProposedOffer.pilotCtaLabel),
            ),
          ),
        ],
      ),
    ),
  );
}

class _PostDetail extends StatelessWidget {
  const _PostDetail({required this.post});

  final DemoPost post;

  @override
  Widget build(BuildContext context) => Scaffold(
    appBar: AppBar(title: Text(post.spaceName)),
    body: ListView(
      padding: const .all(16),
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

class _CallDetail extends StatelessWidget {
  const _CallDetail({required this.call});

  final DemoCall call;

  @override
  Widget build(BuildContext context) => Scaffold(
    appBar: AppBar(title: const Text('Upcoming gathering')),
    body: ListView(
      padding: const .all(16),
      children: [
        Text(call.title, style: Theme.of(context).textTheme.titleLarge),
        const SizedBox(height: 8),
        Text(call.hostName),
        Text('Starts ${call.startsAt.toUtc().toIso8601String()}'),
        const SizedBox(height: 16),
        const Text('This is a sample upcoming gathering. Video calls are not in this demo yet.'),
      ],
    ),
  );
}
