import 'dart:async';

import 'package:flutter/material.dart';
import 'package:refuge_core/refuge_core.dart';

import 'club_safety_panel.dart';

/// Keys for the invite-only club flow.
abstract final class ClubGateKeys {
  /// Email field.
  static const ValueKey<String> email = ValueKey('clubEmail');

  /// Password field.
  static const ValueKey<String> password = ValueKey('clubPassword');

  /// Sign-in button.
  static const ValueKey<String> signIn = ValueKey('clubSignIn');

  /// Create-account button.
  static const ValueKey<String> createAccount = ValueKey('clubCreateAccount');

  /// Password reset button.
  static const ValueKey<String> forgotPassword = ValueKey('clubForgotPassword');

  /// "I verified my email" button.
  static const ValueKey<String> checkVerified = ValueKey('clubCheckVerified');

  /// Resend verification button.
  static const ValueKey<String> resendVerification = ValueKey('clubResend');

  /// Invite code field.
  static const ValueKey<String> inviteCode = ValueKey('clubInviteCode');

  /// Display name field.
  static const ValueKey<String> displayName = ValueKey('clubDisplayName');

  /// Club rules checkbox.
  static const ValueKey<String> acceptRules = ValueKey('clubAcceptRules');

  /// Join button.
  static const ValueKey<String> join = ValueKey('clubJoin');

  /// Sign-out button.
  static const ValueKey<String> signOut = ValueKey('clubSignOut');

  /// Organizer's create-invite button.
  static const ValueKey<String> createInvite = ValueKey('clubCreateInvite');

  /// The one-time display of a new invite code.
  static const ValueKey<String> newInviteCode = ValueKey('clubNewInviteCode');

  /// Error and status messages.
  static const ValueKey<String> notice = ValueKey('clubNotice');

  /// Link into Demo Mode.
  static const ValueKey<String> tryDemo = ValueKey('clubTryDemo');

  /// Try-it-out info card shown only when self-serve demo mode is enabled.
  static const ValueKey<String> sandboxNotice = ValueKey('clubSandboxNotice');
}

enum _Stage { restoring, signedOut, needsVerification, needsInvite, home }

/// Invite-only sign-in and the member home. The server decides every permission; this widget only
/// shows what the server allowed.
class ClubGate extends StatefulWidget {
  /// Creates the gate.
  const ClubGate({
    super.key,
    required this.auth,
    required this.membership,
    required this.safety,
    required this.onTryDemo,
    required this.readRefreshToken,
    required this.writeRefreshToken,
  });

  /// Firebase email and password calls.
  final FirebaseAuthRestClient auth;

  /// Club server calls.
  final ClubMembershipClient membership;

  /// Posting and moderation server calls.
  final ClubSafetyClient safety;

  /// Opens the no-login Demo Mode.
  final VoidCallback onTryDemo;

  /// Reads the saved sign-in, if any.
  final String? Function() readRefreshToken;

  /// Saves the sign-in; an empty string clears it.
  final void Function(String token) writeRefreshToken;

  @override
  State<ClubGate> createState() => _ClubGateState();
}

class _ClubGateState extends State<ClubGate> {
  final _email = TextEditingController();
  final _password = TextEditingController();
  final _code = TextEditingController();
  final _name = TextEditingController();

  _Stage _stage = .restoring;
  ClubSession? _session;
  ClubMemberView? _member;
  List<ClubMemberView> _members = const [];
  List<ClubInviteView> _invites = const [];
  String? _newCode;
  String? _notice;
  bool _accepted = false;
  bool _busy = false;
  ClubSandboxNotice _sandbox = const ClubSandboxNotice(selfServeBootstrap: false, resetNotice: '');

  // Bumped on sign-out, so a request still in flight cannot bring the session back.
  int _signOuts = 0;

  @override
  void initState() {
    super.initState();
    unawaited(_loadSandbox());
    unawaited(_restore());
  }

  Future<void> _loadSandbox() async {
    final notice = await widget.membership.sandbox();
    if (!mounted) return;
    setState(() => _sandbox = notice);
  }

  @override
  void dispose() {
    _email.dispose();
    _password.dispose();
    _code.dispose();
    _name.dispose();
    super.dispose();
  }

  Future<void> _restore() async {
    final saved = widget.readRefreshToken() ?? '';
    if (saved.isNotEmpty) {
      await _run(() async {
        _keep(await widget.auth.refresh(ClubSession(idToken: '', refreshToken: saved, email: '')));
        await _load();
      });
    }
    if (mounted && _stage == .restoring) setState(() => _stage = .signedOut);
  }

  void _keep(ClubSession session) {
    _session = session;
    widget.writeRefreshToken(session.refreshToken);
  }

  // ID tokens expire after an hour, so an 'unauthenticated' reply gets one refresh and retry.
  Future<T> _authed<T>(Future<T> Function(String idToken) call) async {
    final session = _session;
    if (session == null) throw const ClubAuthException('unauthenticated');
    final signOuts = _signOuts;
    try {
      return await call(session.idToken);
    } on ClubAuthException catch (error) {
      if (error.code != 'unauthenticated') rethrow;
      final fresh = await widget.auth.refresh(session);
      if (!mounted || signOuts != _signOuts) rethrow;
      _keep(fresh);
      return call(fresh.idToken);
    }
  }

  Future<void> _load() async {
    try {
      final member = await _authed(widget.membership.me);
      final members = await _authed(widget.membership.members);
      final invites = member.role == 'organizer'
          ? await _authed(widget.membership.invites)
          : const <ClubInviteView>[];
      _member = member;
      _members = members;
      _invites = invites;
      _stage = .home;
    } on ClubAuthException catch (error) {
      switch (error.code) {
        case 'email_not_verified':
          _stage = .needsVerification;
        case 'not_member':
          _member = null;
          _stage = .needsInvite;
        default:
          rethrow;
      }
    }
  }

  Future<void> _run(Future<void> Function() action) async {
    if (_busy) return;
    setState(() {
      _busy = true;
      _notice = null;
    });
    try {
      await action();
    } on ClubAuthException catch (error) {
      _notice = _messageFor(error.code);
      // A dead or revoked sign-in goes back to the start; a network blip keeps the saved one.
      if (const {
        'unauthenticated',
        'TOKEN_EXPIRED',
        'USER_DISABLED',
        'USER_NOT_FOUND',
      }.contains(error.code)) {
        _clear();
      }
    }
    if (mounted) setState(() => _busy = false);
  }

  String _messageFor(String code) => switch (code) {
    'EMAIL_EXISTS' => 'That email already has an account. Try Sign In.',
    'INVALID_LOGIN_CREDENTIALS' ||
    'INVALID_PASSWORD' ||
    'EMAIL_NOT_FOUND' => 'That email and password do not match.',
    'INVALID_EMAIL' || 'MISSING_EMAIL' => 'Enter a valid email address.',
    'WEAK_PASSWORD' || 'MISSING_PASSWORD' => 'Use a password of at least 6 characters.',
    'invalid_invite' => 'That invite code did not work. Ask your organizer for a new one.',
    'invalid_name' => 'Pick a short nickname without an @ sign.',
    'rules_not_accepted' => 'Please agree to the club rules first.',
    'last_organizer' => 'The club needs at least one organizer.',
    'unauthenticated' || 'TOKEN_EXPIRED' => 'Please sign in again.',
    'network' => 'Network problem. Please try again.',
    _ => 'Something went wrong. Please try again.',
  };

  void _clear() {
    _signOuts++;
    _session = null;
    _member = null;
    _members = const [];
    _invites = const [];
    _newCode = null;
    _password.clear();
    _code.clear();
    _accepted = false;
    widget.writeRefreshToken('');
    _stage = .signedOut;
  }

  Future<void> _signIn() => _run(() async {
    _keep(await widget.auth.signIn(_email.text.trim(), _password.text));
    await _load();
  });

  Future<void> _createAccount() => _run(() async {
    final session = await widget.auth.signUp(_email.text.trim(), _password.text);
    _keep(session);
    await widget.auth.sendVerificationEmail(session.idToken);
    _stage = .needsVerification;
  });

  Future<void> _resetPassword() => _run(() async {
    try {
      await widget.auth.sendPasswordReset(_email.text.trim());
    } on ClubAuthException catch (error) {
      // Never reveal whether an account exists.
      if (error.code != 'EMAIL_NOT_FOUND') rethrow;
    }
    _notice = 'If that email has an account, a reset link is on its way.';
  });

  Future<void> _checkVerified() => _run(() async {
    _keep(await widget.auth.refresh(_session!));
    await _load();
    if (_stage == .needsVerification) _notice = 'Not verified yet. Open the link in your email.';
  });

  Future<void> _resend() => _run(() async {
    await widget.auth.sendVerificationEmail(_session!.idToken);
    _notice = 'Verification email sent.';
  });

  Future<void> _join() => _run(() async {
    await _authed(
      (token) => widget.membership.join(
        token,
        code: _code.text.trim(),
        displayName: _name.text.trim(),
        acceptedRules: _accepted,
      ),
    );
    await _load();
  });

  Future<void> _manage(Future<void> Function(String idToken) change) => _run(() async {
    await _authed(change);
    await _load();
  });

  Future<void> _createInvite() => _run(() async {
    _newCode = await _authed(widget.membership.createInvite);
    await _load();
  });

  @override
  Widget build(BuildContext context) => Scaffold(
    body: SafeArea(
      child: Center(
        child: SingleChildScrollView(
          // Each stage starts at the top. Without this, the scroll position left over from
          // reaching a lower button (such as Create Account) carries into the next stage and
          // pushes its heading off the top edge.
          key: ValueKey(_stage),
          padding: const EdgeInsets.symmetric(horizontal: 24, vertical: 32),
          child: ConstrainedBox(
            constraints: const BoxConstraints(maxWidth: 420),
            child: _stage == .restoring
                ? const CircularProgressIndicator()
                : Column(
                    crossAxisAlignment: CrossAxisAlignment.stretch,
                    spacing: 12,
                    children: [
                      Text(
                        'Starlight Listening Club',
                        textAlign: TextAlign.center,
                        style: Theme.of(context).textTheme.headlineSmall,
                      ),
                      if (_sandbox.selfServeBootstrap) _sandboxBanner(),
                      if (_notice case final notice?)
                        Text(notice, key: ClubGateKeys.notice, textAlign: TextAlign.center),
                      ...switch (_stage) {
                        .restoring => const <Widget>[],
                        .signedOut => _signedOut(),
                        .needsVerification => _verification(),
                        .needsInvite => _invite(),
                        .home => _home(context),
                      },
                      if (_stage != .home)
                        TextButton(
                          key: ClubGateKeys.tryDemo,
                          onPressed: widget.onTryDemo,
                          child: const Text('Try Interactive Demo (No Login Needed)'),
                        ),
                    ],
                  ),
          ),
        ),
      ),
    ),
  );

  Widget _sandboxBanner() {
    final theme = Theme.of(context);
    final body = theme.textTheme.bodyMedium;
    return Semantics(
      identifier: 'club_sandbox_notice',
      container: true,
      child: Card(
        key: ClubGateKeys.sandboxNotice,
        margin: EdgeInsets.zero,
        color: theme.colorScheme.secondaryContainer,
        child: Padding(
          padding: const EdgeInsets.all(16),
          child: DefaultTextStyle.merge(
            style: body?.copyWith(color: theme.colorScheme.onSecondaryContainer),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              spacing: 8,
              children: [
                Text(
                  'Welcome to the try-it-out club',
                  style: theme.textTheme.titleMedium?.copyWith(
                    color: theme.colorScheme.onSecondaryContainer,
                  ),
                ),
                const Text(
                  'This is a safe practice space. Some people call a practice space like this a '
                  '"sandbox." You can sign in and click around freely, and you cannot break '
                  'anything real. It is not a permanent club yet.',
                ),
                const Text(
                  'If the club is empty, the first person who signs in with a verified email '
                  'becomes the Organizer. After that, later visitors need an invite code from '
                  'the Organizer to join as a Member.',
                ),
                const Text(
                  'Just want to look around? Tap "Try Interactive Demo (No Login Needed)" below. '
                  'It needs no account.',
                ),
                const Text(
                  'Every night at 3:00 AM Central, this practice club is cleared back to empty. '
                  'Test posts, invite codes, and sample members are removed, so the next visitor '
                  'can try setting up a club from scratch. Nothing typed here is permanent.',
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }

  List<Widget> _signedOut() => [
    const Text('This is an invite-only club.', textAlign: TextAlign.center),
    TextField(
      key: ClubGateKeys.email,
      controller: _email,
      keyboardType: TextInputType.emailAddress,
      autocorrect: false,
      decoration: const InputDecoration(labelText: 'Email'),
    ),
    TextField(
      key: ClubGateKeys.password,
      controller: _password,
      obscureText: true,
      decoration: const InputDecoration(labelText: 'Password'),
    ),
    FilledButton(
      key: ClubGateKeys.signIn,
      onPressed: _busy ? null : _signIn,
      child: const Text('Sign In'),
    ),
    OutlinedButton(
      key: ClubGateKeys.createAccount,
      onPressed: _busy ? null : _createAccount,
      child: const Text('Create Account'),
    ),
    TextButton(
      key: ClubGateKeys.forgotPassword,
      onPressed: _busy ? null : _resetPassword,
      child: const Text('Forgot Password?'),
    ),
  ];

  List<Widget> _verification() => [
    const Text('Check your email and open the verification link.', textAlign: TextAlign.center),
    FilledButton(
      key: ClubGateKeys.checkVerified,
      onPressed: _busy ? null : _checkVerified,
      child: const Text('I Verified My Email'),
    ),
    OutlinedButton(
      key: ClubGateKeys.resendVerification,
      onPressed: _busy ? null : _resend,
      child: const Text('Resend Email'),
    ),
    _signOutButton(),
  ];

  List<Widget> _invite() => [
    TextField(
      key: ClubGateKeys.inviteCode,
      controller: _code,
      autocorrect: false,
      decoration: const InputDecoration(labelText: 'Invite code'),
    ),
    TextField(
      key: ClubGateKeys.displayName,
      controller: _name,
      maxLength: 40,
      decoration: const InputDecoration(labelText: 'Nickname'),
    ),
    const Text(
      'Club rules: be kind. Never share your full name, school, address or phone number. '
      'Tell an organizer if something feels wrong.',
    ),
    CheckboxListTile(
      key: ClubGateKeys.acceptRules,
      value: _accepted,
      onChanged: (value) => setState(() => _accepted = value ?? false),
      title: const Text('I agree to the club rules'),
    ),
    FilledButton(
      key: ClubGateKeys.join,
      onPressed: _busy || !_accepted ? null : _join,
      child: const Text('Join Club'),
    ),
    _signOutButton(),
  ];

  List<Widget> _home(BuildContext context) {
    final me = _member!;
    final organizer = me.role == 'organizer';
    final moderator = organizer || me.role == 'moderator';
    final heading = Theme.of(context).textTheme.titleMedium;
    return [
      Text('Welcome, ${me.displayName}', textAlign: TextAlign.center),
      Text('Your role: ${me.role}', textAlign: TextAlign.center),
      ClubSafetyPanel(client: widget.safety, call: _authed, me: me, members: _members),
      Text('Members', style: heading),
      for (final member in _members)
        ListTile(
          title: Text(member.displayName),
          subtitle: Text(member.role),
          trailing: member.uid != me.uid && (organizer || moderator && member.role == 'member')
              ? _memberMenu(member, organizer: organizer)
              : null,
        ),
      if (organizer) ...[
        Text('Invites', style: heading),
        FilledButton(
          key: ClubGateKeys.createInvite,
          onPressed: _busy ? null : _createInvite,
          child: const Text('Create Invite'),
        ),
        if (_newCode case final code?) ...[
          SelectableText(code, key: ClubGateKeys.newInviteCode, textAlign: TextAlign.center),
          const Text('Share it privately. It works once and expires in 7 days.'),
        ],
        for (final (index, invite) in _invites.indexed)
          ListTile(
            title: Text('Invite ${index + 1}'),
            subtitle: Text('${invite.usesCount} of ${invite.maxUses} used'),
            trailing: invite.revoked
                ? const Text('Revoked')
                : TextButton(
                    onPressed: _busy
                        ? null
                        : () =>
                              _manage((token) => widget.membership.revokeInvite(token, invite.id)),
                    child: const Text('Revoke'),
                  ),
          ),
      ],
      _signOutButton(),
    ];
  }

  Widget _memberMenu(ClubMemberView member, {required bool organizer}) => PopupMenuButton<String>(
    enabled: !_busy,
    tooltip: 'Manage ${member.displayName}',
    onSelected: (choice) => _manage(
      (token) => switch (choice) {
        'remove' => widget.membership.removeMember(token, member.uid),
        'mute1' => widget.safety.mute(token, member.uid, hours: 1),
        'mute24' => widget.safety.mute(token, member.uid, hours: 24),
        'mute' => widget.safety.mute(token, member.uid),
        'unmute' => widget.safety.unmute(token, member.uid),
        _ => widget.membership.setRole(token, member.uid, choice),
      },
    ),
    itemBuilder: (_) => [
      // Organizers cannot be muted, but one muted before a promotion can still be unmuted.
      if (member.role != 'organizer') ...const [
        PopupMenuItem(value: 'mute1', child: Text('Mute for 1 hour')),
        PopupMenuItem(value: 'mute24', child: Text('Mute for 24 hours')),
        PopupMenuItem(value: 'mute', child: Text('Mute until lifted')),
      ],
      const PopupMenuItem(value: 'unmute', child: Text('Unmute')),
      if (organizer) ...const [
        PopupMenuItem(value: 'moderator', child: Text('Make moderator')),
        PopupMenuItem(value: 'member', child: Text('Make member')),
        PopupMenuItem(value: 'remove', child: Text('Remove from club')),
      ],
    ],
  );

  Widget _signOutButton() => TextButton(
    key: ClubGateKeys.signOut,
    onPressed: _busy ? null : () => setState(_clear),
    child: const Text('Sign Out'),
  );
}
