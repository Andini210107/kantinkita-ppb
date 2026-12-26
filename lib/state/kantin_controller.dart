import 'package:flutter/material.dart';

import '../models/cash_transaction.dart';
import '../models/food.dart';
import '../models/order.dart';
import '../models/stall.dart';
import '../services/stall_service.dart';
import '../services/food_service.dart';
import '../services/order_service.dart';
import '../services/review_service.dart';

class CartEntry {
  final Food food;
  int quantity;
  String spiceLevel;
  String portion;
  String note;
  int extraPrice;

  CartEntry({
    required this.food,
    this.quantity = 1,
    this.spiceLevel = 'Sedang',
    this.portion = 'Porsi Normal',
    this.note = '',
    this.extraPrice = 0,
  });

  int get unitPrice => food.price + extraPrice;
  int get subtotal => unitPrice * quantity;
}

class KantinController extends ChangeNotifier {
  static final KantinController instance = KantinController._()
    .._seedDemoData();

  KantinController._();

  String userName = 'Nadia Putri Pratama';
  String userSubtitle = 'Mahasiswa • Fakultas Ilmu Komputer';
  String userEmail = 'nadia.pratama@gmail.com';
  String userPhone = '81234567890';
  String userRole = 'buyer';

  bool notifLiveStatus = true;
  bool notifPickupReminder = true;
  bool notifPromo = false;

  String campusLocation = 'Kampus Pusat • Gedung Kuliah Umum';

  final List<String> campusLocations = const [
    'Kampus Pusat • Gedung Kuliah Umum',
    'Telkom University • Gedung Neo',
    'Kantin Teknik • Gedung C',
    'Area Fakultas • Gedung Cacuk',
  ];

  String query = '';
  String category = 'Semua';

  int availableBalance = 2450000;
  int todayRevenueBase = 485000;
  int todayQrisBase = 340000;
  int todayCashBase = 145000;
  int todayQrisCountBase = 17;
  int todayCashCountBase = 7;

  final Map<String, TimeOfDay> openingHours = {
    'Senin': const TimeOfDay(hour: 7, minute: 30),
    'Selasa': const TimeOfDay(hour: 7, minute: 30),
    'Rabu': const TimeOfDay(hour: 7, minute: 30),
    'Kamis': const TimeOfDay(hour: 7, minute: 30),
    'Jumat': const TimeOfDay(hour: 7, minute: 30),
    'Sabtu': const TimeOfDay(hour: 8, minute: 0),
  };

  final Map<String, TimeOfDay> closingHours = {
    'Senin': const TimeOfDay(hour: 17, minute: 0),
    'Selasa': const TimeOfDay(hour: 17, minute: 0),
    'Rabu': const TimeOfDay(hour: 17, minute: 0),
    'Kamis': const TimeOfDay(hour: 17, minute: 0),
    'Jumat': const TimeOfDay(hour: 16, minute: 30),
    'Sabtu': const TimeOfDay(hour: 14, minute: 0),
  };

  final List<Stall> stalls = [
    Stall(
      id: 'S01',
      name: 'Kantin Neo 1',
      location: 'Gedung Kuliah Bersama Lt. 1 • Stan #04',
      imageUrl:
          'https://images.unsplash.com/photo-1555396273-367ea4eb4db5?w=800',
      rating: 4.8,
      reviewCount: 320,
      description: 'Ayam Geprek, Nasi Campur & Es Teh',
      whatsapp: '0812-3456-7890',
      prepTime: '8-12 mnt',
      openHours: '07.00 - 17.00 WIB',
      statusTag: 'Buka',
      isOpen: true,
    ),
    Stall(
      id: 'S02',
      name: 'Kantin Neo 2',
      location: 'Area Fakultas Ekonomi Lt. 1',
      imageUrl:
          'https://images.unsplash.com/photo-1517248135467-4c7edcad34c4?w=800',
      rating: 4.7,
      reviewCount: 145,
      description: 'Masakan Rumahan, Tahu Walik & Jus Segar',
      whatsapp: '0813-9988-1122',
      prepTime: '6-10 mnt',
      openHours: '07.30 - 16.30 WIB',
      statusTag: 'Buka',
      isOpen: true,
    ),
    Stall(
      id: 'S03',
      name: 'Kantin Neo 3',
      location: 'Gedung Laboratorium • Lantai 1',
      imageUrl:
          'https://images.unsplash.com/photo-1559339352-11d035aa65de?w=800',
      rating: 4.9,
      reviewCount: 210,
      description: 'Mie Yamin, Kopi Susu & Dimsum',
      whatsapp: '0815-7744-2233',
      prepTime: '10-15 mnt',
      openHours: '07.30 - 16.30 WIB',
      statusTag: 'Ramai',
      isOpen: true,
    ),
  ];

  final List<Food> foods = [
    Food(
      id: 'F01',
      name: 'Nasi Ayam Geprek Sambal Matah',
      description:
          'Ayam fillet goreng tepung renyah digeprek dengan sambal matah segar dan nasi hangat.',
      category: 'Makanan',
      stallId: 'S01',
      price: 18000,
      stock: 20,
      rating: 4.9,
      isHalal: true,
      isBestSeller: true,
      imageUrl:
          'https://images.unsplash.com/photo-1603133872878-684f208fb84b?w=700',
    ),
    Food(
      id: 'F02',
      name: 'Es Kopi Susu Kampus',
      description:
          'Kopi susu gula aren dingin dengan espresso pilihan dan susu segar.',
      category: 'Minuman',
      stallId: 'S03',
      price: 12000,
      stock: 25,
      rating: 4.8,
      isHalal: true,
      isBestSeller: true,
      imageUrl:
          'https://images.unsplash.com/photo-1461023058943-07fcbe16d735?w=700',
    ),
    Food(
      id: 'F03',
      name: 'Mie Yamin Bakso Spesial',
      description:
          'Mie yamin gurih dengan topping ayam cincang, bakso sapi, dan sawi hijau.',
      category: 'Makanan',
      stallId: 'S03',
      price: 16000,
      stock: 18,
      rating: 4.9,
      isHalal: true,
      isBestSeller: true,
      imageUrl:
          'https://images.unsplash.com/photo-1569718212165-3a8278d5f624?w=700',
    ),
    Food(
      id: 'F04',
      name: 'Dimsum Ayam Mentai (4 pcs)',
      description:
          '4 pcs dimsum ayam kukus lembut dengan saus mentai creamy dan taburan nori.',
      category: 'Camilan',
      stallId: 'S03',
      price: 15000,
      stock: 15,
      rating: 4.8,
      isHalal: true,
      isBestSeller: false,
      imageUrl:
          'https://images.unsplash.com/photo-1563245372-f21724e3856d?w=700',
    ),
    Food(
      id: 'F05',
      name: 'Nasi Goreng Kampus',
      description:
          'Nasi goreng bumbu spesial dengan telur mata sapi, suwiran ayam, dan kerupuk.',
      category: 'Makanan',
      stallId: 'S01',
      price: 16000,
      stock: 15,
      rating: 4.7,
      isHalal: true,
      isBestSeller: false,
      imageUrl:
          'https://images.unsplash.com/photo-1512058564366-18510be2db19?w=700',
    ),
    Food(
      id: 'F06',
      name: 'Es Teh Manis Jumbo',
      description:
          'Teh melati pilihan diseduh segar dengan gula murni dan es batu kristal.',
      category: 'Minuman',
      stallId: 'S01',
      price: 5000,
      stock: 30,
      rating: 4.8,
      isHalal: true,
      isBestSeller: false,
      imageUrl:
          'https://images.unsplash.com/photo-1556679343-c7306c1976bc?w=700',
    ),
    Food(
      id: 'F07',
      name: 'Tahu Walik Krispi',
      description:
          '6 pcs tahu goreng renyah isi adonan ayam gurih disajikan dengan sambal kecap.',
      category: 'Camilan',
      stallId: 'S02',
      price: 10000,
      stock: 12,
      rating: 4.7,
      isHalal: true,
      isBestSeller: false,
      imageUrl:
          'https://images.unsplash.com/photo-1601050690597-df0568f70950?w=700',
    ),
    Food(
      id: 'F08',
      name: 'Jus Alpukat Segar',
      description: 'Jus alpukat segar dengan susu cokelat pilihan.',
      category: 'Minuman',
      stallId: 'S02',
      price: 10000,
      stock: 10,
      rating: 4.6,
      isHalal: true,
      isBestSeller: false,
      imageUrl:
          'https://images.unsplash.com/photo-1623065422902-30a2d299bbe4?w=700',
    ),
  ];

  final Map<String, CartEntry> _cart = {};
  final List<OrderModel> orders = [];
  final List<CashTransaction> transactions = [];
  final List<StallReview> stallReviews = [];

  bool get hasStall => stalls.isNotEmpty;

  Stall? get myStall => stalls.isEmpty ? null : stalls.first;

  Stall get primaryStall {
    if (stalls.isEmpty) {
      throw Exception('Stan belum terdaftar.');
    }
    return stalls.first;
  }

  void _seedDemoData() {
    final geprek = foods[0];
    final esTeh = foods[5];
    final nasgor = foods[4];
    final mieYamin = foods[2];

    orders.addAll([
      OrderModel(
        id: 'KT-8924',
        buyerName: 'Raka Pratama',
        stallId: 'S01',
        stallName: 'Kantin Neo 1 - Stan No. 04',
        stallLocation: 'Kantin Teknik Lt. 1',
        items: [
          OrderItem(
            food: geprek,
            quantity: 1,
            spiceLevel: '3 (Pedas)',
            portion: 'Nasi Hangat',
          ),
          OrderItem(food: esTeh, quantity: 1),
        ],
        paymentMethod: 'QRIS Instan',
        pickupCode: 'A-24',
        createdAt: DateTime.now().subtract(const Duration(minutes: 12)),
        total: 23000,
        status: 'Siap Diambil',
      ),
      OrderModel(
        id: 'KT-8925',
        buyerName: 'Siti Nurhaliza',
        stallId: 'S01',
        stallName: 'Kantin Neo 1 - Stan No. 04',
        stallLocation: 'Kantin Teknik Lt. 1',
        items: [
          OrderItem(
            food: mieYamin,
            quantity: 1,
            spiceLevel: '2 (Sedang)',
            note: 'Telur setengah matang',
          ),
        ],
        paymentMethod: 'QRIS Instan',
        pickupCode: 'A-25',
        createdAt: DateTime.now().subtract(const Duration(minutes: 5)),
        total: 16000,
        status: 'Pesanan Diterima',
      ),
      OrderModel(
        id: 'KT-8922',
        buyerName: 'Dimas Anggara',
        stallId: 'S01',
        stallName: 'Kantin Neo 1 - Stan No. 04',
        stallLocation: 'Kantin Teknik Lt. 1',
        items: [
          OrderItem(
            food: nasgor,
            quantity: 1,
            spiceLevel: '5 (Ekstra Pedas)',
            note: 'Banyakin kerupuk',
          ),
        ],
        paymentMethod: 'QRIS Instan',
        pickupCode: 'A-22',
        createdAt: DateTime.now().subtract(const Duration(minutes: 18)),
        total: 16000,
        status: 'Sedang Disiapkan',
      ),
      OrderModel(
        id: 'KT-8921',
        buyerName: 'Bagus Setiawan',
        stallId: 'S01',
        stallName: 'Kantin Neo 1 - Stan No. 04',
        stallLocation: 'Kantin Teknik Lt. 1',
        items: [
          OrderItem(
            food: geprek,
            quantity: 1,
            spiceLevel: '1 (Sedikit Pedas)',
          ),
        ],
        paymentMethod: 'Tunai di Kantin',
        pickupCode: 'A-21',
        createdAt: DateTime.now().subtract(const Duration(hours: 2)),
        total: 18000,
        status: 'Selesai',
      ),
    ]);

    transactions.addAll([
      const CashTransaction(
        id: 'TX-2041',
        title: 'Pesanan #KK-2041',
        subtitle: 'QRIS • 12:42 WIB',
        amount: 32000,
        isIncome: true,
        status: 'Berhasil',
        method: 'QRIS',
      ),
      const CashTransaction(
        id: 'TX-PO1',
        title: 'Tarik Dana BCA ****4821',
        subtitle: 'Payout • 11:15 WIB',
        amount: 500000,
        isIncome: false,
        status: 'Diproses',
        method: 'Payout',
      ),
      const CashTransaction(
        id: 'TX-2038',
        title: 'Pesanan #KK-2038',
        subtitle: 'Tunai • 10:50 WIB',
        amount: 18000,
        isIncome: true,
        status: 'Berhasil',
        method: 'Tunai',
      ),
      const CashTransaction(
        id: 'TX-PO0',
        title: 'Tarik Dana BCA ****4821',
        subtitle: 'Payout • Kemarin',
        amount: 1200000,
        isIncome: false,
        status: 'Selesai',
        method: 'Payout',
      ),
    ]);

    stallReviews.addAll([
      StallReview(
        id: 'R1',
        reviewerName: 'Raka Pratama',
        initials: 'RA',
        timeLabel: 'Hari ini, 12:15 WIB',
        menuSummary: 'Menu: Ayam Geprek Sambal Matah + Es Teh',
        rating: 5.0,
        comment:
            'Porsinya pas buat makan siang habis kuliah di GKU. Sambal matahnya segar dan ayamnya masih hangat pas diambil!',
      ),
      StallReview(
        id: 'R2',
        reviewerName: 'Nadia Putri',
        initials: 'ND',
        timeLabel: 'Kemarin, 13:40 WIB',
        menuSummary: 'Menu: Nasi Goreng Spesial Telkom',
        rating: 4.5,
        comment:
            'Enak banget dan cepat jadinya, antrean rapi jadi nggak telat masuk kelas jam 2 siang.',
      ),
    ]);
  }

  Stall getStallById(String stallId) {
    return stalls.firstWhere(
      (s) => s.id == stallId,
      orElse: () {
        if (stalls.isEmpty) {
          throw Exception('Stan tidak ditemukan.');
        }
        return stalls.first;
      },
    );
  }

  List<Food> get visibleFoods {
    return foods.where((food) {
      final matchesCategory = category == 'Semua' ||
          food.category.toLowerCase() == category.toLowerCase() ||
          (category == 'Makanan Berat' && food.category == 'Makanan');

      final q = query.trim().toLowerCase();

      final stallName = stalls.any((s) => s.id == food.stallId)
          ? getStallById(food.stallId).name.toLowerCase()
          : '';

      final matchesQuery = q.isEmpty ||
          food.name.toLowerCase().contains(q) ||
          food.description.toLowerCase().contains(q) ||
          stallName.contains(q);

      return matchesCategory && matchesQuery && food.stock > 0;
    }).toList();
  }

  List<Stall> get visibleStalls {
    final q = query.trim().toLowerCase();

    if (q.isEmpty) return stalls;

    return stalls.where((s) {
      return s.name.toLowerCase().contains(q) ||
          s.description.toLowerCase().contains(q) ||
          s.location.toLowerCase().contains(q);
    }).toList();
  }

  int get cartCount =>
      _cart.values.fold(0, (total, entry) => total + entry.quantity);

  int get cartTotal =>
      _cart.values.fold(0, (total, entry) => total + entry.subtotal);

  List<CartEntry> get cartEntries => _cart.values.toList();

  List<OrderItem> get cartItems {
    return _cart.values
        .map(
          (entry) => OrderItem(
            food: entry.food,
            quantity: entry.quantity,
            spiceLevel: entry.spiceLevel,
            portion: entry.portion,
            note: entry.note,
            extraPrice: entry.extraPrice,
          ),
        )
        .toList();
  }

  int quantityOf(String foodId) => _cart[foodId]?.quantity ?? 0;

  OrderModel? get activeOrder {
    for (final order in orders) {
      if (order.status != 'Selesai' && order.status != 'Dibatalkan') {
        return order;
      }
    }
    return orders.isNotEmpty ? orders.first : null;
  }

  void setCampusLocation(String location) {
    campusLocation = location;
    notifyListeners();
  }

  void setCategory(String value) {
    category = value;
    notifyListeners();
  }

  void setQuery(String value) {
    query = value;
    notifyListeners();
  }

  void addToCart(
    Food food, {
    int quantity = 1,
    String spiceLevel = 'Sedang',
    String portion = 'Porsi Normal',
    String note = '',
    int extraPrice = 0,
  }) {
    if (food.stock <= 0) return;

    final existing = _cart[food.id];

    if (existing != null) {
      final nextQty = (existing.quantity + quantity).clamp(1, food.stock);

      existing.quantity = nextQty;
      existing.spiceLevel = spiceLevel;
      existing.portion = portion;
      existing.extraPrice = extraPrice;

      if (note.trim().isNotEmpty) {
        existing.note = note.trim();
      }
    } else {
      _cart[food.id] = CartEntry(
        food: food,
        quantity: quantity.clamp(1, food.stock),
        spiceLevel: spiceLevel,
        portion: portion,
        note: note.trim(),
        extraPrice: extraPrice,
      );
    }

    notifyListeners();
  }

  void decreaseCart(Food food) {
    final existing = _cart[food.id];
    if (existing == null) return;

    if (existing.quantity <= 1) {
      _cart.remove(food.id);
    } else {
      existing.quantity -= 1;
    }

    notifyListeners();
  }

  void removeFromCart(Food food) {
    _cart.remove(food.id);
    notifyListeners();
  }

  void clearCart() {
    _cart.clear();
    notifyListeners();
  }

  // Checkout demo lokal.
  OrderModel? createOrder({
    required String paymentMethod,
    String note = '',
    bool pickupNow = true,
    int serviceFee = 2000,
  }) {
    if (_cart.isEmpty) return null;

    final items = cartItems;
    final stallIds = items.map((item) => item.food.stallId).toSet();

    if (stallIds.length != 1) return null;

    for (final item in items) {
      if (item.food.stock < item.quantity) return null;
    }

    final firstStall = getStallById(items.first.food.stallId);
    final totalWithFee = cartTotal + serviceFee;
    final pickupNum = orders.length + 22;
    final orderNumber = 8920 + orders.length + 1;

    final order = OrderModel(
      id: 'KT-$orderNumber',
      buyerName: userName,
      stallId: firstStall.id,
      stallName: '${firstStall.name} - Stan No. 04',
      stallLocation: firstStall.location,
      items: items,
      paymentMethod: paymentMethod,
      pickupCode: 'A-$pickupNum',
      createdAt: DateTime.now(),
      total: totalWithFee,
      note: note.trim(),
      pickupNow: pickupNow,
      status: 'Menunggu Konfirmasi',
    );

    for (final item in items) {
      item.food.stock -= item.quantity;
    }

    orders.insert(0, order);
    _cart.clear();

    notifyListeners();
    return order;
  }

  // Checkout Supabase: satu pesanan untuk satu stan.
  Future<OrderModel?> createOrderRemote({
    required String paymentMethod,
    String note = '',
    bool pickupNow = true,
    int serviceFee = 2000,
  }) async {
    if (_cart.isEmpty) {
      throw Exception('Keranjang masih kosong.');
    }

    final items = cartItems;
    final stallIds = items.map((item) => item.food.stallId).toSet();

    if (stallIds.length != 1) {
      throw Exception(
        'Keranjang berisi makanan dari beberapa stan. '
        'Silakan checkout satu stan terlebih dahulu.',
      );
    }

    for (final item in items) {
      if (item.quantity <= 0 || item.food.stock < item.quantity) {
        throw Exception('Stok ${item.food.name} tidak mencukupi.');
      }
    }

    final stall = getStallById(stallIds.first);

    if (!stall.isOpen) {
      throw Exception('Stan sedang tutup.');
    }

    final order = OrderModel(
      id: '',
      buyerName: userName,
      stallId: stall.id,
      stallName: stall.name,
      stallLocation: stall.location,
      items: items,
      paymentMethod: paymentMethod,
      pickupCode:
          'K${DateTime.now().millisecondsSinceEpoch.toString().substring(7)}',
      createdAt: DateTime.now(),
      total: cartTotal + serviceFee,
      note: note.trim(),
      pickupNow: pickupNow,
      status: 'Menunggu Konfirmasi',
    );

    // Simpan pesanan beserta detail item ke Supabase.
    final savedOrder = await OrderService.createOrder(order);

    // Perbarui stok lokal setelah pesanan berhasil disimpan.
    // Pengurangan stok di database harus ditangani oleh trigger/RPC
    // Supabase, bukan UPDATE langsung dari akun Buyer.
    for (final item in items) {
      item.food.stock = (item.food.stock - item.quantity).clamp(0, 999999);
    }

    orders.insert(0, savedOrder);
    _cart.clear();

    notifyListeners();
    return savedOrder;
  }

  // Memuat antrean Seller atau riwayat Buyer dari Supabase.
  Future<void> loadRemoteOrders() async {
    List<OrderModel> remoteOrders;

    if (userRole == 'seller') {
      final stall = myStall;

      if (stall == null) {
        orders.clear();
        notifyListeners();
        return;
      }

      remoteOrders = await OrderService.fetchSellerOrders(
        stallId: stall.id,
      );
    } else {
      remoteOrders = await OrderService.fetchBuyerOrders();
    }

    orders
      ..clear()
      ..addAll(remoteOrders);

    notifyListeners();
  }

  // Update status lokal untuk kompatibilitas halaman demo.
  void updateOrderStatus(OrderModel order, String status) {
    order.status = status;
    notifyListeners();
  }

  // Update status pesanan ke Supabase.
  Future<void> updateOrderStatusRemote({
    required String orderId,
    required String status,
  }) async {
    await OrderService.updateOrderStatus(
      orderId: orderId,
      status: status,
    );

    final index = orders.indexWhere((order) => order.id == orderId);

    if (index != -1) {
      orders[index].status = status;
    }

    notifyListeners();
  }

  void replyToReview(StallReview review, String replyText) {
    review.reply = replyText.trim();
    notifyListeners();
  }

  // ==========================================
  // SUPABASE: KIRIM ULASAN PEMBELI
  // ==========================================

  Future<void> submitReview(
    OrderModel order,
    double rating,
    String comment,
  ) async {
    if (order.status != 'Selesai') {
      throw Exception(
        'Ulasan hanya dapat diberikan untuk pesanan yang selesai.',
      );
    }

    await ReviewService.submitReview(
      stallId: order.stallId,
      orderId: order.id,
      buyerName: userName,
      rating: rating,
      comment: comment,
    );

    notifyListeners();
  }

  // ==========================================
  // SUPABASE: MEMUAT ULASAN SELLER
  // ==========================================

  Future<void> loadRemoteReviews() async {
    final stall = myStall;

    if (stall == null) {
      stallReviews.clear();
      notifyListeners();
      return;
    }

    final rows = await ReviewService.fetchReviews(stall.id);

    stallReviews.clear();

    for (final row in rows) {
      final buyerName = row['buyer_name']?.toString() ?? 'Pembeli';

      final words = buyerName
          .trim()
          .split(RegExp(r'\s+'))
          .where((word) => word.isNotEmpty)
          .toList();

      final initials = words.isEmpty
          ? 'PB'
          : words.take(2).map((word) => word[0].toUpperCase()).join();

      final createdAt = row['created_at'] == null
          ? DateTime.now()
          : DateTime.parse(row['created_at'].toString()).toLocal();

      final timeLabel = '${createdAt.day.toString().padLeft(2, '0')}/'
          '${createdAt.month.toString().padLeft(2, '0')}/'
          '${createdAt.year} • '
          '${createdAt.hour.toString().padLeft(2, '0')}:'
          '${createdAt.minute.toString().padLeft(2, '0')} WIB';

      final review = StallReview(
        id: row['id'].toString(),
        reviewerName: buyerName,
        initials: initials,
        timeLabel: timeLabel,
        menuSummary: 'Ulasan pesanan',
        rating: (row['rating'] as num?)?.toDouble() ?? 0,
        comment: row['comment']?.toString() ?? '',
      );

      review.reply = row['seller_reply']?.toString() ?? '';

      stallReviews.add(review);
    }

    notifyListeners();
  }

  // ==========================================
  // SUPABASE: BALAS ULASAN SELLER
  // ==========================================

  Future<void> replyToReviewRemote(
    StallReview review,
    String replyText,
  ) async {
    final stall = myStall;

    if (stall == null) {
      throw Exception('Stan belum terdaftar.');
    }

    if (replyText.trim().isEmpty) {
      throw Exception('Balasan tidak boleh kosong.');
    }

    await ReviewService.replyToReview(
      reviewId: review.id,
      stallId: stall.id,
      reply: replyText,
    );

    review.reply = replyText.trim();
    notifyListeners();
  }

  // ==========================================
  // SUPABASE: SIMPAN JADWAL OPERASIONAL
  // ==========================================

  String _formatTime(TimeOfDay time) {
    return '${time.hour.toString().padLeft(2, '0')}:'
        '${time.minute.toString().padLeft(2, '0')}';
  }

  Future<void> saveDayHoursToSupabase() async {
    final stall = myStall;

    if (stall == null) {
      throw Exception('Stan belum terdaftar.');
    }

    final days = [
      'Senin',
      'Selasa',
      'Rabu',
      'Kamis',
      'Jumat',
      'Sabtu',
      'Minggu',
    ];

    final schedule = days.map((day) {
      final open = openingHours[day];
      final close = closingHours[day];

      if (open == null || close == null) {
        return '$day: Tutup';
      }

      return '$day: ${_formatTime(open)}-${_formatTime(close)}';
    }).join(' | ');

    stall.openHours = schedule;

    final savedStall = await StallService.updateStall(stall);

    stalls
      ..clear()
      ..add(savedStall);

    notifyListeners();
  }

  // ==========================================
  // MANAJEMEN MENU LOKAL
  // ==========================================

  void updateFoodStock(Food food, int stock) {
    food.stock = stock < 0 ? 0 : stock;
    notifyListeners();
  }

  void toggleFoodAvailability(Food food) {
    food.stock = food.stock > 0 ? 0 : 15;
    notifyListeners();
  }

  void addFood(Food food) {
    foods.insert(0, food);
    notifyListeners();
  }

  void updateFood(Food updatedFood) {
    final index = foods.indexWhere((f) => f.id == updatedFood.id);

    if (index != -1) {
      foods[index] = updatedFood;
      notifyListeners();
    }
  }

  void deleteFood(Food food) {
    foods.removeWhere((item) => item.id == food.id);
    _cart.remove(food.id);
    notifyListeners();
  }

  void updateStallStatus(bool isOpen) {
    for (final stall in stalls) {
      stall.isOpen = isOpen;
    }
    notifyListeners();
  }

  void updatePrimaryStallInfo({
    required String name,
    required String location,
    required String description,
    required String whatsapp,
  }) {
    if (stalls.isEmpty) return;

    final stall = stalls.first;
    stall.name = name;
    stall.location = location;
    stall.description = description;
    stall.whatsapp = whatsapp;

    notifyListeners();
  }

  void updateDayHours(
    String day,
    TimeOfDay open,
    TimeOfDay close,
  ) {
    openingHours[day] = open;
    closingHours[day] = close;
    notifyListeners();
  }

  bool requestPayout(int amount) {
    if (amount < 50000 || amount > availableBalance) return false;

    availableBalance -= amount;

    transactions.insert(
      0,
      CashTransaction(
        id: 'PO-${DateTime.now().millisecondsSinceEpoch}',
        title: 'Tarik Dana BCA ****4821',
        subtitle: 'Payout • Baru saja',
        amount: amount,
        isIncome: false,
        status: 'Diproses',
        method: 'Payout',
      ),
    );

    notifyListeners();
    return true;
  }

  void setUser({
    required String name,
    required String email,
    required String role,
    String? phone,
  }) {
    userName = name;
    userEmail = email;
    userRole = role;

    if (phone != null) userPhone = phone;

    notifyListeners();
  }

  void updateNotificationPreferences({
    bool? liveStatus,
    bool? pickupReminder,
    bool? promo,
  }) {
    if (liveStatus != null) notifLiveStatus = liveStatus;
    if (pickupReminder != null) notifPickupReminder = pickupReminder;
    if (promo != null) notifPromo = promo;

    notifyListeners();
  }

  // ==========================================
  // SUPABASE: MEMUAT DATA BUYER DAN SELLER
  // ==========================================

  Future<void> loadRemoteData({required String role}) async {
    try {
      userRole = role;

      if (role == 'seller') {
        final remoteStall = await StallService.fetchMyStall();

        stalls.clear();
        foods.clear();
        orders.clear();

        if (remoteStall != null) {
          stalls.add(remoteStall);

          final remoteFoods =
              await FoodService.fetchFoodsByStall(remoteStall.id);

          foods.addAll(remoteFoods);

          final remoteOrders = await OrderService.fetchSellerOrders(
            stallId: remoteStall.id,
          );

          orders.addAll(remoteOrders);

          await loadRemoteReviews();
        }
      } else {
        final remoteStalls = await StallService.fetchAllStalls();
        final remoteFoods = await FoodService.fetchAvailableFoods();
        final remoteOrders = await OrderService.fetchBuyerOrders();

        stalls
          ..clear()
          ..addAll(remoteStalls);

        foods
          ..clear()
          ..addAll(remoteFoods);

        orders
          ..clear()
          ..addAll(remoteOrders);
      }

      notifyListeners();
    } catch (e) {
      debugPrint('Gagal memuat data Supabase: $e');
      rethrow;
    }
  }

  // ==========================================
  // SUPABASE: TAMBAH / EDIT STAN
  // ==========================================

  Future<void> saveStallToSupabase(Stall stall) async {
    final Stall savedStall;

    if (myStall == null || stall.id.isEmpty) {
      savedStall = await StallService.createStall(stall);
    } else {
      savedStall = await StallService.updateStall(stall);
    }

    stalls
      ..clear()
      ..add(savedStall);

    notifyListeners();
  }

  // ==========================================
  // SUPABASE: TAMBAH / EDIT MENU
  // ==========================================

  Future<void> saveFoodToSupabase(Food food) async {
    final Food savedFood;

    if (food.id.isEmpty) {
      savedFood = await FoodService.createFood(food);
    } else {
      savedFood = await FoodService.updateFood(food);
    }

    final index = foods.indexWhere((item) => item.id == savedFood.id);

    if (index == -1) {
      foods.insert(0, savedFood);
    } else {
      foods[index] = savedFood;
    }

    notifyListeners();
  }

  // ==========================================
  // SUPABASE: HAPUS MENU
  // ==========================================

  Future<void> deleteFoodFromSupabase(String foodId) async {
    await FoodService.deleteFood(foodId);

    foods.removeWhere((food) => food.id == foodId);
    _cart.remove(foodId);

    notifyListeners();
  }

  // ==========================================
  // SUPABASE: UBAH STOK MENU
  // ==========================================

  Future<void> changeFoodStockOnSupabase(
    String foodId,
    int newStock,
  ) async {
    if (foodId.isEmpty) {
      throw Exception('ID menu tidak valid.');
    }

    if (newStock < 0) {
      throw Exception('Stok tidak boleh kurang dari nol.');
    }

    // Simpan perubahan stok ke database.
    await FoodService.updateStock(
      foodId: foodId,
      stock: newStock,
    );

    // Perbarui data lokal setelah database berhasil diperbarui.
    final index = foods.indexWhere((food) => food.id == foodId);

    if (index != -1) {
      foods[index].stock = newStock;
    }

    notifyListeners();
  }

  // ==========================================
  // SUPABASE: UBAH STATUS STAN
  // ==========================================

  Future<void> updateStallStatusRemote(bool isOpen) async {
    final stall = myStall;

    if (stall == null) {
      throw Exception('Stan belum terdaftar.');
    }

    await StallService.updateStallStatus(
      stallId: stall.id,
      isOpen: isOpen,
    );

    stall.isOpen = isOpen;
    notifyListeners();
  }
}
