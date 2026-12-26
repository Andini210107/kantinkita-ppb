import 'package:flutter/material.dart';

import '../../state/kantin_controller.dart';
import '../../theme/app_theme.dart';
import '../../widgets/kantin_top_bar.dart';
import '../../services/supabase_service.dart';

class SellerHoursScreen extends StatefulWidget {
  const SellerHoursScreen({super.key});

  @override
  State<SellerHoursScreen> createState() => _SellerHoursScreenState();
}

class _SellerHoursScreenState extends State<SellerHoursScreen> {
  final app = KantinController.instance;

  String? _replyingId;
  final _replyController = TextEditingController();

  List<Map<String, dynamic>> _reviews = [];
  bool _isLoadingReviews = true;
  String? _reviewError;
  bool _isSendingReply = false;

  String get _stallId =>
      app.myStall?.id ?? app.primaryStall.id;

  @override
  void initState() {
    super.initState();
    _loadReviews();
  }

  @override
  void dispose() {
    _replyController.dispose();
    super.dispose();
  }

  Future<void> _loadReviews() async {
    if (!mounted) return;

    setState(() {
      _isLoadingReviews = true;
      _reviewError = null;
    });

    try {
      final client = SupabaseService.clientOrNull;
      if (client == null) {
        throw Exception('Supabase belum terhubung.');
      }

      final response = await client
          .from('reviews')
          .select('*, foods(name)')
          .eq('stall_id', _stallId)
          .order('created_at', ascending: false);

      if (!mounted) return;

      setState(() {
        _reviews = List<Map<String, dynamic>>.from(response);
        _isLoadingReviews = false;
      });
    } catch (e) {
      if (!mounted) return;

      setState(() {
        _isLoadingReviews = false;
        _reviewError = e.toString().replaceFirst('Exception: ', '');
      });
    }
  }

  Future<void> _sendReply(Map<String, dynamic> review) async {
    final reply = _replyController.text.trim();

    if (reply.isEmpty || _isSendingReply) return;

    final client = SupabaseService.clientOrNull;
    if (client == null) {
      _showMessage('Supabase belum terhubung.');
      return;
    }

    setState(() => _isSendingReply = true);

    try {
      await client
          .from('reviews')
          .update({'seller_reply': reply})
          .eq('id', review['id'].toString())
          .eq('stall_id', _stallId);

      if (!mounted) return;

      _replyController.clear();

      setState(() {
        _replyingId = null;
        _isSendingReply = false;
      });

      await _loadReviews();

      if (!mounted) return;
      _showMessage('Balasan ulasan berhasil disimpan.');
    } catch (e) {
      if (!mounted) return;

      setState(() => _isSendingReply = false);

      _showMessage(
        'Gagal mengirim balasan: '
        '${e.toString().replaceFirst('Exception: ', '')}',
      );
    }
  }

  void _showMessage(String message) {
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(content: Text(message)),
    );
  }

  Future<void> _pickTime(String day, bool isOpening) async {
    final initial =
        isOpening ? app.openingHours[day]! : app.closingHours[day]!;

    final selected = await showTimePicker(
      context: context,
      initialTime: initial,
    );

    if (selected != null) {
      app.updateDayHours(
        day,
        isOpening ? selected : app.openingHours[day]!,
        isOpening ? app.closingHours[day]! : selected,
      );
    }
  }

  String _formatTime(TimeOfDay t) {
    final hour = t.hourOfPeriod == 0 ? 12 : t.hourOfPeriod;
    final hh = hour.toString().padLeft(2, '0');
    final mm = t.minute.toString().padLeft(2, '0');
    final period = t.period == DayPeriod.am ? 'AM' : 'PM';

    return '$hh:$mm $period';
  }

  String _foodName(Map<String, dynamic> review) {
    final food = review['foods'];

    if (food is Map && food['name'] != null) {
      return food['name'].toString();
    }

    if (food is List && food.isNotEmpty && food.first is Map) {
      return (food.first['name'] ?? 'Menu tidak diketahui').toString();
    }

    if (review['food_id'] == null) {
      return 'Ulasan lama';
    }

    return 'Menu tidak diketahui';
  }

  double _ratingOf(Map<String, dynamic> review) {
    return (review['rating'] as num?)?.toDouble() ?? 0;
  }

  double get _averageRating {
    if (_reviews.isEmpty) return 0;

    final total = _reviews.fold<double>(
      0,
      (sum, review) => sum + _ratingOf(review),
    );

    return total / _reviews.length;
  }

  int _countForRating(int star) {
    return _reviews.where((review) {
      return _ratingOf(review).round() == star;
    }).length;
  }

  String _formatReviewDate(dynamic value) {
    if (value == null) return '';

    final date = DateTime.tryParse(value.toString())?.toLocal();
    if (date == null) return '';

    final day = date.day.toString().padLeft(2, '0');
    final month = date.month.toString().padLeft(2, '0');
    final year = date.year.toString();

    final hour = date.hour.toString().padLeft(2, '0');
    final minute = date.minute.toString().padLeft(2, '0');

    return '$day/$month/$year • $hour:$minute';
  }

  @override
  Widget build(BuildContext context) {
    return AnimatedBuilder(
      animation: app,
      builder: (context, _) {
        final isOpen = app.primaryStall.isOpen;

        return Scaffold(
          backgroundColor: AppTheme.background,
          appBar: const KantinTopBar(
            showBackButton: true,
            modeBadge: 'Mode Penjual',
          ),
          body: RefreshIndicator(
            onRefresh: _loadReviews,
            child: ListView(
              physics: const AlwaysScrollableScrollPhysics(),
              padding: const EdgeInsets.fromLTRB(16, 16, 16, 28),
              children: [
                const Text(
                  'Jam Operasional & Ulasan',
                  style: TextStyle(
                    fontSize: 24,
                    fontWeight: FontWeight.w800,
                    color: AppTheme.text,
                    letterSpacing: -0.4,
                  ),
                ),
                const SizedBox(height: 4),
                const Text(
                  'Kelola status buka stan dan pantau kepuasan mahasiswa.',
                  style: TextStyle(
                    fontSize: 13.5,
                    color: AppTheme.textSecondary,
                  ),
                ),
                const SizedBox(height: 16),

                // Status Stan
                Container(
                  padding: const EdgeInsets.all(14),
                  decoration: BoxDecoration(
                    color: AppTheme.surface,
                    borderRadius: BorderRadius.circular(14),
                    border: Border.all(color: AppTheme.border),
                    boxShadow: AppTheme.cardShadow,
                  ),
                  child: Row(
                    children: [
                      Container(
                        width: 44,
                        height: 44,
                        decoration: BoxDecoration(
                          color: isOpen
                              ? AppTheme.primaryFixed
                              : AppTheme.surfaceSubtle,
                          borderRadius: BorderRadius.circular(12),
                        ),
                        child: Icon(
                          Icons.storefront,
                          color: isOpen
                              ? AppTheme.primary
                              : AppTheme.textSecondary,
                        ),
                      ),
                      const SizedBox(width: 12),
                      Expanded(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            const Text(
                              'Status Stan Saat Ini',
                              style: TextStyle(
                                fontSize: 11,
                                fontWeight: FontWeight.w700,
                                color: AppTheme.textSecondary,
                              ),
                            ),
                            const SizedBox(height: 2),
                            Row(
                              children: [
                                Container(
                                  width: 9,
                                  height: 9,
                                  decoration: BoxDecoration(
                                    color: isOpen
                                        ? AppTheme.primary
                                        : AppTheme.textSecondary,
                                    shape: BoxShape.circle,
                                  ),
                                ),
                                const SizedBox(width: 6),
                                Text(
                                  isOpen
                                      ? 'Buka Sekarang'
                                      : 'Tutup Sementara',
                                  style: const TextStyle(
                                    fontSize: 15.5,
                                    fontWeight: FontWeight.w700,
                                    color: AppTheme.text,
                                  ),
                                ),
                              ],
                            ),
                          ],
                        ),
                      ),
                      Switch(
                        value: isOpen,
                        onChanged: (v) async {
                          try {
                            await app.updateStallStatusRemote(v);

                            if (!context.mounted) return;

                            ScaffoldMessenger.of(context).showSnackBar(
                              SnackBar(
                                content: Text(
                                  v
                                      ? 'Stan dibuka untuk menerima pesanan.'
                                      : 'Stan ditutup sementara.',
                                ),
                              ),
                            );
                          } catch (e) {
                            if (!context.mounted) return;

                            ScaffoldMessenger.of(context).showSnackBar(
                              SnackBar(
                                content: Text(
                                  'Gagal mengubah status stan: $e',
                                ),
                              ),
                            );
                          }
                        },
                      ),
                    ],
                  ),
                ),
                const SizedBox(height: 14),

                // Jadwal Buka-Tutup Harian
                Container(
                  padding: const EdgeInsets.all(16),
                  decoration: BoxDecoration(
                    color: AppTheme.surface,
                    borderRadius: BorderRadius.circular(14),
                    border: Border.all(color: AppTheme.border),
                    boxShadow: AppTheme.cardShadow,
                  ),
                  child: Column(
                    children: [
                      Row(
                        mainAxisAlignment: MainAxisAlignment.spaceBetween,
                        children: [
                          const Row(
                            children: [
                              Icon(
                                Icons.schedule,
                                color: AppTheme.primary,
                                size: 20,
                              ),
                              SizedBox(width: 8),
                              Text(
                                'Jadwal Buka-Tutup Harian',
                                style: TextStyle(
                                  fontSize: 15,
                                  fontWeight: FontWeight.w700,
                                  color: AppTheme.text,
                                ),
                              ),
                            ],
                          ),
                          Container(
                            padding: const EdgeInsets.symmetric(
                              horizontal: 10,
                              vertical: 4,
                            ),
                            decoration: BoxDecoration(
                              color: AppTheme.surfaceSubtle,
                              borderRadius: BorderRadius.circular(999),
                            ),
                            child: const Text(
                              'Senin - Sabtu',
                              style: TextStyle(
                                fontSize: 10.5,
                                fontWeight: FontWeight.w700,
                                color: AppTheme.textSecondary,
                              ),
                            ),
                          ),
                        ],
                      ),
                      const SizedBox(height: 12),
                      ...app.openingHours.keys.map((day) {
                        final open = app.openingHours[day]!;
                        final close = app.closingHours[day]!;

                        return Container(
                          padding: const EdgeInsets.symmetric(vertical: 8),
                          decoration: BoxDecoration(
                            border: day == 'Sabtu'
                                ? null
                                : const Border(
                                    bottom: BorderSide(
                                      color: AppTheme.surfaceSubtle,
                                    ),
                                  ),
                          ),
                          child: Row(
                            mainAxisAlignment: MainAxisAlignment.spaceBetween,
                            children: [
                              SizedBox(
                                width: 72,
                                child: Text(
                                  day,
                                  style: const TextStyle(
                                    fontSize: 13.5,
                                    fontWeight: FontWeight.w700,
                                    color: AppTheme.text,
                                  ),
                                ),
                              ),
                              Row(
                                children: [
                                  _timeChip(
                                    _formatTime(open),
                                    () => _pickTime(day, true),
                                  ),
                                  const Padding(
                                    padding:
                                        EdgeInsets.symmetric(horizontal: 6),
                                    child: Text(
                                      '-',
                                      style: TextStyle(
                                        color: AppTheme.textSecondary,
                                      ),
                                    ),
                                  ),
                                  _timeChip(
                                    _formatTime(close),
                                    () => _pickTime(day, false),
                                  ),
                                ],
                              ),
                            ],
                          ),
                        );
                      }),
                      const SizedBox(height: 14),
                      ElevatedButton.icon(
                        onPressed: () async {
                          try {
                            await app.saveDayHoursToSupabase();

                            if (!context.mounted) return;

                            ScaffoldMessenger.of(context).showSnackBar(
                              const SnackBar(
                                content: Text('Jadwal berhasil disimpan.'),
                              ),
                            );
                          } catch (e) {
                            if (!context.mounted) return;

                            ScaffoldMessenger.of(context).showSnackBar(
                              SnackBar(
                                content: Text(
                                  'Gagal menyimpan jadwal: $e',
                                ),
                              ),
                            );
                          }
                        },
                        icon: const Icon(Icons.save_outlined),
                        label: const Text('Simpan Jadwal'),
                      ),
                    ],
                  ),
                ),
                const SizedBox(height: 20),

                // Header Ulasan
                Row(
                  mainAxisAlignment: MainAxisAlignment.spaceBetween,
                  children: [
                    const Text(
                      'Ulasan Pembeli',
                      style: TextStyle(
                        fontSize: 17,
                        fontWeight: FontWeight.w700,
                        color: AppTheme.text,
                      ),
                    ),
                    Text(
                      '${_reviews.length} Ulasan',
                      style: const TextStyle(
                        fontSize: 12.5,
                        fontWeight: FontWeight.w700,
                        color: AppTheme.primary,
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 12),

                // Ringkasan Rating Dinamis
                _ratingSummaryCard(),

                const SizedBox(height: 14),

                if (_isLoadingReviews)
                  const Padding(
                    padding: EdgeInsets.all(28),
                    child: Center(
                      child: CircularProgressIndicator(),
                    ),
                  )
                else if (_reviewError != null)
                  _reviewErrorCard()
                else if (_reviews.isEmpty)
                  _emptyReviewsCard()
                else
                  ..._reviews.map(_reviewCard),
              ],
            ),
          ),
        );
      },
    );
  }

  Widget _ratingSummaryCard() {
    final average = _averageRating;
    final total = _reviews.length;

    return Container(
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: AppTheme.surface,
        borderRadius: BorderRadius.circular(14),
        border: Border.all(color: AppTheme.border),
        boxShadow: AppTheme.cardShadow,
      ),
      child: Row(
        children: [
          Expanded(
            flex: 5,
            child: Container(
              padding: const EdgeInsets.only(right: 12),
              decoration: const BoxDecoration(
                border: Border(
                  right: BorderSide(
                    color: AppTheme.surfaceSubtle,
                  ),
                ),
              ),
              child: Column(
                children: [
                  Row(
                    mainAxisAlignment: MainAxisAlignment.center,
                    crossAxisAlignment: CrossAxisAlignment.baseline,
                    textBaseline: TextBaseline.alphabetic,
                    children: [
                      Text(
                        average.toStringAsFixed(1),
                        style: const TextStyle(
                          fontSize: 30,
                          fontWeight: FontWeight.w800,
                          color: AppTheme.text,
                        ),
                      ),
                      const Text(
                        '/5.0',
                        style: TextStyle(
                          fontSize: 13,
                          color: AppTheme.textSecondary,
                        ),
                      ),
                    ],
                  ),
                  const SizedBox(height: 4),
                  Row(
                    mainAxisAlignment: MainAxisAlignment.center,
                    children: List.generate(5, (index) {
                      final starValue = index + 1;

                      return Icon(
                        average >= starValue
                            ? Icons.star
                            : average >= starValue - 0.5
                                ? Icons.star_half
                                : Icons.star_border,
                        size: 16,
                        color: AppTheme.primary,
                      );
                    }),
                  ),
                  const SizedBox(height: 4),
                  Text(
                    total == 0
                        ? 'Belum ada rating'
                        : 'Dari $total ulasan',
                    textAlign: TextAlign.center,
                    style: const TextStyle(
                      fontSize: 11.5,
                      color: AppTheme.textSecondary,
                    ),
                  ),
                ],
              ),
            ),
          ),
          const SizedBox(width: 14),
          Expanded(
            flex: 7,
            child: Column(
              children: List.generate(5, (index) {
                final star = 5 - index;
                final count = _countForRating(star);
                final percentage = total == 0 ? 0.0 : count / total;

                return _ratingBar(
                  star,
                  percentage,
                  '$count',
                );
              }),
            ),
          ),
        ],
      ),
    );
  }

  Widget _reviewErrorCard() {
    return Container(
      padding: const EdgeInsets.all(20),
      decoration: BoxDecoration(
        color: AppTheme.surface,
        borderRadius: BorderRadius.circular(14),
        border: Border.all(color: AppTheme.border),
      ),
      child: Column(
        children: [
          const Icon(
            Icons.error_outline,
            size: 36,
            color: Colors.red,
          ),
          const SizedBox(height: 8),
          const Text(
            'Gagal Memuat Ulasan',
            style: TextStyle(
              fontWeight: FontWeight.w700,
              color: AppTheme.text,
            ),
          ),
          const SizedBox(height: 6),
          Text(
            _reviewError ?? '',
            textAlign: TextAlign.center,
            style: const TextStyle(
              fontSize: 12,
              color: AppTheme.textSecondary,
            ),
          ),
          const SizedBox(height: 12),
          OutlinedButton.icon(
            onPressed: _loadReviews,
            icon: const Icon(Icons.refresh),
            label: const Text('Coba Lagi'),
          ),
        ],
      ),
    );
  }

  Widget _emptyReviewsCard() {
    return Container(
      padding: const EdgeInsets.all(28),
      decoration: BoxDecoration(
        color: AppTheme.surface,
        borderRadius: BorderRadius.circular(14),
        border: Border.all(color: AppTheme.border),
      ),
      child: const Column(
        children: [
          Icon(
            Icons.rate_review_outlined,
            size: 40,
            color: AppTheme.textMuted,
          ),
          SizedBox(height: 10),
          Text(
            'Belum Ada Ulasan',
            style: TextStyle(
              fontWeight: FontWeight.w700,
              color: AppTheme.text,
            ),
          ),
          SizedBox(height: 4),
          Text(
            'Ulasan pembeli akan muncul di sini setelah pesanan selesai dan pembeli memberikan rating.',
            textAlign: TextAlign.center,
            style: TextStyle(
              fontSize: 12,
              color: AppTheme.textSecondary,
              height: 1.4,
            ),
          ),
        ],
      ),
    );
  }

  Widget _timeChip(String label, VoidCallback onTap) {
    return InkWell(
      onTap: onTap,
      borderRadius: BorderRadius.circular(8),
      child: Container(
        padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 6),
        decoration: BoxDecoration(
          color: AppTheme.surfaceSubtle,
          borderRadius: BorderRadius.circular(8),
          border: Border.all(color: AppTheme.border),
        ),
        child: Row(
          mainAxisSize: MainAxisSize.min,
          children: [
            Text(
              label,
              style: const TextStyle(
                fontSize: 11.5,
                fontWeight: FontWeight.w600,
                color: AppTheme.text,
              ),
            ),
            const SizedBox(width: 5),
            const Icon(
              Icons.access_time,
              size: 13,
              color: AppTheme.textMuted,
            ),
          ],
        ),
      ),
    );
  }

  Widget _ratingBar(int star, double pct, String countText) {
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 2.5),
      child: Row(
        children: [
          SizedBox(
            width: 12,
            child: Text(
              '$star',
              style: const TextStyle(
                fontSize: 10.5,
                fontWeight: FontWeight.w700,
                color: AppTheme.text,
              ),
            ),
          ),
          const SizedBox(width: 6),
          Expanded(
            child: ClipRRect(
              borderRadius: BorderRadius.circular(999),
              child: LinearProgressIndicator(
                value: pct,
                minHeight: 7,
                backgroundColor: AppTheme.surfaceSubtle,
                color: AppTheme.primary,
              ),
            ),
          ),
          const SizedBox(width: 8),
          SizedBox(
            width: 28,
            child: Text(
              countText,
              textAlign: TextAlign.right,
              style: const TextStyle(
                fontSize: 11,
                color: AppTheme.textSecondary,
              ),
            ),
          ),
        ],
      ),
    );
  }

  Widget _reviewCard(Map<String, dynamic> review) {
    final reviewId = review['id'].toString();
    final isReplying = _replyingId == reviewId;

    final reviewerName =
        (review['buyer_name'] ?? 'Pembeli').toString();

    final initials = reviewerName.trim().isEmpty
        ? 'P'
        : reviewerName
            .trim()
            .split(RegExp(r'\s+'))
            .take(2)
            .map((word) => word.isNotEmpty ? word[0] : '')
            .join()
            .toUpperCase();

    final rating = _ratingOf(review);
    final comment = (review['comment'] ?? '').toString();
    final reply = (review['seller_reply'] ?? '').toString();

    return Container(
      margin: const EdgeInsets.only(bottom: 12),
      padding: const EdgeInsets.all(14),
      decoration: BoxDecoration(
        color: AppTheme.surface,
        borderRadius: BorderRadius.circular(14),
        border: Border.all(color: AppTheme.border),
        boxShadow: AppTheme.cardShadow,
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              CircleAvatar(
                radius: 18,
                backgroundColor: AppTheme.primaryFixed,
                child: Text(
                  initials,
                  style: const TextStyle(
                    fontSize: 12.5,
                    fontWeight: FontWeight.w800,
                    color: AppTheme.primary,
                  ),
                ),
              ),
              const SizedBox(width: 10),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      reviewerName,
                      style: const TextStyle(
                        fontSize: 14,
                        fontWeight: FontWeight.w700,
                        color: AppTheme.text,
                      ),
                    ),
                    Text(
                      _formatReviewDate(review['created_at']),
                      style: const TextStyle(
                        fontSize: 11.5,
                        color: AppTheme.textSecondary,
                      ),
                    ),
                  ],
                ),
              ),
              Container(
                padding: const EdgeInsets.symmetric(
                  horizontal: 8,
                  vertical: 3,
                ),
                decoration: BoxDecoration(
                  color: AppTheme.primaryFixed,
                  borderRadius: BorderRadius.circular(999),
                ),
                child: Row(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    const Icon(
                      Icons.star,
                      size: 13,
                      color: AppTheme.primary,
                    ),
                    const SizedBox(width: 3),
                    Text(
                      rating.toStringAsFixed(1),
                      style: const TextStyle(
                        fontSize: 11,
                        fontWeight: FontWeight.w700,
                        color: AppTheme.primary,
                      ),
                    ),
                  ],
                ),
              ),
            ],
          ),
          const SizedBox(height: 10),

          // Nama makanan yang diulas
          Container(
            padding: const EdgeInsets.symmetric(
              horizontal: 10,
              vertical: 6,
            ),
            decoration: BoxDecoration(
              color: AppTheme.primaryFixed,
              borderRadius: BorderRadius.circular(7),
            ),
            child: Row(
              mainAxisSize: MainAxisSize.min,
              children: [
                const Icon(
                  Icons.restaurant,
                  size: 14,
                  color: AppTheme.primary,
                ),
                const SizedBox(width: 6),
                Flexible(
                  child: Text(
                    _foodName(review),
                    style: const TextStyle(
                      fontSize: 11.5,
                      fontWeight: FontWeight.w700,
                      color: AppTheme.primary,
                    ),
                  ),
                ),
              ],
            ),
          ),
          const SizedBox(height: 8),

          Text(
            comment.isEmpty ? 'Pembeli tidak menambahkan komentar.' : comment,
            style: const TextStyle(
              fontSize: 13.5,
              color: AppTheme.text,
              height: 1.4,
            ),
          ),

          if (reply.isNotEmpty) ...[
            const SizedBox(height: 10),
            Container(
              width: double.infinity,
              padding: const EdgeInsets.all(10),
              decoration: BoxDecoration(
                color: AppTheme.surfaceSubtle,
                borderRadius: BorderRadius.circular(8),
                border: const Border(
                  left: BorderSide(
                    color: AppTheme.primary,
                    width: 3,
                  ),
                ),
              ),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  const Text(
                    'Balasan Anda:',
                    style: TextStyle(
                      fontSize: 11,
                      fontWeight: FontWeight.w700,
                      color: AppTheme.primary,
                    ),
                  ),
                  const SizedBox(height: 2),
                  Text(
                    reply,
                    style: const TextStyle(
                      fontSize: 12.5,
                      color: AppTheme.text,
                    ),
                  ),
                ],
              ),
            ),
          ] else if (isReplying) ...[
            const SizedBox(height: 10),
            TextField(
              controller: _replyController,
              maxLines: 2,
              decoration: InputDecoration(
                hintText: 'Tulis balasan untuk $reviewerName...',
                border: OutlineInputBorder(
                  borderRadius: BorderRadius.circular(10),
                ),
              ),
            ),
            const SizedBox(height: 8),
            Row(
              mainAxisAlignment: MainAxisAlignment.end,
              children: [
                TextButton(
                  onPressed: _isSendingReply
                      ? null
                      : () {
                          _replyController.clear();
                          setState(() => _replyingId = null);
                        },
                  child: const Text('Batal'),
                ),
                const SizedBox(width: 6),
                FilledButton(
                  style: FilledButton.styleFrom(
                    backgroundColor: AppTheme.primary,
                  ),
                  onPressed: _isSendingReply
                      ? null
                      : () => _sendReply(review),
                  child: _isSendingReply
                      ? const SizedBox(
                          width: 16,
                          height: 16,
                          child: CircularProgressIndicator(
                            strokeWidth: 2,
                            color: Colors.white,
                          ),
                        )
                      : const Text('Kirim Balasan'),
                ),
              ],
            ),
          ] else ...[
            const SizedBox(height: 8),
            Align(
              alignment: Alignment.centerRight,
              child: OutlinedButton.icon(
                style: OutlinedButton.styleFrom(
                  minimumSize: const Size(0, 36),
                  padding: const EdgeInsets.symmetric(horizontal: 12),
                ),
                onPressed: () {
                  _replyController.clear();
                  setState(() => _replyingId = reviewId);
                },
                icon: const Icon(Icons.reply, size: 16),
                label: const Text('Balas Ulasan'),
              ),
            ),
          ],
        ],
      ),
    );
  }
}