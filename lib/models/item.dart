import 'package:flutter/material.dart';

/// Алдсан эсвэл олдсон
enum ItemStatus { lost, found }

extension ItemStatusX on ItemStatus {
  String get label => this == ItemStatus.lost ? 'Алдсан' : 'Олдсон';
}

/// Эд зүйлсийн ангилал (name нь API-д хадгалагдах утга)
enum ItemCategory {
  phone('Утас', Icons.smartphone_rounded, Color(0xFF6366F1)),
  wallet('Түрийвч', Icons.account_balance_wallet_rounded, Color(0xFFF59E0B)),
  keys('Түлхүүр', Icons.key_rounded, Color(0xFF10B981)),
  bag('Цүнх', Icons.backpack_rounded, Color(0xFFEC4899)),
  documents('Бичиг баримт', Icons.badge_rounded, Color(0xFF3B82F6)),
  electronics('Электроник', Icons.headphones_rounded, Color(0xFF8B5CF6)),
  clothing('Хувцас', Icons.checkroom_rounded, Color(0xFFEF4444)),
  pet('Амьтан', Icons.pets_rounded, Color(0xFFF97316)),
  other('Бусад', Icons.category_rounded, Color(0xFF64748B));

  const ItemCategory(this.label, this.icon, this.color);
  final String label;
  final IconData icon;
  final Color color;
}

class LostItem {
  const LostItem({
    required this.id,
    required this.title,
    required this.description,
    required this.category,
    required this.status,
    required this.building,
    this.area,
    this.location = '',
    required this.date,
    required this.contactName,
    required this.contactPhone,
    required this.ownerId,
    required this.ownerName,
    required this.createdAt,
    this.reward,
    this.imageIds = const [],
    this.views = 0,
    this.resolved = false,
  });

  final String id;
  final String title;
  final String description;
  final ItemCategory category;
  final ItemStatus status;

  /// ШУТИС-ийн байр
  final String building;

  /// Давхар / хэсэг
  final String? area;

  /// Нэмэлт тайлбар (өрөөний дугаар г.м.)
  final String location;
  final DateTime date;
  final String contactName;
  final String contactPhone;
  final String ownerId;
  final String ownerName;
  final DateTime createdAt;

  /// Шагнал (₮)
  final int? reward;

  /// Зургуудын id. Зургийг ApiService.imageUrl(id)-аар харуулна.
  final List<String> imageIds;
  final int views;

  /// Эзэндээ буцаж очсон эсэх
  final bool resolved;

  String? get coverImageId => imageIds.isEmpty ? null : imageIds.first;

  /// "Номын сан, 2 давхар"
  String get place => area == null ? building : '$building, $area';

  /// "Номын сан, 2 давхар · 205 тоот"
  String get fullPlace => location.isEmpty ? place : '$place · $location';
}
