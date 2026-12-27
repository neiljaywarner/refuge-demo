import 'package:flutter/material.dart';

/// Marks the subtree as the zero-login Demo Mode sandbox.
class DemoModeScope extends InheritedWidget {
  /// Creates the marker around [child].
  const DemoModeScope({super.key, required super.child});

  /// Whether [context] is inside Demo Mode.
  static bool of(BuildContext context) =>
      context.dependOnInheritedWidgetOfExactType<DemoModeScope>() != null;

  @override
  bool updateShouldNotify(DemoModeScope oldWidget) => false;
}

/// Keys used to identify specific widgets within the demo entry flow.
abstract final class DemoEntryKeys {
  /// Key for the invite gate container.
  static const ValueKey<String> inviteGate = ValueKey<String>('inviteGate');

  /// Key for the button to trigger the interactive demo.
  static const ValueKey<String> tryDemoButton = ValueKey<String>('tryDemoButton');

  /// Key for the demo mode banner.
  static const ValueKey<String> demoBanner = ValueKey<String>('demoBanner');

  /// Key for the button to switch to real sign-in.
  static const ValueKey<String> realSignInButton = ValueKey<String>('realSignInButton');
}

/// A widget that displays an invite-only entry screen.
class InviteOnlyEntry extends StatelessWidget {
  /// Callback triggered when the user attempts to try the demo.
  final VoidCallback onTryDemo;

  /// Creates an [InviteOnlyEntry].
  const InviteOnlyEntry({super.key, required this.onTryDemo});

  @override
  Widget build(BuildContext context) => Scaffold(
    body: Center(
      child: SingleChildScrollView(
        child: Container(
          key: DemoEntryKeys.inviteGate,
          constraints: const BoxConstraints(maxWidth: 420),
          padding: const EdgeInsets.all(24),
          child: Column(
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              const Icon(Icons.lock_outline, size: 64),
              const SizedBox(height: 16),
              Text(
                'Starlight Listening Club',
                style: Theme.of(
                  context,
                ).textTheme.headlineMedium?.copyWith(fontWeight: FontWeight.bold),
              ),
              const SizedBox(height: 8),
              const Text('Starlight Listening Club'),
              const SizedBox(height: 16),
              const Text('This is an invite-only club.', textAlign: TextAlign.center),
              const SizedBox(height: 8),
              const Text(
                'Member sign-in is not open yet. Your organizer will send '
                'an invite when it is.',
                textAlign: TextAlign.center,
              ),
              const SizedBox(height: 32),
              OutlinedButton(
                key: DemoEntryKeys.tryDemoButton,
                onPressed: onTryDemo,
                child: const Text('Try Interactive Demo (No Login Needed)'),
              ),
            ],
          ),
        ),
      ),
    ),
  );
}

/// A widget that displays a banner indicating demo mode.
class DemoModeBanner extends StatelessWidget {
  /// Callback triggered when the user switches to real sign-in.
  final VoidCallback onRealSignIn;

  /// Creates a [DemoModeBanner].
  const DemoModeBanner({super.key, required this.onRealSignIn});

  @override
  Widget build(BuildContext context) {
    final colorScheme = Theme.of(context).colorScheme;
    return SafeArea(
      bottom: false,
      child: Material(
        key: DemoEntryKeys.demoBanner,
        color: colorScheme.secondaryContainer,
        child: Container(
          width: double.infinity,
          padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
          child: Wrap(
            alignment: WrapAlignment.center,
            crossAxisAlignment: WrapCrossAlignment.center,
            spacing: 16,
            children: [
              Text(
                'Demo Mode | Previewing Organizer & Member Views',
                style: TextStyle(color: colorScheme.onSecondaryContainer),
              ),
              TextButton(
                key: DemoEntryKeys.realSignInButton,
                onPressed: onRealSignIn,
                child: const Text('Switch to Real Sign-In'),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
