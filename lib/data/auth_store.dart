import 'dart:convert';

import 'package:flutter/foundation.dart';
import 'package:shared_preferences/shared_preferences.dart';

import '../models/app_user.dart';
import '../services/api_service.dart';

/// Нэвтрэлтийн төлөв. Token-ийг утсан дээр хадгалж,
/// апп дахин нээхэд автоматаар нэвтэрсэн байдалтай болгоно.
class AuthStore extends ChangeNotifier {
  AuthStore(this._api);

  final ApiService _api;
  static const _tokenKey = 'auth_token';
  static const _userKey = 'auth_user';

  AppUser? _user;
  bool _ready = false;

  AppUser? get user => _user;
  bool get isLoggedIn => _user != null;

  /// Хадгалсан token уншиж дууссан эсэх
  bool get ready => _ready;

  Future<void> restore() async {
    final prefs = await SharedPreferences.getInstance();
    final token = prefs.getString(_tokenKey);
    final userJson = prefs.getString(_userKey);
    if (token != null && userJson != null) {
      _api.token = token;
      _user = AppUser.fromJson(jsonDecode(userJson) as Map<String, dynamic>);
    }
    _ready = true;
    notifyListeners();
  }

  Future<void> login(String phone, String password) async {
    final (token, user) = await _api.login(phone, password);
    await _save(token, user);
  }

  Future<void> register(String name, String phone, String password) async {
    final (token, user) = await _api.register(name, phone, password);
    await _save(token, user);
  }

  Future<void> logout() async {
    final prefs = await SharedPreferences.getInstance();
    await prefs.remove(_tokenKey);
    await prefs.remove(_userKey);
    _api.token = null;
    _user = null;
    notifyListeners();
  }

  Future<void> _save(String token, AppUser user) async {
    final prefs = await SharedPreferences.getInstance();
    await prefs.setString(_tokenKey, token);
    await prefs.setString(_userKey, jsonEncode(user.toJson()));
    _api.token = token;
    _user = user;
    notifyListeners();
  }
}
