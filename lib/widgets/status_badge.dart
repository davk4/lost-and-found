import 'package:flutter/material.dart';

import '../models/item.dart';
import '../theme.dart';

Color statusColor(ItemStatus status) =>
    status == ItemStatus.lost ? AppTheme.lostColor : AppTheme.foundColor;

/// "Алдсан" / "Олдсон" шошго
class StatusBadge extends StatelessWidget {
  const StatusBadge({
    super.key,
    required this.status,
    this.small = false,
    this.solid = false,
  });

  final ItemStatus status;
  final bool small;

  /// Зураг дээр харагдахаар өнгөтэй дэвсгэртэй
  final bool solid;

  @override
  Widget build(BuildContext context) {
    final color = statusColor(status);
    return _Pill(
      label: status.label,
      icon: status == ItemStatus.lost
          ? Icons.search_rounded
          : Icons.volunteer_activism_rounded,
      color: color,
      small: small,
      solid: solid,
    );
  }
}

/// "Эзэндээ очсон" шошго
class ResolvedBadge extends StatelessWidget {
  const ResolvedBadge({super.key, this.small = false});
  final bool small;

  @override
  Widget build(BuildContext context) => _Pill(
        label: 'Шийдэгдсэн',
        icon: Icons.check_circle_rounded,
        color: Colors.blueGrey,
        small: small,
      );
}

class _Pill extends StatelessWidget {
  const _Pill({
    required this.label,
    required this.icon,
    required this.color,
    required this.small,
    this.solid = false,
  });

  final String label;
  final IconData icon;
  final Color color;
  final bool small;
  final bool solid;

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: EdgeInsets.symmetric(
          horizontal: small ? 8 : 12, vertical: small ? 3 : 6),
      decoration: BoxDecoration(
        color: solid ? color : color.withValues(alpha: 0.12),
        borderRadius: BorderRadius.circular(999),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          Icon(icon,
              size: small ? 12 : 16, color: solid ? Colors.white : color),
          const SizedBox(width: 4),
          Text(
            label,
            style: TextStyle(
              color: solid ? Colors.white : color,
              fontWeight: FontWeight.w700,
              fontSize: small ? 11 : 13,
            ),
          ),
        ],
      ),
    );
  }
}
