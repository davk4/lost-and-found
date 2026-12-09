import 'package:flutter/material.dart';

import '../data/campus_locations.dart';

/// Сонгосон байршил: байр + (давхар/хэсэг)
class LocationSelection {
  const LocationSelection(this.building, [this.area]);
  final String building;
  final String? area;

  /// "Бүх газар" сонгосон эсэх
  bool get isAll => building.isEmpty;

  String get label => area == null ? building : '$building, $area';
}

/// Байр → давхар гэж 2 шаттай сонгох bottom sheet.
///
/// [forFilter] = true бол "Бүх газар", "Бүх давхар" сонголтууд гарна.
Future<LocationSelection?> showLocationPicker(
  BuildContext context, {
  bool forFilter = false,
}) {
  return showModalBottomSheet<LocationSelection>(
    context: context,
    isScrollControlled: true,
    showDragHandle: true,
    builder: (_) => _LocationSheet(forFilter: forFilter),
  );
}

class _LocationSheet extends StatefulWidget {
  const _LocationSheet({required this.forFilter});
  final bool forFilter;

  @override
  State<_LocationSheet> createState() => _LocationSheetState();
}

class _LocationSheetState extends State<_LocationSheet> {
  String? _building;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final scheme = theme.colorScheme;
    final building = _building;

    return SizedBox(
      height: MediaQuery.of(context).size.height * 0.75,
      child: Column(
        children: [
          Padding(
            padding: const EdgeInsets.fromLTRB(8, 0, 16, 8),
            child: Row(
              children: [
                if (building != null)
                  IconButton(
                    icon: const Icon(Icons.arrow_back_rounded),
                    onPressed: () => setState(() => _building = null),
                  )
                else
                  const SizedBox(width: 16),
                Expanded(
                  child: Text(
                    building ?? '$campusName — байр сонгох',
                    style: theme.textTheme.titleMedium
                        ?.copyWith(fontWeight: FontWeight.w800),
                  ),
                ),
              ],
            ),
          ),
          const Divider(height: 1),
          Expanded(
            child: ListView(
              children: [
                if (building == null && widget.forFilter)
                  ListTile(
                    leading: Icon(Icons.school_rounded, color: scheme.primary),
                    title: const Text('Бүх газар',
                        style: TextStyle(fontWeight: FontWeight.w700)),
                    onTap: () =>
                        Navigator.pop(context, const LocationSelection('')),
                  ),
                if (building != null && widget.forFilter)
                  ListTile(
                    leading:
                        Icon(Icons.select_all_rounded, color: scheme.primary),
                    title: const Text('Бүх давхар / хэсэг',
                        style: TextStyle(fontWeight: FontWeight.w700)),
                    onTap: () =>
                        Navigator.pop(context, LocationSelection(building)),
                  ),
                if (building == null)
                  for (final b in buildings)
                    ListTile(
                      leading: Icon(_iconFor(b), color: scheme.outline),
                      title: Text(b),
                      trailing: const Icon(Icons.chevron_right_rounded),
                      onTap: () => setState(() => _building = b),
                    )
                else
                  for (final a in campusLocations[building]!)
                    ListTile(
                      leading:
                          Icon(Icons.stairs_rounded, color: scheme.outline),
                      title: Text(a),
                      onTap: () => Navigator.pop(
                          context, LocationSelection(building, a)),
                    ),
              ],
            ),
          ),
        ],
      ),
    );
  }

  IconData _iconFor(String b) {
    if (b.startsWith('Хичээлийн')) return Icons.apartment_rounded;
    if (b.startsWith('Номын')) return Icons.local_library_rounded;
    if (b.startsWith('Спорт')) return Icons.sports_basketball_rounded;
    if (b.contains('дотуур')) return Icons.bed_rounded;
    if (b.contains('Хоол')) return Icons.restaurant_rounded;
    if (b.startsWith('Гадна')) return Icons.park_rounded;
    return Icons.place_rounded;
  }
}
