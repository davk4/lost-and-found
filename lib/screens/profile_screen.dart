import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../data/auth_store.dart';
import '../data/item_store.dart';
import '../models/item.dart';
import '../services/api_service.dart';
import '../utils/breakpoints.dart';
import '../utils/format.dart';
import '../widgets/empty_state.dart';
import '../widgets/item_card.dart';
import 'detail_screen.dart';

/// Профайл: хэрэглэгчийн мэдээлэл + миний зарууд + гарах
class ProfileScreen extends StatefulWidget {
  const ProfileScreen({super.key});

  @override
  State<ProfileScreen> createState() => _ProfileScreenState();
}

class _ProfileScreenState extends State<ProfileScreen> {
  Future<List<LostItem>>? _mine;
  String? _loadedFor;
  int? _lastCount;

  void _reload() {
    setState(() => _mine = context.read<ApiService>().fetchMyItems());
  }

  @override
  Widget build(BuildContext context) {
    final auth = context.watch<AuthStore>();
    // Зар нэмэх/устгах бүрт дахин ачаална
    final count = context.watch<ItemStore>().all.length;
    final user = auth.user;
    if (user == null) return const SizedBox.shrink();

    if (_loadedFor != user.id || _lastCount != count) {
      _loadedFor = user.id;
      _lastCount = count;
      _mine = context.read<ApiService>().fetchMyItems();
    }

    final theme = Theme.of(context);
    final size = Breakpoints.of(context);
    final wide = !size.isCompact;

    return Scaffold(
      appBar: AppBar(
        title: const Text('Профайл'),
        actions: [
          IconButton(
            tooltip: 'Гарах',
            icon: const Icon(Icons.logout_rounded),
            onPressed: () async {
              final ok = await showDialog<bool>(
                context: context,
                builder: (ctx) => AlertDialog(
                  title: const Text('Гарах уу?'),
                  actions: [
                    TextButton(
                        onPressed: () => Navigator.pop(ctx, false),
                        child: const Text('Үгүй')),
                    FilledButton(
                        onPressed: () => Navigator.pop(ctx, true),
                        child: const Text('Гарах')),
                  ],
                ),
              );
              if (ok == true) await auth.logout();
            },
          ),
        ],
      ),
      body: LayoutBuilder(builder: (context, box) {
        // Агуулгыг 900px-ээс өргөнгүй байлгаж голлуулна
        final hPad = ((box.maxWidth - 900) / 2)
            .clamp(size.gutter, double.infinity)
            .toDouble();
        return RefreshIndicator(
          onRefresh: () async => _reload(),
          child: FutureBuilder<List<LostItem>>(
            future: _mine,
            builder: (context, snap) {
              final items = snap.data ?? const <LostItem>[];
              final active = items.where((i) => !i.resolved).length;
              final resolved = items.length - active;

              return ListView(
                padding: EdgeInsets.fromLTRB(hPad, 8, hPad, 24),
                children: [
                  Card(
                    child: Padding(
                      padding: const EdgeInsets.all(16),
                      child: Row(
                        children: [
                          CircleAvatar(
                            radius: 30,
                            backgroundColor: theme.colorScheme.primary,
                            child: Text(user.initials,
                                style: const TextStyle(
                                    color: Colors.white,
                                    fontSize: 24,
                                    fontWeight: FontWeight.w800)),
                          ),
                          const SizedBox(width: 16),
                          Expanded(
                            child: Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                Text(user.name,
                                    style: theme.textTheme.titleLarge?.copyWith(
                                        fontWeight: FontWeight.w800)),
                                Text(user.phone,
                                    style: TextStyle(
                                        color: theme.colorScheme.outline)),
                                Text(
                                    'Бүртгүүлсэн: ${formatDate(user.createdAt)}',
                                    style: theme.textTheme.bodySmall?.copyWith(
                                        color: theme.colorScheme.outline)),
                              ],
                            ),
                          ),
                        ],
                      ),
                    ),
                  ),
                  const SizedBox(height: 12),
                  Row(
                    children: [
                      _Stat(label: 'Нийт зар', value: items.length),
                      const SizedBox(width: 10),
                      _Stat(label: 'Идэвхтэй', value: active),
                      const SizedBox(width: 10),
                      _Stat(label: 'Шийдэгдсэн', value: resolved),
                    ],
                  ),
                  const SizedBox(height: 20),
                  Text('Миний зарууд',
                      style: theme.textTheme.titleMedium
                          ?.copyWith(fontWeight: FontWeight.w800)),
                  const SizedBox(height: 10),
                  if (snap.connectionState == ConnectionState.waiting)
                    const Padding(
                      padding: EdgeInsets.all(32),
                      child: Center(child: CircularProgressIndicator()),
                    )
                  else if (snap.hasError)
                    EmptyState(
                      icon: Icons.cloud_off_rounded,
                      title: 'Ачаалж чадсангүй',
                      message: '${snap.error}',
                    )
                  else if (items.isEmpty)
                    const EmptyState(
                      icon: Icons.post_add_rounded,
                      title: 'Зар алга',
                      message:
                          'Доорх "Зар нэмэх" товчоор анхны зараа нийтлээрэй.',
                    )
                  else
                    // Өргөн дэлгэц дээр 2 баганатай grid
                    GridView.builder(
                      shrinkWrap: true,
                      physics: const NeverScrollableScrollPhysics(),
                      gridDelegate: SliverGridDelegateWithFixedCrossAxisCount(
                        crossAxisCount: wide ? 2 : 1,
                        mainAxisSpacing: 10,
                        crossAxisSpacing: 12,
                        mainAxisExtent:
                            92 * MediaQuery.textScalerOf(context).scale(1),
                      ),
                      itemCount: items.length,
                      itemBuilder: (context, i) => ItemListTile(
                        item: items[i],
                        onTap: () async {
                          await Navigator.of(context).push(MaterialPageRoute(
                            builder: (_) => DetailScreen(itemId: items[i].id),
                          ));
                          if (mounted) _reload();
                        },
                      ),
                    ),
                ],
              );
            },
          ),
        );
      }),
    );
  }
}

class _Stat extends StatelessWidget {
  const _Stat({required this.label, required this.value});
  final String label;
  final int value;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    return Expanded(
      child: Card(
        child: Padding(
          padding: const EdgeInsets.symmetric(vertical: 14),
          child: Column(
            children: [
              Text('$value',
                  style: theme.textTheme.headlineSmall?.copyWith(
                      fontWeight: FontWeight.w800,
                      color: theme.colorScheme.primary)),
              Text(label,
                  style: theme.textTheme.labelMedium
                      ?.copyWith(color: theme.colorScheme.outline)),
            ],
          ),
        ),
      ),
    );
  }
}
