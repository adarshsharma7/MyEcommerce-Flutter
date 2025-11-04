class Product {
  final String id;
  final String name;
  final String description;
  final double price;
  final List<String> images;
  final int stock;
  final String category;
  final double ratings;
  final int reviewsCount;

  Product({
    required this.id,
    required this.name,
    required this.description,
    required this.price,
    required this.images,
    required this.stock,
    required this.category,
    required this.ratings,
    required this.reviewsCount,
  });

  factory Product.fromJson(Map<String, dynamic> json) {
    return Product(
      id: json['_id'] ?? json['id'] ?? '',
      name: json['name'] ?? '',
      description: json['description'] ?? '',
      price: (json['price'] is int
          ? (json['price'] as int).toDouble()
          : (json['price']?.toDouble() ?? 0.0)),
      images: List<String>.from(json['images'] ?? []),
      stock: json['stock'] ?? 0,
      category: json['category'] is Map
          ? (json['category']['name'] ?? '')
          : (json['category']?.toString() ?? ''),
      ratings: (json['ratings'] is int)
          ? (json['ratings'] as int).toDouble()
          : (json['ratings']?.toDouble() ?? 0.0),
      reviewsCount: json['reviewsCount'] ?? 0,
    );
  }
}
