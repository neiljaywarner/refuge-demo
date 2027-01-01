import 'dart:async';
import 'dart:convert';

import 'package:flutter/material.dart';
import 'package:refuge_core/refuge_core.dart';
import 'package:refuge_ui/refuge_ui.dart';

import 'club_auth/club_gate.dart';
import 'browser_storage_stub.dart'
    if (dart.library.js_interop) 'browser_storage_web.dart'
    as browser_storage;
import 'demo_keys.dart';
import 'browser_path_stub.dart'
    if (dart.library.js_interop) 'browser_path_web.dart'
    as browser_path;
import 'demo_entry_widgets.dart';
import 'demo_event_copy.dart';
import 'demo_moderation_preview.dart';
import 'demo_preview_seed.dart';
import 'demo_route.dart';
import 'demo_presets.dart';
import 'guided_demo_tour_card.dart';
import 'kpop_club_preset_extras.dart';
import 'music_club_listening_party.dart';
import 'refuge_preteen_safety_preview.dart';
import 'standalone_entry_config.dart';

/// Persistence adapter for visitor-created demo items across browser reloads.
class DemoLocalStore {
  /// Uses browser `localStorage` on web and fallback memory storage elsewhere.
  DemoLocalStore.browser() : _backing = null;

  /// Uses an isolated in-memory map so widget tests stay deterministic.
  DemoLocalStore.memory([Map<String, String>? initial]) : _backing = initial ?? <String, String>{};

  static const _postsKey = 'refuge_demo_posts_v1';
  static const _dmsKey = 'refuge_demo_dms_v1';

  final Map<String, String>? _backing;

  static String _scopedKey(String base, String scopeKey) {
    final normalized = scopeKey.trim().toLowerCase();
    if (normalized.isEmpty || normalized == DemoPreset.maker.slug) return base;
    return '$base:$normalized';
  }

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

  /// Loads visitor-authored posts saved in this store for [scopeKey].
  List<DemoPost> loadVisitorPosts({String scopeKey = 'maker'}) {
    final raw = _read(_scopedKey(_postsKey, scopeKey));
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

  /// Persists visitor-authored posts cleanly as JSON under [scopeKey], preserving [DemoPost.spaceId].
  void saveVisitorPosts(List<DemoPost> posts, {String scopeKey = 'maker'}) => _write(
    _scopedKey(_postsKey, scopeKey),
    jsonEncode([for (final post in posts) post.toJson()]),
  );

  /// Loads visitor-authored direct messages saved in this store for [scopeKey].
  List<DemoDirectMessage> loadDirectMessages({String scopeKey = 'maker'}) {
    final raw = _read(_scopedKey(_dmsKey, scopeKey));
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

  /// Persists visitor-authored direct messages cleanly as JSON under [scopeKey].
  void saveDirectMessages(List<DemoDirectMessage> messages, {String scopeKey = 'maker'}) => _write(
    _scopedKey(_dmsKey, scopeKey),
    jsonEncode([for (final message in messages) message.toJson()]),
  );
}

/// Neutral web shell for the maker-collective demo and vertical preset previews (`#171`, `#160`).
///
/// BEMA colors, church framing, and production data stay out of this app.
class DemoApp extends StatefulWidget {
  /// Creates the shell. [client], [store], [initialUri], and [initialPreset] are optional overrides.
  const DemoApp({
    super.key,
    this.client,
    this.store,
    this.clubAuth,
    this.clubMembership,
    this.clubSafety,
    this.initialUri,
    this.initialPreset,
    this.standaloneConfig,
  });

  /// Snapshot client. Null means this app owns a same-origin client.
  final RefugeDemoApiClient? client;

  /// Persistence adapter for visitor-authored posts. Null uses browser storage.
  final DemoLocalStore? store;

  /// Real sign-in client. Null uses the build's `FIREBASE_WEB_API_KEY`; with neither, the invite
  /// gate says member sign-in is not open yet.
  final FirebaseAuthRestClient? clubAuth;

  /// Club server client. Null calls the same origin.
  final ClubMembershipClient? clubMembership;

  /// Posting and moderation client. Null calls the same origin.
  final ClubSafetyClient? clubSafety;

  /// Optional URI override for `?preset=` resolution in tests. Defaults to [Uri.base].
  final Uri? initialUri;

  /// Optional explicit preset override taking precedence over [initialUri].
  ///
  /// When set, this wins over [standaloneConfig] so tests can pin a preset.
  /// Standalone chrome still follows [standaloneConfig].
  final DemoPreset? initialPreset;

  /// Optional standalone launch decision. Null resolves from [initialUri] or [Uri.base].
  final StandaloneEntryConfig? standaloneConfig;

  @override
  State<DemoApp> createState() => _DemoAppState();
}

class _DemoAppState extends State<DemoApp> {
  late DemoPreset _preset;
  late StandaloneEntryConfig _standalone;
  late DemoRoute _route;

  static const _apiKey = String.fromEnvironment('FIREBASE_WEB_API_KEY');
  static const _refreshTokenKey = 'refuge_club_refresh_v1';

  late final FirebaseAuthRestClient? _clubAuth =
      widget.clubAuth ?? (_apiKey.isEmpty ? null : FirebaseAuthRestClient(apiKey: _apiKey));
  late final ClubMembershipClient _clubMembership = widget.clubMembership ?? ClubMembershipClient();
  late final ClubSafetyClient _clubSafety = widget.clubSafety ?? ClubSafetyClient();

  Widget _inviteGate() {
    void tryDemo() => _go(.demoMode, demoModePath);
    final auth = _clubAuth;
    if (auth == null) return InviteOnlyEntry(onTryDemo: tryDemo);
    return ClubGate(
      auth: auth,
      membership: _clubMembership,
      safety: _clubSafety,
      onTryDemo: tryDemo,
      readRefreshToken: () => browser_storage.readStorageValue(_refreshTokenKey),
      writeRefreshToken: (token) => browser_storage.writeStorageValue(_refreshTokenKey, token),
    );
  }

  DemoRoute _resolveRoute() {
    // A pinned preset (tests and embedders) bypasses path routing.
    if (widget.initialPreset != null) return const DemoRoute(.passthrough);
    return resolveDemoRoute(
      widget.initialUri ?? .base,
      dedicatedHost: _standalone.standaloneMode && _standalone.preset == .kpopClub,
    );
  }

  void _go(DemoRouteKind kind, String path) {
    browser_path.replaceBrowserPath(path);
    setState(() {
      _route = DemoRoute(kind);
      if (kind == .demoMode) _preset = .kpopClub;
    });
  }

  StandaloneEntryConfig _resolveStandalone() =>
      widget.standaloneConfig ?? .resolve(uri: widget.initialUri ?? .base);

  DemoPreset _resolvePreset() {
    if (widget.initialPreset != null) return widget.initialPreset!;
    if (_route.kind == .demoMode) return .kpopClub;
    final uri = widget.initialUri ?? .base;
    final query = uri.queryParameters['preset']?.trim();
    if (query != null && query.isNotEmpty) return .fromSlug(query);
    if (_standalone.standaloneMode) return _standalone.preset ?? .kpopClub;
    return .fromUri(uri);
  }

  @override
  void initState() {
    super.initState();
    _standalone = _resolveStandalone();
    _route = _resolveRoute();
    _preset = _resolvePreset();
    if (_route.canonicalPath case final path?) browser_path.replaceBrowserPath(path);
  }

  @override
  void didUpdateWidget(covariant DemoApp oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (oldWidget.initialPreset != widget.initialPreset ||
        oldWidget.initialUri != widget.initialUri ||
        oldWidget.standaloneConfig != widget.standaloneConfig) {
      _standalone = _resolveStandalone();
      _route = _resolveRoute();
      _preset = _resolvePreset();
    }
  }

  Widget _shell() {
    final demoMode = _route.kind == .demoMode;
    return DemoShell(
      client: widget.client,
      store: widget.store,
      preset: _preset,
      demoMode: demoMode,
      standaloneMode: demoMode || _standalone.standaloneMode,
      onSelectPreset: demoMode || _standalone.standaloneMode
          ? null
          : (next) {
              if (next == _preset) return;
              setState(() => _preset = next);
            },
    );
  }

  @override
  Widget build(BuildContext context) => MaterialApp(
    title: _preset.communityName,
    debugShowCheckedModeBanner: false,
    theme: ThemeData(colorScheme: .fromSeed(seedColor: _preset.seedColor), useMaterial3: true),
    home: switch (_route.kind) {
      .inviteGate => _inviteGate(),
      .demoMode => DemoModeScope(
        child: Column(
          children: [
            // Large text on short screens scrolls the banner instead of overflowing.
            Flexible(
              flex: 0,
              child: Builder(
                builder: (context) => ConstrainedBox(
                  constraints: BoxConstraints(maxHeight: MediaQuery.sizeOf(context).height * 0.3),
                  child: SingleChildScrollView(
                    child: DemoModeBanner(onRealSignIn: () => _go(.inviteGate, '/')),
                  ),
                ),
              ),
            ),
            Expanded(
              child: Builder(
                builder: (context) =>
                    MediaQuery.removePadding(context: context, removeTop: true, child: _shell()),
              ),
            ),
          ],
        ),
      ),
      .passthrough => _shell(),
    },
  );
}

/// Home, feed, and profile shell for the neutral demo and vertical presets.
class DemoShell extends StatefulWidget {
  /// Creates the shell around optional [client], [store], and [preset] overrides.
  const DemoShell({
    super.key,
    this.client,
    this.store,
    this.preset = .maker,
    this.onSelectPreset,
    this.standaloneMode = false,
    this.demoMode = false,
  });

  /// Optional injected API client.
  final RefugeDemoApiClient? client;

  /// Optional persistence store for reload survival across tests or web runs.
  final DemoLocalStore? store;

  /// Active vertical preset controlling copy, rhythm card, and isolated local persistence.
  final DemoPreset preset;

  /// Optional callback invoked when a visitor switches presets in-app.
  final ValueChanged<DemoPreset>? onSelectPreset;

  /// Hides developer chrome when the dedicated standalone host is active.
  final bool standaloneMode;

  /// Seeds sample moderation activity for the zero-login Demo Mode.
  final bool demoMode;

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
  AttachMediaOption? _pendingMedia;
  bool _rsvpConfirmed = false;
  String? _selectedSlotId;
  var _snapshotGeneration = 0;
  _Section _section = .home;
  final _moderation = DemoModerationPreview();
  final _safety = RefugePreteenSafetyPreview();
  SafetyModeration _safetyTools = .new();
  static const _visitorId = 'visitor';
  String? _selectedMoodId;
  var _hideSpoilers = true;
  final _revealedSpoilerIds = <String>{};

  @override
  void initState() {
    super.initState();
    _ownsClient = widget.client == null;
    _client = widget.client ?? RefugeDemoApiClient(baseUrl: '', flavor: .demo);
    _store = widget.store ?? DemoLocalStore.browser();
    _postController = TextEditingController();
    _dmController = TextEditingController();
    _loadPresetState(widget.preset);
  }

  @override
  void didUpdateWidget(covariant DemoShell oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (oldWidget.preset != widget.preset) {
      _postController.clear();
      _dmController.clear();
      _loadPresetState(widget.preset);
    }
  }

  void _loadPresetState(DemoPreset preset) {
    final generation = ++_snapshotGeneration;
    _visitorPosts = _store.loadVisitorPosts(scopeKey: preset.slug);
    _directMessages = _store.loadDirectMessages(scopeKey: preset.slug);
    _pendingMedia = null;
    _rsvpConfirmed = false;
    _selectedSlotId = null;
    _moderation.reset();
    _safety.reset();
    _safetyTools = .new(policy: preset.safetyPolicy);
    _selectedMoodId = null;
    _hideSpoilers = true;
    _revealedSpoilerIds.clear();
    // Show the fixture space and post first, then replace them if the server
    // returns live rows (for the default maker demo) while keeping visitor posts on top.
    _snapshot = _withVisitorPosts(preset.buildSnapshot());
    _dmRecipientId = _snapshot.personas.isNotEmpty ? _snapshot.personas.first.id : null;
    _safety.onBlur = null;
    if (widget.demoMode && preset == .kpopClub) _seedDemoPreview();
    if (!preset.isPresetPreview) {
      unawaited(_loadSnapshot(generation));
    }
  }

  void _seedDemoPreview() {
    final now = DateTime.now().toUtc();
    final teaser = demoTeaserPost(spaceName: _snapshot.posts.first.spaceName, now: now);
    _snapshot = _withPosts(_snapshot, [..._snapshot.posts, teaser]);
    seedDemoModeration(queue: _safety, tools: _safetyTools, teaser: teaser, now: now);
    _safety.onBlur = _blurSpoiler;
  }

  void _blurSpoiler(String id) {
    _safety.dismiss(id);
    _safetyTools.dismiss(kind: .post, targetId: id);
    _revealedSpoilerIds.remove(id);
    _hideSpoilers = true;
    _snapshot = _withPosts(_snapshot, [
      for (final post in _snapshot.posts) post.id == id ? blurredSpoilerCopy(post) : post,
    ]);
    _onModerationChanged();
  }

  DemoSnapshot _withPosts(DemoSnapshot base, List<DemoPost> posts) => DemoSnapshot(
    flavor: base.flavor,
    displayName: base.displayName,
    personas: base.personas,
    posts: posts,
    calls: base.calls,
    isOfflineFallback: base.isOfflineFallback,
    features: base.features,
  );

  DemoSnapshot _withVisitorPosts(DemoSnapshot base) {
    final existingIds = {for (final post in _visitorPosts) post.id};
    final mergedPosts = <DemoPost>[
      ..._visitorPosts,
      for (final post in base.posts)
        if (!existingIds.contains(post.id)) post,
    ];
    return _withPosts(base, mergedPosts);
  }

  Future<void> _loadSnapshot(int generation) async {
    final next = await _client.fetchSnapshot();
    if (!mounted || widget.preset.isPresetPreview || generation != _snapshotGeneration) return;
    setState(() {
      _snapshot = _withVisitorPosts(next);
      if (_dmRecipientId == null && _snapshot.personas.isNotEmpty) {
        _dmRecipientId = _snapshot.personas.first.id;
      }
    });
  }

  Future<void> _openAttachMediaSheet() async {
    final generation = _snapshotGeneration;
    final preset = widget.preset;
    final selected = await _showDemoAttachMediaSheet(context, preset);
    if (!mounted || selected == null) return;
    if (generation != _snapshotGeneration || widget.preset != preset) return;
    setState(() => _pendingMedia = selected);
  }

  void _submitVisitorPost() {
    if (!_moderation.membersCanPost && !_moderation.isOrganizer) return;
    if (!_safetyTools.canPost(_visitorId) && !_moderation.isOrganizer) return;
    final text = _postController.text.trim();
    final media = _pendingMedia;
    if (text.isEmpty && media == null) return;
    final spaceName = widget.preset.primarySpaceName;
    final newPost = DemoPost(
      id: 'visitor-${DateTime.now().microsecondsSinceEpoch}',
      authorId: 'visitor',
      authorName: 'Demo Visitor',
      authorHandle: '@visitor',
      spaceName: spaceName,
      title: text.isNotEmpty ? text : (media!.title.isEmpty ? 'Shared a calm GIF' : media.title),
      body: 'Shared in $spaceName · saved in this browser.',
      createdAt: DateTime.now().toUtc(),
      metadata: media == null
          ? null
          : PostMetadata(extra: {kCalmMediaExtraKey: encodeCalmMedia(media)}),
    );
    final updatedVisitorPosts = [newPost, ..._visitorPosts];
    _store.saveVisitorPosts(updatedVisitorPosts, scopeKey: widget.preset.slug);
    _postController.clear();
    setState(() {
      _pendingMedia = null;
      _visitorPosts = updatedVisitorPosts;
      _snapshot = _snapshot.prependPost(newPost);
    });
  }

  static const _mutualDmBlocked = 'Direct messages stay off until both members allow them.';

  bool get _dmSendBlocked {
    final recipientId = _dmRecipientId;
    if (recipientId == null) return true;
    return !_safetyTools.canSendDirectMessage(fromId: _visitorId, toId: recipientId);
  }

  void _submitDirectMessage() {
    final body = _dmController.text.trim();
    final recipientId = _dmRecipientId;
    if (body.isEmpty || recipientId == null) return;
    if (!_safetyTools.canSendDirectMessage(fromId: _visitorId, toId: recipientId)) {
      setState(() {});
      return;
    }
    final recipient = _snapshot.personas.firstWhere((persona) => persona.id == recipientId);
    final message = DemoDirectMessage(
      id: 'dm-${DateTime.now().microsecondsSinceEpoch}',
      recipientId: recipient.id,
      recipientName: recipient.displayName,
      body: body,
      createdAt: DateTime.now().toUtc(),
    );
    final updated = [message, ..._directMessages];
    _store.saveDirectMessages(updated, scopeKey: widget.preset.slug);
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
    appBar: AppBar(title: Text(widget.preset.communityName, key: DemoKeys.collectiveTitle)),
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

  DemoSnapshot _visibleSnapshot(DemoSnapshot data) => DemoSnapshot(
    flavor: data.flavor,
    displayName: data.displayName,
    personas: data.personas,
    posts: _moderation.visiblePosts(data.posts),
    calls: data.calls,
    isOfflineFallback: data.isOfflineFallback,
    features: data.features,
  );

  void _onModerationChanged() {
    if (_moderation.spacePaused && !_safetyTools.spacePaused) {
      _safetyTools.pauseSpace(actorId: 'organizer');
    } else if (!_moderation.spacePaused && _safetyTools.spacePaused) {
      _safetyTools.resumeSpace(actorId: 'organizer');
    }
    setState(() {});
  }

  Widget _sectionBody(DemoSnapshot data) => switch (_section) {
    .home => _Home(
      preset: widget.preset,
      onSelectPreset: widget.onSelectPreset,
      standaloneMode: widget.standaloneMode,
      snapshot: _visibleSnapshot(data),
      moderation: _moderation,
      onModerationChanged: _onModerationChanged,
      safety: _safety,
      safetyTools: _safetyTools,
      visitorId: _visitorId,
      selectedMoodId: _selectedMoodId,
      onSelectMood: (mood) => setState(() {
        _selectedMoodId = _selectedMoodId == mood.id ? null : mood.id;
      }),
      hideSpoilers: _hideSpoilers,
      onHideSpoilersChanged: (value) => setState(() {
        _hideSpoilers = value;
        if (value) _revealedSpoilerIds.clear();
      }),
      revealedSpoilerIds: _revealedSpoilerIds,
      onRevealSpoiler: (id) => setState(() => _revealedSpoilerIds.add(id)),
      rsvpConfirmed: _rsvpConfirmed,
      selectedSlotId: _selectedSlotId,
      onToggleRsvp: () => setState(() => _rsvpConfirmed = !_rsvpConfirmed),
      onSelectSlot: (slot) => setState(() => _selectedSlotId = slot.id),
      postController: _postController,
      pendingMedia: _pendingMedia,
      onAttachMedia: () => unawaited(_openAttachMediaSheet()),
      onClearMedia: () => setState(() => _pendingMedia = null),
      onSubmitPost: _submitVisitorPost,
      dmController: _dmController,
      directMessages: _directMessages,
      dmRecipientId: _dmRecipientId,
      onDmRecipientChanged: (id) => setState(() => _dmRecipientId = id),
      onSubmitDirectMessage: _submitDirectMessage,
      dmSendBlocked: _dmSendBlocked,
      dmBlockedReason: widget.preset.safetyPolicy.requireMutualDmOptIn && _dmSendBlocked
          ? _mutualDmBlocked
          : null,
      onSafetyChanged: () => setState(() {}),
    ),
    .feed => _Feed(
      snapshot: _visibleSnapshot(data),
      preset: widget.preset,
      moderation: _moderation,
      onModerationChanged: _onModerationChanged,
      safety: _safety,
      safetyTools: _safetyTools,
      hideSpoilers: _hideSpoilers,
      revealedSpoilerIds: _revealedSpoilerIds,
      onRevealSpoiler: (id) => setState(() => _revealedSpoilerIds.add(id)),
    ),
    .profile => _Profile(snapshot: data),
  };
}

class _Home extends StatelessWidget {
  const _Home({
    required this.preset,
    required this.onSelectPreset,
    required this.standaloneMode,
    required this.snapshot,
    required this.moderation,
    required this.onModerationChanged,
    required this.safety,
    required this.safetyTools,
    required this.visitorId,
    required this.onSafetyChanged,
    required this.selectedMoodId,
    required this.onSelectMood,
    required this.hideSpoilers,
    required this.onHideSpoilersChanged,
    required this.revealedSpoilerIds,
    required this.onRevealSpoiler,
    required this.rsvpConfirmed,
    required this.selectedSlotId,
    required this.onToggleRsvp,
    required this.onSelectSlot,
    required this.postController,
    required this.pendingMedia,
    required this.onAttachMedia,
    required this.onClearMedia,
    required this.onSubmitPost,
    required this.dmController,
    required this.directMessages,
    required this.dmRecipientId,
    required this.onDmRecipientChanged,
    required this.onSubmitDirectMessage,
    required this.dmSendBlocked,
    required this.dmBlockedReason,
  });

  final DemoPreset preset;
  final ValueChanged<DemoPreset>? onSelectPreset;
  final bool standaloneMode;
  final DemoSnapshot snapshot;
  final DemoModerationPreview moderation;
  final VoidCallback onModerationChanged;
  final RefugePreteenSafetyPreview safety;
  final SafetyModeration safetyTools;
  final String visitorId;
  final VoidCallback onSafetyChanged;
  final String? selectedMoodId;
  final ValueChanged<SpotlightMoodOption> onSelectMood;
  final bool hideSpoilers;
  final ValueChanged<bool> onHideSpoilersChanged;
  final Set<String> revealedSpoilerIds;
  final ValueChanged<String> onRevealSpoiler;
  final bool rsvpConfirmed;
  final String? selectedSlotId;
  final VoidCallback onToggleRsvp;
  final ValueChanged<RhythmSlotOption> onSelectSlot;
  final TextEditingController postController;
  final AttachMediaOption? pendingMedia;
  final VoidCallback onAttachMedia;
  final VoidCallback onClearMedia;
  final VoidCallback onSubmitPost;
  final TextEditingController dmController;
  final List<DemoDirectMessage> directMessages;
  final String? dmRecipientId;
  final ValueChanged<String> onDmRecipientChanged;
  final VoidCallback onSubmitDirectMessage;
  final bool dmSendBlocked;
  final String? dmBlockedReason;

  Widget _headerCard({
    required ThemeData theme,
    required DemoSnapshot snapshot,
    required bool showSampleBanner,
  }) {
    Widget bodyFor(ThemeData headerTheme) => Column(
      crossAxisAlignment: .start,
      children: [
        if (preset != .kpopClub)
          Wrap(
            spacing: 8,
            runSpacing: 4,
            crossAxisAlignment: .center,
            children: [
              Text(snapshot.displayName, style: headerTheme.textTheme.titleLarge),
              if (showSampleBanner)
                Container(
                  padding: const .symmetric(horizontal: 8, vertical: 2),
                  decoration: BoxDecoration(
                    color: headerTheme.colorScheme.surfaceContainerHighest,
                    borderRadius: .circular(999),
                  ),
                  child: Text(
                    preset.isPresetPreview ? 'Preset preview' : 'Offline preview',
                    style: headerTheme.textTheme.labelSmall,
                  ),
                ),
            ],
          )
        else if (showSampleBanner)
          Container(
            padding: const .symmetric(horizontal: 8, vertical: 2),
            decoration: BoxDecoration(
              color: headerTheme.colorScheme.surfaceContainerHighest,
              borderRadius: .circular(999),
            ),
            child: Text(
              preset.isPresetPreview ? 'Preset preview' : 'Offline preview',
              style: headerTheme.textTheme.labelSmall,
            ),
          ),
        if (showSampleBanner) ...[
          const SizedBox(height: 2),
          Text(
            'Sample data, saved in this browser only.',
            key: DemoKeys.sampleDataBanner,
            style: headerTheme.textTheme.bodySmall,
          ),
        ],
        const SizedBox(height: 4),
        Text(preset.tagline, style: headerTheme.textTheme.bodyMedium),
        const SizedBox(height: 6),
        if (preset == .kpopClub) ...[
          if (moderation.spacePaused) const PausedSpaceBanner(),
          if (moderation.isOrganizer)
            OrganizerSpaceControls(preview: moderation, onChanged: onModerationChanged),
        ] else
          DemoModerationHeader(preview: moderation, onChanged: onModerationChanged),
        if (onSelectPreset != null) ...[
          const SizedBox(height: 8),
          Wrap(
            spacing: 6,
            runSpacing: 6,
            children: [
              for (final item in DemoPreset.values)
                ChoiceChip(
                  key: DemoKeys.presetChip(item.slug),
                  label: Text(item.shortLabel),
                  selected: item == preset,
                  onSelected: (_) => onSelectPreset!(item),
                ),
            ],
          ),
        ],
      ],
    );
    if (preset == .kpopClub) {
      return KpopStarlightBanner(
        roleLabel: moderation.isOrganizer ? 'Organizer' : 'Member',
        child: Builder(builder: (context) => bodyFor(Theme.of(context))),
      );
    }
    return Card(
      elevation: 0,
      color: theme.colorScheme.primaryContainer.withValues(alpha: 0.35),
      child: Padding(
        padding: const .symmetric(horizontal: 14, vertical: 10),
        child: bodyFor(theme),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final call = snapshot.calls.isEmpty ? null : snapshot.calls.first;
    final rhythm = preset.weeklyRhythm;
    final spotlight = preset.organizerSpotlight;
    final primarySpace = preset.primarySpaceName;
    final showSampleBanner =
        !standaloneMode && (preset.isPresetPreview || snapshot.isOfflineFallback);
    final spaceOrder = <String>[];
    if (preset.clubSpaces.isNotEmpty) {
      spaceOrder.addAll(preset.clubSpaces);
    } else {
      for (final post in snapshot.posts) {
        if (!spaceOrder.contains(post.spaceName)) {
          spaceOrder.add(post.spaceName);
        }
      }
      if (spaceOrder.remove(primarySpace)) {
        spaceOrder.insert(0, primarySpace);
      }
    }
    final postsBySpace = <String, List<DemoPost>>{};
    for (final post in snapshot.posts) {
      postsBySpace.putIfAbsent(post.spaceName, () => []).add(post);
    }
    final slotOptions = <RhythmSlotOption>[
      for (final slot in preset.slotOptions)
        .new(
          id: slot.id,
          label: slot.label,
          spotsRemaining: preset == .kpopClub
              ? demoHeadcount(slot.id, selected: slot.id == selectedSlotId)
              : slot.spotsRemaining,
          selected: slot.id == selectedSlotId,
        ),
    ];

    return _DemoSectionFrame(
      child: Column(
        crossAxisAlignment: .stretch,
        children: [
          if (preset == .kpopClub && moderation.isOrganizer) ...[
            KpopOrganizerPreviewBanner(
              onBackToMember: () {
                moderation.setRole(.member);
                onModerationChanged();
              },
            ),
            const SizedBox(height: 10),
          ],
          _headerCard(theme: theme, snapshot: snapshot, showSampleBanner: showSampleBanner),
          if (preset == .kpopClub) ...[
            const SizedBox(height: 10),
            KpopDemoPreviewSwitch(
              isOrganizer: moderation.isOrganizer,
              onChanged: (organizer) {
                moderation.setRole(organizer ? .organizer : .member);
                onModerationChanged();
              },
            ),
          ],
          if (rhythm != null) ...[
            const SizedBox(height: 10),
            RhythmHeroCard(
              key: DemoKeys.rhythmCard,
              config: rhythm,
              useLocalTime: true,
              rsvpConfirmed: rsvpConfirmed,
              onPrimaryAction: onToggleRsvp,
              onOpenLink: (link) => unawaited(_showRhythmNotesSheet(context, preset, link)),
              slotOptions: slotOptions,
              onSelectSlot: slotOptions.isEmpty ? null : onSelectSlot,
              scheduleLabel: preset == .kpopClub
                  ? formatKpopSchedulePill(rhythm.nextSessionUtc(.now().toUtc()), .now())
                  : null,
              slotHeading: preset == .kpopClub ? 'Which part will you join?' : null,
              slotSpotsSuffix: preset == .kpopClub ? 'going' : 'left',
              selectedSlotConfirmationPrefix: preset == .kpopClub ? "You're joining" : null,
              rsvpConfirmedLabel: preset == .kpopClub ? "✓ You're going" : 'Going',
              kindBadgeLabel: preset == .kpopClub ? 'Listening Party' : null,
              linkIcon: preset == .kpopClub ? Icons.notes_outlined : Icons.open_in_new_rounded,
            ),
          ],
          if (spotlight != null) ...[
            const SizedBox(height: 10),
            OrganizerSpotlightCard(
              key: DemoKeys.kpopSpotlight,
              title: spotlight.title,
              hostName: spotlight.hostName,
              hostNote: spotlight.hostNote,
              moods: [
                for (final mood in spotlight.moods)
                  .new(
                    id: mood.id,
                    label: mood.label,
                    count: mood.count + (mood.id == selectedMoodId ? 1 : 0),
                    selected: mood.id == selectedMoodId,
                  ),
              ],
              onSelectMood: onSelectMood,
              checkInHeading: preset == .kpopClub
                  ? 'How are you feeling about the comeback?'
                  : 'Calm check-in',
              moodCountSuffix: preset == .kpopClub ? ' fans' : '',
              footer: preset == .kpopClub
                  ? KpopComebackCountdownChip(comebackAt: call?.startsAt)
                  : null,
            ),
          ],
          if (preset == .kpopClub) ...[
            const SizedBox(height: 10),
            Align(
              alignment: .centerLeft,
              child: KpopHideSpoilersToggle(
                hideSpoilers: hideSpoilers,
                onChanged: onHideSpoilersChanged,
              ),
            ),
          ],
          if (preset.isMusicClubVertical) ...[
            const SizedBox(height: 10),
            const MusicClubListeningPartyCard(
              tracks: [
                .new(title: 'Soft intro pulse', durationLabel: '0:42'),
                .new(title: 'Harbor lights chorus', durationLabel: '3:18'),
                .new(title: 'Quiet outro strings', durationLabel: '2:05'),
              ],
              initialNotes: [.new(timestampLabel: '0:42', body: 'Keep the intro volume low.')],
            ),
          ],
          if (moderation.isOrganizer) ...[
            const SizedBox(height: 10),
            if (preset == .kpopClub)
              KpopReportedPosts(
                preview: safety,
                onDismiss: (id) {
                  safety.dismiss(id);
                  safetyTools.dismiss(kind: .post, targetId: id);
                  onModerationChanged();
                },
                onHide: (id) {
                  safety.dismiss(id);
                  moderation.hidePost(id);
                  safetyTools.hide(kind: .post, targetId: id, actorId: 'organizer');
                  onModerationChanged();
                },
              )
            else
              OrganizerReportQueue(
                preview: safety,
                onDismiss: (id) {
                  safety.dismiss(id);
                  safetyTools.dismiss(kind: .post, targetId: id);
                  onModerationChanged();
                },
                onHide: (id) {
                  safety.dismiss(id);
                  moderation.hidePost(id);
                  safetyTools.hide(kind: .post, targetId: id, actorId: 'organizer');
                  onModerationChanged();
                },
              ),
            const SizedBox(height: 8),
            OrganizerSafetyTools(
              safety: safetyTools,
              members: snapshot.personas,
              onMute: (id) {
                safetyTools.mute(memberId: id, actorId: 'organizer');
                onSafetyChanged();
              },
            ),
          ],
          const SizedBox(height: 10),
          if (snapshot.features.community) ...[
            if (moderation.spacePaused && !moderation.isOrganizer) ...[
              const PausedComposerNotice(),
              const SizedBox(height: 10),
            ],
            _RevealBottomOnChange(
              token: pendingMedia,
              child: Card(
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
                        label: 'Share a note in $primarySpace',
                        child: TextField(
                          key: DemoKeys.postInput,
                          controller: postController,
                          enabled: moderation.membersCanPost || moderation.isOrganizer,
                          minLines: 1,
                          maxLines: 2,
                          textInputAction: .send,
                          onSubmitted: (_) => onSubmitPost(),
                          decoration: .new(
                            isDense: true,
                            labelText: 'Share a note in $primarySpace',
                            hintText: 'Share a quick update...',
                            border: const OutlineInputBorder(),
                          ),
                        ),
                      ),
                      if (pendingMedia case final media?) ...[
                        const SizedBox(height: 8),
                        Stack(
                          children: [
                            CalmGifPreview(
                              key: DemoKeys.postAttachedPreview,
                              stillUrl: media.stillUrl,
                              animatedUrl: media.animatedUrl,
                              title: media.title,
                              imageBuilder: _buildDemoCalmMediaTile,
                            ),
                            Positioned(
                              top: 8,
                              right: 8,
                              child: IconButton.filledTonal(
                                key: DemoKeys.postAttachmentClear,
                                tooltip: 'Remove attached GIF',
                                onPressed: onClearMedia,
                                icon: const Icon(Icons.close, size: 18),
                              ),
                            ),
                          ],
                        ),
                      ],
                      const SizedBox(height: 8),
                      Wrap(
                        alignment: .spaceBetween,
                        crossAxisAlignment: .center,
                        spacing: 8,
                        runSpacing: 8,
                        children: [
                          TextButton.icon(
                            key: DemoKeys.postAttachMedia,
                            onPressed: moderation.membersCanPost || moderation.isOrganizer
                                ? onAttachMedia
                                : null,
                            icon: const Icon(Icons.gif_box_outlined),
                            label: const Text('Attach GIF'),
                          ),
                          Semantics(
                            identifier: DemoKeys.composerSubmitId,
                            button: true,
                            label: 'Post update',
                            child: FilledButton.icon(
                              key: DemoKeys.postSubmit,
                              onPressed: moderation.membersCanPost || moderation.isOrganizer
                                  ? onSubmitPost
                                  : null,
                              icon: const Icon(Icons.send_outlined),
                              label: const Text('Post update'),
                            ),
                          ),
                        ],
                      ),
                    ],
                  ),
                ),
              ),
            ),
          ],
          if (snapshot.personas.isNotEmpty) ...[
            const SizedBox(height: 10),
            GuidedDemoTourCard(
              key: const ValueKey<String>('guided-demo-tour'),
              isOrganizer: moderation.isOrganizer,
              requiresMutualDmOptIn: safetyTools.policy.requireMutualDmOptIn,
              onSetOrganizer: (organizer) {
                moderation.setRole(organizer ? .organizer : .member);
                onModerationChanged();
              },
              onSelectParentSafety: () => onHideSpoilersChanged(true),
            ),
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
              _RevealBottomOnChange(
                token: directMessages.isEmpty ? 0 : directMessages.first.id,
                child: Card(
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
                        if (preset == .kpopClub)
                          const KpopDmApprovalBadge()
                        else
                          const DmGuardrailsBadge(),
                        if (safetyTools.policy.requireMutualDmOptIn) ...[
                          const SizedBox(height: 6),
                          MutualDmOptInControls(
                            visitorAllows: safetyTools.allowsDirectMessages(visitorId),
                            recipientAllows:
                                dmRecipientId != null &&
                                safetyTools.allowsDirectMessages(dmRecipientId!),
                            recipientName: snapshot.personas
                                .firstWhere(
                                  (persona) => persona.id == dmRecipientId,
                                  orElse: () => snapshot.personas.first,
                                )
                                .displayName,
                            onVisitorChanged: (allowed) {
                              safetyTools.setDirectMessageOptIn(
                                memberId: visitorId,
                                allowed: allowed,
                              );
                              onSafetyChanged();
                            },
                            onRecipientChanged: (allowed) {
                              final recipientId = dmRecipientId;
                              if (recipientId == null) return;
                              safetyTools.setDirectMessageOptIn(
                                memberId: recipientId,
                                allowed: allowed,
                              );
                              onSafetyChanged();
                            },
                          ),
                        ],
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
                            decoration: const .new(
                              isDense: true,
                              labelText: 'Message',
                              hintText: 'Say hello to a fictional member...',
                              border: OutlineInputBorder(),
                            ),
                          ),
                        ),
                        if (dmBlockedReason != null) ...[
                          const SizedBox(height: 8),
                          Text(dmBlockedReason!, style: theme.textTheme.bodySmall),
                        ],
                        const SizedBox(height: 8),
                        Align(
                          alignment: .centerRight,
                          child: Semantics(
                            identifier: DemoKeys.dmSubmitId,
                            button: true,
                            label: 'Send message',
                            child: FilledButton.icon(
                              key: DemoKeys.dmSubmit,
                              onPressed: dmSendBlocked ? null : onSubmitDirectMessage,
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
              ),
            ],
          ],
          if (snapshot.features.community)
            for (final spaceName in spaceOrder) ...[
              const SizedBox(height: 12),
              if (preset == .kpopClub)
                KpopSpaceHeader(spaceName: spaceName)
              else
                Row(
                  children: [
                    Icon(Icons.forum_outlined, size: 18, color: theme.colorScheme.primary),
                    const SizedBox(width: 8),
                    Expanded(child: Text(spaceName, style: theme.textTheme.titleMedium)),
                    if (spaceName == primarySpace) const InviteOnlyBadge(),
                  ],
                ),
              const SizedBox(height: 6),
              for (final post in postsBySpace[spaceName] ?? const <DemoPost>[])
                _PostCard(
                  post: post,
                  hideSpoiler:
                      preset == .kpopClub &&
                      hideSpoilers &&
                      isKpopSpoilerPost(post) &&
                      !revealedSpoilerIds.contains(post.id),
                  onRevealSpoiler: () => onRevealSpoiler(post.id),
                  onReport: moderation.isOrganizer
                      ? null
                      : () {
                          if (safetyTools.moderatorQueue.any(
                            (report) => report.kind == .post && report.targetId == post.id,
                          )) {
                            return;
                          }
                          safety.report(post);
                          safetyTools.report(kind: .post, targetId: post.id, reporterId: visitorId);
                          onModerationChanged();
                        },
                  onHide: moderation.isOrganizer
                      ? () {
                          moderation.hidePost(post.id);
                          safetyTools.hide(kind: .post, targetId: post.id, actorId: 'organizer');
                          onModerationChanged();
                        }
                      : null,
                ),
            ],
          if (snapshot.features.calls && call != null) ...[
            const SizedBox(height: 8),
            _CallCard(call: call),
          ],
          if (!standaloneMode) ...[const SizedBox(height: 10), const _ProposedOfferCard()],
        ],
      ),
    );
  }
}

/// Centered max-width column with calm scroll padding for Home, Feed, and Profile.
class _DemoSectionFrame extends StatelessWidget {
  const _DemoSectionFrame({this.child, this.children, this.list = false});

  static const maxWidth = 700.0;
  static const desktopBreakpoint = 960.0;

  final Widget? child;
  final List<Widget>? children;
  final bool list;

  @override
  Widget build(BuildContext context) {
    final padding = EdgeInsets.fromLTRB(16, 20, 16, 40 + MediaQuery.viewPaddingOf(context).bottom);
    return LayoutBuilder(
      builder: (context, constraints) {
        final width = constraints.maxWidth <= desktopBreakpoint ? constraints.maxWidth : maxWidth;
        return Align(
          alignment: .topCenter,
          child: SizedBox(
            key: DemoKeys.contentColumn,
            width: width,
            height: constraints.maxHeight,
            child: list
                ? ListView(
                    key: DemoKeys.sectionScroll,
                    padding: padding,
                    children: children ?? const <Widget>[],
                  )
                : SingleChildScrollView(
                    key: DemoKeys.sectionScroll,
                    padding: padding,
                    child: child,
                  ),
          ),
        );
      },
    );
  }
}

/// Scrolls [child] so its bottom edge stays above the home scroll viewport.
class _RevealBottomOnChange extends StatefulWidget {
  const _RevealBottomOnChange({this.token, required this.child});

  final Object? token;
  final Widget child;

  @override
  State<_RevealBottomOnChange> createState() => _RevealBottomOnChangeState();
}

class _RevealBottomOnChangeState extends State<_RevealBottomOnChange> {
  @override
  void didUpdateWidget(covariant _RevealBottomOnChange oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (oldWidget.token != widget.token) _revealBottom();
  }

  void _revealBottom() {
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (!mounted) return;
      Scrollable.ensureVisible(
        context,
        alignment: 1,
        duration: const Duration(milliseconds: 160),
        curve: Curves.easeOut,
        alignmentPolicy: .keepVisibleAtEnd,
      );
    });
  }

  @override
  Widget build(BuildContext context) => NotificationListener<SizeChangedLayoutNotification>(
    onNotification: (_) {
      _revealBottom();
      return false;
    },
    child: SizeChangedLayoutNotifier(child: widget.child),
  );
}

class _Feed extends StatelessWidget {
  const _Feed({
    required this.snapshot,
    required this.preset,
    required this.moderation,
    required this.onModerationChanged,
    required this.safety,
    required this.safetyTools,
    required this.hideSpoilers,
    required this.revealedSpoilerIds,
    required this.onRevealSpoiler,
  });

  final DemoSnapshot snapshot;
  final DemoPreset preset;
  final DemoModerationPreview moderation;
  final VoidCallback onModerationChanged;
  final RefugePreteenSafetyPreview safety;
  final SafetyModeration safetyTools;
  final bool hideSpoilers;
  final Set<String> revealedSpoilerIds;
  final ValueChanged<String> onRevealSpoiler;

  @override
  Widget build(BuildContext context) => snapshot.features.community
      ? _DemoSectionFrame(
          list: true,
          children: [
            if (preset == .kpopClub && moderation.isOrganizer) ...[
              KpopOrganizerPreviewBanner(
                onBackToMember: () {
                  moderation.setRole(.member);
                  onModerationChanged();
                },
              ),
              const SizedBox(height: 8),
            ],
            if (moderation.spacePaused) const PausedSpaceBanner(),
            if (moderation.isOrganizer) ...[
              OrganizerSpaceControls(preview: moderation, onChanged: onModerationChanged),
              const SizedBox(height: 8),
              if (preset == .kpopClub)
                KpopReportedPosts(
                  preview: safety,
                  onDismiss: (id) {
                    safety.dismiss(id);
                    safetyTools.dismiss(kind: .post, targetId: id);
                    onModerationChanged();
                  },
                  onHide: (id) {
                    safety.dismiss(id);
                    moderation.hidePost(id);
                    safetyTools.hide(kind: .post, targetId: id, actorId: 'organizer');
                    onModerationChanged();
                  },
                )
              else
                OrganizerReportQueue(
                  preview: safety,
                  onDismiss: (id) {
                    safety.dismiss(id);
                    safetyTools.dismiss(kind: .post, targetId: id);
                    onModerationChanged();
                  },
                  onHide: (id) {
                    safety.dismiss(id);
                    moderation.hidePost(id);
                    safetyTools.hide(kind: .post, targetId: id, actorId: 'organizer');
                    onModerationChanged();
                  },
                ),
              const SizedBox(height: 8),
              OrganizerSafetyTools(
                safety: safetyTools,
                members: snapshot.personas,
                onMute: (id) {
                  safetyTools.mute(memberId: id, actorId: 'organizer');
                  onModerationChanged();
                },
              ),
              const SizedBox(height: 8),
            ],
            for (final post in snapshot.posts)
              _PostCard(
                post: post,
                showSpaceName: true,
                hideSpoiler:
                    hideSpoilers &&
                    isKpopSpoilerPost(post) &&
                    !revealedSpoilerIds.contains(post.id),
                onRevealSpoiler: () => onRevealSpoiler(post.id),
                onReport: moderation.isOrganizer
                    ? null
                    : () {
                        if (safetyTools.moderatorQueue.any(
                          (report) => report.kind == .post && report.targetId == post.id,
                        )) {
                          return;
                        }
                        safety.report(post);
                        safetyTools.report(kind: .post, targetId: post.id, reporterId: 'visitor');
                        onModerationChanged();
                      },
                onHide: moderation.isOrganizer
                    ? () {
                        moderation.hidePost(post.id);
                        safetyTools.hide(kind: .post, targetId: post.id, actorId: 'organizer');
                        onModerationChanged();
                      }
                    : null,
              ),
          ],
        )
      : const Center(child: Text('Community feed is disabled for this tenant.'));
}

class _Profile extends StatelessWidget {
  const _Profile({required this.snapshot});

  final DemoSnapshot snapshot;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    return _DemoSectionFrame(
      list: true,
      children: [
        Text('Members', style: theme.textTheme.titleSmall),
        const SizedBox(height: 8),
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
  const _PostCard({
    required this.post,
    this.showSpaceName = false,
    this.hideSpoiler = false,
    this.onRevealSpoiler,
    this.onReport,
    this.onHide,
  });

  final DemoPost post;
  final bool showSpaceName;
  final bool hideSpoiler;
  final VoidCallback? onRevealSpoiler;
  final VoidCallback? onReport;
  final VoidCallback? onHide;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final media = readCalmMedia(post);
    return Card(
      key: DemoKeys.postCard(post.id),
      margin: const .only(bottom: 8),
      clipBehavior: .antiAlias,
      child: Column(
        crossAxisAlignment: .stretch,
        children: [
          InkWell(
            onTap: () => Navigator.of(context).push(
              MaterialPageRoute<void>(
                builder: (_) => _PostDetail(
                  post: post,
                  hideSpoiler: hideSpoiler,
                  onRevealSpoiler: onRevealSpoiler,
                ),
              ),
            ),
            child: Padding(
              padding: const .all(12),
              child: Column(
                crossAxisAlignment: .start,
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
                  KpopSpoilerBody(
                    postId: post.id,
                    hidden: hideSpoiler,
                    onReveal: onRevealSpoiler ?? () {},
                    child: Column(
                      crossAxisAlignment: .start,
                      children: [
                        Text(post.title, style: theme.textTheme.titleSmall),
                        const SizedBox(height: 4),
                        Text(post.body),
                      ],
                    ),
                  ),
                  if (media != null) ...[
                    const SizedBox(height: 8),
                    CalmGifPreview(
                      key: DemoKeys.postCardMedia(post.id),
                      stillUrl: media.stillUrl,
                      animatedUrl: media.animatedUrl,
                      title: media.title,
                      imageBuilder: _buildDemoCalmMediaTile,
                    ),
                  ],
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
          if (onReport != null) ReportPostButton(postId: post.id, onReport: onReport!),
          if (onHide != null) HidePostButton(postId: post.id, onHide: onHide!),
        ],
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

class _PostDetail extends StatefulWidget {
  const _PostDetail({required this.post, this.hideSpoiler = false, this.onRevealSpoiler});

  final DemoPost post;
  final bool hideSpoiler;
  final VoidCallback? onRevealSpoiler;

  @override
  State<_PostDetail> createState() => _PostDetailState();
}

class _PostDetailState extends State<_PostDetail> {
  late var _hideSpoiler = widget.hideSpoiler;

  void _revealSpoiler() {
    widget.onRevealSpoiler?.call();
    setState(() => _hideSpoiler = false);
  }

  @override
  Widget build(BuildContext context) {
    final post = widget.post;
    final media = readCalmMedia(post);
    final theme = Theme.of(context);
    return Scaffold(
      appBar: AppBar(title: Text(post.spaceName)),
      body: ListView(
        padding: const .all(16),
        children: [
          KpopSpoilerBody(
            postId: post.id,
            hidden: _hideSpoiler,
            onReveal: _revealSpoiler,
            child: Column(
              crossAxisAlignment: .start,
              children: [
                Text(post.title, style: theme.textTheme.titleLarge),
                const SizedBox(height: 16),
                Text(post.body),
              ],
            ),
          ),
          const SizedBox(height: 8),
          Text(post.authorName),
          Text(post.authorHandle),
          if (media != null) ...[
            const SizedBox(height: 16),
            CalmGifPreview(
              stillUrl: media.stillUrl,
              animatedUrl: media.animatedUrl,
              title: media.title,
              imageBuilder: _buildDemoCalmMediaTile,
            ),
          ],
        ],
      ),
    );
  }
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
        Text(
          call.id.startsWith('kp-')
              ? formatKpopGatheringStart(call.startsAt)
              : 'Starts ${call.startsAt.toUtc().toIso8601String()}',
        ),
        const SizedBox(height: 16),
        const Text('This is a sample upcoming gathering. Video calls are not in this demo yet.'),
      ],
    ),
  );
}

Future<AttachMediaOption?> _showDemoAttachMediaSheet(BuildContext context, DemoPreset preset) {
  var gifQuery = '';
  var phraseQuery = '';
  return showModalBottomSheet<AttachMediaOption>(
    context: context,
    isScrollControlled: true,
    useSafeArea: true,
    builder: (sheetContext) => StatefulBuilder(
      builder: (_, setSheetState) {
        final q = gifQuery.trim().toLowerCase();
        final gifs = q.isEmpty
            ? preset.calmGifOptions
            : [
                for (final item in preset.calmGifOptions)
                  if (item.title.toLowerCase().contains(q)) item,
              ];
        return AttachMediaSheet(
          gifResults: gifs,
          animatedTextResults: preset.calmAnimatedTextOptions(phraseQuery),
          onSearchGifs: (value) => setSheetState(() => gifQuery = value),
          onAnimateText: (value) => setSheetState(() => phraseQuery = value),
          imageBuilder: _buildDemoCalmMediaTile,
          onSelect: (option) => Navigator.of(sheetContext).pop(option),
        );
      },
    ),
  );
}

Widget _buildDemoCalmMediaTile(BuildContext context, String url, {required bool isPlaying}) {
  final theme = Theme.of(context);
  final colors = theme.colorScheme;
  if (!url.startsWith('sample://')) {
    return Image.network(
      url,
      fit: .cover,
      gaplessPlayback: true,
      errorBuilder: (_, _, _) =>
          Center(child: Icon(Icons.broken_image_outlined, color: colors.onSurfaceVariant)),
    );
  }
  final icon = url.contains('vinyl')
      ? Icons.album_outlined
      : url.contains('lightstick')
      ? Icons.music_note_outlined
      : url.contains('tea')
      ? Icons.local_cafe_outlined
      : Icons.auto_awesome_outlined;
  return DecoratedBox(
    decoration: BoxDecoration(
      gradient: LinearGradient(
        begin: .topLeft,
        end: .bottomRight,
        colors: isPlaying
            ? [colors.primaryContainer, colors.tertiaryContainer]
            : [colors.surfaceContainerHighest, colors.primaryContainer.withValues(alpha: 0.55)],
      ),
    ),
    child: Align(
      alignment: .topCenter,
      child: Padding(
        padding: const .fromLTRB(8, 8, 8, 0),
        child: Column(
          mainAxisSize: .min,
          children: [
            Icon(icon, size: 22, color: colors.onPrimaryContainer),
            const SizedBox(height: 4),
            Text(
              isPlaying ? 'Playing calm sample loop' : 'Calm still preview',
              maxLines: 1,
              overflow: .ellipsis,
              textAlign: .center,
              style: theme.textTheme.labelSmall?.copyWith(color: colors.onPrimaryContainer),
            ),
          ],
        ),
      ),
    ),
  );
}

Future<void> _showRhythmNotesSheet(BuildContext context, DemoPreset preset, RhythmLink link) =>
    showModalBottomSheet<void>(
      context: context,
      showDragHandle: true,
      isScrollControlled: true,
      builder: (sheetContext) {
        final theme = Theme.of(sheetContext);
        final notes = preset.rhythmLinkNotes(link);
        return SafeArea(
          child: SingleChildScrollView(
            key: DemoKeys.rhythmNotesSheet,
            padding: const .fromLTRB(20, 8, 20, 24),
            child: Column(
              mainAxisSize: .min,
              crossAxisAlignment: .stretch,
              children: [
                Text(link.label, style: theme.textTheme.titleLarge),
                const SizedBox(height: 4),
                Text(
                  '${preset.communityName} · Sample preview notes',
                  style: theme.textTheme.bodySmall?.copyWith(
                    color: theme.colorScheme.onSurfaceVariant,
                  ),
                ),
                const SizedBox(height: 12),
                for (final bullet in notes) ...[
                  Row(
                    crossAxisAlignment: .start,
                    children: [
                      const Text('• '),
                      Expanded(child: Text(bullet)),
                    ],
                  ),
                  const SizedBox(height: 8),
                ],
                const SizedBox(height: 8),
                Align(
                  alignment: .centerRight,
                  child: FilledButton(
                    onPressed: () => Navigator.of(sheetContext).pop(),
                    child: const Text('Close'),
                  ),
                ),
              ],
            ),
          ),
        );
      },
    );
