import 'package:flutter/foundation.dart';

/// Keys the neutral demo shell exposes to Patrol finders.
abstract final class DemoKeys {
  /// App bar title on the shell.
  static const collectiveTitle = ValueKey<String>('demo-collective-title');

  /// Honest sample-data notice shown for offline and vertical preset previews (`#171`).
  static const sampleDataBanner = ValueKey<String>('demo-sample-data-banner');

  /// Weekly rhythm hero card rendered for vertical presets (`#171`).
  static const rhythmCard = ValueKey<String>('demo-rhythm-card');

  /// Centered primary column shared by Home, Feed, and Profile (`#247`).
  static const contentColumn = ValueKey<String>('demo-content-column');

  /// Scroll view inside [contentColumn] (`#248`).
  static const sectionScroll = ValueKey<String>('demo-section-scroll');

  /// Organizer-preview banner on Home and Feed (`#248`).
  static const organizerPreviewBanner = ValueKey<String>('demo-organizer-preview-banner');

  /// Returns the visitor from Organizer preview to Member view (`#248`).
  static const organizerPreviewBackToMember = ValueKey<String>(
    'demo-organizer-preview-back-to-member',
  );

  /// K-pop Listening Party / Comeback spotlight wrapper (`#212`).
  static const kpopSpotlight = ValueKey<String>('demo-kpop-spotlight');

  /// In-app modal sheet displaying calm rhythm notes when a link chip is tapped (`#203`).
  static const rhythmNotesSheet = ValueKey<String>('demo-rhythm-notes-sheet');

  /// Preset switcher chip for [slug] (`maker`, `study-group`, `run-club`, `golf-league`, `kpop-club`).
  static ValueKey<String> presetChip(String slug) => .new('demo-preset-$slug');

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

  /// Opens the unified two-tap Attach Media sheet from the composer (`#212`).
  static const postAttachMedia = ValueKey<String>('composer.attachMedia');

  /// Selected calm media preview shown inside the composer before posting (`#212`).
  static const postAttachedPreview = ValueKey<String>('composer.attachedPreview');

  /// Clears the selected calm media preview in the composer (`#212`).
  static const postAttachmentClear = ValueKey<String>('composer.attachmentClear');

  /// Direct message compose field.
  static const dmInput = ValueKey<String>('dm.messageInput');

  /// Direct message send button.
  static const dmSubmit = ValueKey<String>('dm.messageSubmit');

  /// Recipient chip for persona [id].
  static ValueKey<String> dmRecipient(String personaId) => .new('dm.recipient.$personaId');

  /// Card for the post [id].
  static ValueKey<String> postCard(String id) => .new('post-card-$id');

  /// Calm media preview attached to post [id] (`#212`).
  static ValueKey<String> postCardMedia(String id) => .new('post-card-media-$id');

  /// Card for the gathering [id].
  static ValueKey<String> callCard(String id) => .new('call-card-$id');

  /// Coming-soon pilot CTA on Home (`#60`).
  static const pilotCta = ValueKey<String>('marketing.pilotCta');

  /// Demo-preview Member / Organizer view switch (`#212`).
  static const roleSwitch = ValueKey<String>('demo-role-switch');

  /// Member option on the demo-preview role switch (`#212`).
  static const roleMember = ValueKey<String>('demo-role-member');

  /// Organizer option on the demo-preview role switch (`#212`).
  static const roleOrganizer = ValueKey<String>('demo-role-organizer');

  /// Calm Invite-only badge on the club or space header (`#212`).
  static const inviteOnlyBadge = ValueKey<String>('demo-invite-only-badge');

  /// Organizer-only pause / resume control for the active space (`#212`).
  static const pauseSpaceToggle = ValueKey<String>('demo-pause-space');

  /// Banner shown while the active space is paused (`#212`).
  static const pausedSpaceBanner = ValueKey<String>('demo-paused-space-banner');

  /// Member-facing notice that replaces posting while a space is paused (`#212`).
  static const pausedComposerNotice = ValueKey<String>('demo-paused-composer-notice');

  /// Organizer-only hide action for post [id] (`#212`).
  static ValueKey<String> hidePost(String id) => .new('demo-hide-post-$id');

  /// Organizer-only chip that restores hidden posts (`#212`).
  static const restoreHiddenPosts = ValueKey<String>('demo-restore-hidden-posts');

  /// Collapsed trigger chip that expands the 3-step guided demo tour (`#264`).
  static const tourTrigger = ValueKey<String>('demo-tour-trigger');

  /// Expanded 3-step guided demo tour card (`#264`).
  static const tourCard = ValueKey<String>('demo-tour-card');

  /// Advances the guided demo tour to the next step (`#264`).
  static const tourNext = ValueKey<String>('demo-tour-next');

  /// Returns the guided demo tour to the previous step (`#264`).
  static const tourBack = ValueKey<String>('demo-tour-back');

  /// Completes and dismisses the guided demo tour (`#264`).
  static const tourDone = ValueKey<String>('demo-tour-done');

  /// One-tap dismiss button on the guided demo tour (`#264`).
  static const tourDismiss = ValueKey<String>('demo-tour-dismiss');

  /// Member role preview chip inside the guided demo tour (`#264`).
  static const tourRoleMember = ValueKey<String>('demo-tour-role-member');

  /// Organizer role preview chip inside the guided demo tour (`#264`).
  static const tourRoleOrganizer = ValueKey<String>('demo-tour-role-organizer');

  /// Parent / Safety role preview chip inside the guided demo tour (`#264`).
  static const tourRoleParentSafety = ValueKey<String>('demo-tour-role-parent-safety');

  /// Semantics ids shared by BDD, Patrol, and Maestro (`#173`, aligned with `#149`).
  /// Home tab semantics id.
  static const navHomeId = 'demo_nav_home';

  /// Feed tab semantics id.
  static const navFeedId = 'demo_nav_feed';

  /// Profile tab semantics id.
  static const navProfileId = 'demo_nav_profile';

  /// Show & Tell composer field semantics id.
  static const composerInputId = 'composer_post_input';

  /// Show & Tell submit button semantics id.
  static const composerSubmitId = 'composer_post_button';

  /// Direct message field semantics id.
  static const dmInputId = 'dm_message_input';

  /// Direct message send button semantics id.
  static const dmSubmitId = 'dm_message_button';

  /// Pilot CTA semantics id.
  static const pilotCtaId = 'marketing_pilot_cta';
}
