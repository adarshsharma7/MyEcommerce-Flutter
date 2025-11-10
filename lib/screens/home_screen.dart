import 'package:bumpicare/screens/address/address_list_screen.dart';
import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import '../services/api_service.dart';
import '../models/product.dart';
import '../providers/cart_provider.dart';
import '../providers/auth_provider.dart';
import '../widgets/product_card.dart';
import 'login_screen.dart';
import 'search_screen.dart';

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

  final Color primaryColor = const Color(0xFF06A096);
  final Color accentColor = const Color(0xFFF88E0F);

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
          categories = [
            {'_id': null, 'name': 'All'},
            ...list.map((e) => {'_id': e['_id'], 'name': e['name']}),
          ];
        });
      }
    } catch (e) {
      debugPrint("Category fetch error: $e");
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
      debugPrint("Product fetch error: $e");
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
      position: const RelativeRect.fromLTRB(1000, kToolbarHeight + 10, 10, 0),
      items: [
        const PopupMenuItem(
          value: 'orders',
          child: Row(
            children: [
              Icon(Icons.shopping_bag_outlined, size: 18),
              SizedBox(width: 8),
              Text('My Orders'),
            ],
          ),
        ),
        const PopupMenuItem(
          value: 'logout',
          child: Row(
            children: [
              Icon(Icons.logout, size: 18),
              SizedBox(width: 8),
              Text('Logout'),
            ],
          ),
        ),
      ],
    ).then((val) {
      if (!mounted) return; 

      if (val == 'logout') {
        auth.logout();
        ScaffoldMessenger.of(
          context,
        ).showSnackBar(const SnackBar(content: Text('Logged out')));
      } else if (val == 'orders') {
        // ✅ Correct value
        Navigator.pushNamed(context, '/myOrder');
      }
    });
  }

  @override
  Widget build(BuildContext context) {
    final cart = Provider.of<CartProvider>(context);
    final auth = Provider.of<AuthProvider>(context);

    return Scaffold(
      backgroundColor: Colors.grey.shade100,
      appBar: AppBar(
        backgroundColor: primaryColor, // Same primary color as in second UI
        elevation: 0,
        title: const Text(
          "Delivery To",
          style: TextStyle(fontSize: 14, color: Colors.white70),
        ),
        bottom: PreferredSize(
          preferredSize: const Size.fromHeight(
            100,
          ), // Increased height for search bar
          child: FutureBuilder(
            future: auth.fetchUserData(), // Fetch user data
            builder: (context, snapshot) {
              if (snapshot.connectionState == ConnectionState.waiting) {
                return const SizedBox(
                  height: 60,
                  child: Center(
                    child: CircularProgressIndicator(color: Colors.white),
                  ),
                );
              }

              final user = auth.user; // Fetched user data
              final addressList = user != null && user['address'] != null
                  ? user['address'] as List
                  : [];

              // Selected address logic
              final selectedAddress = addressList.isNotEmpty
                  ? addressList.firstWhere(
                      (addr) => addr['selected'] == true,
                      orElse: () => addressList[0],
                    )
                  : null;

              return Column(
                children: [
                  // Address Row
                  InkWell(
                    onTap: () {
                      if (addressList.isEmpty) {
                        // Navigate to Add Address screen if no address exists
                        Navigator.pushNamed(context, '/addAddress');
                      } else {
                        // If address exists, navigate to AddressListScreen
                        Navigator.push(
                          context,
                          MaterialPageRoute(
                            builder: (_) =>
                                const AddressListScreen(fromCheckout: true),
                          ),
                        );
                      }
                    },
                    child: Row(
                      children: [
                        const SizedBox(width: 16),
                        const Icon(
                          Icons.location_on_outlined,
                          color: Colors.white,
                          size: 18,
                        ),
                        const SizedBox(width: 4),

                        // Address Text (Dynamically show Address or Add Address)
                        Expanded(
                          child: Text(
                            addressList.isEmpty
                                ? "Add Address"
                                : "${selectedAddress['city']}, ${selectedAddress['state']}",
                            style: const TextStyle(
                              fontSize: 16,
                              color: Colors.white,
                              fontWeight: FontWeight.w500,
                            ),
                            overflow: TextOverflow.ellipsis,
                          ),
                        ),
                        const Spacer(),
                        IconButton(
                          icon: const Icon(
                            Icons.notifications_none,
                            color: Colors.white,
                          ),
                          onPressed: () {},
                        ),
                        IconButton(
                          icon: const Icon(
                            Icons.person_outline,
                            color: Colors.white,
                          ),
                          onPressed: () => _showAccountMenu(auth),
                        ),
                        const SizedBox(width: 8),
                      ],
                    ),
                  ),

                  // Search Bar Section
                  Padding(
                    padding: const EdgeInsets.all(10),
                    child: Container(
                      height: 40,
                      decoration: BoxDecoration(
                        color: Colors.white,
                        borderRadius: BorderRadius.circular(10),
                      ),
                      child: TextField(
                        controller: searchCtrl,
                        onSubmitted: (_) => onSearch(),
                        decoration: const InputDecoration(
                          prefixIcon: Icon(Icons.search, color: Colors.grey),
                          hintText: "Search",
                          border: InputBorder.none,
                          contentPadding: EdgeInsets.only(top: 8),
                        ),
                      ),
                    ),
                  ),
                ],
              );
            },
          ),
        ),
      ),

      body: RefreshIndicator(
        onRefresh: () => fetchProducts(selectedCategory),
        child: SingleChildScrollView(
          physics: const AlwaysScrollableScrollPhysics(),
          child: Padding(
            padding: const EdgeInsets.all(14),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                // 🔹 Category Filter Section
                if (loadingCategories)
                  const Center(child: CircularProgressIndicator())
                else
                  SizedBox(
                    height: 42,
                    child: ListView.separated(
                      scrollDirection: Axis.horizontal,
                      itemCount: categories.length,
                      separatorBuilder: (_, __) => const SizedBox(width: 8),
                      itemBuilder: (_, i) {
                        final cat = categories[i];
                        final selected = selectedCategory == cat['_id'];
                        return GestureDetector(
                          onTap: () {
                            setState(() => selectedCategory = cat['_id']);
                            fetchProducts(selectedCategory);
                          },
                          child: AnimatedContainer(
                            duration: const Duration(milliseconds: 200),
                            padding: const EdgeInsets.symmetric(
                              horizontal: 14,
                              vertical: 8,
                            ),
                            decoration: BoxDecoration(
                              color: selected ? accentColor : Colors.white,
                              borderRadius: BorderRadius.circular(20),
                              border: Border.all(
                                color: selected
                                    ? accentColor
                                    : Colors.grey.shade300,
                              ),
                            ),
                            child: Center(
                              child: Text(
                                cat['name'],
                                style: TextStyle(
                                  color: selected
                                      ? Colors.white
                                      : Colors.black87,
                                  fontWeight: FontWeight.w600,
                                ),
                              ),
                            ),
                          ),
                        );
                      },
                    ),
                  ),
                const SizedBox(height: 20),

                // 🔸 Product Grid Section
                if (loadingProducts)
                  const Center(child: CircularProgressIndicator())
                else if (products.isEmpty)
                  const Padding(
                    padding: EdgeInsets.only(top: 60),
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
                          mainAxisExtent: 270,
                          crossAxisSpacing: 14,
                          mainAxisSpacing: 14,
                        ),
                    itemBuilder: (_, i) {
                      final p = products[i];
                      return ProductCard(
                        product: p,
                        onTap: () {
                          Navigator.pushNamed(context, '/product/${p.id}');
                        },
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
