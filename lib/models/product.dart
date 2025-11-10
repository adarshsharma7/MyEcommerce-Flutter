class Product {
  final String id;
  final String name;
  final String description;
  final double price;
  final double? discountPrice; // added
  final List<String> images;
  final int stock;
  final String category;
  final String brand; // added
  final double ratings;
  final int reviewsCount;

  Product({
    required this.id,
    required this.name,
    required this.description,
    required this.price,
    this.discountPrice,
    required this.images,
    required this.stock,
    required this.category,
    required this.brand,
    required this.ratings,
    required this.reviewsCount,
  });

  factory Product.fromJson(Map<String, dynamic> json) {
    return Product(
      id: json['_id'] ?? json['id'] ?? '',
      name: json['name'] ?? '',
      description: json['description'] ?? '',
      price: double.tryParse(json['price'].toString()) ?? 0.0,
      discountPrice: json['discountPrice'] != null
          ? double.tryParse(json['discountPrice'].toString())
          : null,
      images: List<String>.from(json['images'] ?? []),
      stock: json['stock'] ?? 0,
      category: json['category'] is Map
          ? (json['category']['name'] ?? '')
          : (json['category']?.toString() ?? ''),
      brand: json['brand'] ?? '',
      ratings: double.tryParse(json['ratings'].toString()) ?? 0.0,
      reviewsCount: json['reviewsCount'] ?? 0,
    );
  }
}
