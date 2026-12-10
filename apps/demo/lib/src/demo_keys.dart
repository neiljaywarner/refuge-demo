import 'package:flutter/foundation.dart';

/// Keys the neutral demo shell exposes to Patrol finders.
abstract final class DemoKeys {
  /// App bar title on the shell.
  static const collectiveTitle = ValueKey<String>('demo-collective-title');

  /// Bottom-nav icon for Home.
  static const homeTab = ValueKey<String>('demo-nav-home');

  /// Bottom-nav icon for Feed.
  static const feedTab = ValueKey<String>('demo-nav-feed');

  /// Bottom-nav icon for Profile.
  static const profileTab = ValueKey<String>('demo-nav-profile');

  /// Show & Tell composer field. Same value the shell already uses.
  static const postInput = ValueKey<String>('composer.postInput');

  /// Show & Tell submit button. Same value the shell already uses.
  static const postSubmit = ValueKey<String>('composer.postSubmit');

  /// Direct message compose field.
  static const dmInput = ValueKey<String>('dm.messageInput');

  /// Direct message send button.
  static const dmSubmit = ValueKey<String>('dm.messageSubmit');

  /// Recipient chip for persona [id].
  static ValueKey<String> dmRecipient(String personaId) =>
      ValueKey<String>('dm.recipient.$personaId');

  /// Card for the post [id].
  static ValueKey<String> postCard(String id) => ValueKey<String>('post-card-$id');

  /// Card for the gathering [id].
  static ValueKey<String> callCard(String id) => ValueKey<String>('call-card-$id');

  /// Coming-soon pilot CTA on Home (`#60`).
  static const pilotCta = ValueKey<String>('marketing.pilotCta');
}
