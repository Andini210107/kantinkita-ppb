class Food {
  final String id;
  String name;
  String description;
  String category;
  String stallId;
  int price;
  int stock;
  double rating;
  int reviewCount;
  bool isHalal;
  bool isBestSeller;
  String imageUrl;

  Food({
    required this.id,
    required this.name,
    this.description = '',
    this.category = 'Makanan',
    this.stallId = '',
    required this.price,
    this.stock = 0,
    this.rating = 0,
    this.reviewCount = 0,
    this.isHalal = true,
    this.isBestSeller = false,
    this.imageUrl = '',
  });

  bool get isAvailable => stock > 0;

  Food copyWith({
    String? id,
    String? name,
    String? description,
    String? category,
    String? stallId,
    int? price,
    int? stock,
    double? rating,
    int? reviewCount,
    bool? isHalal,
    bool? isBestSeller,
    String? imageUrl,
  }) {
    return Food(
      id: id ?? this.id,
      name: name ?? this.name,
      description: description ?? this.description,
      category: category ?? this.category,
      stallId: stallId ?? this.stallId,
      price: price ?? this.price,
      stock: stock ?? this.stock,
      rating: rating ?? this.rating,
      reviewCount: reviewCount ?? this.reviewCount,
      isHalal: isHalal ?? this.isHalal,
      isBestSeller: isBestSeller ?? this.isBestSeller,
      imageUrl: imageUrl ?? this.imageUrl,
    );
  }

  factory Food.fromMap(Map<String, dynamic> map) {
    return Food(
      id: (map['id'] ?? '').toString(),
      name: (map['name'] ?? '').toString(),
      description: (map['description'] ?? '').toString(),
      category: (map['category'] ?? 'Makanan').toString(),
      stallId: (map['stall_id'] ?? map['stallId'] ?? '').toString(),
      price: (map['price'] as num?)?.toInt() ?? 0,
      stock: (map['stock'] as num?)?.toInt() ?? 0,
      rating: (map['rating'] as num?)?.toDouble() ?? 0,
      reviewCount: (map['review_count'] as num?)?.toInt() ?? 0,
      isHalal: map['is_halal'] ?? map['isHalal'] ?? true,
      isBestSeller: map['is_best_seller'] ?? map['isBestSeller'] ?? false,
      imageUrl: (map['image_url'] ?? map['imageUrl'] ?? '').toString(),
    );
  }

  Map<String, dynamic> toMap() {
    return {
      'id': id,
      'name': name,
      'description': description,
      'category': category,
      'stall_id': stallId,
      'price': price,
      'stock': stock,
      'rating': rating,
      'review_count': reviewCount,
      'is_halal': isHalal,
      'is_best_seller': isBestSeller,
      'image_url': imageUrl,
    };
  }
}