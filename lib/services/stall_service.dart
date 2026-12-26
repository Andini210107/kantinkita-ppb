import 'package:supabase_flutter/supabase_flutter.dart';

import '../models/stall.dart';
import 'supabase_service.dart';

class StallService {
  static SupabaseClient get _client {
    final client = SupabaseService.clientOrNull;

    if (client == null) {
      throw Exception('Supabase belum terhubung.');
    }

    return client;
  }

  static String get _currentUserId {
    final user = _client.auth.currentUser;

    if (user == null) {
      throw Exception('Silakan login terlebih dahulu.');
    }

    return user.id;
  }

  // Mengambil semua kantin.
  static Future<List<Stall>> fetchAllStalls() async {
    final data = await _client
        .from('stalls')
        .select()
        .order('created_at', ascending: false);

    return (data as List)
        .map((item) => Stall.fromMap(item as Map<String, dynamic>))
        .toList();
  }

  // Mengambil kantin milik seller yang sedang login.
  static Future<Stall?> fetchMyStall() async {
    final userId = _currentUserId;

    final data = await _client
        .from('stalls')
        .select()
        .eq('owner_id', userId)
        .maybeSingle();

    if (data == null) return null;

    return Stall.fromMap(data);
  }

  // Membuat kantin baru.
  static Future<Stall> createStall(Stall stall) async {
    final userId = _currentUserId;

    if (stall.name.trim().isEmpty) {
      throw Exception('Nama kantin tidak boleh kosong.');
    }

    final existing = await _client
        .from('stalls')
        .select('id')
        .eq('owner_id', userId)
        .maybeSingle();

    if (existing != null) {
      throw Exception('Kamu sudah memiliki kantin terdaftar.');
    }

    final data = stall.toMap()
      ..remove('id')
      ..remove('status_tag')
      ..['owner_id'] = userId;

    final result = await _client
        .from('stalls')
        .insert(data)
        .select()
        .single();

    return Stall.fromMap(result);
  }

  // Memperbarui informasi kantin.
  static Future<Stall> updateStall(Stall stall) async {
    final userId = _currentUserId;

    if (stall.id.trim().isEmpty) {
      throw Exception('ID kantin tidak ditemukan.');
    }

    if (stall.name.trim().isEmpty) {
      throw Exception('Nama kantin tidak boleh kosong.');
    }

    final data = stall.toMap()
      ..remove('id')
      ..remove('owner_id')
      ..remove('status_tag');

    final result = await _client
        .from('stalls')
        .update(data)
        .eq('id', stall.id)
        .eq('owner_id', userId)
        .select()
        .maybeSingle();

    if (result == null) {
      throw Exception(
        'Kantin gagal diperbarui. Periksa kepemilikan dan izin akses.',
      );
    }

    return Stall.fromMap(result);
  }

  // Mengubah status buka/tutup kantin.
  static Future<void> updateStallStatus({
    required String stallId,
    required bool isOpen,
  }) async {
    final userId = _currentUserId;

    if (stallId.trim().isEmpty) {
      throw Exception('ID kantin tidak ditemukan.');
    }

    final result = await _client
        .from('stalls')
        .update({'is_open': isOpen})
        .eq('id', stallId)
        .eq('owner_id', userId)
        .select('id')
        .maybeSingle();

    if (result == null) {
      throw Exception(
        'Status kantin gagal diperbarui. Periksa izin akses.',
      );
    }
  }
}