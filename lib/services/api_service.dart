import 'dart:convert';
import 'dart:typed_data';

import 'package:flutter/foundation.dart';
import 'package:http/http.dart' as http;

import '../models/app_user.dart';
import '../models/item.dart';

/// ASP.NET Core API-тай харилцах класс.
class ApiService {
  ApiService({String? baseUrl}) : baseUrl = baseUrl ?? defaultBaseUrl;

  final String baseUrl;

  /// Нэвтэрсний дараа AuthStore энд token-ийг тавина
  String? token;

  /// Android эмулятор дээр компьютерийн localhost нь 10.0.2.2 байдаг.
  /// Жинхэнэ утсан дээр туршихдаа компьютерийнхээ IP-г тавина
  /// (жишээ: 'http://192.168.1.10:5000').
  static String get defaultBaseUrl {
    if (!kIsWeb && defaultTargetPlatform == TargetPlatform.android) {
      return 'http://10.0.2.2:5000';
    }
    return 'http://localhost:5000';
  }

  String imageUrl(String imageId) => '$baseUrl/api/images/$imageId';

  Uri _uri(String path) => Uri.parse('$baseUrl/api$path');

  Map<String, String> get _headers => {
        'Content-Type': 'application/json',
        if (token != null) 'Authorization': 'Bearer $token',
      };

  // ---------------- Auth ----------------

  Future<(String, AppUser)> login(String phone, String password) async {
    final res = await http.post(
      _uri('/auth/login'),
      headers: _headers,
      body: jsonEncode({'phone': phone, 'password': password}),
    );
    return _authResult(res);
  }

  Future<(String, AppUser)> register(
      String name, String phone, String password) async {
    final res = await http.post(
      _uri('/auth/register'),
      headers: _headers,
      body: jsonEncode({'name': name, 'phone': phone, 'password': password}),
    );
    return _authResult(res);
  }

  (String, AppUser) _authResult(http.Response res) {
    final body = _decode(res) as Map<String, dynamic>;
    return (
      body['token'] as String,
      AppUser.fromJson(body['user'] as Map<String, dynamic>),
    );
  }

  // ---------------- Items ----------------

  Future<List<LostItem>> fetchItems() async {
    final res = await http.get(_uri('/items'), headers: _headers);
    return (_decode(res) as List)
        .map((e) => itemFromJson(e as Map<String, dynamic>))
        .toList();
  }

  Future<List<LostItem>> fetchMyItems() async {
    final res = await http.get(_uri('/items/mine'), headers: _headers);
    return (_decode(res) as List)
        .map((e) => itemFromJson(e as Map<String, dynamic>))
        .toList();
  }

  /// Нэг зар (сервер үзсэн тоог нэмнэ)
  Future<LostItem> fetchItem(String id) async {
    final res = await http.get(_uri('/items/$id'), headers: _headers);
    return itemFromJson(_decode(res) as Map<String, dynamic>);
  }

  Future<LostItem> createItem({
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
    final res = await http.post(
      _uri('/items'),
      headers: _headers,
      body: jsonEncode({
        'title': title,
        'description': description,
        'category': category.name,
        'status': status.name,
        'building': building,
        'area': area,
        'location': location,
        'date': date.toUtc().toIso8601String(),
        'reward': reward,
        'contactName': contactName,
        'contactPhone': contactPhone,
        'images': images.map(base64Encode).toList(),
      }),
    );
    return itemFromJson(_decode(res) as Map<String, dynamic>);
  }

  Future<LostItem> toggleResolved(String id) async {
    final res =
        await http.patch(_uri('/items/$id/resolved'), headers: _headers);
    return itemFromJson(_decode(res) as Map<String, dynamic>);
  }

  Future<void> deleteItem(String id) async {
    final res = await http.delete(_uri('/items/$id'), headers: _headers);
    _decode(res);
  }

  // ---------------- Helpers ----------------

  dynamic _decode(http.Response res) {
    final text = utf8.decode(res.bodyBytes);
    if (res.statusCode >= 200 && res.statusCode < 300) {
      return text.isEmpty ? null : jsonDecode(text);
    }
    if (res.statusCode == 401) {
      throw ApiException('Нэвтрэх шаардлагатай');
    }
    if (res.statusCode == 403) {
      throw ApiException('Танд энэ үйлдлийг хийх эрх алга');
    }
    // Сервер {"message": "..."} хэлбэрээр алдаа буцаадаг
    try {
      final j = jsonDecode(text);
      if (j is Map && j['message'] != null) {
        throw ApiException(j['message'].toString());
      }
    } on FormatException {
      // JSON биш хариу
    }
    throw ApiException('Сервер алдаа буцаалаа (${res.statusCode})');
  }

  static LostItem itemFromJson(Map<String, dynamic> j) {
    final owner = j['owner'] as Map<String, dynamic>? ?? const {};
    return LostItem(
      id: j['id'] as String,
      title: j['title'] as String,
      description: j['description'] as String,
      category: ItemCategory.values.firstWhere(
        (c) => c.name == j['category'],
        orElse: () => ItemCategory.other,
      ),
      status: j['status'] == 'found' ? ItemStatus.found : ItemStatus.lost,
      building: j['building'] as String? ?? '',
      area: j['area'] as String?,
      location: j['location'] as String? ?? '',
      date: _parseUtc(j['date'] as String),
      createdAt: _parseUtc(j['createdAt'] as String),
      reward: j['reward'] as int?,
      contactName: j['contactName'] as String,
      contactPhone: j['contactPhone'] as String,
      ownerId: owner['id'] as String? ?? '',
      ownerName: owner['name'] as String? ?? '',
      imageIds: [for (final id in (j['imageIds'] as List? ?? const [])) '$id'],
      views: j['views'] as int? ?? 0,
      resolved: j['resolved'] as bool? ?? false,
    );
  }
}

/// SQL Server-ээс ирсэн огноо UTC боловч 'Z' тэмдэггүй ирж болно.
DateTime _parseUtc(String s) {
  final hasZone = s.endsWith('Z') || RegExp(r'[+-]\d\d:\d\d$').hasMatch(s);
  return DateTime.parse(hasZone ? s : '${s}Z').toLocal();
}

class ApiException implements Exception {
  ApiException(this.message);
  final String message;
  @override
  String toString() => message;
}
