import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:provider/provider.dart';
import 'package:url_launcher/url_launcher.dart';

import '../data/auth_store.dart';
import '../data/item_store.dart';
import '../models/item.dart';
import '../utils/breakpoints.dart';
import '../utils/format.dart';
import '../widgets/item_card.dart';
import '../widgets/status_badge.dart';

class DetailScreen extends StatefulWidget {
  const DetailScreen({super.key, required this.itemId});
  final String itemId;

  @override
  State<DetailScreen> createState() => _DetailScreenState();
}

class _DetailScreenState extends State<DetailScreen> {
  final _pageCtrl = PageController();
  int _page = 0;

  @override
  void initState() {
    super.initState();
    // Серверээс шинэчилж, үзсэн тоог нэмнэ
    context.read<ItemStore>().refreshItem(widget.itemId);
  }

  @override
  void dispose() {
    _pageCtrl.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final store = context.watch<ItemStore>();
    final auth = context.watch<AuthStore>();
    final item = store.byId(widget.itemId);
    if (item == null) {
      return Scaffold(
        appBar: AppBar(),
        body: const Center(child: Text('Зар олдсонгүй')),
      );
    }

    final theme = Theme.of(context);
    final accent = statusColor(item.status);
    final isOwner = auth.user?.id == item.ownerId;
    final wide = !Breakpoints.of(context).isCompact;

    final action = _actionButton(store, item, isOwner, accent);
    final info = _info(item, accent);

    // Tablet / desktop: зүүн талд зураг, баруун талд мэдээлэл
    if (wide) {
      return Scaffold(
        appBar: AppBar(
          leading: const BackButton(),
          title: Text(item.title, maxLines: 1, overflow: TextOverflow.ellipsis),
          actions: [
            if (isOwner)
              IconButton(
                tooltip: 'Зар устгах',
                icon: const Icon(Icons.delete_outline_rounded),
                onPressed: () => _confirmDelete(store, item),
              ),
            const SizedBox(width: 8),
          ],
        ),
        body: SingleChildScrollView(
          padding: const EdgeInsets.fromLTRB(24, 8, 24, 32),
          child: MaxWidth(
            maxWidth: 1100,
            child: Row(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Expanded(
                  flex: 11,
                  child: ClipRRect(
                    borderRadius: BorderRadius.circular(24),
                    child: AspectRatio(
                      aspectRatio: 4 / 3,
                      child: _gallery(item),
                    ),
                  ),
                ),
                const SizedBox(width: 32),
                Expanded(
                  flex: 9,
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.stretch,
                    children: [info, const SizedBox(height: 20), action],
                  ),
                ),
              ],
            ),
          ),
        ),
      );
    }

    return Scaffold(
      body: CustomScrollView(
        slivers: [
          SliverAppBar(
            expandedHeight: 360,
            pinned: true,
            backgroundColor: theme.scaffoldBackgroundColor,
            leading: const Padding(
              padding: EdgeInsets.all(4),
              child: _CircleButton(
                  icon: Icons.arrow_back_rounded, pop: true, tooltip: 'Буцах'),
            ),
            actions: [
              if (isOwner)
                Padding(
                  padding: const EdgeInsets.all(4),
                  child: _CircleButton(
                    icon: Icons.delete_outline_rounded,
                    tooltip: 'Зар устгах',
                    onTap: () => _confirmDelete(store, item),
                  ),
                ),
            ],
            flexibleSpace: FlexibleSpaceBar(background: _gallery(item)),
          ),
          SliverToBoxAdapter(
            child: Padding(
              padding: const EdgeInsets.fromLTRB(20, 20, 20, 24),
              child: info,
            ),
          ),
        ],
      ),
      bottomNavigationBar: SafeArea(
        child: Padding(
          padding: const EdgeInsets.fromLTRB(20, 8, 20, 12),
          child: action,
        ),
      ),
    );
  }

  Widget _actionButton(
      ItemStore store, LostItem item, bool isOwner, Color accent) {
    return isOwner
        ? FilledButton.icon(
            style: FilledButton.styleFrom(
              backgroundColor: item.resolved ? Colors.blueGrey : accent,
            ),
            onPressed: () => _run(() => store.toggleResolved(item.id)),
            icon: Icon(item.resolved
                ? Icons.undo_rounded
                : Icons.check_circle_rounded),
            label: Text(item.resolved
                ? 'Дахин идэвхжүүлэх'
                : 'Эзэндээ очсон гэж тэмдэглэх'),
          )
        : FilledButton.icon(
            style: FilledButton.styleFrom(backgroundColor: accent),
            onPressed: () => _call(item.contactPhone),
            icon: const Icon(Icons.call_rounded),
            label: Text('Залгах: ${item.contactPhone}'),
          );
  }

  Widget _info(LostItem item, Color accent) {
    final theme = Theme.of(context);
    final muted = theme.colorScheme.onSurfaceVariant;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Row(
          children: [
            StatusBadge(status: item.status),
            const SizedBox(width: 8),
            if (item.resolved) const ResolvedBadge(),
            const Spacer(),
            Tooltip(
              message: 'Үзсэн тоо',
              child: Row(children: [
                Icon(Icons.visibility_outlined, size: 16, color: muted),
                const SizedBox(width: 4),
                Text('${item.views}', style: TextStyle(color: muted)),
              ]),
            ),
          ],
        ),
        const SizedBox(height: 14),
        Text(
          item.title,
          style: theme.textTheme.headlineSmall
              ?.copyWith(fontWeight: FontWeight.w800),
        ),
        if (item.reward != null) ...[
          const SizedBox(height: 8),
          Text(
            'Шагнал: ${formatMoney(item.reward!)}',
            style: theme.textTheme.titleLarge?.copyWith(
              color: theme.colorScheme.primary,
              fontWeight: FontWeight.w800,
            ),
          ),
        ],
        const SizedBox(height: 6),
        Text(
          'Нийтэлсэн: ${formatDateTime(item.createdAt)}',
          style: theme.textTheme.bodySmall?.copyWith(color: muted),
        ),
        const SizedBox(height: 20),
        _InfoTile(
          icon: item.category.icon,
          label: 'Ангилал',
          value: item.category.label,
          color: item.category.color,
        ),
        _InfoTile(
          icon: Icons.place_rounded,
          label:
              item.status == ItemStatus.lost ? 'Алдсан газар' : 'Олсон газар',
          value: item.fullPlace,
          color: accent,
        ),
        _InfoTile(
          icon: Icons.calendar_month_rounded,
          label:
              item.status == ItemStatus.lost ? 'Алдсан огноо' : 'Олсон огноо',
          value: formatDate(item.date),
          color: accent,
        ),
        const SizedBox(height: 12),
        Text('Тайлбар',
            style: theme.textTheme.titleMedium
                ?.copyWith(fontWeight: FontWeight.w700)),
        const SizedBox(height: 8),
        SelectableText(item.description,
            style: theme.textTheme.bodyLarge?.copyWith(height: 1.5)),
        const SizedBox(height: 24),
        _ContactCard(item: item, accent: accent),
      ],
    );
  }

  /// Олон зураг гүйлгэж харах галерей + цэгэн заагч
  Widget _gallery(LostItem item) {
    if (item.imageIds.isEmpty) {
      return Hero(
        tag: 'item-image-${item.id}',
        child: ItemThumbnail(item: item, radius: 0, iconSize: 96),
      );
    }
    return Stack(
      fit: StackFit.expand,
      children: [
        PageView.builder(
          controller: _pageCtrl,
          itemCount: item.imageIds.length,
          onPageChanged: (i) => setState(() => _page = i),
          itemBuilder: (_, i) {
            final img = ItemThumbnail(
              item: item,
              imageId: item.imageIds[i],
              radius: 0,
            );
            return GestureDetector(
              onTap: () => _openFullscreen(item, i),
              child:
                  i == 0 ? Hero(tag: 'item-image-${item.id}', child: img) : img,
            );
          },
        ),
        if (item.imageIds.length > 1)
          Positioned(
            bottom: 14,
            left: 0,
            right: 0,
            child: Row(
              mainAxisAlignment: MainAxisAlignment.center,
              children: [
                for (var i = 0; i < item.imageIds.length; i++)
                  AnimatedContainer(
                    duration: const Duration(milliseconds: 200),
                    margin: const EdgeInsets.symmetric(horizontal: 3),
                    width: i == _page ? 20 : 7,
                    height: 7,
                    decoration: BoxDecoration(
                      color: i == _page ? Colors.white : Colors.white54,
                      borderRadius: BorderRadius.circular(4),
                    ),
                  ),
              ],
            ),
          ),
      ],
    );
  }

  void _openFullscreen(LostItem item, int initial) {
    Navigator.of(context).push(MaterialPageRoute(
      fullscreenDialog: true,
      builder: (_) => Scaffold(
        backgroundColor: Colors.black,
        appBar: AppBar(
          backgroundColor: Colors.black,
          foregroundColor: Colors.white,
        ),
        body: PageView.builder(
          controller: PageController(initialPage: initial),
          itemCount: item.imageIds.length,
          itemBuilder: (_, i) => InteractiveViewer(
            child: Center(
              child: ItemThumbnail(
                  item: item,
                  imageId: item.imageIds[i],
                  radius: 0,
                  fit: BoxFit.contain),
            ),
          ),
        ),
      ),
    ));
  }

  Future<void> _call(String phone) async {
    final uri = Uri(scheme: 'tel', path: phone);
    if (!await launchUrl(uri)) {
      await Clipboard.setData(ClipboardData(text: phone));
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(const SnackBar(
        behavior: SnackBarBehavior.floating,
        content: Text('Утасны дугаар хуулагдлаа'),
      ));
    }
  }

  Future<void> _confirmDelete(ItemStore store, LostItem item) async {
    final ok = await showDialog<bool>(
      context: context,
      builder: (ctx) => AlertDialog(
        title: const Text('Устгах уу?'),
        content: Text('"${item.title}" зарыг устгах гэж байна.'),
        actions: [
          TextButton(
              onPressed: () => Navigator.pop(ctx, false),
              child: const Text('Болих')),
          FilledButton(
              onPressed: () => Navigator.pop(ctx, true),
              child: const Text('Устгах')),
        ],
      ),
    );
    if (ok != true || !mounted) return;
    final navigator = Navigator.of(context);
    if (await _run(() => store.remove(item.id))) navigator.pop();
  }

  /// Серверийн үйлдлийг ажиллуулж, алдаа гарвал SnackBar-аар харуулна
  Future<bool> _run(Future<void> Function() action) async {
    final messenger = ScaffoldMessenger.of(context);
    try {
      await action();
      return true;
    } catch (e) {
      messenger.showSnackBar(SnackBar(
        behavior: SnackBarBehavior.floating,
        content: Text('Алдаа гарлаа: $e'),
      ));
      return false;
    }
  }
}

class _ContactCard extends StatelessWidget {
  const _ContactCard({required this.item, required this.accent});
  final LostItem item;
  final Color accent;

  @override
  Widget build(BuildContext context) {
    return Card(
      child: ListTile(
        contentPadding: const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
        leading: CircleAvatar(
          backgroundColor: accent.withValues(alpha: 0.15),
          child: Text(
            item.contactName.isNotEmpty
                ? item.contactName[0].toUpperCase()
                : '?',
            style: TextStyle(color: accent, fontWeight: FontWeight.w800),
          ),
        ),
        title: Text(item.contactName,
            style: const TextStyle(fontWeight: FontWeight.w700)),
        subtitle: Text(item.contactPhone),
        trailing: IconButton.filledTonal(
          icon: const Icon(Icons.copy_rounded),
          tooltip: 'Дугаар хуулах',
          onPressed: () {
            Clipboard.setData(ClipboardData(text: item.contactPhone));
            ScaffoldMessenger.of(context).showSnackBar(const SnackBar(
              behavior: SnackBarBehavior.floating,
              content: Text('Утасны дугаар хуулагдлаа'),
            ));
          },
        ),
      ),
    );
  }
}

class _InfoTile extends StatelessWidget {
  const _InfoTile({
    required this.icon,
    required this.label,
    required this.value,
    required this.color,
  });

  final IconData icon;
  final String label;
  final String value;
  final Color color;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    return Padding(
      padding: const EdgeInsets.only(bottom: 12),
      child: Row(
        children: [
          Container(
            padding: const EdgeInsets.all(10),
            decoration: BoxDecoration(
              color: color.withValues(alpha: 0.12),
              borderRadius: BorderRadius.circular(12),
            ),
            child: Icon(icon, color: color, size: 20),
          ),
          const SizedBox(width: 14),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(label,
                    style: theme.textTheme.labelMedium
                        ?.copyWith(color: theme.colorScheme.outline)),
                const SizedBox(height: 2),
                Text(value,
                    style: theme.textTheme.bodyLarge
                        ?.copyWith(fontWeight: FontWeight.w600)),
              ],
            ),
          ),
        ],
      ),
    );
  }
}

class _CircleButton extends StatelessWidget {
  const _CircleButton({
    required this.icon,
    required this.tooltip,
    this.onTap,
    this.pop = false,
  });
  final IconData icon;
  final String tooltip;
  final VoidCallback? onTap;
  final bool pop;

  @override
  Widget build(BuildContext context) {
    return Tooltip(
      message: tooltip,
      child: Material(
        color: Theme.of(context).colorScheme.surface.withValues(alpha: 0.85),
        shape: const CircleBorder(),
        child: InkWell(
          customBorder: const CircleBorder(),
          onTap: pop ? () => Navigator.of(context).pop() : onTap,
          // 48x48 дарах талбай
          child: SizedBox(
            width: 48,
            height: 48,
            child: Icon(icon, size: 22),
          ),
        ),
      ),
    );
  }
}
