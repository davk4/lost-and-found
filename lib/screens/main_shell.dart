import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../data/auth_store.dart';
import '../data/campus_locations.dart';
import '../utils/breakpoints.dart';
import 'add_item_screen.dart';
import 'home_screen.dart';
import 'login_screen.dart';
import 'profile_screen.dart';

/// Доод цэстэй үндсэн бүтэц: Нүүр | + Зар нэмэх | Профайл
class MainShell extends StatefulWidget {
  const MainShell({super.key});

  @override
  State<MainShell> createState() => _MainShellState();
}

class _MainShellState extends State<MainShell> {
  int _index = 0;

  /// Нэвтрээгүй бол эхлээд нэвтрэх дэлгэц гаргана
  Future<bool> _ensureLoggedIn() async {
    if (context.read<AuthStore>().isLoggedIn) return true;
    final ok = await Navigator.of(context).push<bool>(
      MaterialPageRoute(builder: (_) => const LoginScreen()),
    );
    return ok == true;
  }

  Future<void> _onAdd() async {
    if (!await _ensureLoggedIn() || !mounted) return;
    Navigator.of(context).push(
      MaterialPageRoute(builder: (_) => const AddItemScreen()),
    );
  }

  Future<void> _onTab(int i) async {
    if (i == 1) return _onAdd();
    if (i == 2 && !await _ensureLoggedIn()) return;
    setState(() => _index = i);
  }

  @override
  Widget build(BuildContext context) {
    final auth = context.watch<AuthStore>();
    // Гарсан үед профайл табаас нүүр рүү буцаана
    final index = (_index == 2 && !auth.isLoggedIn) ? 0 : _index;
    final size = Breakpoints.of(context);

    final body = IndexedStack(
      index: index == 2 ? 1 : 0,
      children: const [HomeScreen(), ProfileScreen()],
    );

    // Tablet / desktop: зүүн талд NavigationRail
    if (!size.isCompact) {
      final extended = size.isExpanded;
      final scheme = Theme.of(context).colorScheme;
      return Scaffold(
        body: Row(
          children: [
            SafeArea(
              right: false,
              child: NavigationRail(
                extended: extended,
                minExtendedWidth: 232,
                backgroundColor: Theme.of(context).cardTheme.color,
                selectedIndex: index == 2 ? 1 : 0,
                onDestinationSelected: (i) => _onTab(i == 1 ? 2 : 0),
                labelType: extended
                    ? NavigationRailLabelType.none
                    : NavigationRailLabelType.all,
                leading: Padding(
                  padding: const EdgeInsets.fromLTRB(8, 12, 8, 20),
                  child: extended
                      ? SizedBox(
                          width: 200,
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              const Row(children: [
                                _Logo(),
                                SizedBox(width: 10),
                                Expanded(
                                  child: Text('$campusName\nLost & Found',
                                      style: TextStyle(
                                          fontWeight: FontWeight.w800,
                                          height: 1.15)),
                                ),
                              ]),
                              const SizedBox(height: 20),
                              SizedBox(
                                width: double.infinity,
                                child: FilledButton.icon(
                                  onPressed: _onAdd,
                                  icon: const Icon(Icons.add_rounded),
                                  label: const Text('Зар нэмэх'),
                                ),
                              ),
                            ],
                          ),
                        )
                      : Column(children: [
                          const _Logo(),
                          const SizedBox(height: 16),
                          FloatingActionButton(
                            heroTag: 'rail-add',
                            elevation: 0,
                            tooltip: 'Зар нэмэх',
                            onPressed: _onAdd,
                            child: const Icon(Icons.add_rounded),
                          ),
                        ]),
                ),
                destinations: const [
                  NavigationRailDestination(
                    icon: Icon(Icons.home_outlined),
                    selectedIcon: Icon(Icons.home_rounded),
                    label: Text('Нүүр'),
                  ),
                  NavigationRailDestination(
                    icon: Icon(Icons.person_outline_rounded),
                    selectedIcon: Icon(Icons.person_rounded),
                    label: Text('Профайл'),
                  ),
                ],
              ),
            ),
            VerticalDivider(
                width: 1, color: scheme.outlineVariant.withValues(alpha: 0.4)),
            Expanded(child: body),
          ],
        ),
      );
    }

    return Scaffold(
      body: body,
      bottomNavigationBar: NavigationBar(
        selectedIndex: index,
        onDestinationSelected: _onTab,
        labelBehavior: NavigationDestinationLabelBehavior.alwaysShow,
        destinations: [
          const NavigationDestination(
            icon: Icon(Icons.home_outlined),
            selectedIcon: Icon(Icons.home_rounded),
            label: 'Нүүр',
          ),
          NavigationDestination(
            icon: Container(
              padding: const EdgeInsets.all(6),
              decoration: BoxDecoration(
                color: Theme.of(context).colorScheme.primary,
                borderRadius: BorderRadius.circular(12),
              ),
              child: const Icon(Icons.add_rounded, color: Colors.white),
            ),
            label: 'Зар нэмэх',
          ),
          const NavigationDestination(
            icon: Icon(Icons.person_outline_rounded),
            selectedIcon: Icon(Icons.person_rounded),
            label: 'Профайл',
          ),
        ],
      ),
    );
  }
}

class _Logo extends StatelessWidget {
  const _Logo();

  @override
  Widget build(BuildContext context) => Container(
        padding: const EdgeInsets.all(8),
        decoration: BoxDecoration(
          gradient: const LinearGradient(
            colors: [Color(0xFF4F46E5), Color(0xFF7C3AED)],
          ),
          borderRadius: BorderRadius.circular(12),
        ),
        child: const Icon(Icons.travel_explore_rounded, color: Colors.white),
      );
}
