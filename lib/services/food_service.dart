import 'package:supabase_flutter/supabase_flutter.dart';

import '../models/food.dart';
import 'supabase_service.dart';

class FoodService {
  static SupabaseClient get _client {
    final client = SupabaseService.clientOrNull;

    if (client == null) {
      throw Exception(
        'Supabase belum terhubung. Periksa konfigurasi aplikasi.',
      );
    }

    return client;
  }

  // Mengambil seluruh menu dari satu kantin.
  static Future<List<Food>> fetchFoodsByStall(
    String stallId,
  ) async {
    if (stallId.isEmpty) {
      throw Exception('ID kantin tidak ditemukan.');
    }

    final data = await _client
        .from('foods')
        .select()
        .eq('stall_id', stallId)
        .order('created_at', ascending: false);

    return (data as List)
        .map(
          (item) => Food.fromMap(
            item as Map<String, dynamic>,
          ),
        )
        .toList();
  }

  // Mengambil menu yang masih tersedia untuk pembeli.
  static Future<List<Food>> fetchAvailableFoods() async {
    final data = await _client
        .from('foods')
        .select()
        .gt('stock', 0)
        .order('created_at', ascending: false);

    return (data as List)
        .map(
          (item) => Food.fromMap(
            item as Map<String, dynamic>,
          ),
        )
        .toList();
  }

  // Menambahkan menu baru.
  static Future<Food> createFood(Food food) async {
    _validateFood(food);

    final data = food.toMap()
      ..remove('id');

    final result = await _client
        .from('foods')
        .insert(data)
        .select()
        .single();

    return Food.fromMap(result);
  }

  // Memperbarui menu yang sudah ada.
  static Future<Food> updateFood(Food food) async {
    _validateFood(food);

    if (food.id.trim().isEmpty) {
      throw Exception('ID menu tidak ditemukan.');
    }

    if (food.stallId.trim().isEmpty) {
      throw Exception('ID kantin tidak ditemukan.');
    }

    final data = food.toMap()
      ..remove('id')
      ..remove('stall_id');

    final result = await _client
        .from('foods')
        .update(data)
        .eq('id', food.id)
        .eq('stall_id', food.stallId)
        .select()
        .maybeSingle();

    if (result == null) {
      throw Exception(
        'Menu gagal diperbarui. Pastikan menu masih tersedia '
        'dan kamu memiliki akses untuk mengubahnya.',
      );
    }

    return Food.fromMap(result);
  }

  // Menghapus menu.
  static Future<void> deleteFood(String foodId) async {
    if (foodId.trim().isEmpty) {
      throw Exception('ID menu tidak ditemukan.');
    }

    final result = await _client
        .from('foods')
        .delete()
        .eq('id', foodId)
        .select('id')
        .maybeSingle();

    if (result == null) {
      throw Exception(
        'Menu gagal dihapus. Menu mungkin sudah tidak tersedia '
        'atau akses ditolak.',
      );
    }
  }

  // Memperbarui stok menu secara manual oleh Seller.
  static Future<void> updateStock({
    required String foodId,
    required int stock,
  }) async {
    if (foodId.trim().isEmpty) {
      throw Exception('ID menu tidak ditemukan.');
    }

    if (stock < 0) {
      throw Exception('Stok tidak boleh kurang dari 0.');
    }

    final result = await _client
        .from('foods')
        .update({'stock': stock})
        .eq('id', foodId)
        .select('id')
        .maybeSingle();

    if (result == null) {
      throw Exception(
        'Stok gagal diperbarui. Periksa akses dan data menu.',
      );
    }
  }

  // Validasi data sebelum dikirim ke Supabase.
  static void _validateFood(Food food) {
    if (food.name.trim().isEmpty) {
      throw Exception('Nama menu tidak boleh kosong.');
    }

    if (food.stallId.trim().isEmpty) {
      throw Exception('Kantin pemilik menu tidak ditemukan.');
    }

    if (food.price < 0) {
      throw Exception('Harga tidak boleh negatif.');
    }

    if (food.stock < 0) {
      throw Exception('Stok tidak boleh negatif.');
    }
  }
}