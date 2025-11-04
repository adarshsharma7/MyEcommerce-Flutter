import 'package:flutter/material.dart';
import '../services/api_service.dart';

class WishlistProvider extends ChangeNotifier {
  final ApiService api = ApiService();
  List<dynamic> items = [];
  bool loading = false;

  WishlistProvider() {
    fetchWishlist();
  }

  Future<void> fetchWishlist() async {
    loading = true; notifyListeners();
    try {
      final res = await api.getWishlist();
      if (res.statusCode == 200 && res.data['success'] == true) {
        items = res.data['wishlist'] ?? [];
      } else {
        items = [];
      }
    } catch (e) {
      items = [];
    } finally {
      loading = false; notifyListeners();
    }
  }

  Future<void> add(String productId) async {
    final res = await api.addWishlist(productId);
    if (res.statusCode == 200 && res.data['success'] == true) {
      await fetchWishlist();
    }
  }

  Future<void> remove(String productId) async {
    final res = await api.removeWishlist(productId);
    if (res.statusCode == 200 && res.data['success'] == true) {
      await fetchWishlist();
    }
  }

  bool contains(String productId) {
    return items.any((p) => (p['_id'] ?? p['id'] ?? '') == productId);
  }
}
