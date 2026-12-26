import 'package:supabase_flutter/supabase_flutter.dart';

import 'supabase_service.dart';

class CashTransactionService {
  static SupabaseClient get _client {
    final client = SupabaseService.clientOrNull;
    if (client == null) {
      throw Exception('Supabase belum terhubung.');
    }
    return client;
  }

  static Future<List<Map<String, dynamic>>> fetchTransactions(
    String stallId,
  ) async {
    final response = await _client
        .from('cash_transactions')
        .select()
        .eq('stall_id', stallId)
        .eq('transaction_type', 'income')
        .order('created_at', ascending: false);

    return List<Map<String, dynamic>>.from(response);
  }

  static Future<List<Map<String, dynamic>>> fetchTodayOrders(
    String stallId,
  ) async {
    final now = DateTime.now();
    final start = DateTime(now.year, now.month, now.day);
    final end = start.add(const Duration(days: 1));

    final response = await _client
        .from('orders')
        .select('id, total, payment_method, created_at, status')
        .eq('stall_id', stallId)
        .gte('created_at', start.toUtc().toIso8601String())
        .lt('created_at', end.toUtc().toIso8601String());

    return List<Map<String, dynamic>>.from(response);
  }
}