import 'dart:async';

import 'package:flutter/material.dart';
import 'package:refuge_core/refuge_core.dart';

/// Keys for the posting and safety controls.
abstract final class ClubSafetyKeys {
  /// New post field.
  static const ValueKey<String> postField = ValueKey('safetyPostField');

  /// Send post button.
  static const ValueKey<String> send = ValueKey('safetySend');

  /// Pause switch.
  static const ValueKey<String> pause = ValueKey('safetyPause');

  /// Club-wide direct message switch.
  static const ValueKey<String> dmEnabled = ValueKey('safetyDmEnabled');

  /// The member's own direct message choice.
  static const ValueKey<String> dmOptIn = ValueKey('safetyDmOptIn');

  /// Direct message field.
  static const ValueKey<String> dmField = ValueKey('safetyDmField');

  /// Send direct message button.
  static const ValueKey<String> dmSend = ValueKey('safetyDmSend');

  /// Banner for a paused space or a muted member.
  static const ValueKey<String> banner = ValueKey('safetyBanner');

  /// Menu on a post or message.
  static ValueKey<String> menu(String id) => ValueKey('safetyMenu-$id');
}

/// Runs a club call with a fresh sign-in token.
typedef ClubCall = Future<T> Function<T>(Future<T> Function(String idToken) call);

/// Feed, direct messages and moderation tools. The server enforces every rule; hiding a control
/// here is only a convenience.
class ClubSafetyPanel extends StatefulWidget {
  /// Creates the panel.
  const ClubSafetyPanel({
    super.key,
    required this.client,
    required this.call,
    required this.me,
    required this.members,
  });

  /// Safety server calls.
  final ClubSafetyClient client;

  /// Adds the sign-in token.
  final ClubCall call;

  /// The signed-in member.
  final ClubMemberView me;

  /// Everyone in the club, for names and message recipients.
  final List<ClubMemberView> members;

  @override
  State<ClubSafetyPanel> createState() => _ClubSafetyPanelState();
}

class _ClubSafetyPanelState extends State<ClubSafetyPanel> {
  final _post = TextEditingController();
  final _message = TextEditingController();
  final _revealed = <String>{};

  ClubSpace? _space;
  List<ClubPost> _feed = const [];
  List<ClubPost> _messages = const [];
  List<ClubReport> _reports = const [];
  List<ClubAuditLine> _audit = const [];
  String? _recipient;
  String? _notice;
  bool _busy = false;

  bool get _organizer => widget.me.role == 'organizer';
  bool get _moderator => _organizer || widget.me.role == 'moderator';

  @override
  void initState() {
    super.initState();
    unawaited(_run(() async {}));
  }

  @override
  void dispose() {
    _post.dispose();
    _message.dispose();
    super.dispose();
  }

  Future<void> _load() async {
    // Signing out disposes the panel mid-request, so read the widget once, up front.
    if (!mounted) return;
    final api = widget.client;
    final call = widget.call;
    final organizer = _organizer;
    final moderator = _moderator;
    final space = await call(api.space);
    final feed = await call(api.feed);
    final messages = await call(api.messages);
    final reports = moderator ? await call(api.reports) : const <ClubReport>[];
    final audit = organizer ? await call(api.audit) : const <ClubAuditLine>[];
    _space = space;
    _feed = feed;
    _messages = messages;
    _reports = reports;
    _audit = audit;
  }

  // Every action reloads, so the screen always shows what the server decided.
  Future<void> _run(Future<void> Function() action) async {
    if (_busy) return;
    setState(() {
      _busy = true;
      _notice = null;
    });
    try {
      await action();
      if (!mounted) return;
      await _load();
    } on ClubAuthException catch (error) {
      _notice = switch (error.code) {
        'muted' => 'You are muted right now.',
        'space_paused' => 'Space paused by organizer.',
        'dm_disabled' => 'Direct messages are off for this club.',
        'dm_not_allowed' => 'You both need to allow direct messages first.',
        'invalid_text' => 'Write something up to 1000 characters.',
        'network' => 'Network problem. Please try again.',
        _ => 'Something went wrong. Please try again.',
      };
    }
    if (mounted) setState(() => _busy = false);
  }

  Future<void> _do(Future<void> Function(String idToken) change) => _run(() => widget.call(change));

  String _name(String uid) =>
      widget.members.where((m) => m.uid == uid).firstOrNull?.displayName ?? 'Former member';

  @override
  Widget build(BuildContext context) {
    final space = _space;
    final heading = Theme.of(context).textTheme.titleMedium;
    final api = widget.client;
    if (space == null) {
      return Column(
        children: [
          if (_notice case final notice?) Text(notice),
          if (_busy) const CircularProgressIndicator(),
          if (!_busy)
            TextButton(onPressed: () => _run(() async {}), child: const Text('Try Again')),
        ],
      );
    }
    final banner = space.muted
        ? 'You are muted right now. You can still read and report.'
        : space.paused
        ? 'Space paused by organizer'
        : null;
    final canWrite = !space.muted && (!space.paused || _moderator);
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      spacing: 8,
      children: [
        if (banner != null)
          Card(
            key: ClubSafetyKeys.banner,
            child: Padding(padding: const EdgeInsets.all(12), child: Text(banner)),
          ),
        if (_notice case final notice?) Text(notice, textAlign: TextAlign.center),
        if (_moderator)
          SwitchListTile(
            key: ClubSafetyKeys.pause,
            title: const Text('Pause space'),
            value: space.paused,
            onChanged: _busy ? null : (value) => _do((t) => api.setPaused(t, value)),
          ),
        Text('Club feed', style: heading),
        TextField(
          key: ClubSafetyKeys.postField,
          controller: _post,
          enabled: canWrite,
          maxLength: 1000,
          decoration: const InputDecoration(labelText: 'Say something kind'),
        ),
        FilledButton(
          key: ClubSafetyKeys.send,
          onPressed: _busy || !canWrite
              ? null
              : () {
                  // Captured now, so a retried request sends exactly what was submitted.
                  final text = _post.text;
                  _do((t) async {
                    await api.createPost(t, text);
                    if (mounted && _post.text == text) _post.clear();
                  });
                },
          child: const Text('Post'),
        ),
        for (final post in _feed) _content(post, moderate: _moderator),
        TextButton(onPressed: _busy ? null : () => _run(() async {}), child: const Text('Refresh')),
        if (_moderator) ...[
          Text('Reported posts', style: heading),
          if (_reports.isEmpty) const Text('Nothing waiting.'),
          for (final report in _reports)
            ListTile(
              title: Text(report.text),
              subtitle: Text('${report.authorName} · ${report.reason}'),
              trailing: _moderationMenu(report.contentId, dismiss: true),
            ),
        ],
        Text('Direct messages', style: heading),
        if (_organizer)
          SwitchListTile(
            key: ClubSafetyKeys.dmEnabled,
            title: const Text('Allow direct messages in this club'),
            value: space.dmEnabled,
            onChanged: _busy ? null : (value) => _do((t) => api.setDmEnabled(t, value)),
          ),
        if (!space.dmEnabled)
          const Text('Direct messages are off for this club.')
        else ...[
          SwitchListTile(
            key: ClubSafetyKeys.dmOptIn,
            title: const Text('I allow direct messages'),
            value: space.dmOptIn,
            onChanged: _busy ? null : (value) => _do((t) => api.setDmOptIn(t, value)),
          ),
          if (space.dmOptIn) ...[
            DropdownButton<String>(
              value: widget.members.any((m) => m.uid == _recipient) ? _recipient : null,
              hint: const Text('Send to'),
              items: [
                for (final member in widget.members)
                  if (member.uid != widget.me.uid)
                    DropdownMenuItem(value: member.uid, child: Text(member.displayName)),
              ],
              onChanged: (value) => setState(() => _recipient = value),
            ),
            TextField(
              key: ClubSafetyKeys.dmField,
              controller: _message,
              enabled: canWrite,
              maxLength: 1000,
              decoration: const InputDecoration(labelText: 'Message'),
            ),
            FilledButton(
              key: ClubSafetyKeys.dmSend,
              onPressed: _busy || !canWrite || _recipient == null
                  ? null
                  : () {
                      // Captured now: a retry must never go to a newly picked recipient.
                      final toUid = _recipient!;
                      final text = _message.text;
                      _do((t) async {
                        await api.sendMessage(t, toUid: toUid, text: text);
                        if (mounted && _message.text == text) _message.clear();
                      });
                    },
              child: const Text('Send Message'),
            ),
          ],
        ],
        for (final message in _messages) _content(message, moderate: false),
        if (_organizer)
          ExpansionTile(
            title: const Text('Audit log'),
            children: [
              for (final line in _audit.reversed)
                ListTile(
                  dense: true,
                  title: Text('${_name(line.actorUid)}: ${line.action}'),
                  subtitle: Text([line.at, ?line.reason].join(' · ')),
                ),
            ],
          ),
      ],
    );
  }

  Widget _content(ClubPost item, {required bool moderate}) {
    final covered = item.blurred && !_revealed.contains(item.id);
    final direct = item.toUid;
    return ListTile(
      title: covered
          ? TextButton(
              onPressed: () => setState(() => _revealed.add(item.id)),
              child: const Text('Spoiler hidden - tap to reveal'),
            )
          : Text(item.text),
      subtitle: Text(direct == null ? item.authorName : '${item.authorName} to ${_name(direct)}'),
      trailing: moderate
          ? _moderationMenu(item.id, canReport: true)
          : PopupMenuButton<String>(
              key: ClubSafetyKeys.menu(item.id),
              tooltip: 'Report',
              onSelected: (reason) => _do((t) => widget.client.report(t, item.id, reason)),
              itemBuilder: (_) => _reportChoices,
            ),
    );
  }

  static const _reportChoices = [
    PopupMenuItem(value: 'spoiler', child: Text('Report: spoiler')),
    PopupMenuItem(value: 'unkind', child: Text('Report: unkind or off-topic')),
    PopupMenuItem(value: 'safety', child: Text('Report: safety concern')),
  ];

  Widget _moderationMenu(String id, {bool dismiss = false, bool canReport = false}) =>
      PopupMenuButton<String>(
        key: ClubSafetyKeys.menu(id),
        tooltip: 'Moderate',
        onSelected: (choice) => _do(
          (t) => const {'spoiler', 'unkind', 'safety'}.contains(choice)
              ? widget.client.report(t, id, choice)
              : widget.client.moderate(t, id, choice),
        ),
        itemBuilder: (_) => [
          const PopupMenuItem(value: 'hide', child: Text('Hide')),
          const PopupMenuItem(value: 'remove', child: Text('Remove')),
          const PopupMenuItem(value: 'blur', child: Text('Blur spoiler')),
          if (dismiss) const PopupMenuItem(value: 'dismiss', child: Text('Dismiss report')),
          if (canReport) ..._reportChoices,
        ],
      );
}
