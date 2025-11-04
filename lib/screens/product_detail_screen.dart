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
      } else {
        product = null;
      }
    } catch (e) {
      print("Product fetch error: $e");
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
            TextButton(
              onPressed: () => Navigator.pop(context),
              child: const Text("Cancel"),
            ),
            ElevatedButton(
              onPressed: () async {
                if (reviewId == null) {
                  await api.addReview(
                    product!.id,
                    rating.value,
                    commentController.text,
                  );
    
                } else {
                  await api.updateReview(
                    reviewId,
                    rating.value,
                    commentController.text,
                  );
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

    final inCart = cartProv.items.any(
      (i) => (i['product']['_id'] ?? i['product']['id']) == product!.id,
    );
    final inWishlist = wishProv.contains(product!.id);

    return Scaffold(
      appBar: AppBar(
        title: Text(product!.name, overflow: TextOverflow.ellipsis),
        actions: [
          IconButton(
            icon: Icon(
              inWishlist ? Icons.favorite : Icons.favorite_border,
              color: Colors.pinkAccent,
            ),
            onPressed: () {
              if (inWishlist) {
                wishProv.remove(product!.id);
              } else {
                wishProv.add(product!.id);
              }
            },
          ),
          IconButton(
            icon: const Icon(Icons.shopping_cart_outlined),
            onPressed: () => Navigator.pushNamed(context, '/cart'),
          ),
        ],
      ),
      body: RefreshIndicator(
        onRefresh: fetch,
        child: SingleChildScrollView(
          physics: const BouncingScrollPhysics(),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              // --- Product Image ---
              AspectRatio(
                aspectRatio: 1,
                child: Image.network(
                  product!.images.isNotEmpty
                      ? product!.images[0]
                      : 'https://via.placeholder.com/600',
                  fit: BoxFit.cover,
                  width: double.infinity,
                  errorBuilder: (_, __, ___) =>
                      const Icon(Icons.image_not_supported, size: 80),
                ),
              ),
              const SizedBox(height: 12),

              // --- Name + Price ---
              Padding(
                padding: const EdgeInsets.symmetric(horizontal: 16),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      product!.name,
                      style: const TextStyle(
                        fontSize: 22,
                        fontWeight: FontWeight.w600,
                      ),
                    ),
                    const SizedBox(height: 8),
                    Text(
                      "₹${product!.price.toStringAsFixed(0)}",
                      style: const TextStyle(
                        fontSize: 20,
                        fontWeight: FontWeight.bold,
                        color: Colors.green,
                      ),
                    ),
                    const SizedBox(height: 4),
                    Text(
                      "Inclusive of all taxes",
                      style: TextStyle(
                        color: Colors.grey.shade600,
                        fontSize: 13,
                      ),
                    ),
                  ],
                ),
              ),
              const SizedBox(height: 20),

              // --- Product Description ---
              Padding(
                padding: const EdgeInsets.symmetric(horizontal: 16),
                child: Text(
                  product!.description.isNotEmpty
                      ? product!.description
                      : "No description available.",
                  style: const TextStyle(fontSize: 15, height: 1.4),
                ),
              ),
              const SizedBox(height: 20),

              // --- Specifications Section ---
              Padding(
                padding: const EdgeInsets.symmetric(horizontal: 16),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    const Text(
                      "Key Specifications",
                      style: TextStyle(
                        fontSize: 18,
                        fontWeight: FontWeight.bold,
                      ),
                    ),
                    const SizedBox(height: 8),
                    Container(
                      decoration: BoxDecoration(
                        border: Border.all(color: Colors.grey.shade300),
                        borderRadius: BorderRadius.circular(8),
                      ),
                      child: Column(
                        children: [
                          specRow("Brand", "Generic"),
                          specRow("Stock", product!.stock.toString()),
                          specRow(
                            "Category",
                            product!.category.isNotEmpty
                                ? product!.category
                                : "N/A",
                          ),
                          specRow("Rating", "${product!.ratings}/5"),
                        ],
                      ),
                    ),
                  ],
                ),
              ),
              const SizedBox(height: 20),

              // --- Reviews Section ---
              Padding(
                padding: const EdgeInsets.symmetric(horizontal: 16),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    const Text(
                      "Customer Reviews",
                      style: TextStyle(
                        fontSize: 18,
                        fontWeight: FontWeight.bold,
                      ),
                    ),
                    const SizedBox(height: 10),

                    FutureBuilder(
                      future: api.getReviews(product!.id),
                      builder: (context, snapshot) {
                        if (!snapshot.hasData) {
                          return const Center(
                            child: CircularProgressIndicator(),
                          );
                        }
                        final res = snapshot.data!;
                        final reviews = res.data["reviews"] ?? [];
                        if (reviews.isEmpty) {
                          return const Text(
                            "No reviews yet. Be the first to review!",
                          );
                        }

                        return Column(
                          children: reviews.map<Widget>((r) {
                            final user = r["user"]["name"] ?? "User";
                            final comment = r["comment"] ?? "";
                            final rating = r["rating"] ?? 0;
                            final date = r["updatedAt"] ?? r["createdAt"];
                            final edited = r["createdAt"] != r["updatedAt"];

                            return Card(
                              margin: const EdgeInsets.symmetric(vertical: 8),
                              child: ListTile(
                                leading: const CircleAvatar(
                                  child: Icon(Icons.person),
                                ),
                                title: Row(
                                  mainAxisAlignment:
                                      MainAxisAlignment.spaceBetween,
                                  children: [
                                    Text(
                                      user,
                                      style: const TextStyle(
                                        fontWeight: FontWeight.bold,
                                      ),
                                    ),
                                    Row(
                                      children: List.generate(
                                        5,
                                        (i) => Icon(
                                          i < rating
                                              ? Icons.star
                                              : Icons.star_border,
                                          size: 16,
                                          color: Colors.amber,
                                        ),
                                      ),
                                    ),
                                  ],
                                ),
                                subtitle: Column(
                                  crossAxisAlignment: CrossAxisAlignment.start,
                                  children: [
                                    const SizedBox(height: 4),
                                    Text(comment),
                                    const SizedBox(height: 4),
                                    Text(
                                      "${DateTime.parse(date).toLocal().toString().split(' ')[0]}${edited ? ' · Edited' : ''}",
                                      style: const TextStyle(
                                        fontSize: 12,
                                        color: Colors.grey,
                                      ),
                                    ),
                                    const SizedBox(height: 6),
                                    Row(
                                      children: [
                                        TextButton(
                                          onPressed: () => _showReviewDialog(
                                            r["_id"],
                                            rating,
                                            comment,
                                          ),
                                          child: const Text("Edit"),
                                        ),
                                        TextButton(
                                          onPressed: () =>
                                              _deleteReview(r["_id"]),
                                          child: const Text(
                                            "Delete",
                                            style: TextStyle(color: Colors.red),
                                          ),
                                        ),
                                      ],
                                    ),
                                  ],
                                ),
                              ),
                            );
                          }).toList(),
                        );
                      },
                    ),

                    const SizedBox(height: 16),
                    ElevatedButton.icon(
                      icon: const Icon(Icons.rate_review_outlined),
                      onPressed: () => _showReviewDialog(null, 5, ""),
                      label: const Text("Write a Review"),
                      style: ElevatedButton.styleFrom(
                        backgroundColor: Colors.orange.shade700,
                      ),
                    ),
                  ],
                ),
              ),
            ],
          ),
        ),
      ),

      // --- Bottom Sticky Bar (Buy / Cart) ---
      bottomNavigationBar: Container(
        color: Colors.white,
        padding: const EdgeInsets.all(12),
        child: Row(
          children: [
            Expanded(
              child: OutlinedButton(
                onPressed: () {
                  if (inCart) {
                    Navigator.pushNamed(context, '/cart');
                  } else {
                    cartProv.addToCart(product!.id);
                  }
                },
                style: OutlinedButton.styleFrom(
                  minimumSize: const Size(double.infinity, 48),
                ),
                child: Text(inCart ? 'Go to Cart' : 'Add to Cart'),
              ),
            ),
            const SizedBox(width: 10),
            Expanded(
              child: ElevatedButton(
                onPressed: () {
                  Navigator.pushNamed(
                    context,
                    '/buyNow',
                    arguments: {
                      "product": product,
                      "quantity": 1, // default 1
                    },
                  );
                },
                style: ElevatedButton.styleFrom(
                  backgroundColor: Colors.orange.shade700,
                  minimumSize: const Size(double.infinity, 48),
                ),
                child: const Text(
                  "Buy Now",
                  style: TextStyle(color: Colors.white),
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }

  // --- Helper Widgets ---
  Widget specRow(String title, String value) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 10),
      decoration: BoxDecoration(
        border: Border(bottom: BorderSide(color: Colors.grey.shade300)),
      ),
      child: Row(
        mainAxisAlignment: MainAxisAlignment.spaceBetween,
        children: [
          Text(title, style: const TextStyle(fontWeight: FontWeight.w500)),
          Text(value),
        ],
      ),
    );
  }

  Widget reviewTile(String name, String comment, int rating) {
    return ListTile(
      leading: const CircleAvatar(child: Icon(Icons.person)),
      title: Text(name),
      subtitle: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: List.generate(
              5,
              (i) => Icon(
                i < rating ? Icons.star : Icons.star_border,
                size: 18,
                color: Colors.amber,
              ),
            ),
          ),
          const SizedBox(height: 4),
          Text(comment),
        ],
      ),
    );
  }
}
