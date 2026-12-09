import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../models/item.dart';
import '../services/api_service.dart';
import '../utils/format.dart';
import 'status_badge.dart';

/// Grid картын мэдээллийн хэсгийн өндөр (зургийн доор)
const double kGridCardInfoHeight = 132;

/// Зарын сайт маягийн grid карт: дээр нь зураг, доор нь мэдээлэл.
/// Desktop/web дээр хулганаар очиход бага зэрэг дээшилж сүүдэртэй болно.
class ItemGridCard extends StatefulWidget {
  const ItemGridCard({super.key, required this.item, required this.onTap});

  final LostItem item;
  final VoidCallback onTap;

  @override
  State<ItemGridCard> createState() => _ItemGridCardState();
}

class _ItemGridCardState extends State<ItemGridCard> {
  bool _hover = false;

  @override
  Widget build(BuildContext context) {
    final item = widget.item;
    final theme = Theme.of(context);
    final scheme = theme.colorScheme;

    return MouseRegion(
      cursor: SystemMouseCursors.click,
      onEnter: (_) => setState(() => _hover = true),
      onExit: (_) => setState(() => _hover = false),
      child: AnimatedContainer(
        duration: const Duration(milliseconds: 160),
        curve: Curves.easeOut,
        transform: Matrix4.translationValues(0, _hover ? -4 : 0, 0),
        decoration: BoxDecoration(
          borderRadius: BorderRadius.circular(20),
          boxShadow: [
            BoxShadow(
              color: Colors.black.withValues(alpha: _hover ? 0.16 : 0.04),
              blurRadius: _hover ? 20 : 8,
              offset: Offset(0, _hover ? 10 : 2),
            ),
          ],
        ),
        child: Card(
          clipBehavior: Clip.antiAlias,
          child: InkWell(
            onTap: widget.onTap,
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                Expanded(
                  child: Stack(
                    fit: StackFit.expand,
                    children: [
                      Hero(
                        tag: 'item-image-${item.id}',
                        child: ItemThumbnail(item: item, radius: 0),
                      ),
                      if (item.resolved)
                        Container(
                          color: Colors.black.withValues(alpha: 0.45),
                          alignment: Alignment.center,
                          child: const ResolvedBadge(),
                        ),
                      Positioned(
                        top: 8,
                        left: 8,
                        child: StatusBadge(
                            status: item.status, small: true, solid: true),
                      ),
                      if (item.imageIds.length > 1)
                        Positioned(
                          right: 8,
                          bottom: 8,
                          child: _ImageCount(count: item.imageIds.length),
                        ),
                    ],
                  ),
                ),
                SizedBox(
                  height: kGridCardInfoHeight,
                  child: Padding(
                    padding: const EdgeInsets.fromLTRB(12, 10, 12, 10),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          item.title,
                          maxLines: 2,
                          overflow: TextOverflow.ellipsis,
                          style: theme.textTheme.titleSmall?.copyWith(
                            fontWeight: FontWeight.w700,
                            height: 1.25,
                          ),
                        ),
                        const Spacer(),
                        if (item.reward != null)
                          Text(
                            'Шагнал ${formatMoney(item.reward!)}',
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                            style: theme.textTheme.titleSmall?.copyWith(
                              color: scheme.primary,
                              fontWeight: FontWeight.w800,
                            ),
                          )
                        else
                          Text(
                            item.category.label,
                            maxLines: 1,
                            style: theme.textTheme.labelMedium?.copyWith(
                              color: item.category.color,
                              fontWeight: FontWeight.w700,
                            ),
                          ),
                        const SizedBox(height: 6),
                        _MetaRow(icon: Icons.place_outlined, text: item.place),
                        const SizedBox(height: 2),
                        _MetaRow(
                          icon: Icons.schedule_rounded,
                          text: timeAgo(item.createdAt),
                        ),
                      ],
                    ),
                  ),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}

/// Ачаалж байх үеийн "skeleton" карт (анивчдаг)
class ItemCardSkeleton extends StatefulWidget {
  const ItemCardSkeleton({super.key});

  @override
  State<ItemCardSkeleton> createState() => _ItemCardSkeletonState();
}

class _ItemCardSkeletonState extends State<ItemCardSkeleton>
    with SingleTickerProviderStateMixin {
  late final AnimationController _ctrl = AnimationController(
    vsync: this,
    duration: const Duration(milliseconds: 900),
  )..repeat(reverse: true);

  @override
  void dispose() {
    _ctrl.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final base = Theme.of(context).colorScheme.onSurface;
    return FadeTransition(
      opacity: Tween(begin: 0.45, end: 1.0).animate(_ctrl),
      child: Card(
        clipBehavior: Clip.antiAlias,
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Expanded(child: ColoredBox(color: base.withValues(alpha: 0.08))),
            SizedBox(
              height: kGridCardInfoHeight,
              child: Padding(
                padding: const EdgeInsets.all(12),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    _bar(base, double.infinity),
                    const SizedBox(height: 8),
                    _bar(base, 120),
                    const Spacer(),
                    _bar(base, 90),
                    const SizedBox(height: 8),
                    _bar(base, 140),
                  ],
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _bar(Color c, double w) => Container(
        width: w,
        height: 12,
        decoration: BoxDecoration(
          color: c.withValues(alpha: 0.08),
          borderRadius: BorderRadius.circular(6),
        ),
      );
}

/// Жагсаалт хэлбэрийн карт (Профайл → Миний зарууд)
class ItemListTile extends StatelessWidget {
  const ItemListTile({super.key, required this.item, required this.onTap});

  final LostItem item;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    return Card(
      clipBehavior: Clip.antiAlias,
      child: InkWell(
        onTap: onTap,
        child: Padding(
          padding: const EdgeInsets.all(10),
          child: Row(
            children: [
              ItemThumbnail(item: item, size: 72, radius: 12, iconSize: 30),
              const SizedBox(width: 12),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Row(children: [
                      StatusBadge(status: item.status, small: true),
                      if (item.resolved) ...[
                        const SizedBox(width: 6),
                        const ResolvedBadge(small: true),
                      ],
                    ]),
                    const SizedBox(height: 6),
                    Text(item.title,
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: theme.textTheme.titleSmall
                            ?.copyWith(fontWeight: FontWeight.w700)),
                    const SizedBox(height: 4),
                    _MetaRow(
                      icon: Icons.visibility_outlined,
                      text: '${item.views} үзсэн · ${timeAgo(item.createdAt)}',
                    ),
                  ],
                ),
              ),
              const Icon(Icons.chevron_right_rounded),
            ],
          ),
        ),
      ),
    );
  }
}

class _MetaRow extends StatelessWidget {
  const _MetaRow({required this.icon, required this.text});
  final IconData icon;
  final String text;

  @override
  Widget build(BuildContext context) {
    final color = Theme.of(context).colorScheme.outline;
    return Row(
      children: [
        Icon(icon, size: 14, color: color),
        const SizedBox(width: 4),
        Expanded(
          child: Text(
            text,
            maxLines: 1,
            overflow: TextOverflow.ellipsis,
            style: TextStyle(fontSize: 12, color: color),
          ),
        ),
      ],
    );
  }
}

class _ImageCount extends StatelessWidget {
  const _ImageCount({required this.count});
  final int count;

  @override
  Widget build(BuildContext context) => Container(
        padding: const EdgeInsets.symmetric(horizontal: 7, vertical: 3),
        decoration: BoxDecoration(
          color: Colors.black.withValues(alpha: 0.55),
          borderRadius: BorderRadius.circular(8),
        ),
        child: Row(
          mainAxisSize: MainAxisSize.min,
          children: [
            const Icon(Icons.photo_library_rounded,
                size: 12, color: Colors.white),
            const SizedBox(width: 4),
            Text('$count',
                style: const TextStyle(
                    color: Colors.white,
                    fontSize: 11,
                    fontWeight: FontWeight.w700)),
          ],
        ),
      );
}

/// Нүүр зураг (серверээс) эсвэл зураггүй бол ангиллын icon
class ItemThumbnail extends StatelessWidget {
  const ItemThumbnail({
    super.key,
    required this.item,
    this.imageId,
    this.size,
    this.radius = 16,
    this.iconSize = 44,
    this.fit = BoxFit.cover,
  });

  final LostItem item;

  /// Бүтэн дэлгэцэн харагдац дээр contain ашиглана
  final BoxFit fit;

  /// Тодорхой зураг харуулах бол (галерейд), үгүй бол нүүр зураг
  final String? imageId;
  final double? size;
  final double radius;
  final double iconSize;

  @override
  Widget build(BuildContext context) {
    final id = imageId ?? item.coverImageId;
    final placeholder = DecoratedBox(
      decoration: BoxDecoration(
        gradient: LinearGradient(
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
          colors: [
            item.category.color.withValues(alpha: 0.22),
            item.category.color.withValues(alpha: 0.08),
          ],
        ),
      ),
      child: Center(
        child: Icon(item.category.icon,
            size: iconSize, color: item.category.color),
      ),
    );

    return ClipRRect(
      borderRadius: BorderRadius.circular(radius),
      child: SizedBox(
        width: size,
        height: size,
        child: id == null
            ? placeholder
            : Image.network(
                context.read<ApiService>().imageUrl(id),
                fit: fit,
                // Зураг ачаалагдахад зөөлөн гарч ирнэ
                frameBuilder: (context, child, frame, sync) => sync
                    ? child
                    : Stack(fit: StackFit.expand, children: [
                        placeholder,
                        AnimatedOpacity(
                          opacity: frame == null ? 0 : 1,
                          duration: const Duration(milliseconds: 300),
                          curve: Curves.easeOut,
                          child: child,
                        ),
                      ]),
                errorBuilder: (_, __, ___) => placeholder,
              ),
      ),
    );
  }
}
