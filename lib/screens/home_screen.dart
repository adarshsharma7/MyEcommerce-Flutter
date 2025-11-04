import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import '../services/api_service.dart';
import '../models/product.dart';
import '../providers/cart_provider.dart';
import '../providers/auth_provider.dart';
import 'login_screen.dart';
import 'search_screen.dart';
import '../widgets/product_card.dart';

class HomeScreen extends StatefulWidget {
  const HomeScreen({super.key});

  @override
  State<HomeScreen> createState() => _HomeScreenState();
}

class _HomeScreenState extends State<HomeScreen> {
  final ApiService api = ApiService();
  List<Product> products = [];
  List<Map<String, dynamic>> categories = [];
  String? selectedCategory;
  bool loadingProducts = false;
  bool loadingCategories = false;
  final TextEditingController searchCtrl = TextEditingController();

  @override
  void initState() {
    super.initState();
    fetchCategories();
    fetchProducts();
  }

  Future<void> fetchCategories() async {
    setState(() => loadingCategories = true);
    try {
      final res = await api.dio.get('/api/category/get');
      if (res.data['success'] == true) {
        final list = (res.data['categories'] ?? []) as List;
        setState(() {
          categories = list
              .map((e) => {'_id': e['_id'], 'name': e['name']})
              .toList();
        });
      }
    } catch (e) {
      print("Category fetch error: $e");
    } finally {
      setState(() => loadingCategories = false);
    }
  }

  Future<void> fetchProducts([String? category]) async {
    setState(() => loadingProducts = true);
    try {
      final query = category != null ? {'category': category} : null;
      final res = await api.dio.get(
        '/api/products/get',
        queryParameters: query,
      );
      if (res.data['success'] == true) {
        final list = (res.data['products'] ?? []) as List;
        setState(() {
          products = list.map((e) => Product.fromJson(e)).toList();
        });
      } else {
        setState(() => products = []);
      }
    } catch (e) {
      print("Product fetch error: $e");
      setState(() => products = []);
    } finally {
      setState(() => loadingProducts = false);
    }
  }

  void onSearch() {
    final query = searchCtrl.text.trim();
    if (query.isNotEmpty) {
      Navigator.push(
        context,
        MaterialPageRoute(builder: (_) => SearchScreen(query: query)),
      );
    }
  }

  void _openMyOrders() {
    Navigator.pushNamed(context, '/myOrder');
  }
  void _openAddAddress() {
    Navigator.pushNamed(context, '/addAddress');
  }

  void _showAccountMenu(AuthProvider auth) {
    if (!auth.isLoggedIn) {
      Navigator.push(
        context,
        MaterialPageRoute(builder: (_) => const LoginScreen()),
      );
      return;
    }

    showMenu(
      context: context,
      position: RelativeRect.fromLTRB(1000, kToolbarHeight + 10, 10, 0),
      items: [
        PopupMenuItem(
          value: 'orders',
          child: Row(
            children: const [
              Icon(Icons.shopping_bag_outlined, size: 18),
              SizedBox(width: 8),
              Text('My Orders'),
            ],
          ),
        ),
        PopupMenuItem(
          value: 'address',
          child: Row(
            children: const [
              Icon(Icons.add_location, size: 18),
              SizedBox(width: 8),
              Text('Add address'),
            ],
          ),
        ),
        PopupMenuItem(
          value: 'logout',
          child: Row(
            children: const [
              Icon(Icons.logout, size: 18),
              SizedBox(width: 8),
              Text('Logout'),
            ],
          ),
        ),
      ],
    ).then((val) {
      if (val == 'orders') _openMyOrders();
      if (val == 'address') _openAddAddress();
      if (val == 'logout') {
        auth.logout();
        ScaffoldMessenger.of(
          context,
        ).showSnackBar(const SnackBar(content: Text('Logged out')));
      }
    });
  }

  @override
  Widget build(BuildContext context) {
    final cart = Provider.of<CartProvider>(context);
    final auth = Provider.of<AuthProvider>(context);

    return Scaffold(
      appBar: AppBar(
        title: const Text('MyEcommerce'),
        backgroundColor: Colors.deepPurple,
        actions: [
          IconButton(
            icon: const Icon(Icons.favorite_border),
            onPressed: () => Navigator.pushNamed(context, '/wishlist'),
          ),

          // avatar / account menu
          Padding(
            padding: const EdgeInsets.symmetric(horizontal: 8.0),
            child: GestureDetector(
              onTap: () => _showAccountMenu(auth),
              child: CircleAvatar(
                backgroundColor: Colors.deepPurple,
                child: Text(
                  auth.isLoggedIn
                      ? (auth.name != null && auth.name!.isNotEmpty
                            ? auth.name![0].toUpperCase()
                            : '?')
                      : 'A',
                  style: const TextStyle(
                    color: Colors.white,
                    fontWeight: FontWeight.bold,
                  ),
                ),
              ),
            ),
          ),

          Stack(
            children: [
              IconButton(
                icon: const Icon(Icons.shopping_cart),
                onPressed: () => Navigator.pushNamed(context, '/cart'),
              ),
              if (cart.totalItems > 0)
                Positioned(
                  right: 6,
                  top: 6,
                  child: CircleAvatar(
                    radius: 8,
                    backgroundColor: Colors.red,
                    child: Text(
                      '${cart.totalItems}',
                      style: const TextStyle(fontSize: 10, color: Colors.white),
                    ),
                  ),
                ),
            ],
          ),
        ],
        bottom: PreferredSize(
          preferredSize: const Size.fromHeight(56),
          child: Padding(
            padding: const EdgeInsets.all(10),
            child: Row(
              children: [
                Expanded(
                  child: TextField(
                    controller: searchCtrl,
                    decoration: InputDecoration(
                      hintText: 'Search products...',
                      fillColor: Colors.white,
                      filled: true,
                      border: OutlineInputBorder(
                        borderRadius: BorderRadius.circular(8),
                        borderSide: BorderSide.none,
                      ),
                    ),
                  ),
                ),
                const SizedBox(width: 8),
                ElevatedButton(
                  onPressed: onSearch,
                  child: const Text('Search'),
                ),
              ],
            ),
          ),
        ),
      ),

      // 🟩 MAIN BODY
      body: RefreshIndicator(
        onRefresh: () => fetchProducts(selectedCategory),
        child: SingleChildScrollView(
          physics: const AlwaysScrollableScrollPhysics(),
          child: Padding(
            padding: const EdgeInsets.all(16),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                // 🟦 HERO SECTION
                Container(
                  decoration: BoxDecoration(
                    gradient: const LinearGradient(
                      colors: [Colors.indigo, Colors.purple],
                      begin: Alignment.centerLeft,
                      end: Alignment.centerRight,
                    ),
                    borderRadius: BorderRadius.circular(16),
                    boxShadow: [
                      BoxShadow(
                        color: Colors.black.withOpacity(0.2),
                        blurRadius: 8,
                        offset: const Offset(0, 4),
                      ),
                    ],
                  ),
                  padding: const EdgeInsets.all(20),
                  margin: const EdgeInsets.only(bottom: 20),
                  child: Row(
                    mainAxisAlignment: MainAxisAlignment.spaceBetween,
                    children: [
                      // 🟪 Text section
                      Expanded(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            const Text(
                              "Shop the Latest Trends",
                              style: TextStyle(
                                fontSize: 28,
                                fontWeight: FontWeight.bold,
                                color: Colors.white,
                              ),
                            ),
                            const SizedBox(height: 10),
                            const Text(
                              "Discover amazing products at unbeatable prices.",
                              style: TextStyle(
                                fontSize: 16,
                                color: Colors.white70,
                              ),
                            ),
                            const SizedBox(height: 16),
                            ElevatedButton(
                              style: ElevatedButton.styleFrom(
                                backgroundColor: Colors.white,
                                foregroundColor: Colors.deepPurple,
                                padding: const EdgeInsets.symmetric(
                                  horizontal: 22,
                                  vertical: 12,
                                ),
                                shape: RoundedRectangleBorder(
                                  borderRadius: BorderRadius.circular(8),
                                ),
                              ),
                              onPressed: () {
                                fetchProducts();
                              },
                              child: const Text("Shop Now"),
                            ),
                          ],
                        ),
                      ),
                      const SizedBox(width: 10),
                      // 🟧 Image section
                      ClipRRect(
                        borderRadius: BorderRadius.circular(10),
                        child: Image.network(
                          "https://cdn-icons-png.flaticon.com/512/3081/3081559.png",
                          height: 120,
                          width: 120,
                          fit: BoxFit.cover,
                        ),
                      ),
                    ],
                  ),
                ),

                // 🟪 CATEGORIES
                const Text(
                  "Featured Categories",
                  style: TextStyle(fontSize: 22, fontWeight: FontWeight.bold),
                ),
                const SizedBox(height: 10),

                if (loadingCategories)
                  const Center(child: CircularProgressIndicator())
                else
                  SizedBox(
                    height: 45,
                    child: ListView.separated(
                      scrollDirection: Axis.horizontal,
                      itemCount: categories.length,
                      separatorBuilder: (_, __) => const SizedBox(width: 8),
                      itemBuilder: (_, i) {
                        final cat = categories[i];
                        final selected = selectedCategory == cat['_id'];
                        return GestureDetector(
                          onTap: () {
                            setState(() {
                              selectedCategory = selected
                                  ? null
                                  : cat['_id'].toString();
                            });
                            fetchProducts(selectedCategory);
                          },
                          child: AnimatedContainer(
                            duration: const Duration(milliseconds: 200),
                            padding: const EdgeInsets.symmetric(
                              horizontal: 14,
                              vertical: 10,
                            ),
                            decoration: BoxDecoration(
                              color: selected
                                  ? Colors.deepPurple
                                  : Colors.grey.shade200,
                              borderRadius: BorderRadius.circular(20),
                            ),
                            child: Center(
                              child: Text(
                                cat['name'],
                                style: TextStyle(
                                  color: selected
                                      ? Colors.white
                                      : Colors.grey.shade800,
                                  fontWeight: FontWeight.w500,
                                ),
                              ),
                            ),
                          ),
                        );
                      },
                    ),
                  ),

                if (selectedCategory != null)
                  Padding(
                    padding: const EdgeInsets.only(top: 10),
                    child: GestureDetector(
                      onTap: () {
                        setState(() => selectedCategory = null);
                        fetchProducts();
                      },
                      child: const Row(
                        children: [
                          Icon(Icons.close, size: 18, color: Colors.red),
                          SizedBox(width: 4),
                          Text(
                            "Remove filter",
                            style: TextStyle(color: Colors.red),
                          ),
                        ],
                      ),
                    ),
                  ),

                const SizedBox(height: 25),

                Text(
                  selectedCategory == null
                      ? "Latest Products"
                      : 'Products in "${categories.firstWhere((c) => c['_id'] == selectedCategory, orElse: () => {'name': 'Category'})['name']}"',
                  style: const TextStyle(
                    fontSize: 22,
                    fontWeight: FontWeight.bold,
                  ),
                ),
                const SizedBox(height: 10),

                if (loadingProducts)
                  const Center(child: CircularProgressIndicator())
                else if (products.isEmpty)
                  const Padding(
                    padding: EdgeInsets.all(30),
                    child: Center(child: Text("No products found.")),
                  )
                else
                  GridView.builder(
                    shrinkWrap: true,
                    physics: const NeverScrollableScrollPhysics(),
                    itemCount: products.length,
                    gridDelegate:
                        const SliverGridDelegateWithFixedCrossAxisCount(
                          crossAxisCount: 2,
                          crossAxisSpacing: 12,
                          mainAxisSpacing: 12,
                          childAspectRatio: 0.68,
                        ),
                    itemBuilder: (_, i) {
                      final p = products[i];
                      return ProductCard(
                        product: p,
                        onTap: () =>
                            Navigator.pushNamed(context, '/product/${p.id}'),
                      );
                    },
                  ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}
