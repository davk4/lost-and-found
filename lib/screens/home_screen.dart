import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../data/campus_locations.dart';
import '../data/item_store.dart';
import '../models/item.dart';
import '../theme.dart';
import '../widgets/empty_state.dart';
import '../widgets/item_card.dart';
import '../widgets/location_picker.dart';
import 'detail_screen.dart';

/// Нүүр: хайлт, шүүлтүүр, ангилал, 2-3 баганатай зарын grid
class HomeScreen extends StatefulWidget {
  const HomeScreen({super.key});

  @override
  State<HomeScreen> createState() => _HomeScreenState();
}

class _HomeScreenState extends State<HomeScreen> {
  final _searchCtrl = TextEditingController();

  @override
  void dispose() {
    _searchCtrl.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final store = context.watch<ItemStore>();
    final items = store.filtered;
    final width = MediaQuery.of(context).size.width;
    final columns = width > 1100
        ? 5
        : width > 850
            ? 4
            : width > 600
                ? 3
                : 2;

    return Scaffold(
      body: SafeArea(
        bottom: false,
        child: RefreshIndicator(
          onRefresh: store.load,
          child: CustomScrollView(
            physics: const AlwaysScrollableScrollPhysics(),
            slivers: [
              SliverToBoxAdapter(child: _TopBar(searchCtrl: _searchCtrl)),
              const SliverToBoxAdapter(child: _CategoryRow()),
              const SliverToBoxAdapter(child: _FilterBar()),
              SliverPadding(
                padding: const EdgeInsets.fromLTRB(16, 4, 16, 8),
                sliver: SliverToBoxAdapter(
                  child: Text(
                    store.loading ? 'Ачаалж байна...' : '${items.length} зар',
                    style: Theme.of(context).textTheme.labelLarge?.copyWith(
                        color: Theme.of(context).colorScheme.outline),
                  ),
                ),
              ),
              if (store.loading && store.all.isEmpty)
                const SliverFillRemaining(
                  hasScrollBody: false,
                  child: Center(child: CircularProgressIndicator()),
                )
              else if (store.error != null && store.all.isEmpty)
                SliverFillRemaining(
                  hasScrollBody: false,
                  child: Column(
                    mainAxisAlignment: MainAxisAlignment.center,
                    children: [
                      const EmptyState(
                        icon: Icons.cloud_off_rounded,
                        title: 'Сервертэй холбогдсонгүй',
                        message:
                            'API (dotnet run) асаалттай эсэхийг шалгана уу.',
                      ),
                      FilledButton.tonalIcon(
                        onPressed: store.load,
                        icon: const Icon(Icons.refresh_rounded),
                        label: const Text('Дахин оролдох'),
                      ),
                    ],
                  ),
                )
              else if (items.isEmpty)
                const SliverFillRemaining(
                  hasScrollBody: false,
                  child: EmptyState(
                    icon: Icons.inventory_2_outlined,
                    title: 'Зар олдсонгүй',
                    message: 'Хайлт эсвэл шүүлтүүрээ өөрчилж үзээрэй.',
                  ),
                )
              else
                SliverPadding(
                  padding: const EdgeInsets.fromLTRB(16, 0, 16, 24),
                  sliver: SliverGrid.builder(
                    gridDelegate: SliverGridDelegateWithFixedCrossAxisCount(
                      crossAxisCount: columns,
                      mainAxisSpacing: 12,
                      crossAxisSpacing: 12,
                      mainAxisExtent:
                          (width - 32 - (columns - 1) * 12) / columns + 130,
                    ),
                    itemCount: items.length,
                    itemBuilder: (context, i) => ItemGridCard(
                      item: items[i],
                      onTap: () => Navigator.of(context).push(MaterialPageRoute(
                        builder: (_) => DetailScreen(itemId: items[i].id),
                      )),
                    ),
                  ),
                ),
            ],
          ),
        ),
      ),
    );
  }
}

class _TopBar extends StatelessWidget {
  const _TopBar({required this.searchCtrl});
  final TextEditingController searchCtrl;

  @override
  Widget build(BuildContext context) {
    final store = context.watch<ItemStore>();
    final theme = Theme.of(context);

    return Container(
      padding: const EdgeInsets.fromLTRB(16, 12, 16, 16),
      decoration: const BoxDecoration(
        gradient: LinearGradient(
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
          colors: [AppTheme.orangeLight, AppTheme.orangeDark],
        ),
        borderRadius: BorderRadius.vertical(bottom: Radius.circular(24)),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Container(
                padding: const EdgeInsets.all(8),
                decoration: BoxDecoration(
                  color: Colors.white.withValues(alpha: 0.18),
                  borderRadius: BorderRadius.circular(12),
                ),
                child: const Icon(Icons.travel_explore_rounded,
                    color: Colors.white),
              ),
              const SizedBox(width: 10),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text('$campusName Lost & Found',
                        style: theme.textTheme.titleLarge?.copyWith(
                            color: Colors.white, fontWeight: FontWeight.w800)),
                    const Text('Алдсанаа ол, олсноо эзэнд нь хүргэ',
                        style: TextStyle(color: Colors.white70, fontSize: 12)),
                  ],
                ),
              ),
            ],
          ),
          const SizedBox(height: 14),
          TextField(
            controller: searchCtrl,
            onChanged: store.setQuery,
            decoration: InputDecoration(
              hintText: 'Юу хайж байна вэ? (утас, түлхүүр...)',
              prefixIcon: const Icon(Icons.search_rounded),
              filled: true,
              fillColor: theme.colorScheme.surface,
              enabledBorder: OutlineInputBorder(
                borderRadius: BorderRadius.circular(14),
                borderSide: BorderSide.none,
              ),
              suffixIcon: store.query.isEmpty
                  ? null
                  : IconButton(
                      icon: const Icon(Icons.close_rounded),
                      onPressed: () {
                        searchCtrl.clear();
                        store.setQuery('');
                      },
                    ),
            ),
          ),
        ],
      ),
    );
  }
}

/// Ангиллын дугуй icon-ууд (хэвтээ гүйлгэх)
class _CategoryRow extends StatelessWidget {
  const _CategoryRow();

  @override
  Widget build(BuildContext context) {
    final store = context.watch<ItemStore>();
    final scheme = Theme.of(context).colorScheme;

    Widget item(String label, IconData icon, Color color, ItemCategory? value) {
      final selected = store.category == value;
      return InkWell(
        borderRadius: BorderRadius.circular(16),
        onTap: () => store.setCategory(selected ? null : value),
        child: SizedBox(
          width: 74,
          child: Column(
            children: [
              AnimatedContainer(
                duration: const Duration(milliseconds: 180),
                width: 54,
                height: 54,
                decoration: BoxDecoration(
                  color: selected ? color : color.withValues(alpha: 0.12),
                  borderRadius: BorderRadius.circular(18),
                ),
                child: Icon(icon, color: selected ? Colors.white : color),
              ),
              const SizedBox(height: 6),
              Text(
                label,
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
                style: TextStyle(
                  fontSize: 11.5,
                  fontWeight: selected ? FontWeight.w800 : FontWeight.w500,
                  color: selected ? color : scheme.onSurface,
                ),
              ),
            ],
          ),
        ),
      );
    }

    return SizedBox(
      height: 96,
      child: ListView(
        scrollDirection: Axis.horizontal,
        padding: const EdgeInsets.fromLTRB(10, 14, 10, 0),
        children: [
          item('Бүгд', Icons.apps_rounded, scheme.primary, null),
          for (final c in ItemCategory.values)
            item(c.label, c.icon, c.color, c),
        ],
      ),
    );
  }
}

/// Алдсан/Олдсон + Байршлын шүүлтүүр
class _FilterBar extends StatelessWidget {
  const _FilterBar();

  @override
  Widget build(BuildContext context) {
    final store = context.watch<ItemStore>();
    final scheme = Theme.of(context).colorScheme;
    final place = store.place;

    Widget statusChip(String label, ItemStatus? value, Color color) {
      final selected = store.status == value;
      return Padding(
        padding: const EdgeInsets.only(right: 8),
        child: ChoiceChip(
          label: Text(label),
          selected: selected,
          showCheckmark: false,
          selectedColor: color,
          labelStyle: TextStyle(
            color: selected ? Colors.white : scheme.onSurface,
            fontWeight: FontWeight.w700,
          ),
          onSelected: (_) => store.setStatus(value),
        ),
      );
    }

    return SingleChildScrollView(
      scrollDirection: Axis.horizontal,
      padding: const EdgeInsets.fromLTRB(16, 8, 16, 8),
      child: Row(
        children: [
          statusChip('Бүгд', null, scheme.primary),
          statusChip('Алдсан', ItemStatus.lost, AppTheme.lostColor),
          statusChip('Олдсон', ItemStatus.found, AppTheme.foundColor),
          const SizedBox(width: 4),
          InputChip(
            avatar: Icon(Icons.place_rounded,
                size: 18, color: place == null ? scheme.primary : Colors.white),
            label: Text(place?.label ?? 'Бүх газар'),
            selected: place != null,
            showCheckmark: false,
            selectedColor: scheme.primary,
            labelStyle: TextStyle(
              color: place == null ? scheme.onSurface : Colors.white,
              fontWeight: FontWeight.w700,
            ),
            onPressed: () async {
              final picked = await showLocationPicker(context, forFilter: true);
              if (picked != null) store.setPlace(picked);
            },
            onDeleted: place == null ? null : () => store.setPlace(null),
            deleteIconColor: Colors.white,
          ),
        ],
      ),
    );
  }
}
