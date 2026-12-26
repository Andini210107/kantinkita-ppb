
import 'package:supabase_flutter/supabase_flutter.dart';

import 'supabase_service.dart';

class ReviewService {
  static SupabaseClient get _client {
    final client = SupabaseService.clientOrNull;
    if (client == null) {
      throw Exception('Supabase belum terhubung.');
    }
    return client;
  }

  // Mengambil semua ulasan milik stan untuk tampilan seller.
  static Future<List<Map<String, dynamic>>> fetchReviews(
    String stallId,
  ) async {
    final response = await _client
        .from('reviews')
        .select()
        .eq('stall_id', stallId)
        .order('created_at', ascending: false);

    return List<Map<String, dynamic>>.from(response);
  }

  // Mengambil ulasan per menu untuk satu pesanan.
  static Future<List<Map<String, dynamic>>> fetchFoodReviewsForOrder(
    String orderId,
  ) async {
    final response = await _client
        .from('reviews')
        .select()
        .eq('order_id', orderId)
        .not('food_id', 'is', null)
        .order('created_at', ascending: true);

    return List<Map<String, dynamic>>.from(response);
  }

  // Menyimpan ulasan satu menu dalam satu pesanan.
  static Future<void> submitFoodReview({
    required String stallId,
    required String orderId,
    required String foodId,
    required String buyerName,
    required double rating,
    required String comment,
  }) async {
    final user = _client.auth.currentUser;

    if (user == null) {
      throw Exception('Silakan login terlebih dahulu.');
    }

    if (rating < 1 || rating > 5) {
      throw Exception('Rating harus antara 1 sampai 5.');
    }

    final cleanComment = comment.trim();

    try {
      await _client.from('reviews').insert({
        'stall_id': stallId,
        'buyer_id': user.id,
        'order_id': orderId,
        'food_id': foodId,
        'buyer_name': buyerName,
        'rating': rating.round(),
        'comment': cleanComment.isEmpty ? null : cleanComment,
      });
    } on PostgrestException catch (e) {
      if (e.code == '23505') {
        throw Exception(
          'Menu ini sudah kamu ulas untuk pesanan tersebut.',
        );
      }
      rethrow;
    }
  }

  // Kompatibilitas dengan fungsi ulasan lama.
  static Future<void> submitReview({
    required String stallId,
    required String orderId,
    required String buyerName,
    required double rating,
    required String comment,
  }) async {
    final user = _client.auth.currentUser;

    if (user == null) {
      throw Exception('Silakan login terlebih dahulu.');
    }

    if (rating < 1 || rating > 5) {
      throw Exception('Rating harus antara 1 sampai 5.');
    }

    final cleanComment = comment.trim();

    await _client.from('reviews').insert({
      'stall_id': stallId,
      'buyer_id': user.id,
      'order_id': orderId,
      'buyer_name': buyerName,
      'rating': rating.round(),
      'comment': cleanComment.isEmpty ? null : cleanComment,
    });
  }

  // Seller membalas ulasan.
  static Future<void> replyToReview({
    required String reviewId,
    required String stallId,
    required String reply,
  }) async {
    final user = _client.auth.currentUser;

    if (user == null) {
      throw Exception('Silakan login terlebih dahulu.');
    }

    final cleanReply = reply.trim();

    if (cleanReply.isEmpty) {
      throw Exception('Balasan tidak boleh kosong.');
    }

    await _client
        .from('reviews')
        .update({'seller_reply': cleanReply})
        .eq('id', reviewId)
        .eq('stall_id', stallId);
  }
}