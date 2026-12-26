import 'package:flutter/foundation.dart';
import 'package:supabase_flutter/supabase_flutter.dart';

class SupabaseService {
  static const String _url =
      String.fromEnvironment('SUPABASE_URL');

  static const String _publishableKey =
      String.fromEnvironment('SUPABASE_ANON_KEY');

  static bool _initialized = false;

  static bool get isConfigured =>
      _url.isNotEmpty && _publishableKey.isNotEmpty;

  static bool get isInitialized => _initialized;

  static Future<void> initializeIfConfigured() async {
    if (!isConfigured) {
      debugPrint('Supabase URL atau Publishable Key belum diatur.');
      return;
    }

    if (_initialized) return;

    try {
      await Supabase.initialize(
        url: _url,
        publishableKey: _publishableKey,
      );

      _initialized = true;
      debugPrint('Supabase berhasil diinisialisasi!');
    } catch (e, stackTrace) {
      debugPrint('Supabase initialization failed: $e');
      debugPrintStack(stackTrace: stackTrace);
      rethrow;
    }
  }

  static SupabaseClient? get clientOrNull {
    if (!_initialized) return null;
    return Supabase.instance.client;
  }
}