import 'package:supabase_flutter/supabase_flutter.dart';

import '../models/order.dart';
import 'supabase_service.dart';

class OrderService {
  static SupabaseClient get _client {
    final client = SupabaseService.clientOrNull;

    if (client == null) {
      throw Exception(
        'Supabase belum terhubung. Periksa konfigurasi Supabase.',
      );
    }

    return client;
  }

  static String get _currentUserId {
    final user = _client.auth.currentUser;

    if (user == null) {
      throw Exception(
        'Sesi login tidak ditemukan. Silakan login kembali.',
      );
    }

    return user.id;
  }

  static const List<String> validStatuses = [
    'Menunggu Konfirmasi',
    'Diproses',
    'Siap Diambil',
    'Selesai',
    'Dibatalkan',
  ];

  /// Membuat pesanan, detail item, dan mengurangi stok
  /// dalam satu transaksi database melalui RPC.
  static Future<OrderModel> createOrder(OrderModel order) async {
    _currentUserId;

    if (order.items.isEmpty) {
      throw Exception('Keranjang masih kosong.');
    }

    if (order.stallId.isEmpty) {
      throw Exception('Stan pesanan tidak valid.');
    }

    final orderData = <String, dynamic>{
      'stall_id': order.stallId,
      'buyer_name': order.buyerName,
      'stall_name': order.stallName,
      'stall_location': order.stallLocation,
      'payment_method': order.paymentMethod,
      'pickup_code': order.pickupCode,
      'total': order.total,
      'note': order.note,
      'pickup_now': order.pickupNow,
    };

    final itemRows = order.items.map((item) {
      if (item.quantity <= 0 || item.food.id.isEmpty) {
        throw Exception(
          'Data menu ${item.food.name} tidak valid.',
        );
      }

      return <String, dynamic>{
        'food_id': item.food.id,
        'quantity': item.quantity,
        'spice_level': item.spiceLevel,
        'portion': item.portion,
        'note': item.note,
        'extra_price': item.extraPrice,
      };
    }).toList();

    final response = await _client.rpc(
      'create_order_with_stock',
      params: {
        'p_order_data': orderData,
        'p_items': itemRows,
      },
    );

    if (response == null) {
      throw Exception('Database tidak mengembalikan ID pesanan.');
    }

    final orderId = response.toString();

    final savedOrder = await fetchOrderById(orderId);

    if (savedOrder == null) {
      throw Exception(
        'Pesanan tersimpan dengan ID $orderId, '
        'tetapi gagal dimuat kembali.',
      );
    }

    return savedOrder;
  }

  /// Mengambil riwayat pesanan Buyer.
  static Future<List<OrderModel>> fetchBuyerOrders() async {
    final rows = await _client
        .from('orders')
        .select()
        .eq('buyer_id', _currentUserId)
        .order('created_at', ascending: false);

    return _buildOrders(
      List<Map<String, dynamic>>.from(rows),
    );
  }

  /// Mengambil antrean pesanan Seller.
  static Future<List<OrderModel>> fetchSellerOrders({
    required String stallId,
  }) async {
    if (stallId.isEmpty) return [];

    final rows = await _client
        .from('orders')
        .select()
        .eq('stall_id', stallId)
        .order('created_at', ascending: false);

    return _buildOrders(
      List<Map<String, dynamic>>.from(rows),
    );
  }

  /// Mengambil satu pesanan.
  static Future<OrderModel?> fetchOrderById(
    String orderId,
  ) async {
    if (orderId.isEmpty) {
      throw Exception('ID pesanan tidak valid.');
    }

    final row = await _client
        .from('orders')
        .select()
        .eq('id', orderId)
        .maybeSingle();

    if (row == null) return null;

    final result = await _buildOrders([
      Map<String, dynamic>.from(row),
    ]);

    return result.isEmpty ? null : result.first;
  }

  /// Menggabungkan tabel orders dan order_items.
  static Future<List<OrderModel>> _buildOrders(
    List<Map<String, dynamic>> rows,
  ) async {
    if (rows.isEmpty) return [];

    final orderIds = rows
        .map((row) => row['id'].toString())
        .toList();

    final itemResponse = await _client
        .from('order_items')
        .select()
        .inFilter('order_id', orderIds);

    final itemRows = List<Map<String, dynamic>>.from(
      itemResponse,
    );

    final Map<String, List<Map<String, dynamic>>> groupedItems = {};

    for (final row in itemRows) {
      final orderId = row['order_id'].toString();

      groupedItems.putIfAbsent(orderId, () => []);
      groupedItems[orderId]!.add(row);
    }

    return rows.map((row) {
      final orderId = row['id'].toString();

      return OrderModel.fromMap({
        ...row,
        'items': groupedItems[orderId] ?? [],
      });
    }).toList();
  }

  /// Memperbarui status pesanan.
  static Future<void> updateOrderStatus({
    required String orderId,
    required String status,
  }) async {
    if (orderId.isEmpty) {
      throw Exception('ID pesanan tidak valid.');
    }

    if (!validStatuses.contains(status)) {
      throw Exception('Status pesanan tidak valid: $status');
    }

    if (status == 'Selesai') {
      await _client.rpc(
        'confirm_order_pickup',
        params: {
          'p_order_id': orderId,
        },
      );

      return;
    }

    final result = await _client
        .from('orders')
        .update({'status': status})
        .eq('id', orderId)
        .select('id');

    if (result.isEmpty) {
      throw Exception(
        'Pesanan tidak ditemukan atau tidak memiliki izin untuk diperbarui.',
      );
    }
  }

  /// Membatalkan pesanan yang masih menunggu konfirmasi.
  static Future<void> cancelOrder(String orderId) async {
    final order = await _client
        .from('orders')
        .select('status')
        .eq('id', orderId)
        .maybeSingle();

    if (order == null) {
      throw Exception('Pesanan tidak ditemukan.');
    }

    if (order['status'] != 'Menunggu Konfirmasi') {
      throw Exception(
        'Pesanan tidak dapat dibatalkan karena sudah diproses.',
      );
    }

    await updateOrderStatus(
      orderId: orderId,
      status: 'Dibatalkan',
    );
  }
}