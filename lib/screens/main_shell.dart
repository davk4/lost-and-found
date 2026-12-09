import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../data/auth_store.dart';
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

    return Scaffold(
      body: IndexedStack(
        index: index == 2 ? 1 : 0,
        children: const [HomeScreen(), ProfileScreen()],
      ),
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
