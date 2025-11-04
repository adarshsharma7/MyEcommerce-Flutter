import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import '../providers/wishlist_provider.dart';

class WishlistScreen extends StatelessWidget {
  const WishlistScreen({super.key});

  @override
  Widget build(BuildContext context) {
    final wl = Provider.of<WishlistProvider>(context);

    return Scaffold(
      appBar: AppBar(title: Text('Wishlist')),
      body: wl.loading
          ? Center(child: CircularProgressIndicator())
          : wl.items.isEmpty
          ? Center(child: Text('Wishlist is empty'))
          : ListView.separated(
              padding: EdgeInsets.all(12),
              itemCount: wl.items.length,
              separatorBuilder: (_, __) => SizedBox(height: 12),
              itemBuilder: (_, i) {
                final p = wl.items[i];
                final id = (p['_id'] ?? p['id']).toString();
                return ListTile(
                  leading: Image.network(
                    p['images']?.isNotEmpty == true
                        ? p['images'][0]
                        : 'https://via.placeholder.com/200',
                    width: 60,
                    fit: BoxFit.cover,
                  ),
                  title: Text(p['name'] ?? ''),
                  subtitle: Text('₹${p['price'] ?? 0}'),
                  trailing: TextButton(
                    onPressed: () => wl.remove(id),
                    child: Text('Remove'),
                  ),
                  onTap: () => Navigator.pushNamed(context, '/product/$id'),
                );
              },
            ),
    );
  }
}
