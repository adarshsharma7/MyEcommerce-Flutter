import 'package:flutter/material.dart';
import '../services/api_service.dart';

class CartProvider extends ChangeNotifier {
  final ApiService api = ApiService();
  List<dynamic> items = [];
  bool loading = false;

  CartProvider() {
    fetchCart();
  }

  Future<void> fetchCart() async {
    loading = true;
    notifyListeners();
    try {
      final res = await api.getCart();
      if (res.statusCode == 200 && res.data['success'] == true) {
        items = res.data['cart']['items'] ?? [];
      } else {
        items = [];
      }
    } catch (e) {
      items = [];
    } finally {
      loading = false;
      notifyListeners();
    }
  }

  Future<void> addToCart(String productId, {int qty = 1}) async {
    try {
      final res = await api.addToCart(productId, qty);
      if (res.statusCode == 200 && res.data['success'] == true) {
        items = res.data['cart']['items'];
        notifyListeners();
      }
    } catch (e) {
      rethrow;
    }
  }

  Future<void> removeFromCart(String productId) async {
    try {
      final res = await api.removeFromCart(productId);
      if (res.statusCode == 200 && res.data['success'] == true) {
        items = res.data['cart']['items'];
        notifyListeners();
      }
    } catch (e) {
      rethrow;
    }
  }

  /// 🟡 Updated function — for real-time quantity update in UI
  Future<void> updateQuantity(String productId, int quantity) async {
    // 1️⃣ UI me turant dikhane ke liye (optimistic update)
    final index = items.indexWhere(
        (item) => item['product']['_id'] == productId || item['product']['id'] == productId);

    if (index != -1) {
      final oldQty = items[index]['quantity'];
      items[index]['quantity'] = quantity;
      notifyListeners();

      try {
        // 2️⃣ Server pe update bhejna
        final res = await api.updateCart(productId, quantity);

        if (res.statusCode == 200 && res.data['success'] == true) {
          items = res.data['cart']['items'];
        } else {
          // agar fail ho gaya to purani value wapas
          items[index]['quantity'] = oldQty;
        }
      } catch (e) {
        // agar koi error aaye to revert karo
        items[index]['quantity'] = oldQty;
      } finally {
        notifyListeners();
      }
    }
  }

  /// 🧮 Total items count
  int get totalItems =>
      items.fold<int>(0, (sum, item) => sum + (item['quantity'] ?? 0) as int);

  /// 💰 Total price calculation
  double get totalPrice => items.fold(
        0.0,
        (sum, item) =>
            sum + ((item['product']['price'] ?? 0) * (item['quantity'] ?? 0)),
      );
}
