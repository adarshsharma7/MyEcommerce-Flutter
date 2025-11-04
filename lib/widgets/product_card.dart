import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import '../models/product.dart';
import '../providers/cart_provider.dart';
import '../providers/wishlist_provider.dart';

class ProductCard extends StatelessWidget {
  final Product product;
  final VoidCallback? onTap;
  const ProductCard({super.key, required this.product, this.onTap});

  @override
  Widget build(BuildContext context) {
    final cartProv = Provider.of<CartProvider>(context);
    final wishProv = Provider.of<WishlistProvider>(context);

    final inCart = cartProv.items.any(
      (i) => (i['product']['_id'] ?? i['product']['id']) == product.id,
    );
    final inWishlist = wishProv.contains(product.id);

    return GestureDetector(
      onTap: onTap,
      child: Card(
        elevation: 3,
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            // 🖼 Product Image + Icons
            Stack(
              children: [
                ClipRRect(
                  borderRadius:
                      const BorderRadius.vertical(top: Radius.circular(12)),
                  child: Image.network(
                    product.images.isNotEmpty ? product.images[0] : '',
                    height: 160,
                    width: double.infinity,
                    fit: BoxFit.cover,
                    errorBuilder: (_, __, ___) => const Icon(Icons.image),
                  ),
                ),
                // ❤️ Wishlist icon
                Positioned(
                  right: 8,
                  top: 8,
                  child: InkWell(
                    onTap: () {
                      if (inWishlist) {
                        wishProv.remove(product.id);
                      } else {
                        wishProv.add(product.id);
                      }
                    },
                    child: CircleAvatar(
                      backgroundColor: Colors.white,
                      child: Icon(
                        inWishlist ? Icons.favorite : Icons.favorite_border,
                        color: Colors.pinkAccent,
                      ),
                    ),
                  ),
                ),
                // 🛒 Cart icon
                Positioned(
                  left: 8,
                  top: 8,
                  child: InkWell(
                    onTap: () {
                      if (inCart) {
                        Navigator.pushNamed(context, '/cart');
                      } else {
                        cartProv.addToCart(product.id);
                      }
                    },
                    child: CircleAvatar(
                      backgroundColor: Colors.white,
                      child: Icon(
                        inCart ? Icons.shopping_cart : Icons.add_shopping_cart,
                        color: Colors.deepPurple,
                      ),
                    ),
                  ),
                ),
              ],
            ),

            // 📝 Product Details
            Padding(
              padding: const EdgeInsets.all(8),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    product.name,
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: const TextStyle(fontWeight: FontWeight.bold),
                  ),
                  const SizedBox(height: 4),
                  Text(
                    "₹${product.price}",
                    style: const TextStyle(
                      color: Colors.deepPurple,
                      fontWeight: FontWeight.w600,
                    ),
                  ),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }
}
