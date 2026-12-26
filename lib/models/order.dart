import 'food.dart';

class OrderItem {
  final Food food;
  int quantity;
  String spiceLevel;
  String portion;
  String note;
  int extraPrice;

  OrderItem({
    required this.food,
    this.quantity = 1,
    this.spiceLevel = 'Sedang',
    this.portion = 'Porsi Normal',
    this.note = '',
    this.extraPrice = 0,
  });

  int get unitPrice => food.price + extraPrice;

  int get subtotal => unitPrice * quantity;

  String get variantSummary {
    final parts = <String>[];

    if (spiceLevel.isNotEmpty) {
      parts.add('Pedas: $spiceLevel');
    }

    if (portion.isNotEmpty) {
      parts.add(portion);
    }

    if (note.trim().isNotEmpty) {
      parts.add(note.trim());
    }

    return parts.join(' • ');
  }

  factory OrderItem.fromMap(Map<String, dynamic> map) {
    final rawFood = map['food'];

    final Food food;

    if (rawFood is Map) {
      food = Food.fromMap(Map<String, dynamic>.from(rawFood));
    } else {
      food = Food(
        id: (map['food_id'] ?? '').toString(),
        name: (map['food_name'] ?? 'Menu').toString(),
        price: _toInt(map['unit_price'] ?? map['price']),
        category: (map['category'] ?? 'Makanan').toString(),
      );
    }

    return OrderItem(
      food: food,
      quantity: _toInt(map['quantity'], fallback: 1),
      spiceLevel:
          (map['spice_level'] ?? map['spiceLevel'] ?? 'Sedang').toString(),
      portion: (map['portion'] ?? 'Porsi Normal').toString(),
      note: (map['note'] ?? '').toString(),
      extraPrice: _toInt(map['extra_price'] ?? map['extraPrice']),
    );
  }

  Map<String, dynamic> toMap() {
    return {
      'food_id': food.id,
      'food_name': food.name,
      'unit_price': food.price,
      'quantity': quantity,
      'spice_level': spiceLevel,
      'portion': portion,
      'note': note,
      'extra_price': extraPrice,
      'subtotal': subtotal,
    };
  }

  static int _toInt(dynamic value, {int fallback = 0}) {
    if (value is num) return value.toInt();
    return int.tryParse(value?.toString() ?? '') ?? fallback;
  }
}

class OrderModel {
  final String id;
  String buyerName;
  final String stallId;
  String stallName;
  String stallLocation;
  List<OrderItem> items;
  String paymentMethod;
  String pickupCode;
  DateTime createdAt;
  int total;
  String note;
  bool pickupNow;
  String status;
  double? rating;
  String review;

  OrderModel({
    required this.id,
    this.buyerName = '',
    this.stallId = '',
    this.stallName = '',
    this.stallLocation = '',
    required this.items,
    this.paymentMethod = 'Tunai di Kantin',
    this.pickupCode = '',
    DateTime? createdAt,
    required this.total,
    this.note = '',
    this.pickupNow = true,
    this.status = 'Menunggu Konfirmasi',
    this.rating,
    this.review = '',
  }) : createdAt = createdAt ?? DateTime.now();

  factory OrderModel.fromMap(Map<String, dynamic> map) {
    final rawItems = map['items'] as List? ?? [];

    return OrderModel(
      id: (map['id'] ?? '').toString(),
      buyerName: (map['buyer_name'] ?? map['buyerName'] ?? '').toString(),
      stallId: (map['stall_id'] ?? map['stallId'] ?? '').toString(),
      stallName: (map['stall_name'] ?? map['stallName'] ?? '').toString(),
      stallLocation:
          (map['stall_location'] ?? map['stallLocation'] ?? '').toString(),
      items: rawItems
          .whereType<Map>()
          .map(
            (item) => OrderItem.fromMap(
              Map<String, dynamic>.from(item),
            ),
          )
          .toList(),
      paymentMethod:
          (map['payment_method'] ?? map['paymentMethod'] ?? 'Tunai di Kantin')
              .toString(),
      pickupCode: (map['pickup_code'] ?? map['pickupCode'] ?? '').toString(),
      createdAt: DateTime.tryParse(
            (map['created_at'] ?? map['createdAt'] ?? '').toString(),
          ) ??
          DateTime.now(),
      total: _toInt(map['total']),
      note: (map['note'] ?? '').toString(),
      pickupNow: _toBool(map['pickup_now'] ?? map['pickupNow']),
      status: (map['status'] ?? 'Menunggu Konfirmasi').toString(),
      rating: (map['rating'] as num?)?.toDouble(),
      review: (map['review'] ?? '').toString(),
    );
  }

  Map<String, dynamic> toMap() {
    return {
      'id': id,
      'buyer_name': buyerName,
      'stall_id': stallId,
      'stall_name': stallName,
      'stall_location': stallLocation,
      'items': items.map((item) => item.toMap()).toList(),
      'payment_method': paymentMethod,
      'pickup_code': pickupCode,
      'created_at': createdAt.toIso8601String(),
      'total': total,
      'note': note,
      'pickup_now': pickupNow,
      'status': status,
      'rating': rating,
      'review': review,
    };
  }

  static int _toInt(dynamic value) {
    if (value is num) return value.toInt();
    return int.tryParse(value?.toString() ?? '') ?? 0;
  }

  static bool _toBool(dynamic value) {
    if (value is bool) return value;
    if (value is num) return value != 0;
    if (value is String) return value.toLowerCase() == 'true';
    return true;
  }
}