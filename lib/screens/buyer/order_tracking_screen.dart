import 'package:flutter/material.dart';

import '../../models/order.dart';
import '../../state/kantin_controller.dart';
import '../../theme/app_theme.dart';
import '../../widgets/kantin_top_bar.dart';
import '../../widgets/pickup_barcode.dart';
import 'review_screen.dart';

class OrderTrackingScreen extends StatelessWidget {
  final OrderModel? order;

  const OrderTrackingScreen({super.key, this.order});

  @override
  Widget build(BuildContext context) {
    final app = KantinController.instance;

    return AnimatedBuilder(
      animation: app,
      builder: (context, _) {
        OrderModel? target = order;

        if (order != null) {
          for (final item in app.orders) {
            if (item.id == order!.id) {
              target = item;
              break;
            }
          }
        } else {
          target = app.activeOrder;
        }

        return Scaffold(
          backgroundColor: AppTheme.background,
          appBar: KantinTopBar(
            showBackButton: true,
            cartCount: app.cartCount,
          ),
          body: target == null
              ? const Center(
                  child: Text(
                    'Belum ada pesanan untuk dilacak.',
                    style: TextStyle(color: AppTheme.textSecondary),
                  ),
                )
              : OrderTrackingView(
                  key: ValueKey(target.id),
                  order: target,
                ),
        );
      },
    );
  }
}

class OrderTrackingView extends StatefulWidget {
  final OrderModel order;

  const OrderTrackingView({
    super.key,
    required this.order,
  });

  @override
  State<OrderTrackingView> createState() => _OrderTrackingViewState();
}

class _OrderTrackingViewState extends State<OrderTrackingView> {
  final app = KantinController.instance;
  bool _isUpdating = false;

  OrderModel get order => widget.order;

  static const List<Map<String, String>> _steps = [
    {
      'status': 'Menunggu Konfirmasi',
      'subtitle': 'Pesanan sedang menunggu konfirmasi penjual.',
    },
    {
      'status': 'Diproses',
      'subtitle': 'Penjual sedang menyiapkan pesananmu.',
    },
    {
      'status': 'Siap Diambil',
      'subtitle': 'Pesanan sudah siap diambil di stan.',
    },
    {
      'status': 'Selesai',
      'subtitle': 'Pesanan telah selesai diambil.',
    },
  ];

  int get _activeIndex {
    if (order.status == 'Dibatalkan') return -1;

    final index = _steps.indexWhere(
      (step) => step['status'] == order.status,
    );

    if (order.status == 'Pesanan Diterima') return 0;
    if (order.status == 'Sedang Disiapkan') return 1;

    return index < 0 ? 0 : index;
  }

  bool get _isDone => order.status == 'Selesai';
  bool get _isCancelled => order.status == 'Dibatalkan';

  Future<void> _confirmPickup() async {
    if (_isUpdating || _isDone || _isCancelled) return;

    if (order.status != 'Siap Diambil') {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text(
            'Pesanan belum siap diambil. Tunggu konfirmasi penjual.',
          ),
        ),
      );
      return;
    }

    setState(() => _isUpdating = true);

    try {
      await app.updateOrderStatusRemote(
        orderId: order.id,
        status: 'Selesai',
      );

      if (!mounted) return;

      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text('Pesanan berhasil dikonfirmasi telah diambil.'),
        ),
      );
    } catch (e) {
      if (!mounted) return;

      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text(
            'Gagal memperbarui pesanan: '
            '${e.toString().replaceFirst('Exception: ', '')}',
          ),
        ),
      );
    } finally {
      if (mounted) {
        setState(() => _isUpdating = false);
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    final hh = order.createdAt.hour.toString().padLeft(2, '0');
    final mm = order.createdAt.minute.toString().padLeft(2, '0');

    return ListView(
      padding: const EdgeInsets.fromLTRB(16, 16, 16, 28),
      children: [
        // Header: ID pesanan dibatasi agar tidak menabrak waktu.
        Row(
          crossAxisAlignment: CrossAxisAlignment.center,
          children: [
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    'ID PESANAN #${order.id}',
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: const TextStyle(
                      fontSize: 10.5,
                      fontWeight: FontWeight.w700,
                      color: AppTheme.textSecondary,
                      letterSpacing: 0.4,
                    ),
                  ),
                  const SizedBox(height: 2),
                  const Text(
                    'Pelacakan Pesanan',
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: TextStyle(
                      fontSize: 22,
                      fontWeight: FontWeight.w800,
                      color: AppTheme.text,
                      letterSpacing: -0.3,
                    ),
                  ),
                ],
              ),
            ),
            const SizedBox(width: 8),
            Container(
              padding: const EdgeInsets.symmetric(
                horizontal: 10,
                vertical: 7,
              ),
              decoration: BoxDecoration(
                color: AppTheme.surface,
                borderRadius: BorderRadius.circular(999),
                border: Border.all(color: AppTheme.border),
                boxShadow: AppTheme.cardShadow,
              ),
              child: Row(
                mainAxisSize: MainAxisSize.min,
                children: [
                  const Icon(
                    Icons.schedule,
                    size: 15,
                    color: AppTheme.textSecondary,
                  ),
                  const SizedBox(width: 5),
                  Text(
                    '$hh:$mm WIB',
                    style: const TextStyle(
                      fontSize: 12,
                      fontWeight: FontWeight.w600,
                      color: AppTheme.textSecondary,
                    ),
                  ),
                ],
              ),
            ),
          ],
        ),
        const SizedBox(height: 16),

        // Kartu kode pengambilan.
        Container(
          decoration: BoxDecoration(
            color: AppTheme.surface,
            borderRadius: BorderRadius.circular(16),
            border: Border.all(color: AppTheme.border),
            boxShadow: AppTheme.cardShadow,
          ),
          clipBehavior: Clip.antiAlias,
          child: Column(
            children: [
              Container(
                height: 5,
                color: _isCancelled ? AppTheme.textMuted : AppTheme.primary,
              ),
              Padding(
                padding: const EdgeInsets.all(16),
                child: Column(
                  children: [
                    Row(
                      mainAxisAlignment: MainAxisAlignment.spaceBetween,
                      children: [
                        Flexible(
                          child: Container(
                            padding: const EdgeInsets.symmetric(
                              horizontal: 10,
                              vertical: 5,
                            ),
                            decoration: BoxDecoration(
                              color: _isDone
                                  ? AppTheme.greenTint
                                  : AppTheme.primaryFixed,
                              borderRadius: BorderRadius.circular(999),
                            ),
                            child: Row(
                              mainAxisSize: MainAxisSize.min,
                              children: [
                                Container(
                                  width: 7,
                                  height: 7,
                                  decoration: BoxDecoration(
                                    color: _isDone
                                        ? AppTheme.green
                                        : AppTheme.primary,
                                    shape: BoxShape.circle,
                                  ),
                                ),
                                const SizedBox(width: 6),
                                Flexible(
                                  child: Text(
                                    order.status,
                                    maxLines: 1,
                                    overflow: TextOverflow.ellipsis,
                                    style: TextStyle(
                                      fontSize: 11.5,
                                      fontWeight: FontWeight.w700,
                                      color: _isDone
                                          ? AppTheme.green
                                          : AppTheme.primaryFixedVariant,
                                    ),
                                  ),
                                ),
                              ],
                            ),
                          ),
                        ),
                        const SizedBox(width: 8),
                        Flexible(
                          child: Text(
                            order.stallLocation,
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                            textAlign: TextAlign.end,
                            style: const TextStyle(
                              fontSize: 12,
                              fontWeight: FontWeight.w600,
                              color: AppTheme.textSecondary,
                            ),
                          ),
                        ),
                      ],
                    ),
                    const SizedBox(height: 14),
                    if (_isCancelled)
                      const Padding(
                        padding: EdgeInsets.all(16),
                        child: Text(
                          'Pesanan ini telah dibatalkan.',
                          style: TextStyle(
                            fontWeight: FontWeight.w700,
                            color: AppTheme.primary,
                          ),
                        ),
                      )
                    else
                      Container(
                        width: double.infinity,
                        padding: const EdgeInsets.symmetric(
                          horizontal: 16,
                          vertical: 16,
                        ),
                        decoration: BoxDecoration(
                          color: const Color(0xFFF3F4F6),
                          borderRadius: BorderRadius.circular(14),
                          border: Border.all(color: AppTheme.border),
                        ),
                        child: Column(
                          children: [
                            const Text(
                              'KODE AMBIL MANDIRI',
                              style: TextStyle(
                                fontSize: 10.5,
                                fontWeight: FontWeight.w700,
                                color: AppTheme.textSecondary,
                                letterSpacing: 0.6,
                              ),
                            ),
                            const SizedBox(height: 4),
                            Text(
                              order.pickupCode,
                              style: const TextStyle(
                                fontSize: 34,
                                fontWeight: FontWeight.w800,
                                color: AppTheme.primary,
                                letterSpacing: 1.5,
                              ),
                            ),
                            const SizedBox(height: 4),
                            const Text(
                              'Tunjukkan kode atau barcode ini ke kasir stan',
                              textAlign: TextAlign.center,
                              style: TextStyle(
                                fontSize: 12,
                                color: AppTheme.textSecondary,
                              ),
                            ),
                            const SizedBox(height: 14),
                            PickupBarcode(
                              codeText:
                                  '${order.id}-${order.pickupCode.replaceAll('-', '')}',
                            ),
                          ],
                        ),
                      ),
                  ],
                ),
              ),
            ],
          ),
        ),
        const SizedBox(height: 14),

        // Timeline status pesanan.
        if (!_isCancelled)
          Container(
            padding: const EdgeInsets.all(16),
            decoration: BoxDecoration(
              color: AppTheme.surface,
              borderRadius: BorderRadius.circular(16),
              border: Border.all(color: AppTheme.border),
              boxShadow: AppTheme.cardShadow,
            ),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                const Text(
                  'Progres Pesanan',
                  style: TextStyle(
                    fontSize: 16,
                    fontWeight: FontWeight.w700,
                    color: AppTheme.text,
                  ),
                ),
                const SizedBox(height: 16),
                ...List.generate(_steps.length, (idx) {
                  final step = _steps[idx];
                  final completed = idx < _activeIndex ||
                      (_isDone && idx == 3);
                  final isCurrent = idx == _activeIndex && !_isDone;
                  final isLast = idx == _steps.length - 1;

                  return IntrinsicHeight(
                    child: Row(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Column(
                          children: [
                            Container(
                              width: 24,
                              height: 24,
                              decoration: BoxDecoration(
                                shape: BoxShape.circle,
                                color: completed
                                    ? AppTheme.primary
                                    : isCurrent
                                        ? AppTheme.primaryFixed
                                        : AppTheme.surfaceSubtle,
                                border: isCurrent
                                    ? Border.all(
                                        color: AppTheme.primary,
                                        width: 2,
                                      )
                                    : null,
                              ),
                              child: completed
                                  ? const Icon(
                                      Icons.check,
                                      size: 14,
                                      color: Colors.white,
                                    )
                                  : isCurrent
                                      ? Center(
                                          child: Container(
                                            width: 8,
                                            height: 8,
                                            decoration: const BoxDecoration(
                                              color: AppTheme.primary,
                                              shape: BoxShape.circle,
                                            ),
                                          ),
                                        )
                                      : const Icon(
                                          Icons.done_all,
                                          size: 13,
                                          color: AppTheme.textMuted,
                                        ),
                            ),
                            if (!isLast)
                              Expanded(
                                child: Container(
                                  width: 2,
                                  margin: const EdgeInsets.symmetric(
                                    vertical: 3,
                                  ),
                                  color: completed
                                      ? AppTheme.primary
                                      : AppTheme.border,
                                ),
                              ),
                          ],
                        ),
                        const SizedBox(width: 12),
                        Expanded(
                          child: Padding(
                            padding: EdgeInsets.only(
                              bottom: isLast ? 0 : 18,
                            ),
                            child: Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                Text(
                                  step['status']!,
                                  style: TextStyle(
                                    fontSize: 14,
                                    fontWeight: FontWeight.w700,
                                    color: isCurrent
                                        ? AppTheme.primary
                                        : completed
                                            ? AppTheme.text
                                            : AppTheme.textMuted,
                                  ),
                                ),
                                const SizedBox(height: 2),
                                Text(
                                  step['subtitle']!,
                                  style: TextStyle(
                                    fontSize: 12,
                                    color: completed || isCurrent
                                        ? AppTheme.textSecondary
                                        : AppTheme.textMuted,
                                  ),
                                ),
                              ],
                            ),
                          ),
                        ),
                      ],
                    ),
                  );
                }),
              ],
            ),
          )
        else
          Container(
            padding: const EdgeInsets.all(16),
            decoration: BoxDecoration(
              color: AppTheme.badgeRedTint,
              borderRadius: BorderRadius.circular(14),
              border: Border.all(color: AppTheme.badgeRedBorder),
            ),
            child: const Row(
              children: [
                Icon(Icons.cancel_outlined, color: AppTheme.primary),
                SizedBox(width: 10),
                Expanded(
                  child: Text(
                    'Pesanan dibatalkan dan tidak dapat dilanjutkan.',
                    style: TextStyle(
                      fontWeight: FontWeight.w600,
                      color: AppTheme.text,
                    ),
                  ),
                ),
              ],
            ),
          ),
        const SizedBox(height: 14),

        // Petunjuk pengambilan.
        if (!_isCancelled)
          _section(
            title: 'Petunjuk Pengambilan Mandiri',
            icon: Icons.info_outline,
            child: Column(
              children: [
                _instructionRow(
                  '1',
                  'Menuju ke ${order.stallName} di area ${order.stallLocation}.',
                ),
                const SizedBox(height: 10),
                _instructionRow(
                  '2',
                  'Tunjukkan kode ${order.pickupCode} atau pindai barcode kepada kasir.',
                ),
                const SizedBox(height: 10),
                _instructionRow(
                  '3',
                  'Periksa kelengkapan menu setelah pesanan siap diambil.',
                ),
              ],
            ),
          ),
        const SizedBox(height: 14),

        // Ringkasan menu.
        _section(
          title: 'Ringkasan Menu',
          icon: Icons.receipt_long_outlined,
          trailing: const Text(
            'Pesanan',
            style: TextStyle(
              fontSize: 12,
              fontWeight: FontWeight.w600,
              color: AppTheme.textSecondary,
            ),
          ),
          child: Column(
            children: [
              ...order.items.asMap().entries.map((entry) {
                final item = entry.value;

                return Column(
                  children: [
                    if (entry.key > 0) const Divider(height: 18),
                    Row(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          '${item.quantity}x',
                          style: const TextStyle(
                            fontSize: 13.5,
                            fontWeight: FontWeight.w700,
                            color: AppTheme.primary,
                          ),
                        ),
                        const SizedBox(width: 10),
                        Expanded(
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Text(
                                item.food.name,
                                style: const TextStyle(
                                  fontSize: 13.5,
                                  fontWeight: FontWeight.w600,
                                  color: AppTheme.text,
                                ),
                              ),
                              Text(
                                item.variantSummary,
                                style: const TextStyle(
                                  fontSize: 11.5,
                                  color: AppTheme.textSecondary,
                                ),
                              ),
                            ],
                          ),
                        ),
                        const SizedBox(width: 8),
                        Text(
                          AppTheme.formatRupiahSpaced(item.subtotal),
                          style: const TextStyle(
                            fontSize: 13.5,
                            fontWeight: FontWeight.w700,
                            color: AppTheme.text,
                          ),
                        ),
                      ],
                    ),
                  ],
                );
              }),
              const Divider(height: 22),
              Row(
                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                children: [
                  Expanded(
                    child: Text(
                      'Total Pembayaran (${order.paymentMethod})',
                      style: const TextStyle(
                        fontSize: 12,
                        color: AppTheme.textSecondary,
                      ),
                    ),
                  ),
                  const SizedBox(width: 8),
                  Text(
                    AppTheme.formatRupiahSpaced(order.total),
                    style: const TextStyle(
                      fontSize: 18,
                      fontWeight: FontWeight.w800,
                      color: AppTheme.primary,
                    ),
                  ),
                ],
              ),
            ],
          ),
        ),
        const SizedBox(height: 16),

        // Tombol konfirmasi dan ulasan.
        if (!_isDone && !_isCancelled)
          ElevatedButton.icon(
            onPressed: _isUpdating ? null : _confirmPickup,
            icon: _isUpdating
                ? const SizedBox(
                    width: 18,
                    height: 18,
                    child: CircularProgressIndicator(
                      strokeWidth: 2,
                      color: Colors.white,
                    ),
                  )
                : const Icon(Icons.check_circle_outline, size: 20),
            label: Text(
              _isUpdating
                  ? 'Memperbarui Pesanan...'
                  : 'Konfirmasi Pengambilan',
            ),
          )
        else if (_isDone)
          ElevatedButton.icon(
            onPressed: () => Navigator.push(
              context,
              MaterialPageRoute(
                builder: (_) => ReviewScreen(order: order),
              ),
            ),
            icon: const Icon(Icons.star_outline, size: 20),
            label: const Text('Beri Ulasan per Menu'),
          )
        else if (_isDone)
          Container(
            padding: const EdgeInsets.all(14),
            decoration: BoxDecoration(
              color: AppTheme.badgeRedTint,
              borderRadius: BorderRadius.circular(12),
              border: Border.all(color: AppTheme.badgeRedBorder),
            ),
            child: Row(
              children: [
                const Icon(Icons.star, color: AppTheme.primary),
                const SizedBox(width: 8),
                Expanded(
                  child: Text(
                    'Ulasan terkirim (${order.rating}/5)'
                    '${order.review.isNotEmpty ? ': ${order.review}' : ''}',
                    style: const TextStyle(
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

  Widget _section({
    required String title,
    required Widget child,
    IconData? icon,
    Widget? trailing,
  }) {
    return Container(
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: AppTheme.surface,
        borderRadius: BorderRadius.circular(16),
        border: Border.all(color: AppTheme.border),
        boxShadow: AppTheme.cardShadow,
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              if (icon != null) ...[
                Icon(icon, size: 19, color: AppTheme.primary),
                const SizedBox(width: 8),
              ],
              Expanded(
                child: Text(
                  title,
                  style: const TextStyle(
                    fontSize: 15.5,
                    fontWeight: FontWeight.w700,
                    color: AppTheme.text,
                  ),
                ),
              ),
              if (trailing != null) trailing,
            ],
          ),
          const SizedBox(height: 14),
          child,
        ],
      ),
    );
  }

  Widget _instructionRow(String numText, String body) {
    return Row(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Container(
          width: 22,
          height: 22,
          decoration: const BoxDecoration(
            color: AppTheme.surfaceSubtle,
            shape: BoxShape.circle,
          ),
          alignment: Alignment.center,
          child: Text(
            numText,
            style: const TextStyle(
              fontSize: 11.5,
              fontWeight: FontWeight.w700,
              color: AppTheme.primary,
            ),
          ),
        ),
        const SizedBox(width: 10),
        Expanded(
          child: Text(
            body,
            style: const TextStyle(
              fontSize: 13,
              color: AppTheme.text,
              height: 1.4,
            ),
          ),
        ),
      ],
    );
  }
}