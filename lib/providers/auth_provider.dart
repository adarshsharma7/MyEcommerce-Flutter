import 'dart:convert';
import 'package:flutter/material.dart';
import 'package:dio/dio.dart';
import 'package:shared_preferences/shared_preferences.dart';

class AuthProvider extends ChangeNotifier {
  String? _token;
  String? _name;
  Map<String, dynamic>? _userData;

  final Dio _dio = Dio();

  bool get isLoggedIn => _token != null;
  String? get name => _name;
  Map<String, dynamic>? get user => _userData;

  // ✅ Selected Address getter
  Map<String, dynamic>? get selectedAddress {
    if (_userData == null || _userData!['address'] == null) return null;
    final addresses = _userData!['address'] as List;
    return addresses.firstWhere(
      (addr) => addr['selected'] == true,
      orElse: () => addresses.isNotEmpty ? addresses[0] : null,
    );
  }

  // ✅ Login (save token & name)
  Future<void> login(String token, String name) async {
    _token = token;
    _name = name;

    final prefs = await SharedPreferences.getInstance();
    await prefs.setString('token', token);
    await prefs.setString('name', name);

    // ✅ Add token in Dio headers
    _dio.options.headers['Authorization'] = 'Bearer $token';

    await fetchUserData();
    notifyListeners();
  }

  // ✅ Auto Login
  Future<void> loadUser() async {
    final prefs = await SharedPreferences.getInstance();
    _token = prefs.getString('token');
    _name = prefs.getString('name');

    if (_token != null) {
      _dio.options.headers['Authorization'] = 'Bearer $_token';
      await fetchUserData();
    }
    notifyListeners();
  }

  // ✅ Fetch User Data (from API using Dio)
  Future<void> fetchUserData() async {
    try {
      final response = await _dio.get(
        "http://192.168.1.5:3000/api/users/me",
      );
      _userData = response.data;
      notifyListeners();
    } catch (e) {
      print("❌ Error fetching user data: $e");
    }
  }

  // ✅ Logout
  Future<void> logout() async {
    _token = null;
    _name = null;
    _userData = null;

    final prefs = await SharedPreferences.getInstance();
    await prefs.clear();

    _dio.options.headers.remove('Authorization');
    notifyListeners();
  }
}
