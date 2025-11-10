import 'package:dio/dio.dart';
import 'package:cookie_jar/cookie_jar.dart';
import 'package:dio_cookie_manager/dio_cookie_manager.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:path_provider/path_provider.dart';
import 'dart:io';

class ApiService {
  static final ApiService _instance = ApiService._internal();
  factory ApiService() => _instance;

  late Dio dio;
  PersistCookieJar? cookieJar;

  final String baseUrl = "http://192.168.1.3:3000";
  // final String baseUrl = "https://my-ecommerce-one-omega.vercel.app";


  ApiService._internal() {
    dio = Dio(
      BaseOptions(
        baseUrl: baseUrl,
        connectTimeout: const Duration(milliseconds: 10000),
        receiveTimeout: const Duration(milliseconds: 10000),
      ),
    );

    _initCookieJar(); // async method ko call kar rahe hain

    // 🔹 Interceptor for adding auth token in headers
    dio.interceptors.add(
      InterceptorsWrapper(
        onRequest: (options, handler) async {
          final prefs = await SharedPreferences.getInstance();
          final token = prefs.getString('auth_token');
          if (token != null && token.isNotEmpty) {
            options.headers['Authorization'] = 'Bearer $token';
          }
          options.headers['Accept'] = 'application/json';
          return handler.next(options);
        },
      ),
    );
  }

  // ✅ Proper cookie path setup for emulator/device
  Future<void> _initCookieJar() async {
    try {
      Directory dir = await getApplicationDocumentsDirectory();
      cookieJar = PersistCookieJar(
        storage: FileStorage("${dir.path}/.cookies"),
      );
      dio.interceptors.add(CookieManager(cookieJar!));
    } catch (e) {
      print("Cookie init error: $e");
    }
  }

  // ---------------- PRODUCTS ----------------
  Future getProducts({String? search}) async {
    final path = '/api/products/get';
    final query = (search != null && search.isNotEmpty)
        ? {'search': search}
        : null;
    return dio.get(path, queryParameters: query);
  }

  Future getProduct(String id) async {
    return dio.get('/api/products/$id');
  }

  // ---------------- AUTH ----------------
  Future<Response> me() async {
    return dio.get('/api/auth/me');
  }

  Future<Response> register(String name, String email, String password) async {
    final res = await dio.post(
      '/api/auth/register',
      data: {'name': name, 'email': email, 'password': password},
    );
    return res;
  }

  Future<Response> login(String email, String password) async {
    final res = await dio.post(
      '/api/auth/login',
      data: {'email': email, 'password': password},
    );

    // if backend returns token
    if (res.data != null && res.data['token'] != null) {
      final prefs = await SharedPreferences.getInstance();
      await prefs.setString('auth_token', res.data['token']);
    }
    return res;
  }

  Future<Response> logout() async {
    final res = await dio.post('/api/auth/logout');
    final prefs = await SharedPreferences.getInstance();
    await prefs.remove('auth_token');
    return res;
  }

  // ---------------- CART ----------------
  Future<Response> getCart() => dio.get('/api/cart/get');

  Future<Response> addToCart(String productId, int quantity) => dio.post(
    '/api/cart/add',
    data: {'productId': productId, 'quantity': quantity},
  );

  Future<Response> removeFromCart(String productId) =>
      dio.post('/api/cart/remove', data: {'productId': productId});

  Future<Response> updateCart(String productId, int quantity) => dio.put(
    '/api/cart/update',
    data: {'productId': productId, 'quantity': quantity},
  );

  // ---------------- WISHLIST ----------------
  Future<Response> getWishlist() => dio.get('/api/wishlist/get');

  Future<Response> addWishlist(String productId) =>
      dio.post('/api/wishlist/add', data: {'productId': productId});

  Future<Response> removeWishlist(String productId) =>
      dio.post('/api/wishlist/remove', data: {'productId': productId});

  // 🔵 Create Razorpay Order
  Future<Response> createRazorpayOrder({required double amount}) async {
    return await dio.post(
      "$baseUrl/api/payment/order",
      data: {"amount": amount},
    );
  }

  // 🔵 Verify Razorpay Payment

  Future<Response> verifyPayment({
    isCart,
    required String razorpayOrderId,
    required String razorpayPaymentId,
    required String razorpaySignature,
    productId,
    quantity,
    address,
  
  }) async {
    return await dio.post(
      "$baseUrl/api/payment/verify",
      data: {
        "isCart": isCart,
        "razorpay_order_id": razorpayOrderId,
        "razorpay_payment_id": razorpayPaymentId,
        "razorpay_signature": razorpaySignature,
        "productId":productId,
        "quantity":quantity,
        "address":address,
       
      },
    );
  }

  //create single order
  Future<Response> createSingleOrder({
    required String productId,
    required int quantity,
    required String address,
    required String note,
  }) async {
    return await dio.post(
      "$baseUrl/api/orders/single",
      data: {
        "productId": productId,
        "quantity": quantity,
        "shippingAddress": {
          "fullName": "User Name", // optional, can ask in form
          "addressLine": address,
          "city": "Delhi",
          "state": "Delhi",
          "country": "India",
          "pincode": "110001",
          "phone": "9999999999",
        },
      },
    );
  }

  // create full cart order (for checkout)
  Future<Response> createCartOrder({required String address,required String note}) async {
    return await dio.post(
      "$baseUrl/api/orders/create",
      data: {
        "shippingAddress": {
          "fullName": "User Name", // user input se le sakte ho agar chaho
          "addressLine": address,
          "city": "Delhi",
          "state": "Delhi",
          "country": "India",
          "pincode": "110001",
          "phone": "9999999999",
        },
      },
    );
  }

  // 🟢 Get user's own orders
  Future getMyOrders() async {
    return await dio.get("/api/orders/get");
  }

  // 🔵 Get all orders (Admin only)
  Future getAllOrders() async {
    return await dio.get("/api/orders/getAll");
  }

  // 🟡 Update order status (Admin only)
  Future<Response> updateOrderStatus({
    required String id,
    required String status,
  }) async {
    return await dio.patch(
      "/api/orders/update-status",
      data: {"id": id, "status": status},
    );
  }

  // Cancel order
  Future<Response> cancelOrder(String orderId) async {
    return await dio.patch(
      "$baseUrl/api/orders/cancel",
      data: {"orderId": orderId},
    );
  }

  // --- Reviews ---
  Future<Response> getReviews(String productId) async {
    return await dio.get(
      "/api/reviews",
      queryParameters: {"productId": productId},
    );
  }

  Future<Response> addReview(
    String productId,
    int rating,
    String comment,
  ) async {
    return await dio.post(
      "/api/reviews",
      data: {"productId": productId, "rating": rating, "comment": comment},
    );
  }

  Future<Response> updateReview(
    String reviewId,
    int rating,
    String comment,
  ) async {
    return await dio.put(
      "/api/reviews",
      data: {"reviewId": reviewId, "rating": rating, "comment": comment},
    );
  }

  Future<Response> deleteReview(String reviewId) async {
    return await dio.delete("/api/reviews", queryParameters: {"id": reviewId});
  }

  // Address APIs
  // ✅ Get all addresses
  Future<Response> getAddresses() async {
    return await dio.get('/api/users/address');
  }

  // ✅ Add new address
  Future<Response> addAddress(Map<String, dynamic> data) async {
    return await dio.post('/api/users/address', data: data);
  }

  // ✅ Edit address
  Future<Response> editAddress(
    int index,
    Map<String, dynamic> updatedData,
  ) async {
    return await dio.put(
      '/api/users/address',
      data: {"index": index, "updatedData": updatedData},
    );
  }

  // ✅ Delete address
  Future<Response> deleteAddress(int index) async {
    return await dio.delete('/api/users/address', data: {"index": index});
  }
}
