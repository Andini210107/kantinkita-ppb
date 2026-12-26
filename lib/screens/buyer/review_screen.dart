import 'package:flutter/material.dart';

import '../../models/order.dart';
import '../../services/review_service.dart';
import '../../theme/app_theme.dart';
import '../../widgets/kantin_top_bar.dart';

class ReviewScreen extends StatefulWidget {
  final OrderModel order;

  const ReviewScreen({
    super.key,
    required this.order,
  });

  @override
  State<ReviewScreen> createState() => _ReviewScreenState();
}

class _ReviewScreenState extends State<ReviewScreen> {
  bool isLoading = true;
  String? loadError;

  final Map<String, Map<String, dynamic>> submittedReviews = {};

  @override
  void initState() {
    super.initState();
    _loadReviews();
  }

  Future<void> _loadReviews() async {
    try {
      final reviews = await ReviewService.fetchFoodReviewsForOrder(
        widget.order.id,
      );

      if (!mounted) return;

      submittedReviews.clear();

      for (final review in reviews) {
        final foodId = (review['food_id'] ?? '').toString();

        if (foodId.isNotEmpty) {
          submittedReviews[foodId] = review;
        }
      }

      setState(() {
        isLoading = false;
        loadError = null;
      });
    } catch (e) {
      if (!mounted) return;

      setState(() {
        isLoading = false;
        loadError = e.toString().replaceFirst('Exception: ', '');
      });
    }
  }

  void _onReviewSubmitted(
    String foodId,
    Map<String, dynamic> review,
  ) {
    setState(() {
      submittedReviews[foodId] = review;
    });
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: AppTheme.background,
      appBar: const KantinTopBar(showBackButton: true),
      body: isLoading
          ? const Center(
              child: CircularProgressIndicator(),
            )
          : loadError != null
              ? _buildError()
              : _buildContent(),
    );
  }

  Widget _buildError() {
    return Center(
      child: Padding(
        padding: const EdgeInsets.all(24),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            const Icon(
              Icons.error_outline,
              color: AppTheme.primary,
              size: 42,
            ),
            const SizedBox(height: 12),
            const Text(
              'Gagal memuat ulasan',
              style: TextStyle(
                fontSize: 17,
                fontWeight: FontWeight.w800,
                color: AppTheme.text,
              ),
            ),
            const SizedBox(height: 6),
            Text(
              loadError!,
              textAlign: TextAlign.center,
              style: const TextStyle(
                fontSize: 12,
                color: AppTheme.textSecondary,
              ),
            ),
            const SizedBox(height: 14),
            ElevatedButton(
              onPressed: () {
                setState(() {
                  isLoading = true;
                  loadError = null;
                });
                _loadReviews();
              },
              child: const Text('Coba Lagi'),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildContent() {
    final items = widget.order.items;

    final reviewedCount = items.where((item) {
      return submittedReviews.containsKey(item.food.id);
    }).length;

    return ListView(
      padding: const EdgeInsets.all(16),
      children: [
        Container(
          padding: const EdgeInsets.all(18),
          decoration: BoxDecoration(
            color: AppTheme.surface,
            borderRadius: BorderRadius.circular(16),
            border: Border.all(color: AppTheme.border),
            boxShadow: AppTheme.cardShadow,
          ),
          child: Column(
            children: [
              Container(
                width: 58,
                height: 58,
                decoration: BoxDecoration(
                  color: AppTheme.badgeRedTint,
                  borderRadius: BorderRadius.circular(17),
                ),
                child: const Icon(
                  Icons.rate_review_outlined,
                  size: 31,
                  color: AppTheme.primary,
                ),
              ),
              const SizedBox(height: 12),
              const Text(
                'Bagaimana makananmu?',
                textAlign: TextAlign.center,
                style: TextStyle(
                  fontSize: 20,
                  fontWeight: FontWeight.w800,
                  color: AppTheme.text,
                ),
              ),
              const SizedBox(height: 5),
              Text(
                'Pesanan #${widget.order.id}',
                textAlign: TextAlign.center,
                style: const TextStyle(
                  fontSize: 12,
                  color: AppTheme.textSecondary,
                ),
              ),
              const SizedBox(height: 14),
              Text(
                '$reviewedCount dari ${items.length} menu sudah diulas',
                style: const TextStyle(
                  fontSize: 12.5,
                  fontWeight: FontWeight.w700,
                  color: AppTheme.primary,
                ),
              ),
              const SizedBox(height: 9),
              ClipRRect(
                borderRadius: BorderRadius.circular(20),
                child: LinearProgressIndicator(
                  value: items.isEmpty ? 0 : reviewedCount / items.length,
                  minHeight: 7,
                  backgroundColor: AppTheme.surfaceSubtle,
                  valueColor: const AlwaysStoppedAnimation<Color>(
                    AppTheme.primary,
                  ),
                ),
              ),
            ],
          ),
        ),
        const SizedBox(height: 18),
        const Text(
          'Ulasan Setiap Menu',
          style: TextStyle(
            fontSize: 17,
            fontWeight: FontWeight.w800,
            color: AppTheme.text,
          ),
        ),
        const SizedBox(height: 10),
        ...items.map((item) {
          final foodId = item.food.id;
          final existingReview = submittedReviews[foodId];

          return Padding(
            padding: const EdgeInsets.only(bottom: 14),
            child: _FoodReviewCard(
              key: ValueKey('${widget.order.id}-$foodId'),
              order: widget.order,
              foodId: foodId,
              foodName: item.food.name,
              quantity: item.quantity,
              existingReview: existingReview,
              onSubmitted: (review) {
                _onReviewSubmitted(foodId, review);
              },
            ),
          );
        }),
        const SizedBox(height: 12),
        if (reviewedCount == items.length)
          Container(
            padding: const EdgeInsets.all(15),
            decoration: BoxDecoration(
              color: AppTheme.greenTint,
              borderRadius: BorderRadius.circular(12),
              border: Border.all(color: AppTheme.green),
            ),
            child: const Row(
              children: [
                Icon(
                  Icons.check_circle,
                  color: AppTheme.green,
                ),
                SizedBox(width: 10),
                Expanded(
                  child: Text(
                    'Semua menu dalam pesanan ini sudah berhasil diulas. Terima kasih!',
                    style: TextStyle(
                      fontSize: 13,
                      fontWeight: FontWeight.w600,
                      color: AppTheme.text,
                    ),
                  ),
                ),
              ],
            ),
          ),
      ],
    );
  }
}

class _FoodReviewCard extends StatefulWidget {
  final OrderModel order;
  final String foodId;
  final String foodName;
  final int quantity;
  final Map<String, dynamic>? existingReview;
  final ValueChanged<Map<String, dynamic>> onSubmitted;

  const _FoodReviewCard({
    super.key,
    required this.order,
    required this.foodId,
    required this.foodName,
    required this.quantity,
    required this.existingReview,
    required this.onSubmitted,
  });

  @override
  State<_FoodReviewCard> createState() => _FoodReviewCardState();
}

class _FoodReviewCardState extends State<_FoodReviewCard> {
  double rating = 5;
  final commentController = TextEditingController();

  bool isSubmitting = false;
  Map<String, dynamic>? submittedReview;

  bool get isReviewed => submittedReview != null;

  @override
  void initState() {
    super.initState();
    submittedReview = widget.existingReview;
  }

  @override
  void didUpdateWidget(covariant _FoodReviewCard oldWidget) {
    super.didUpdateWidget(oldWidget);

    if (oldWidget.existingReview != widget.existingReview) {
      submittedReview = widget.existingReview;
    }
  }

  @override
  void dispose() {
    commentController.dispose();
    super.dispose();
  }

  Future<void> _submit() async {
    if (isSubmitting || isReviewed) return;

    if (widget.foodId.trim().isEmpty) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text('ID makanan tidak ditemukan.'),
        ),
      );
      return;
    }

    setState(() => isSubmitting = true);

    try {
      await ReviewService.submitFoodReview(
        stallId: widget.order.stallId,
        orderId: widget.order.id,
        foodId: widget.foodId,
        buyerName: widget.order.buyerName,
        rating: rating,
        comment: commentController.text.trim(),
      );

      final review = {
        'food_id': widget.foodId,
        'rating': rating.round(),
        'comment': commentController.text.trim(),
        'seller_reply': null,
        'created_at': DateTime.now().toIso8601String(),
      };

      if (!mounted) return;

      setState(() {
        submittedReview = review;
      });

      widget.onSubmitted(review);

      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text('Ulasan ${widget.foodName} berhasil disimpan.'),
        ),
      );
    } catch (e) {
      if (!mounted) return;

      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text(
            'Gagal menyimpan ulasan: '
            '${e.toString().replaceFirst('Exception: ', '')}',
          ),
          backgroundColor: Colors.red,
        ),
      );
    } finally {
      if (mounted) {
        setState(() => isSubmitting = false);
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    if (isReviewed) {
      return _buildReviewedCard();
    }

    return Container(
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: AppTheme.surface,
        borderRadius: BorderRadius.circular(16),
        border: Border.all(color: AppTheme.border),
        boxShadow: AppTheme.cardShadow,
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Row(
            children: [
              Container(
                width: 38,
                height: 38,
                decoration: BoxDecoration(
                  color: AppTheme.badgeRedTint,
                  borderRadius: BorderRadius.circular(11),
                ),
                child: const Icon(
                  Icons.restaurant,
                  color: AppTheme.primary,
                  size: 20,
                ),
              ),
              const SizedBox(width: 10),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      widget.foodName,
                      style: const TextStyle(
                        fontSize: 14.5,
                        fontWeight: FontWeight.w800,
                        color: AppTheme.text,
                      ),
                    ),
                    Text(
                      '${widget.quantity} porsi',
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
                  horizontal: 9,
                  vertical: 5,
                ),
                decoration: BoxDecoration(
                  color: AppTheme.badgeRedTint,
                  borderRadius: BorderRadius.circular(999),
                ),
                child: const Text(
                  'Belum diulas',
                  style: TextStyle(
                    fontSize: 10,
                    fontWeight: FontWeight.w700,
                    color: AppTheme.primary,
                  ),
                ),
              ),
            ],
          ),
          const Divider(height: 26),
          const Text(
            'Berikan Rating',
            textAlign: TextAlign.center,
            style: TextStyle(
              fontWeight: FontWeight.w700,
              color: AppTheme.text,
            ),
          ),
          const SizedBox(height: 6),
          Row(
            mainAxisAlignment: MainAxisAlignment.center,
            children: List.generate(
              5,
              (index) => IconButton(
                onPressed: isSubmitting
                    ? null
                    : () {
                        setState(() {
                          rating = index + 1.0;
                        });
                      },
                iconSize: 32,
                color: index < rating
                    ? AppTheme.primary
                    : AppTheme.borderStrong,
                icon: const Icon(Icons.star),
              ),
            ),
          ),
          Text(
            '${rating.toInt()} dari 5 bintang',
            textAlign: TextAlign.center,
            style: const TextStyle(
              fontSize: 12,
              fontWeight: FontWeight.w600,
              color: AppTheme.textSecondary,
            ),
          ),
          const SizedBox(height: 16),
          const Text(
            'Komentar',
            style: TextStyle(
              fontWeight: FontWeight.w700,
              color: AppTheme.text,
            ),
          ),
          const SizedBox(height: 8),
          TextField(
            controller: commentController,
            maxLines: 3,
            enabled: !isSubmitting,
            decoration: const InputDecoration(
              hintText: 'Ceritakan pendapatmu tentang makanan ini...',
            ),
          ),
          const SizedBox(height: 14),
          ElevatedButton(
            onPressed: isSubmitting ? null : _submit,
            child: isSubmitting
                ? const SizedBox(
                    height: 19,
                    width: 19,
                    child: CircularProgressIndicator(
                      strokeWidth: 2,
                    ),
                  )
                : const Text('Kirim Ulasan Menu'),
          ),
        ],
      ),
    );
  }

  Widget _buildReviewedCard() {
    final review = submittedReview!;
    final reviewRating = (review['rating'] as num?)?.toInt() ?? 0;
    final comment = (review['comment'] ?? '').toString();
    final sellerReply = (review['seller_reply'] ?? '').toString();

    return Container(
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: AppTheme.surface,
        borderRadius: BorderRadius.circular(16),
        border: Border.all(color: AppTheme.green),
        boxShadow: AppTheme.cardShadow,
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              const Icon(
                Icons.check_circle,
                color: AppTheme.green,
                size: 21,
              ),
              const SizedBox(width: 8),
              Expanded(
                child: Text(
                  widget.foodName,
                  style: const TextStyle(
                    fontSize: 14.5,
                    fontWeight: FontWeight.w800,
                    color: AppTheme.text,
                  ),
                ),
              ),
              const Text(
                'Sudah diulas',
                style: TextStyle(
                  fontSize: 10.5,
                  fontWeight: FontWeight.w700,
                  color: AppTheme.green,
                ),
              ),
            ],
          ),
          const SizedBox(height: 10),
          Row(
            children: List.generate(
              5,
              (index) => Icon(
                Icons.star,
                size: 19,
                color: index < reviewRating
                    ? AppTheme.primary
                    : AppTheme.borderStrong,
              ),
            ),
          ),
          if (comment.isNotEmpty) ...[
            const SizedBox(height: 8),
            Text(
              comment,
              style: const TextStyle(
                fontSize: 13,
                color: AppTheme.text,
                height: 1.4,
              ),
            ),
          ],
          if (sellerReply.isNotEmpty) ...[
            const SizedBox(height: 12),
            Container(
              width: double.infinity,
              padding: const EdgeInsets.all(12),
              decoration: BoxDecoration(
                color: AppTheme.background,
                borderRadius: BorderRadius.circular(10),
              ),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  const Text(
                    'Balasan Penjual',
                    style: TextStyle(
                      fontSize: 12,
                      fontWeight: FontWeight.w800,
                      color: AppTheme.primary,
                    ),
                  ),
                  const SizedBox(height: 5),
                  Text(
                    sellerReply,
                    style: const TextStyle(
                      fontSize: 12.5,
                      color: AppTheme.text,
                      height: 1.4,
                    ),
                  ),
                ],
              ),
            ),
          ],
        ],
      ),
    );
  }
}