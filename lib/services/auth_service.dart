import 'package:flutter/foundation.dart';
import 'package:supabase_flutter/supabase_flutter.dart';

import 'supabase_service.dart';

class AuthService {
  static SupabaseClient get _client {
    final client = SupabaseService.clientOrNull;

    if (client == null) {
      throw Exception(
        'Supabase belum terhubung. Jalankan aplikasi dengan SUPABASE_URL dan SUPABASE_ANON_KEY.',
      );
    }

    return client;
  }

  /// Register akun baru.
  /// Trigger database akan membuat baris profiles secara otomatis.
  static Future<AuthResponse> register({
    required String name,
    required String email,
    required String password,
    required String role,
  }) async {
    if (role != 'buyer' && role != 'seller') {
      throw Exception('Role akun tidak valid.');
    }

    try {
      debugPrint('[AUTH] Memulai registrasi...');
      final response = await _client.auth.signUp(
        email: email.trim(),
        password: password,
        data: {
          'full_name': name.trim(),
          'role': role,
        },
      );
      debugPrint('[AUTH] Registrasi selesai.');
      return response;
    } catch (e, stackTrace) {
      debugPrint('[AUTH ERROR] Registrasi gagal: $e');
      debugPrintStack(stackTrace: stackTrace);
      rethrow;
    }
  }

  /// Login menggunakan email dan password Supabase.
  static Future<Map<String, dynamic>> login({
    required String email,
    required String password,
  }) async {
    try {
      debugPrint('[AUTH] Tahap 1: Menghubungi Supabase Auth...');

      final response = await _client.auth.signInWithPassword(
        email: email.trim(),
        password: password,
      );

      final user = response.user;

      if (user == null) {
        throw Exception('Login gagal. Akun tidak ditemukan.');
      }

      debugPrint('[AUTH] Tahap 2: Login Auth berhasil.');
      debugPrint('[AUTH] Tahap 3: Mengambil profil pengguna...');

      final profile = await _client
          .from('profiles')
          .select('id, full_name, email, phone, role')
          .eq('id', user.id)
          .maybeSingle();

      if (profile == null) {
        await _client.auth.signOut();
        throw Exception(
          'Profil akun belum tersedia. Silakan hubungi pengelola aplikasi.',
        );
      }

      debugPrint('[AUTH] Tahap 4: Profil berhasil diambil.');
      return profile;
    } catch (e, stackTrace) {
      debugPrint('[AUTH ERROR] Login gagal: $e');
      debugPrint('[AUTH ERROR] Tipe error: ${e.runtimeType}');
      debugPrintStack(stackTrace: stackTrace);
      rethrow;
    }
  }

  /// Mengirim email untuk reset password.
  static Future<void> resetPassword(String email) async {
    try {
      debugPrint('[AUTH] Meminta reset password...');
      await _client.auth.resetPasswordForEmail(email.trim());
      debugPrint('[AUTH] Permintaan reset password berhasil.');
    } catch (e, stackTrace) {
      debugPrint('[AUTH ERROR] Reset password gagal: $e');
      debugPrintStack(stackTrace: stackTrace);
      rethrow;
    }
  }

  /// Mengambil profil pengguna yang sedang login.
  static Future<Map<String, dynamic>?> getCurrentProfile() async {
    final user = _client.auth.currentUser;

    if (user == null) return null;

    return await _client
        .from('profiles')
        .select('id, full_name, email, phone, role')
        .eq('id', user.id)
        .maybeSingle();
  }

  /// Logout dari Supabase.
  static Future<void> logout() async {
    await _client.auth.signOut();
  }

  /// Status autentikasi.
  static bool get isLoggedIn => _client.auth.currentSession != null;
}