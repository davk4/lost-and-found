import 'package:flutter/foundation.dart';

import '../models/item.dart';
import '../services/api_service.dart';
import '../widgets/location_picker.dart';

/// Зарын өгөгдлийн төв. Бүх өгөгдлийг ApiService-ээр дамжуулан
/// SQL Server-ээс уншиж, бичнэ.
class ItemStore extends ChangeNotifier {
  ItemStore(this.api);

  final ApiService api;
  List<LostItem> _items = [];

  bool _loading = false;
  String? _error;
  String _query = '';
  ItemCategory? _category;

  /// null = бүгд, эсвэл зөвхөн алдсан / олдсон
  ItemStatus? _status;

  /// Байршлын шүүлтүүр (null = бүх газар)
  LocationSelection? _place;

  bool get loading => _loading;
  String? get error => _error;
  String get query => _query;
  ItemCategory? get category => _category;
  ItemStatus? get status => _status;
  LocationSelection? get place => _place;
  List<LostItem> get all => List.unmodifiable(_items);

  /// Серверээс бүх зарыг татна
  Future<void> load() async {
    _loading = true;
    _error = null;
    notifyListeners();
    try {
      _items = await api.fetchItems();
    } catch (e) {
      _error = '$e';
    } finally {
      _loading = false;
      notifyListeners();
    }
  }

  /// Хайлт, ангилал, төлөвөөр шүүсэн жагсаалт (шинэ нь эхэндээ)
  List<LostItem> get filtered {
    final q = _query.trim().toLowerCase();
    return _items.where((i) {
      if (_status != null && i.status != _status) return false;
      if (_category != null && i.category != _category) return false;
      final place = _place;
      if (place != null) {
        if (i.building != place.building) return false;
        if (place.area != null && i.area != place.area) return false;
      }
      if (q.isEmpty) return true;
      return i.title.toLowerCase().contains(q) ||
          i.description.toLowerCase().contains(q) ||
          i.fullPlace.toLowerCase().contains(q);
    }).toList()
      ..sort((a, b) => b.createdAt.compareTo(a.createdAt));
  }

  int countFor(ItemCategory c) => _items.where((i) => i.category == c).length;

  LostItem? byId(String id) {
    for (final i in _items) {
      if (i.id == id) return i;
    }
    return null;
  }

  void setQuery(String value) {
    _query = value;
    notifyListeners();
  }

  void setCategory(ItemCategory? value) {
    _category = value;
    notifyListeners();
  }

  void setPlace(LocationSelection? value) {
    _place = (value == null || value.isAll) ? null : value;
    notifyListeners();
  }

  void setStatus(ItemStatus? value) {
    _status = value;
    notifyListeners();
  }

  /// Ямар нэг шүүлтүүр идэвхтэй эсэх
  bool get hasFilters =>
      _query.trim().isNotEmpty ||
      _category != null ||
      _status != null ||
      _place != null;

  /// Бүх шүүлтүүрийг цэвэрлэнэ
  void clearFilters() {
    _query = '';
    _category = null;
    _status = null;
    _place = null;
    notifyListeners();
  }

  /// Дэлгэрэнгүй нээхэд серверээс шинэчилнэ (үзсэн тоо нэмэгдэнэ)
  Future<LostItem?> refreshItem(String id) async {
    try {
      final fresh = await api.fetchItem(id);
      _replace(fresh);
      return fresh;
    } catch (_) {
      return byId(id);
    }
  }

  /// Шинэ зар нэмнэ. Алдаа гарвал exception шиднэ (дэлгэц дээр харуулна).
  Future<void> add({
    required String title,
    required String description,
    required ItemCategory category,
    required ItemStatus status,
    required String building,
    String? area,
    String location = '',
    required DateTime date,
    required String contactName,
    required String contactPhone,
    int? reward,
    List<Uint8List> images = const [],
  }) async {
    final created = await api.createItem(
      title: title,
      description: description,
      category: category,
      status: status,
      building: building,
      area: area,
      location: location,
      date: date,
      contactName: contactName,
      contactPhone: contactPhone,
      reward: reward,
      images: images,
    );
    _items = [created, ..._items];
    notifyListeners();
  }

  Future<void> toggleResolved(String id) async {
    _replace(await api.toggleResolved(id));
  }

  Future<void> remove(String id) async {
    await api.deleteItem(id);
    _items = _items.where((i) => i.id != id).toList();
    notifyListeners();
  }

  void _replace(LostItem item) {
    final exists = _items.any((i) => i.id == item.id);
    _items = exists
        ? [for (final i in _items) i.id == item.id ? item : i]
        : [item, ..._items];
    notifyListeners();
  }
}
