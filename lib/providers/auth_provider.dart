import 'package:flutter/material.dart';
import 'package:shared_preferences/shared_preferences.dart';

class AuthProvider extends ChangeNotifier {
  String? _token;
  String? _name;

  bool get isLoggedIn => _token != null;
  String? get name => _name;


  Future<void> login(String token, String name) async {
    _token = token;
    _name = name;

    final prefs = await SharedPreferences.getInstance();
    await prefs.setString('token', token);
    await prefs.setString('name', name);

    notifyListeners();
  }

  // ✅ Auto login (app open hone pr)
  Future<void> loadUser() async {
    final prefs = await SharedPreferences.getInstance();
    _token = prefs.getString('token');
    _name = prefs.getString('name');
    notifyListeners();
  }

  // ✅ Logout
  Future<void> logout() async {
    _token = null;
    _name = null;
    final prefs = await SharedPreferences.getInstance();
    await prefs.remove('token');
    await prefs.remove('name');
    notifyListeners();
  }
}
