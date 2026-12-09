import 'dart:async';

import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../data/auth_store.dart';
import '../data/campus_locations.dart';
import '../data/item_store.dart';
import '../models/item.dart';
import '../theme.dart';
import '../utils/breakpoints.dart';
import '../widgets/empty_state.dart';
import '../widgets/item_card.dart';
import '../widgets/location_picker.dart';
import 'add_item_screen.dart';
import 'detail_screen.dart';
import 'login_screen.dart';

/// Нүүр: хайлт, шүүлтүүр, ангилал, дэлгэцийн өргөнд тохирох зарын grid.
///
/// * Утас (<600): дээр градиент толгой, хэвтээ ангилал/шүүлтүүр
/// * Tablet (600-1023): нягт толгой, хэвтээ шүүлтүүр
/// * Desktop (>=1024): зүүн талд шүүлтүүрийн самбар
class HomeScreen extends StatefulWidget {
  const HomeScreen({super.key});

  @override
  State<HomeScreen> createState() => _HomeScreenState();
}

class _HomeScreenState extends State<HomeScreen> {
  final _searchCtrl = TextEditingController();
  final _scrollCtrl = ScrollController();
  Timer? _debounce;
  bool _showToTop = false;

  @override
  void initState() {
    super.initState();
    _scrollCtrl.addListener(() {
      final show = _scrollCtrl.offset > 600;
      if (show != _showToTop) setState(() => _showToTop = show);
    });
  }

  @override
  void dispose() {
    _debounce?.cancel();
    _searchCtrl.dispose();
    _scrollCtrl.dispose();
    super.dispose();
  }

  /// Бичих бүрт биш, 300мс зогссоны дараа хайна
  void _onSearchChanged(String v) {
    _debounce?.cancel();
    _debounce = Timer(const Duration(milliseconds: 300),
        () => context.read<ItemStore>().setQuery(v));
  }

  void _submitSearch(String v) {
    _debounce?.cancel();
    context.read<ItemStore>().setQuery(v);
  }

  void _clearAll() {
    _debounce?.cancel();
    _searchCtrl.clear();
    context.read<ItemStore>().clearFilters();
  }

  Future<void> _openAdd() async {
    final nav = Navigator.of(context);
    if (!context.read<AuthStore>().isLoggedIn) {
      final ok = await nav
          .push<bool>(MaterialPageRoute(builder: (_) => const LoginScreen()));
      if (ok != true) return;
    }
    nav.push(MaterialPageRoute(builder: (_) => const AddItemScreen()));
  }

  @override
  Widget build(BuildContext context) {
    final store = context.watch<ItemStore>();
    final size = Breakpoints.of(context);
    final gutter = size.gutter;

    final search = _SearchField(
      controller: _searchCtrl,
      onChanged: _onSearchChanged,
      onSubmitted: _submitSearch,
      onClear: () {
        _searchCtrl.clear();
        _submitSearch('');
      },
    );

    final slivers = <Widget>[
      if (size.isCompact)
        SliverToBoxAdapter(child: _HeroHeader(search: search))
      else
        SliverToBoxAdapter(
          child: _CompactHeader(search: search, gutter: gutter, size: size),
        ),
      if (!size.isExpanded) ...[
        SliverToBoxAdapter(child: _CategoryRow(gutter: gutter)),
        SliverToBoxAdapter(child: _FilterBar(gutter: gutter)),
      ],
      SliverPadding(
        padding: EdgeInsets.fromLTRB(gutter, 4, gutter, 10),
        sliver: SliverToBoxAdapter(
          child: _ResultSummary(onClear: _clearAll),
        ),
      ),
      ..._content(store, gutter),
      const SliverToBoxAdapter(child: SizedBox(height: 32)),
    ];

    Widget scroll = RefreshIndicator(
      onRefresh: store.load,
      child: CustomScrollView(
        controller: _scrollCtrl,
        physics: const AlwaysScrollableScrollPhysics(),
        slivers: slivers,
      ),
    );

    // Desktop: зүүн талд шүүлтүүрийн самбар + баруун талд grid
    if (size.isExpanded) {
      scroll = MaxWidth(
        maxWidth: Breakpoints.maxContent + 280,
        child: Row(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            const SizedBox(width: 280, child: _FilterSidebar()),
            Expanded(child: scroll),
          ],
        ),
      );
    } else {
      scroll = MaxWidth(child: scroll);
    }

    return Scaffold(
      body: SafeArea(bottom: false, child: scroll),
      floatingActionButton: AnimatedScale(
        scale: _showToTop ? 1 : 0,
        duration: const Duration(milliseconds: 200),
        child: FloatingActionButton.small(
          heroTag: 'to-top',
          tooltip: 'Дээш очих',
          onPressed: () => _scrollCtrl.animateTo(0,
              duration: const Duration(milliseconds: 450),
              curve: Curves.easeOutCubic),
          child: const Icon(Icons.keyboard_arrow_up_rounded),
        ),
      ),
    );
  }

  List<Widget> _content(ItemStore store, double gutter) {
    final items = store.filtered;
    final padding = EdgeInsets.symmetric(horizontal: gutter);

    if (store.loading && store.all.isEmpty) {
      return [
        SliverPadding(
          padding: padding,
          sliver: _ResponsiveGrid(
            count: 8,
            builder: (_, __) => const ItemCardSkeleton(),
          ),
        ),
      ];
    }

    if (store.error != null && store.all.isEmpty) {
      return [
        SliverFillRemaining(
          hasScrollBody: false,
          child: EmptyState(
            icon: Icons.cloud_off_rounded,
            title: 'Сервертэй холбогдсонгүй',
            message: 'API (dotnet run) асаалттай эсэхийг шалгана уу.',
            action: FilledButton.tonalIcon(
              style: FilledButton.styleFrom(minimumSize: const Size(0, 48)),
              onPressed: store.load,
              icon: const Icon(Icons.refresh_rounded),
              label: const Text('Дахин оролдох'),
            ),
          ),
        ),
      ];
    }

    if (items.isEmpty) {
      final filtered = store.hasFilters;
      return [
        SliverFillRemaining(
          hasScrollBody: false,
          child: EmptyState(
            icon: filtered
                ? Icons.search_off_rounded
                : Icons.inventory_2_outlined,
            title: filtered ? 'Тохирох зар олдсонгүй' : 'Одоогоор зар алга',
            message: filtered
                ? 'Хайлт эсвэл шүүлтүүрээ өөрчилж үзээрэй.'
                : 'Алдсан эсвэл олсон зүйлээ анхлан нийтлээрэй.',
            action: filtered
                ? OutlinedButton.icon(
                    style: OutlinedButton.styleFrom(
                        minimumSize: const Size(0, 48)),
                    onPressed: _clearAll,
                    icon: const Icon(Icons.filter_alt_off_rounded),
                    label: const Text('Шүүлтүүр цэвэрлэх'),
                  )
                : FilledButton.icon(
                    style:
                        FilledButton.styleFrom(minimumSize: const Size(0, 48)),
                    onPressed: _openAdd,
                    icon: const Icon(Icons.add_rounded),
                    label: const Text('Зар нэмэх'),
                  ),
          ),
        ),
      ];
    }

    return [
      SliverPadding(
        padding: padding,
        sliver: _ResponsiveGrid(
          count: items.length,
          builder: (context, i) => ItemGridCard(
            item: items[i],
            onTap: () => Navigator.of(context).push(MaterialPageRoute(
              builder: (_) => DetailScreen(itemId: items[i].id),
            )),
          ),
        ),
      ),
    ];
  }
}

/// Картын өргөн ~260px байхаар баганын тоог автоматаар тооцох grid.
/// Картын өндрийг өргөнөөс нь тооцдог тул ямар ч өргөнд overflow гарахгүй.
class _ResponsiveGrid extends StatelessWidget {
  const _ResponsiveGrid({required this.count, required this.builder});
  final int count;
  final IndexedWidgetBuilder builder;

  static const double _maxExtent = 260;
  static const double _spacing = 14;

  @override
  Widget build(BuildContext context) {
    return SliverLayoutBuilder(builder: (context, constraints) {
      final w = constraints.crossAxisExtent;
      // Утсан дээр дор хаяж 2 багана
      final columns =
          ((w + _spacing) / (_maxExtent + _spacing)).ceil().clamp(2, 8);
      final tileWidth = (w - (columns - 1) * _spacing) / columns;
      final textScale = MediaQuery.textScalerOf(context).scale(1);
      final extent = tileWidth * 0.8 + kGridCardInfoHeight * textScale;

      return SliverGrid.builder(
        gridDelegate: SliverGridDelegateWithFixedCrossAxisCount(
          crossAxisCount: columns,
          mainAxisSpacing: _spacing,
          crossAxisSpacing: _spacing,
          mainAxisExtent: extent,
        ),
        itemCount: count,
        itemBuilder: builder,
      );
    });
  }
}

class _SearchField extends StatelessWidget {
  const _SearchField({
    required this.controller,
    required this.onChanged,
    required this.onSubmitted,
    required this.onClear,
  });

  final TextEditingController controller;
  final ValueChanged<String> onChanged;
  final ValueChanged<String> onSubmitted;
  final VoidCallback onClear;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    return ValueListenableBuilder<TextEditingValue>(
      valueListenable: controller,
      builder: (context, value, _) => TextField(
        controller: controller,
        onChanged: onChanged,
        onSubmitted: onSubmitted,
        textInputAction: TextInputAction.search,
        decoration: InputDecoration(
          hintText: 'Юу хайж байна вэ? (утас, түлхүүр...)',
          prefixIcon: const Icon(Icons.search_rounded),
          filled: true,
          fillColor: theme.colorScheme.surface,
          enabledBorder: OutlineInputBorder(
            borderRadius: BorderRadius.circular(14),
            borderSide: BorderSide(
                color: theme.colorScheme.outlineVariant.withValues(alpha: 0.4)),
          ),
          suffixIcon: value.text.isEmpty
              ? null
              : IconButton(
                  tooltip: 'Цэвэрлэх',
                  icon: const Icon(Icons.close_rounded),
                  onPressed: onClear,
                ),
        ),
      ),
    );
  }
}

/// Утсан дээрх градиент толгой
class _HeroHeader extends StatelessWidget {
  const _HeroHeader({required this.search});
  final Widget search;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    return Container(
      padding: const EdgeInsets.fromLTRB(16, 12, 16, 16),
      decoration: const BoxDecoration(
        gradient: LinearGradient(
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
          colors: [Color(0xFF4F46E5), Color(0xFF7C3AED)],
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
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: theme.textTheme.titleLarge?.copyWith(
                            color: Colors.white, fontWeight: FontWeight.w800)),
                    const Text('Алдсанаа ол, олсноо эзэнд нь хүргэ',
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: TextStyle(color: Colors.white70, fontSize: 12)),
                  ],
                ),
              ),
            ],
          ),
          const SizedBox(height: 14),
          search,
        ],
      ),
    );
  }
}

/// Tablet / desktop: нягт, нэг мөр толгой
class _CompactHeader extends StatelessWidget {
  const _CompactHeader({
    required this.search,
    required this.gutter,
    required this.size,
  });
  final Widget search;
  final double gutter;
  final ScreenSize size;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    return Padding(
      padding: EdgeInsets.fromLTRB(gutter, 20, gutter, 8),
      child: Row(
        children: [
          Flexible(
            flex: 2,
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text('Зарууд',
                    style: theme.textTheme.headlineSmall
                        ?.copyWith(fontWeight: FontWeight.w800)),
                Text('Алдсанаа ол, олсноо эзэнд нь хүргэ',
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: theme.textTheme.bodySmall
                        ?.copyWith(color: theme.colorScheme.onSurfaceVariant)),
              ],
            ),
          ),
          const SizedBox(width: 20),
          Expanded(
            flex: 3,
            child: ConstrainedBox(
              constraints: const BoxConstraints(maxWidth: 560),
              child: search,
            ),
          ),
        ],
      ),
    );
  }
}

/// "N зар" + идэвхтэй шүүлтүүрүүд + "Цэвэрлэх"
class _ResultSummary extends StatelessWidget {
  const _ResultSummary({required this.onClear});
  final VoidCallback onClear;

  @override
  Widget build(BuildContext context) {
    final store = context.watch<ItemStore>();
    final theme = Theme.of(context);
    final muted = theme.colorScheme.onSurfaceVariant;

    final active = <String>[
      if (store.status != null) store.status!.label,
      if (store.category != null) store.category!.label,
      if (store.place != null) store.place!.label,
      if (store.query.trim().isNotEmpty) '"${store.query.trim()}"',
    ];

    return Wrap(
      spacing: 8,
      runSpacing: 6,
      crossAxisAlignment: WrapCrossAlignment.center,
      children: [
        Text(
          store.loading && store.all.isEmpty
              ? 'Ачаалж байна...'
              : '${store.filtered.length} зар',
          style: theme.textTheme.labelLarge
              ?.copyWith(color: muted, fontWeight: FontWeight.w700),
        ),
        for (final a in active)
          Chip(
            label: Text(a),
            visualDensity: VisualDensity.compact,
            labelStyle: theme.textTheme.labelMedium,
          ),
        if (active.isNotEmpty)
          ActionChip(
            avatar: const Icon(Icons.filter_alt_off_rounded, size: 16),
            label: const Text('Цэвэрлэх'),
            tooltip: 'Бүх шүүлтүүрийг цэвэрлэх',
            visualDensity: VisualDensity.compact,
            onPressed: onClear,
          ),
      ],
    );
  }
}

/// Ангиллын дугуй icon-ууд (хэвтээ гүйлгэх)
class _CategoryRow extends StatelessWidget {
  const _CategoryRow({required this.gutter});
  final double gutter;

  @override
  Widget build(BuildContext context) {
    final store = context.watch<ItemStore>();
    final scheme = Theme.of(context).colorScheme;

    Widget item(String label, IconData icon, Color color, ItemCategory? value) {
      final selected = store.category == value;
      return Semantics(
        button: true,
        selected: selected,
        label: label,
        child: InkWell(
          borderRadius: BorderRadius.circular(16),
          onTap: () => store.setCategory(selected ? null : value),
          child: SizedBox(
            width: 76,
            child: Column(
              children: [
                AnimatedContainer(
                  duration: const Duration(milliseconds: 180),
                  width: 54,
                  height: 54,
                  decoration: BoxDecoration(
                    color: selected ? color : color.withValues(alpha: 0.14),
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
        ),
      );
    }

    return SizedBox(
      height: 98,
      child: ListView(
        scrollDirection: Axis.horizontal,
        padding: EdgeInsets.fromLTRB(gutter - 6, 14, gutter - 6, 0),
        children: [
          item('Бүгд', Icons.apps_rounded, scheme.primary, null),
          for (final c in ItemCategory.values)
            item(c.label, c.icon, c.color, c),
        ],
      ),
    );
  }
}

/// Алдсан/Олдсон төлөвийн chip-үүд
class _StatusChips extends StatelessWidget {
  const _StatusChips();

  @override
  Widget build(BuildContext context) {
    final store = context.watch<ItemStore>();
    final scheme = Theme.of(context).colorScheme;

    Widget chip(String label, ItemStatus? value, Color color) {
      final selected = store.status == value;
      return ChoiceChip(
        label: Text(label),
        selected: selected,
        showCheckmark: false,
        selectedColor: color,
        materialTapTargetSize: MaterialTapTargetSize.padded,
        labelStyle: TextStyle(
          color: selected ? Colors.white : scheme.onSurface,
          fontWeight: FontWeight.w700,
        ),
        onSelected: (_) => store.setStatus(value),
      );
    }

    return Wrap(
      spacing: 8,
      runSpacing: 4,
      children: [
        chip('Бүгд', null, scheme.primary),
        chip('Алдсан', ItemStatus.lost, AppTheme.lostColor),
        chip('Олдсон', ItemStatus.found, AppTheme.foundColor),
      ],
    );
  }
}

/// Байршлын шүүлтүүрийн chip
class _PlaceChip extends StatelessWidget {
  const _PlaceChip();

  @override
  Widget build(BuildContext context) {
    final store = context.watch<ItemStore>();
    final scheme = Theme.of(context).colorScheme;
    final place = store.place;

    return InputChip(
      avatar: Icon(Icons.place_rounded,
          size: 18, color: place == null ? scheme.primary : Colors.white),
      label: Text(place?.label ?? 'Бүх газар',
          maxLines: 1, overflow: TextOverflow.ellipsis),
      selected: place != null,
      showCheckmark: false,
      selectedColor: scheme.primary,
      materialTapTargetSize: MaterialTapTargetSize.padded,
      tooltip: 'Байршлаар шүүх',
      labelStyle: TextStyle(
        color: place == null ? scheme.onSurface : Colors.white,
        fontWeight: FontWeight.w700,
      ),
      onPressed: () async {
        final picked = await showLocationPicker(context, forFilter: true);
        if (picked != null) store.setPlace(picked);
      },
      onDeleted: place == null ? null : () => store.setPlace(null),
      deleteButtonTooltipMessage: 'Байршлын шүүлтүүр арилгах',
      deleteIconColor: Colors.white,
    );
  }
}

/// Утас / tablet: хэвтээ шүүлтүүрийн мөр
class _FilterBar extends StatelessWidget {
  const _FilterBar({required this.gutter});
  final double gutter;

  @override
  Widget build(BuildContext context) {
    return SingleChildScrollView(
      scrollDirection: Axis.horizontal,
      padding: EdgeInsets.fromLTRB(gutter, 8, gutter, 4),
      child: const Row(
        children: [
          _StatusChips(),
          SizedBox(width: 8),
          _PlaceChip(),
        ],
      ),
    );
  }
}

/// Desktop: зүүн талын шүүлтүүрийн самбар
class _FilterSidebar extends StatelessWidget {
  const _FilterSidebar();

  @override
  Widget build(BuildContext context) {
    final store = context.watch<ItemStore>();
    final theme = Theme.of(context);
    final scheme = theme.colorScheme;

    Widget heading(String t) => Padding(
          padding: const EdgeInsets.fromLTRB(4, 20, 4, 10),
          child: Text(t,
              style: theme.textTheme.labelLarge?.copyWith(
                  color: scheme.onSurfaceVariant,
                  fontWeight: FontWeight.w800,
                  letterSpacing: 0.4)),
        );

    Widget category(
        String label, IconData icon, Color color, ItemCategory? v, int count) {
      final selected = store.category == v;
      return Padding(
        padding: const EdgeInsets.only(bottom: 2),
        child: ListTile(
          dense: true,
          minTileHeight: 44,
          selected: selected,
          selectedTileColor: color.withValues(alpha: 0.12),
          shape:
              RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
          leading: Container(
            padding: const EdgeInsets.all(6),
            decoration: BoxDecoration(
              color: selected ? color : color.withValues(alpha: 0.14),
              borderRadius: BorderRadius.circular(10),
            ),
            child: Icon(icon, size: 18, color: selected ? Colors.white : color),
          ),
          title: Text(label,
              style: TextStyle(
                  fontWeight: selected ? FontWeight.w800 : FontWeight.w500,
                  color: selected ? color : scheme.onSurface)),
          trailing: Text('$count',
              style: theme.textTheme.labelMedium
                  ?.copyWith(color: scheme.onSurfaceVariant)),
          onTap: () => store.setCategory(selected ? null : v),
        ),
      );
    }

    return ListView(
      padding: const EdgeInsets.fromLTRB(20, 8, 12, 24),
      children: [
        heading('ТӨЛӨВ'),
        const _StatusChips(),
        heading('БАЙРШИЛ'),
        const Align(alignment: Alignment.centerLeft, child: _PlaceChip()),
        heading('АНГИЛАЛ'),
        category(
            'Бүгд', Icons.apps_rounded, scheme.primary, null, store.all.length),
        for (final c in ItemCategory.values)
          category(c.label, c.icon, c.color, c, store.countFor(c)),
      ],
    );
  }
}
