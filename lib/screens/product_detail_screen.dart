import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import '../services/api_service.dart';
import '../models/product.dart';
import '../providers/cart_provider.dart';
import '../providers/wishlist_provider.dart';

class ProductDetailScreen extends StatefulWidget {
  final String productId;
  const ProductDetailScreen({super.key, required this.productId});

  @override
  State<ProductDetailScreen> createState() => _ProductDetailScreenState();
}

class _ProductDetailScreenState extends State<ProductDetailScreen> {
  final ApiService api = ApiService();
  Product? product;
  bool loading = false;
  int currentImage = 0;
  int quantity = 1;
  String? selectedColor;
  String? selectedSize;

  final Color primaryColor = const Color(0xFF06A096);
  final Color accentColor = const Color(0xFFF88E0F);

  // sample colors & sizes for UI (since variants come from backend, keep UI-ready)
  final List<Color> availableColors = [
    const Color(0xFF06A096),
    Colors.blue,
    Colors.yellow,
    Colors.red,
    Colors.purple
  ];
  final List<String> availableSizes = ['S', 'M', 'L', 'XL', '2XL', '3XL'];

  @override
  void initState() {
    super.initState();
    fetch();
  }

  Future<void> fetch() async {
    setState(() => loading = true);
    try {
      final res = await api.getProduct(widget.productId);
      final data = res.data;
      if (data['success'] == true && data['product'] != null) {
        product = Product.fromJson(data['product']);
        // set defaults for UI
        if (product!.images.isNotEmpty) currentImage = 0;
        selectedSize = availableSizes.first;
        selectedColor = availableColors.first.value.toRadixString(16);
      } else {
        product = null;
      }
    } catch (e) {
      debugPrint("Product fetch error: $e");
      product = null;
    } finally {
      setState(() => loading = false);
    }

    Provider.of<CartProvider>(context, listen: false).fetchCart();
    Provider.of<WishlistProvider>(context, listen: false).fetchWishlist();
  }

  Future<void> _showReviewDialog(
    String? reviewId,
    int initialRating,
    String initialComment,
  ) async {
    final rating = ValueNotifier(initialRating);
    final commentController = TextEditingController(text: initialComment);

    await showDialog(
      context: context,
      builder: (context) {
        return AlertDialog(
          title: Text(reviewId == null ? "Add Review" : "Edit Review"),
          content: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              ValueListenableBuilder<int>(
                valueListenable: rating,
                builder: (_, value, __) => Row(
                  mainAxisAlignment: MainAxisAlignment.center,
                  children: List.generate(
                    5,
                    (i) => IconButton(
                      icon: Icon(
                        i < value ? Icons.star : Icons.star_border,
                        color: Colors.amber,
                      ),
                      onPressed: () => rating.value = i + 1,
                    ),
                  ),
                ),
              ),
              TextField(
                controller: commentController,
                decoration: const InputDecoration(
                  hintText: "Write your review...",
                ),
                maxLines: 3,
              ),
            ],
          ),
          actions: [
            TextButton(onPressed: () => Navigator.pop(context), child: const Text("Cancel")),
            ElevatedButton(
              onPressed: () async {
                if (reviewId == null) {
                  await api.addReview(
                    product!.id,
                    rating.value,
                    commentController.text,
                  );
                } else {
                  await api.updateReview(reviewId, rating.value, commentController.text);
                }
                Navigator.pop(context);
                setState(() {}); // refresh reviews
              },
              child: const Text("Submit"),
            ),
          ],
        );
      },
    );
  }

  Future<void> _deleteReview(String reviewId) async {
    await api.deleteReview(reviewId);
    setState(() {});
  }

  Widget _circleIcon(IconData icon, VoidCallback onTap) {
    return GestureDetector(
      onTap: onTap,
      child: Container(
        width: 40,
        height: 40,
        margin: const EdgeInsets.all(2),
        decoration: BoxDecoration(
          color: Colors.white,
          shape: BoxShape.circle,
          boxShadow: [BoxShadow(color: Colors.black12, blurRadius: 6, offset: const Offset(0, 2))],
        ),
        child: Icon(icon, color: Colors.black87, size: 20),
      ),
    );
  }

  Widget specRow(String title, String value) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 10),
      decoration: BoxDecoration(
        border: Border(bottom: BorderSide(color: Colors.grey.shade200)),
      ),
      child: Row(
        mainAxisAlignment: MainAxisAlignment.spaceBetween,
        children: [Text(title, style: const TextStyle(fontWeight: FontWeight.w500)), Text(value)],
      ),
    );
  }

  Widget _smallThumb(String url, int index) {
    final bool active = index == currentImage;
    return GestureDetector(
      onTap: () => setState(() => currentImage = index),
      child: Container(
        margin: const EdgeInsets.symmetric(horizontal: 6),
        padding: const EdgeInsets.all(3),
        decoration: BoxDecoration(
          borderRadius: BorderRadius.circular(8),
          border: Border.all(color: active ? accentColor : Colors.transparent, width: 2),
          color: Colors.white,
          boxShadow: [BoxShadow(color: Colors.black12, blurRadius: 4, offset: const Offset(0, 2))],
        ),
        child: ClipRRect(
          borderRadius: BorderRadius.circular(6),
          child: Image.network(url, width: 56, height: 56, fit: BoxFit.cover, errorBuilder: (_, __, ___) {
            return Container(width: 56, height: 56, color: Colors.grey.shade200, child: const Icon(Icons.image));
          }),
        ),
      ),
    );
  }

  Widget _iconInfo(IconData icon, String title, String subtitle) {
    return Column(
      children: [
        Container(
          padding: const EdgeInsets.all(10),
          decoration: BoxDecoration(color: Colors.grey.shade100, borderRadius: BorderRadius.circular(8)),
          child: Icon(icon, color: primaryColor),
        ),
        const SizedBox(height: 6),
        Text(title, style: const TextStyle(fontWeight: FontWeight.w600, fontSize: 13)),
        Text(subtitle, style: const TextStyle(color: Colors.grey, fontSize: 12)),
      ],
    );
  }

  @override
  Widget build(BuildContext context) {
    final cartProv = Provider.of<CartProvider>(context);
    final wishProv = Provider.of<WishlistProvider>(context);

    if (loading) {
      return const Scaffold(body: Center(child: CircularProgressIndicator()));
    }

    if (product == null) {
      return const Scaffold(body: Center(child: Text('Product not found')));
    }

    final inCart = cartProv.items.any((i) => (i['product']['_id'] ?? i['product']['id']) == product!.id);
    final inWishlist = wishProv.contains(product!.id);

    // small UI helpers derived from product
    final displayPrice = product!.discountPrice != null ? product!.discountPrice! : product!.price;
    final oldPrice = product!.discountPrice != null ? product!.price : null;

    return Scaffold(
      backgroundColor: Colors.white,
      appBar: AppBar(
        backgroundColor: Colors.white,
        elevation: 0,
        leading: IconButton(icon: const Icon(Icons.arrow_back, color: Colors.black87), onPressed: () => Navigator.pop(context)),
        title: const Text('Product Details', style: TextStyle(color: Colors.black87)),
        actions: [
          IconButton(
            icon: Icon(inWishlist ? Icons.favorite : Icons.favorite_border, color: inWishlist ? Colors.redAccent : Colors.black87),
            onPressed: () {
              if (inWishlist) {
                wishProv.remove(product!.id);
              } else {
                wishProv.add(product!.id);
              }
              setState(() {});
            },
          ),
          IconButton(icon: const Icon(Icons.shopping_cart_outlined, color: Colors.black87), onPressed: () => Navigator.pushNamed(context, '/cart')),
        ],
      ),
      body: RefreshIndicator(
        onRefresh: fetch,
        child: SingleChildScrollView(
          physics: const BouncingScrollPhysics(),
          child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
            // --- Top Image + Thumbnails
            Padding(
              padding: const EdgeInsets.symmetric(horizontal: 16.0),
              child: Column(children: [
                ClipRRect(
                  borderRadius: BorderRadius.circular(12),
                  child: SizedBox(
                    height: 300,
                    width: double.infinity,
                    child: PageView.builder(
                      itemCount: product!.images.length,
                      controller: PageController(initialPage: currentImage),
                      onPageChanged: (i) => setState(() => currentImage = i),
                      itemBuilder: (_, i) {
                        return Image.network(
                          product!.images[i],
                          fit: BoxFit.cover,
                          errorBuilder: (_, __, ___) => Container(color: Colors.grey.shade200, child: const Icon(Icons.image, size: 60)),
                        );
                      },
                    ),
                  ),
                ),
                const SizedBox(height: 12),
                SizedBox(
                  height: 64,
                  child: ListView.builder(
                    scrollDirection: Axis.horizontal,
                    itemCount: product!.images.length,
                    padding: const EdgeInsets.only(left: 4, right: 4),
                    itemBuilder: (_, i) => _smallThumb(product!.images[i], i),
                  ),
                ),
              ]),
            ),

            const SizedBox(height: 14),

            // --- Card-like details section
            Container(
              width: double.infinity,
              margin: const EdgeInsets.symmetric(horizontal: 12),
              padding: const EdgeInsets.all(14),
              decoration: BoxDecoration(
                color: Colors.white,
                borderRadius: BorderRadius.circular(12),
                boxShadow: [BoxShadow(color: Colors.grey.shade200, blurRadius: 8, offset: const Offset(0, 4))],
              ),
              child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                // title + rating row
                Text(product!.name, style: const TextStyle(fontSize: 18, fontWeight: FontWeight.w700)),
                const SizedBox(height: 8),
                Row(children: [
                  Row(children: List.generate(5, (i) => Icon(i < product!.ratings.round() ? Icons.star : Icons.star_border, color: Colors.amber, size: 16))),
                  const SizedBox(width: 8),
                  Text("(${product!.reviewsCount} reviews)", style: const TextStyle(color: Colors.grey)),
                  const Spacer(),
                  // followers / store small text placeholder
                  Column(crossAxisAlignment: CrossAxisAlignment.end, children: [
                    Text(product!.brand.isNotEmpty ? product!.brand : "Store", style: TextStyle(color: primaryColor, fontWeight: FontWeight.w600)),
                    const SizedBox(height: 2),
                    const Text("1.5K Follower", style: TextStyle(color: Colors.grey, fontSize: 12)),
                  ]),
                ]),
                const SizedBox(height: 12),

                // description small
                Text(
                  product!.description.length > 120 ? "${product!.description.substring(0, 120)}..." : product!.description,
                  style: const TextStyle(color: Colors.black87),
                ),

                const SizedBox(height: 12),

                // price row
                Row(crossAxisAlignment: CrossAxisAlignment.end, children: [
                  Text("₹${displayPrice.toStringAsFixed(0)}", style: TextStyle(color: primaryColor, fontSize: 20, fontWeight: FontWeight.bold)),
                  const SizedBox(width: 8),
                  if (oldPrice != null)
                    Text("₹${oldPrice.toStringAsFixed(0)}", style: const TextStyle(color: Colors.grey, decoration: TextDecoration.lineThrough)),
                ]),
                const SizedBox(height: 8),

                // View product details expand link
                GestureDetector(
                  onTap: () {
                    // scroll to specs / info — simple behaviour: show a bottom sheet or expand — keep minimal so functionality intact
                    showModalBottomSheet(
                      context: context,
                      isScrollControlled: true,
                      builder: (_) => _buildDetailsSheet(),
                    );
                  },
                  child: Row(children: [
                    Icon(Icons.info_outline, color: primaryColor),
                    const SizedBox(width: 8),
                    Text("View product details", style: TextStyle(color: primaryColor, fontWeight: FontWeight.w600)),
                    const Spacer(),
                    const Icon(Icons.keyboard_arrow_down_outlined, color: Colors.grey),
                  ]),
                ),
              ]),
            ),

            const SizedBox(height: 16),

            // --- Second part: Store check + Unit price + quantity + color + size selectors ---
            Padding(
              padding: const EdgeInsets.symmetric(horizontal: 16.0),
              child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                Row(children: [
                  Text("Check Store", style: TextStyle(color: primaryColor, fontWeight: FontWeight.w600)),
                  const Spacer(),
                  Text("1.5K Follower", style: const TextStyle(color: Colors.grey)),
                ]),
                const SizedBox(height: 12),

                // Unit Price + quantity selector
                Container(
                  padding: const EdgeInsets.all(12),
                  decoration: BoxDecoration(color: Colors.white, borderRadius: BorderRadius.circular(8), border: Border.all(color: Colors.grey.shade200)),
                  child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                    const Text("Unit Price", style: TextStyle(fontWeight: FontWeight.w600)),
                    const SizedBox(height: 8),
                    Row(children: [
                      Text("₹${displayPrice.toStringAsFixed(0)}", style: const TextStyle(fontWeight: FontWeight.bold, fontSize: 16)),
                      const SizedBox(width: 8),
                      if (oldPrice != null) Text("₹${oldPrice.toStringAsFixed(0)}", style: const TextStyle(decoration: TextDecoration.lineThrough, color: Colors.grey)),
                      const Spacer(),
                      Container(
                        padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 4),
                        decoration: BoxDecoration(borderRadius: BorderRadius.circular(6), border: Border.all(color: Colors.grey.shade300)),
                        child: Row(children: [
                          GestureDetector(
                            onTap: () {
                              if (quantity > 1) setState(() => quantity--);
                            },
                            child: const Icon(Icons.remove, size: 18),
                          ),
                          const SizedBox(width: 8),
                          Text(quantity.toString(), style: const TextStyle(fontWeight: FontWeight.w600)),
                          const SizedBox(width: 8),
                          GestureDetector(
                            onTap: () {
                              if (quantity < product!.stock) setState(() => quantity++);
                            },
                            child: Container(
                              padding: const EdgeInsets.all(4),
                              decoration: BoxDecoration(color: primaryColor, borderRadius: BorderRadius.circular(6)),
                              child: const Icon(Icons.add, size: 18, color: Colors.white),
                            ),
                          ),
                        ]),
                      ),
                    ]),
                  ]),
                ),

                const SizedBox(height: 12),

                // Select Color
                const SizedBox(height: 6),
                const Text("Select Color", style: TextStyle(fontWeight: FontWeight.w600)),
                const SizedBox(height: 8),
                Row(children: availableColors.map((c) {
                  final selected = selectedColor == c.value.toRadixString(16);
                  return GestureDetector(
                    onTap: () => setState(() => selectedColor = c.value.toRadixString(16)),
                    child: Container(
                      margin: const EdgeInsets.only(right: 10),
                      padding: const EdgeInsets.all(6),
                      decoration: BoxDecoration(
                        shape: BoxShape.circle,
                        border: Border.all(color: selected ? primaryColor : Colors.transparent, width: 2),
                      ),
                      child: CircleAvatar(backgroundColor: c, radius: 14, child: selected ? const Icon(Icons.check, size: 16, color: Colors.white) : null),
                    ),
                  );
                }).toList()),

                const SizedBox(height: 12),

                // Select Size
                const Text("Select Size", style: TextStyle(fontWeight: FontWeight.w600)),
                const SizedBox(height: 8),
                Wrap(
                  spacing: 8,
                  children: availableSizes.map((s) {
                    final sel = selectedSize == s;
                    return ChoiceChip(
                      label: Text(s),
                      selected: sel,
                      onSelected: (_) => setState(() => selectedSize = s),
                      selectedColor: Colors.green.shade50,
                      backgroundColor: Colors.white,
                      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(8), side: BorderSide(color: sel ? primaryColor : Colors.grey.shade300)),
                      labelStyle: TextStyle(color: sel ? primaryColor : Colors.black87),
                    );
                  }).toList(),
                ),
              ]),
            ),

            const SizedBox(height: 16),

            // --- View product details section (icons row)
            Padding(
              padding: const EdgeInsets.symmetric(horizontal: 16.0),
              child: Container(
                padding: const EdgeInsets.all(12),
                decoration: BoxDecoration(borderRadius: BorderRadius.circular(8), border: Border.all(color: Colors.grey.shade200)),
                child: Row(mainAxisAlignment: MainAxisAlignment.spaceAround, children: [
                  _iconInfo(Icons.cached, "72 hours", "Replacement"),
                  _iconInfo(Icons.local_shipping, "Fast", "Delivery"),
                  _iconInfo(Icons.support_agent, "24/7", "Support"),
                ]),
              ),
            ),

            const SizedBox(height: 16),

            // --- Expandable Info Sections
            Padding(
              padding: const EdgeInsets.symmetric(horizontal: 16.0),
              child: Column(children: [
                ListTile(
                  tileColor: Colors.grey.shade50,
                  shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(8)),
                  title: const Text("Size Guide"),
                  trailing: const Icon(Icons.keyboard_arrow_right_rounded),
                  onTap: () => showModalBottomSheet(context: context, builder: (_) => _sizeGuideSheet(), isScrollControlled: true),
                ),
                const SizedBox(height: 8),
                ListTile(
                  tileColor: Colors.grey.shade50,
                  shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(8)),
                  title: const Text("Key Information's"),
                  trailing: const Icon(Icons.keyboard_arrow_right_rounded),
                  onTap: () => showModalBottomSheet(context: context, builder: (_) => _keyInfoSheet(), isScrollControlled: true),
                ),
                const SizedBox(height: 8),
                ExpansionTile(
                  tilePadding: const EdgeInsets.symmetric(horizontal: 12),
                  title: const Text("Info"),
                  children: [
                    Column(children: [
                      specRow("Shelf Life", "24 Month"),
                      specRow("Return Policy", "No Refund"),
                      specRow("Packing Type", "Carton"),
                      specRow("Unit", "1 pack x 20"),
                      specRow("Made By", "Company"),
                    ]),
                  ],
                ),
              ]),
            ),

            const SizedBox(height: 20),

            // --- Reviews Section (kept same functionality) ---
            Padding(
              padding: const EdgeInsets.symmetric(horizontal: 16.0),
              child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                const Text("Customer Reviews", style: TextStyle(fontSize: 18, fontWeight: FontWeight.bold)),
                const SizedBox(height: 12),
                FutureBuilder(
                  future: api.getReviews(product!.id),
                  builder: (context, snapshot) {
                    if (!snapshot.hasData) return const Center(child: CircularProgressIndicator());
                    final res = snapshot.data!;
                    final reviews = res.data["reviews"] ?? [];
                    if (reviews.isEmpty) return const Text("No reviews yet. Be the first to review!");
                    return Column(children: reviews.map<Widget>((r) {
                      final user = r["user"]["name"] ?? "User";
                      final comment = r["comment"] ?? "";
                      final rating = r["rating"] ?? 0;
                      final date = r["updatedAt"] ?? r["createdAt"];
                      final edited = r["createdAt"] != r["updatedAt"];
                      return Card(
                        margin: const EdgeInsets.symmetric(vertical: 8),
                        child: ListTile(
                          leading: const CircleAvatar(child: Icon(Icons.person)),
                          title: Row(mainAxisAlignment: MainAxisAlignment.spaceBetween, children: [
                            Text(user, style: const TextStyle(fontWeight: FontWeight.bold)),
                            Row(children: List.generate(5, (i) => Icon(i < rating ? Icons.star : Icons.star_border, size: 16, color: Colors.amber))),
                          ]),
                          subtitle: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                            const SizedBox(height: 4),
                            Text(comment),
                            const SizedBox(height: 4),
                            Text("${DateTime.parse(date).toLocal().toString().split(' ')[0]}${edited ? ' · Edited' : ''}", style: const TextStyle(fontSize: 12, color: Colors.grey)),
                            const SizedBox(height: 6),
                            Row(children: [
                              TextButton(onPressed: () => _showReviewDialog(r["_id"], rating, comment), child: const Text("Edit")),
                              TextButton(onPressed: () => _deleteReview(r["_id"]), child: const Text("Delete", style: TextStyle(color: Colors.red))),
                            ]),
                          ]),
                        ),
                      );
                    }).toList());
                  },
                ),
                const SizedBox(height: 12),
                ElevatedButton.icon(
                  icon: const Icon(Icons.rate_review_outlined),
                  onPressed: () => _showReviewDialog(null, 5, ""),
                  label: const Text("Write a Review"),
                  style: ElevatedButton.styleFrom(backgroundColor: accentColor),
                ),
              ]),
            ),

            const SizedBox(height: 80), // spacing for bottom bar
          ]),
        ),
      ),

      // bottom sticky buttons (kept same functionality)
      bottomNavigationBar: Container(
        color: Colors.white,
        padding: const EdgeInsets.all(12),
        child: Row(children: [
          Expanded(
            child: OutlinedButton(
              onPressed: () {
                if (inCart) {
                  Navigator.pushNamed(context, '/cart');
                } else {
                  cartProv.addToCart(product!.id);
                }
                setState(() {});
              },
              style: OutlinedButton.styleFrom(minimumSize: const Size(double.infinity, 48)),
              child: Text(inCart ? 'Go to Cart' : 'Add to Cart', style: TextStyle(color: primaryColor)),
            ),
          ),
          const SizedBox(width: 10),
          Expanded(
            child: ElevatedButton(
              onPressed: () {
                Navigator.pushNamed(context, '/buyNow', arguments: {"product": product, "quantity": quantity});
              },
              style: ElevatedButton.styleFrom(backgroundColor: accentColor, minimumSize: const Size(double.infinity, 48)),
              child: const Text("Buy Now", style: TextStyle(color: Colors.white)),
            ),
          ),
        ]),
      ),
    );
  }

  // --- Bottom sheets for details ---
  Widget _buildDetailsSheet() {
    return SafeArea(
      child: DraggableScrollableSheet(
        expand: false,
        initialChildSize: 0.6,
        minChildSize: 0.3,
        maxChildSize: 0.95,
        builder: (_, controller) => Container(
          padding: const EdgeInsets.all(16),
          child: ListView(controller: controller, children: [
            Text(product!.name, style: const TextStyle(fontSize: 18, fontWeight: FontWeight.bold)),
            const SizedBox(height: 10),
            Text(product!.description),
            const SizedBox(height: 12),
            const Text("Specifications", style: TextStyle(fontWeight: FontWeight.w700)),
            const SizedBox(height: 8),
            specRow("Brand", product!.brand.isNotEmpty ? product!.brand : "Generic"),
            specRow("Stock", product!.stock.toString()),
            specRow("Category", product!.category.isNotEmpty ? product!.category : "N/A"),
            specRow("Average Rating", "${product!.ratings}/5"),
            const SizedBox(height: 12),
          ]),
        ),
      ),
    );
  }

  Widget _sizeGuideSheet() {
    return SafeArea(
      child: Container(
        padding: const EdgeInsets.all(16),
        child: Column(mainAxisSize: MainAxisSize.min, children: [
          const Text("Size Guide", style: TextStyle(fontSize: 18, fontWeight: FontWeight.bold)),
          const SizedBox(height: 12),
          const Text("S - Small\nM - Medium\nL - Large\nXL - Extra Large\n2XL, 3XL ...", style: TextStyle(height: 1.6)),
          const SizedBox(height: 18),
          ElevatedButton(onPressed: () => Navigator.pop(context), child: const Text("Close")),
          const SizedBox(height: 12),
        ]),
      ),
    );
  }

  Widget _keyInfoSheet() {
    return SafeArea(
      child: Container(
        padding: const EdgeInsets.all(16),
        child: Column(mainAxisSize: MainAxisSize.min, children: [
          const Text("Key Information", style: TextStyle(fontSize: 18, fontWeight: FontWeight.bold)),
          const SizedBox(height: 12),
          specRow("Shelf Life", "24 Month"),
          specRow("Return Policy", "No Refund"),
          specRow("Packing Type", "Carton"),
          specRow("Unit", "1 pack x 20"),
          specRow("Made By", "Company"),
          const SizedBox(height: 12),
          ElevatedButton(onPressed: () => Navigator.pop(context), child: const Text("Close")),
        ]),
      ),
    );
  }
}
