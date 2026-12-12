// ignore_for_file: deprecated_member_use

import 'package:flutter/material.dart';
import 'package:refuge_bdd_steps/src/refuge_bdd_context.dart';
import 'package:refuge_testing/refuge_testing.dart';
import 'package:refuge_ui/refuge_ui.dart';

/// Minimal tenant-neutral shell for package step tests.
class RefugeBddFixtureApp extends StatelessWidget {
  /// Creates the fixture with [context].
  const RefugeBddFixtureApp({required this.context, super.key});

  /// Scenario state wired into the widget tree.
  final RefugeBddContext context;

  @override
  Widget build(BuildContext context) => RefugeBddScope(
    context: this.context,
    child: MaterialApp(
      theme: SensoryThemeData.getTheme(this.context.sensoryMode),
      home: _RefugeBddFixtureHome(context: this.context),
    ),
  );
}

class _RefugeBddFixtureHome extends StatefulWidget {
  const _RefugeBddFixtureHome({required this.context});

  final RefugeBddContext context;

  @override
  State<_RefugeBddFixtureHome> createState() => _RefugeBddFixtureHomeState();
}

class _RefugeBddFixtureHomeState extends State<_RefugeBddFixtureHome> {
  var _selectedIndex = 0;
  var _busy = false;
  final _composer = TextEditingController();

  @override
  void dispose() {
    _composer.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final bdd = widget.context;
    return MediaQuery(
      data: MediaQuery.of(context).copyWith(textScaler: TextScaler.linear(bdd.fontScale)),
      child: Scaffold(
        appBar: AppBar(
          title: Text(bdd.tenant.displayName),
          actions: [
            if (bdd.signedIn)
              Semantics(
                identifier: RefugeSemantics.profileAvatarButton,
                child: IconButton(onPressed: () {}, icon: const Icon(Icons.person_outline)),
              ),
          ],
        ),
        body: Column(
          children: [
            if (!bdd.online) const ListTile(leading: Icon(Icons.cloud_off), title: Text('Offline')),
            Expanded(child: _panelForIndex(_selectedIndex, bdd)),
          ],
        ),
        bottomNavigationBar: Semantics(
          identifier: RefugeSemantics.belongBottomNav,
          child: NavigationBar(
            selectedIndex: _selectedIndex,
            onDestinationSelected: (index) => setState(() => _selectedIndex = index),
            destinations: [
              NavigationDestination(
                icon: Semantics(
                  identifier: RefugeSemantics.bottomNavTabHome,
                  child: const Icon(Icons.home_outlined),
                ),
                label: 'Home',
              ),
              NavigationDestination(
                icon: Semantics(
                  identifier: RefugeSemantics.bottomNavTabNotifications,
                  child: const Icon(Icons.notifications_outlined),
                ),
                label: 'Alerts',
              ),
              NavigationDestination(
                icon: Semantics(
                  identifier: RefugeSemantics.bottomNavTabMessages,
                  child: const Icon(Icons.chat_bubble_outline),
                ),
                label: 'Messages',
              ),
              NavigationDestination(
                icon: Semantics(
                  identifier: RefugeSemantics.bottomNavTabSearch,
                  child: const Icon(Icons.search),
                ),
                label: 'Search',
              ),
            ],
          ),
        ),
        floatingActionButton: Semantics(
          identifier: RefugeSemantics.sensoryThemeToggleButton,
          child: FloatingActionButton(
            onPressed: () => setState(() => _busy = !_busy),
            child: const Icon(Icons.palette_outlined),
          ),
        ),
      ),
    );
  }

  Widget _panelForIndex(int index, RefugeBddContext bdd) => switch (index) {
    0 => Semantics(
      identifier: RefugeSemantics.feedTab,
      label: bdd.tenant.feedTitle,
      child: _FeedPanel(busy: _busy, composer: _composer, itemCount: bdd.signedIn ? 2 : 0),
    ),
    1 => const Center(child: Text('Alerts panel')),
    2 => const Center(child: Text('Messages panel')),
    3 => const Center(child: Text('Search panel')),
    _ => const SizedBox.shrink(),
  };
}

class _FeedPanel extends StatelessWidget {
  const _FeedPanel({required this.busy, required this.composer, required this.itemCount});

  final bool busy;
  final TextEditingController composer;
  final int itemCount;

  @override
  Widget build(BuildContext context) => ListView(
    padding: const EdgeInsets.all(16),
    children: [
      if (busy)
        const Padding(
          padding: EdgeInsets.only(bottom: 12),
          child: Center(child: Icon(Icons.hourglass_empty)),
        ),
      Semantics(
        identifier: RefugeSemantics.reflectionComposer,
        enabled: !busy,
        child: TextField(
          controller: composer,
          enabled: !busy,
          decoration: const InputDecoration(labelText: 'Composer'),
        ),
      ),
      for (var i = 0; i < itemCount; i++)
        ListTile(key: ValueKey('feed_item_$i'), title: Text('Item $i')),
    ],
  );
}
