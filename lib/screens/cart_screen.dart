import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import '../providers/cart_provider.dart';
import '../providers/wishlist_provider.dart';

class CartScreen extends StatelessWidget {
  const CartScreen({super.key});

  @override
  Widget build(BuildContext context) {
    final cartProv = Provider.of<CartProvider>(context);
    final wishProv = Provider.of<WishlistProvider>(context);

    return Scaffold(
      appBar: AppBar(title: const Text('My Cart'), centerTitle: true),
      body: cartProv.loading
          ? const Center(child: CircularProgressIndicator())
          : cartProv.items.isEmpty
          ? const Center(child: Text('Your cart is empty 🛍️'))
          : SafeArea(
              child: Padding(
                padding: const EdgeInsets.all(12),
                child: Column(
                  children: [
                    Expanded(
                      child: ListView.separated(
                        itemCount: cartProv.items.length,
                        separatorBuilder: (_, __) => const SizedBox(height: 12),
                        itemBuilder: (_, i) {
                          final item = cartProv.items[i];
                          final product = item['product'];
                          final quantity = item['quantity'] ?? 1;

                          if (product == null) {
                            return const ListTile(
                              title: Text('Product not found'),
                            );
                          }

                          final pid = (product['_id'] ?? product['id'])
                              .toString();
                          final inWishlist = wishProv.contains(pid);
                          final imageUrl =
                              (product['images'] != null &&
                                  product['images'].isNotEmpty)
                              ? product['images'][0]
                              : 'https://via.placeholder.com/200';

                          final price = (product['price'] ?? 0).toDouble();
                          final totalItemPrice = price * quantity;

                          return Container(
                            margin: const EdgeInsets.symmetric(vertical: 6),
                            padding: const EdgeInsets.all(10),
                            decoration: BoxDecoration(
                              border: Border.all(
                                color: Colors.grey.shade300,
                                width: 1,
                              ),
                              borderRadius: BorderRadius.circular(10),
                            ),
                            child: Row(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                // --- Image ---
                                ClipRRect(
                                  borderRadius: BorderRadius.circular(8),
                                  child: Image.network(
                                    imageUrl,
                                    width: 70,
                                    height: 70,
                                    fit: BoxFit.cover,
                                    errorBuilder: (_, __, ___) => const Icon(
                                      Icons.image_not_supported,
                                      size: 50,
                                    ),
                                  ),
                                ),
                                const SizedBox(width: 10),

                                // --- Product Info ---
                                Expanded(
                                  child: Column(
                                    crossAxisAlignment:
                                        CrossAxisAlignment.start,
                                    children: [
                                      Text(
                                        product['name'] ?? '',
                                        style: const TextStyle(
                                          fontWeight: FontWeight.w500,
                                          fontSize: 15,
                                        ),
                                      ),
                                      const SizedBox(height: 5),
                                      Text(
                                        '₹${price.toStringAsFixed(0)} x $quantity = ₹${totalItemPrice.toStringAsFixed(0)}',
                                        style: const TextStyle(fontSize: 13),
                                      ),
                                      const SizedBox(height: 6),

                                      // Quantity control row
                                      Row(
                                        children: [
                                          IconButton(
                                            iconSize: 20,
                                            padding: EdgeInsets.zero,
                                            constraints: const BoxConstraints(),
                                            onPressed: () {
                                              if (quantity > 1) {
                                                cartProv.updateQuantity(
                                                  pid,
                                                  quantity - 1,
                                                );
                                              }
                                            },
                                            icon: const Icon(
                                              Icons.remove_circle_outline,
                                            ),
                                          ),
                                          Text(
                                            '$quantity',
                                            style: const TextStyle(
                                              fontSize: 15,
                                            ),
                                          ),
                                          IconButton(
                                            iconSize: 20,
                                            padding: EdgeInsets.zero,
                                            constraints: const BoxConstraints(),
                                            onPressed: () {
                                              cartProv.updateQuantity(
                                                pid,
                                                quantity + 1,
                                              );
                                            },
                                            icon: const Icon(
                                              Icons.add_circle_outline,
                                            ),
                                          ),
                                        ],
                                      ),
                                    ],
                                  ),
                                ),

                                // --- Trailing Actions ---
                                Column(
                                  mainAxisSize: MainAxisSize.min,
                                  children: [
                                    IconButton(
                                      iconSize: 20,
                                      padding: EdgeInsets.zero,
                                      constraints: const BoxConstraints(),
                                      icon: const Icon(
                                        Icons.delete,
                                        color: Colors.red,
                                      ),
                                      onPressed: () =>
                                          cartProv.removeFromCart(pid),
                                    ),
                                    const SizedBox(height: 2),
                                    GestureDetector(
                                      onTap: () {
                                        if (inWishlist) {
                                          wishProv.remove(pid);
                                        } else {
                                          wishProv.add(pid);
                                        }
                                        cartProv.removeFromCart(pid);
                                      },
                                      child: Text(
                                        inWishlist
                                            ? 'Remove'
                                            : 'Move to Wishlist',
                                        style: const TextStyle(
                                          fontSize: 11,
                                          color: Colors.blue,
                                        ),
                                      ),
                                    ),
                                  ],
                                ),
                              ],
                            ),
                          );
                        },
                      ),
                    ),
                    const SizedBox(height: 10),
                    Row(
                      mainAxisAlignment: MainAxisAlignment.spaceBetween,
                      children: [
                        const Text(
                          'Total',
                          style: TextStyle(
                            fontSize: 18,
                            fontWeight: FontWeight.bold,
                          ),
                        ),
                        Text(
                          '₹${cartProv.totalPrice.toStringAsFixed(0)}',
                          style: const TextStyle(
                            fontSize: 18,
                            fontWeight: FontWeight.bold,
                          ),
                        ),
                      ],
                    ),
                    const SizedBox(height: 12),
                    ElevatedButton(
                      onPressed: () {
                        Navigator.pushNamed(
                          context,
                          '/checkout',
                          arguments: {
                            "items": cartProv.items,
                            "totalPrice": cartProv.totalPrice,
                          },
                        );
                      },
                      style: ElevatedButton.styleFrom(
                        minimumSize: const Size(double.infinity, 48),
                      ),
                      child: const Text('Proceed to Checkout'),
                    ),
                  ],
                ),
              ),
            ),
    );
  }
}
