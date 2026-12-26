import 'package:flutter/material.dart';

import '../../models/order.dart';
import '../../state/kantin_controller.dart';
import '../../theme/app_theme.dart';
import '../../widgets/app_bottom_nav.dart';
import '../../widgets/kantin_top_bar.dart';
import 'seller_cash_screen.dart';
import 'seller_hours_screen.dart';
import 'seller_menu_screen.dart';
import 'seller_profile_screen.dart';

class SellerDashboardScreen extends StatefulWidget {
  final int initialTab;

  const SellerDashboardScreen({super.key, this.initialTab = 0});

  @override
  State<SellerDashboardScreen> createState() => _SellerDashboardScreenState();
}

class _SellerDashboardScreenState extends State<SellerDashboardScreen> {
  late int _tab;

  String _queueFilter = 'Semua';

  final app = KantinController.instance;

  final Set<String> _updatingOrders = {};

  bool _updatingStall = false;
  bool _isLoadingOrders = true;
  String? _queueError;

  @override
  void initState() {
    super.initState();

    _tab = widget.initialTab.clamp(0, 3);

    // WAJIB: muat data kantin dan pesanan saat dashboard penjual dibuka.
    _loadSellerData();
  }

  Future<void> _loadSellerData() async {
    if (!mounted) return;

    setState(() {
      _isLoadingOrders = true;
      _queueError = null;
    });

    try {
      await app.loadRemoteData(role: 'seller');

      if (!mounted) return;

      setState(() {
        _isLoadingOrders = false;
      });

      debugPrint('SELLER DASHBOARD BERHASIL DIMUAT');
      debugPrint('JUMLAH KANTIN: ${app.stalls.length}');
      debugPrint('JUMLAH MENU: ${app.foods.length}');
      debugPrint('JUMLAH PESANAN: ${app.orders.length}');
      debugPrint('KANTIN: ${app.myStall?.name}');
    } catch (e, stackTrace) {
      debugPrint('SELLER DASHBOARD ERROR: $e');
      debugPrintStack(stackTrace: stackTrace);

      if (!mounted) return;

      setState(() {
        _isLoadingOrders = false;
        _queueError = e.toString();
      });
    }
  }

  String _normalizeStatus(String status) {
    switch (status) {
      case 'Pesanan Diterima':
        return 'Menunggu Konfirmasi';
      case 'Sedang Disiapkan':
        return 'Diproses';
      default:
        return status;
    }
  }

  Future<void> _changeOrderStatus(
    OrderModel order,
    String nextStatus,
  ) async {
    if (_updatingOrders.contains(order.id)) return;

    setState(() => _updatingOrders.add(order.id));

    try {
      await app.updateOrderStatusRemote(
        orderId: order.id,
        status: nextStatus,
      );

      // Ambil ulang data dari Supabase setelah status berubah.
      await app.loadRemoteOrders();

      if (!mounted) return;

      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text('Status pesanan diperbarui menjadi $nextStatus.'),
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
        setState(() => _updatingOrders.remove(order.id));
      }
    }
  }

  Future<void> _toggleStallStatus(bool currentStatus) async {
    if (_updatingStall) return;

    setState(() => _updatingStall = true);

    try {
      await app.updateStallStatusRemote(!currentStatus);

      if (!mounted) return;

      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text(
            currentStatus ? 'Stan berhasil ditutup.' : 'Stan berhasil dibuka.',
          ),
        ),
      );

      await _loadSellerData();
    } catch (e) {
      if (!mounted) return;

      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text(
            'Gagal mengubah status stan: '
            '${e.toString().replaceFirst('Exception: ', '')}',
          ),
        ),
      );
    } finally {
      if (mounted) {
        setState(() => _updatingStall = false);
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    return AnimatedBuilder(
      animation: app,
      builder: (context, _) {
        final activeCount = app.orders.where((order) {
          final status = _normalizeStatus(order.status);
          return status == 'Menunggu Konfirmasi' ||
              status == 'Diproses' ||
              status == 'Siap Diambil';
        }).length;

        final pages = [
          _kitchenQueueBody(),
          const SellerMenuScreen(),
          const SellerCashBody(),
          const SellerProfileScreen(),
        ];

        return Scaffold(
          backgroundColor: AppTheme.background,
          appBar: KantinTopBar(
            modeBadge: _tab == 0 ? 'Mode Dapur' : 'Mode Penjual',
            showPulseDot: _tab == 0,
            cartCount: activeCount,
            onCartTap: () => Navigator.push(
              context,
              MaterialPageRoute(
                builder: (_) => const SellerHoursScreen(),
              ),
            ),
          ),
          body: IndexedStack(
            index: _tab,
            children: pages,
          ),
          bottomNavigationBar: AppBottomNav(
            currentIndex: _tab,
            onTap: (value) {
              setState(() => _tab = value);

              if (value == 0) {
                _loadSellerData();
              }
            },
            items: const [
              NavTabItem(
                icon: Icons.receipt_long_outlined,
                activeIcon: Icons.receipt_long,
                label: 'Antrean',
              ),
              NavTabItem(
                icon: Icons.restaurant_menu_outlined,
                activeIcon: Icons.restaurant_menu,
                label: 'Menu',
              ),
              NavTabItem(
                icon: Icons.account_balance_wallet_outlined,
                activeIcon: Icons.account_balance_wallet,
                label: 'Buku Kas',
              ),
              NavTabItem(
                icon: Icons.person_outline,
                activeIcon: Icons.person,
                label: 'Profil',
              ),
            ],
          ),
        );
      },
    );
  }

  Widget _kitchenQueueBody() {
    // Tampilkan loading, bukan body kosong.
    if (_isLoadingOrders) {
      return const Center(
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            CircularProgressIndicator(),
            SizedBox(height: 12),
            Text(
              'Memuat antrean pesanan...',
              style: TextStyle(color: AppTheme.textSecondary),
            ),
          ],
        ),
      );
    }

    // Tampilkan error jika pemuatan data gagal.
    if (_queueError != null) {
      return Center(
        child: Padding(
          padding: const EdgeInsets.all(24),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              const Icon(
                Icons.error_outline,
                size: 48,
                color: Colors.red,
              ),
              const SizedBox(height: 12),
              const Text(
                'Gagal Memuat Antrean',
                style: TextStyle(
                  fontWeight: FontWeight.w800,
                  fontSize: 17,
                  color: AppTheme.text,
                ),
              ),
              const SizedBox(height: 8),
              SelectableText(
                _queueError!,
                textAlign: TextAlign.center,
                style: const TextStyle(
                  color: AppTheme.textSecondary,
                ),
              ),
              const SizedBox(height: 16),
              ElevatedButton.icon(
                onPressed: _loadSellerData,
                icon: const Icon(Icons.refresh),
                label: const Text('Coba Lagi'),
              ),
            ],
          ),
        ),
      );
    }

    final masukOrders = app.orders
        .where((o) => _normalizeStatus(o.status) == 'Menunggu Konfirmasi')
        .toList();

    final masakOrders = app.orders
        .where((o) => _normalizeStatus(o.status) == 'Diproses')
        .toList();

    final siapOrders = app.orders
        .where((o) => _normalizeStatus(o.status) == 'Siap Diambil')
        .toList();

    final activeOrders = [
      ...masukOrders,
      ...masakOrders,
      ...siapOrders,
    ];

    activeOrders.sort(
      (a, b) => a.createdAt.compareTo(b.createdAt),
    );

    List<OrderModel> visibleOrders;

    switch (_queueFilter) {
      case 'Masuk':
        visibleOrders = masukOrders;
        break;
      case 'Dimasak':
        visibleOrders = masakOrders;
        break;
      case 'Siap':
        visibleOrders = siapOrders;
        break;
      default:
        visibleOrders = activeOrders;
    }

    final stall = app.myStall;

    return RefreshIndicator(
      onRefresh: _loadSellerData,
      child: ListView(
        physics: const AlwaysScrollableScrollPhysics(),
        padding: const EdgeInsets.fromLTRB(16, 16, 16, 28),
        children: [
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
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      const Text(
                        'KANTIN TEKNIK • MODE PENJUAL',
                        style: TextStyle(
                          fontSize: 10.5,
                          fontWeight: FontWeight.w700,
                          color: AppTheme.textSecondary,
                          letterSpacing: 0.4,
                        ),
                      ),
                      const SizedBox(height: 2),
                      Text(
                        stall?.name ?? 'Belum ada stan',
                        style: const TextStyle(
                          fontSize: 16,
                          fontWeight: FontWeight.w800,
                          color: AppTheme.text,
                        ),
                      ),
                    ],
                  ),
                ),
                InkWell(
                  onTap: stall == null || _updatingStall
                      ? null
                      : () => _toggleStallStatus(stall.isOpen),
                  borderRadius: BorderRadius.circular(999),
                  child: Container(
                    padding: const EdgeInsets.symmetric(
                      horizontal: 12,
                      vertical: 7,
                    ),
                    decoration: BoxDecoration(
                      color: AppTheme.surfaceSubtle,
                      borderRadius: BorderRadius.circular(999),
                      border: Border.all(color: AppTheme.border),
                    ),
                    child: Row(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        if (_updatingStall)
                          const SizedBox(
                            width: 12,
                            height: 12,
                            child: CircularProgressIndicator(
                              strokeWidth: 2,
                            ),
                          )
                        else
                          Container(
                            width: 8,
                            height: 8,
                            decoration: BoxDecoration(
                              color: stall?.isOpen == true
                                  ? AppTheme.primary
                                  : AppTheme.muted,
                              shape: BoxShape.circle,
                            ),
                          ),
                        const SizedBox(width: 6),
                        Text(
                          stall == null
                              ? 'Belum Terdaftar'
                              : stall.isOpen
                                  ? 'Buka'
                                  : 'Tutup',
                          style: const TextStyle(
                            fontSize: 12,
                            fontWeight: FontWeight.w700,
                            color: AppTheme.text,
                          ),
                        ),
                      ],
                    ),
                  ),
                ),
              ],
            ),
          ),
          const SizedBox(height: 18),
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              const Text(
                'Ringkasan Antrean',
                style: TextStyle(
                  fontSize: 16,
                  fontWeight: FontWeight.w800,
                  color: AppTheme.text,
                ),
              ),
              Text(
                '${app.orders.length} Total Pesanan',
                style: const TextStyle(
                  fontSize: 12,
                  color: AppTheme.textSecondary,
                ),
              ),
            ],
          ),
          const SizedBox(height: 10),
          Row(
            children: [
              Expanded(
                child: Container(
                  padding: const EdgeInsets.all(12),
                  decoration: BoxDecoration(
                    color: AppTheme.primaryFixed.withValues(alpha: 0.6),
                    borderRadius: BorderRadius.circular(14),
                    border: Border.all(color: AppTheme.badgeRedBorder),
                  ),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      const Icon(
                        Icons.notifications_active_outlined,
                        color: AppTheme.primary,
                        size: 20,
                      ),
                      const SizedBox(height: 10),
                      Text(
                        '${masukOrders.length}',
                        style: const TextStyle(
                          fontSize: 26,
                          fontWeight: FontWeight.w800,
                          color: AppTheme.primary,
                          height: 1,
                        ),
                      ),
                      const SizedBox(height: 4),
                      const Text(
                        'Pesanan Masuk',
                        style: TextStyle(
                          fontSize: 10.5,
                          fontWeight: FontWeight.w700,
                          color: AppTheme.primaryFixedVariant,
                        ),
                      ),
                    ],
                  ),
                ),
              ),
              const SizedBox(width: 8),
              Expanded(
                child: _bentoWhiteCard(
                  icon: Icons.soup_kitchen_outlined,
                  count: masakOrders.length,
                  label: 'Sedang\nDimasak',
                ),
              ),
              const SizedBox(width: 8),
              Expanded(
                child: _bentoWhiteCard(
                  icon: Icons.takeout_dining_outlined,
                  count: siapOrders.length,
                  label: 'Siap\nDiambil',
                ),
              ),
            ],
          ),
          const SizedBox(height: 16),
          SizedBox(
            height: 36,
            child: ListView(
              scrollDirection: Axis.horizontal,
              children: [
                ('Semua', activeOrders.length),
                ('Masuk', masukOrders.length),
                ('Dimasak', masakOrders.length),
                ('Siap', siapOrders.length),
              ].map((item) {
                final key = item.$1;
                final count = item.$2;
                final selected = _queueFilter == key;

                return Padding(
                  padding: const EdgeInsets.only(right: 8),
                  child: GestureDetector(
                    onTap: () => setState(() => _queueFilter = key),
                    child: Container(
                      padding: const EdgeInsets.symmetric(
                        horizontal: 14,
                        vertical: 7,
                      ),
                      decoration: BoxDecoration(
                        color: selected ? AppTheme.text : AppTheme.surface,
                        borderRadius: BorderRadius.circular(999),
                        border: selected
                            ? null
                            : Border.all(color: AppTheme.border),
                      ),
                      alignment: Alignment.center,
                      child: Text(
                        '$key ($count)',
                        style: TextStyle(
                          fontSize: 12,
                          fontWeight: FontWeight.w600,
                          color: selected ? Colors.white : AppTheme.text,
                        ),
                      ),
                    ),
                  ),
                );
              }).toList(),
            ),
          ),
          const SizedBox(height: 14),
          if (visibleOrders.isEmpty)
            Container(
              padding: const EdgeInsets.all(28),
              decoration: BoxDecoration(
                color: AppTheme.surface,
                borderRadius: BorderRadius.circular(14),
                border: Border.all(color: AppTheme.border),
              ),
              child: const Column(
                children: [
                  Icon(
                    Icons.check_circle_outline,
                    size: 40,
                    color: AppTheme.textMuted,
                  ),
                  SizedBox(height: 8),
                  Text(
                    'Antrean dapur bersih!',
                    style: TextStyle(
                      fontWeight: FontWeight.w700,
                      color: AppTheme.text,
                    ),
                  ),
                  SizedBox(height: 4),
                  Text(
                    'Belum ada pesanan pada filter ini.',
                    textAlign: TextAlign.center,
                    style: TextStyle(
                      fontSize: 12,
                      color: AppTheme.textSecondary,
                    ),
                  ),
                ],
              ),
            )
          else
            ...visibleOrders.map(_orderTicketCard),
        ],
      ),
    );
  }

  Widget _bentoWhiteCard({
    required IconData icon,
    required int count,
    required String label,
  }) {
    return Container(
      padding: const EdgeInsets.all(12),
      decoration: BoxDecoration(
        color: AppTheme.surface,
        borderRadius: BorderRadius.circular(14),
        border: Border.all(color: AppTheme.border),
        boxShadow: AppTheme.cardShadow,
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Icon(icon, color: AppTheme.textSecondary, size: 20),
          const SizedBox(height: 10),
          Text(
            '$count',
            style: const TextStyle(
              fontSize: 26,
              fontWeight: FontWeight.w800,
              color: AppTheme.text,
              height: 1,
            ),
          ),
          const SizedBox(height: 4),
          Text(
            label,
            style: const TextStyle(
              fontSize: 10.5,
              fontWeight: FontWeight.w600,
              color: AppTheme.textSecondary,
              height: 1.2,
            ),
          ),
        ],
      ),
    );
  }

  Widget _orderTicketCard(OrderModel order) {
    final status = _normalizeStatus(order.status);

    final isMasuk = status == 'Menunggu Konfirmasi';
    final isDimasak = status == 'Diproses';
    final isSiap = status == 'Siap Diambil';

    final hh = order.createdAt.hour.toString().padLeft(2, '0');
    final mm = order.createdAt.minute.toString().padLeft(2, '0');

    final badgeColor = isMasuk
        ? AppTheme.primary
        : isDimasak
            ? AppTheme.text
            : AppTheme.surfaceContainerHigh;

    final badgeTextColor =
        (isMasuk || isDimasak) ? Colors.white : AppTheme.text;

    final nextStatus = isMasuk ? 'Diproses' : 'Siap Diambil';

    final actionLabel = isMasuk ? 'Terima & Masak' : 'Selesai Masak';

    final actionIcon =
        isMasuk ? Icons.soup_kitchen_outlined : Icons.check_circle_outline;

    final isUpdating = _updatingOrders.contains(order.id);

    return Container(
      margin: const EdgeInsets.only(bottom: 12),
      padding: const EdgeInsets.all(14),
      decoration: BoxDecoration(
        color: AppTheme.surface,
        borderRadius: BorderRadius.circular(14),
        border: Border.all(color: AppTheme.border),
        boxShadow: AppTheme.cardShadow,
      ),
      child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
        Row(
          children: [
            Container(
              padding: const EdgeInsets.symmetric(
                horizontal: 10,
                vertical: 5,
              ),
              decoration: BoxDecoration(
                color: badgeColor,
                borderRadius: BorderRadius.circular(8),
              ),
              child: Text(
                order.pickupCode,
                style: TextStyle(
                  fontSize: 13.5,
                  fontWeight: FontWeight.w800,
                  color: badgeTextColor,
                ),
              ),
            ),
            const SizedBox(width: 10),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    order.buyerName,
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: const TextStyle(
                      fontSize: 15,
                      fontWeight: FontWeight.w700,
                      color: AppTheme.text,
                    ),
                  ),
                  Text(
                    '$hh:$mm WIB • $status',
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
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
                vertical: 4,
              ),
              decoration: BoxDecoration(
                color: AppTheme.surfaceSubtle,
                borderRadius: BorderRadius.circular(999),
                border: Border.all(color: AppTheme.border),
              ),
              child: Text(
                order.paymentMethod.contains('QRIS') ? 'QRIS Demo' : 'Tunai',
                style: const TextStyle(
                  fontSize: 10.5,
                  fontWeight: FontWeight.w700,
                  color: AppTheme.text,
                ),
              ),
            ),
          ],
        ),
        const Divider(height: 20),
        ...order.items.map((item) {
          return Padding(
            padding: const EdgeInsets.only(bottom: 8),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text.rich(
                  TextSpan(
                    children: [
                      TextSpan(
                        text: '${item.quantity}x ',
                        style: const TextStyle(
                          color: AppTheme.primary,
                          fontWeight: FontWeight.w800,
                        ),
                      ),
                      TextSpan(
                        text: item.food.name,
                        style: const TextStyle(
                          color: AppTheme.text,
                          fontWeight: FontWeight.w600,
                        ),
                      ),
                    ],
                  ),
                  style: const TextStyle(fontSize: 13.5),
                ),
                if (item.food.category != 'Minuman' || item.note.isNotEmpty)
                  Padding(
                    padding: const EdgeInsets.only(top: 5),
                    child: Wrap(
                      spacing: 6,
                      runSpacing: 4,
                      children: [
                        if (item.food.category != 'Minuman')
                          Container(
                            padding: const EdgeInsets.symmetric(
                              horizontal: 7,
                              vertical: 3,
                            ),
                            decoration: BoxDecoration(
                              color: AppTheme.primaryFixed,
                              borderRadius: BorderRadius.circular(6),
                            ),
                            child: Row(
                              mainAxisSize: MainAxisSize.min,
                              children: [
                                const Icon(
                                  Icons.local_fire_department,
                                  size: 12,
                                  color: AppTheme.primary,
                                ),
                                const SizedBox(width: 3),
                                Text(
                                  'Level ${item.spiceLevel}',
                                  style: const TextStyle(
                                    fontSize: 10.5,
                                    fontWeight: FontWeight.w700,
                                    color: AppTheme.primary,
                                  ),
                                ),
                              ],
                            ),
                          ),
                        if (item.note.isNotEmpty)
                          Container(
                            padding: const EdgeInsets.symmetric(
                              horizontal: 8,
                              vertical: 3,
                            ),
                            decoration: BoxDecoration(
                              color: AppTheme.surfaceSubtle,
                              borderRadius: BorderRadius.circular(6),
                            ),
                            child: Text(
                              item.note,
                              style: const TextStyle(
                                fontSize: 10.5,
                                fontWeight: FontWeight.w600,
                                color: AppTheme.textSecondary,
                              ),
                            ),
                          ),
                      ],
                    ),
                  ),
              ],
            ),
          );
        }),
        const Divider(height: 18),
        Row(
          crossAxisAlignment: CrossAxisAlignment.center,
          children: [
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  const Text(
                    'TOTAL PESANAN',
                    style: TextStyle(
                      fontSize: 10,
                      fontWeight: FontWeight.w700,
                      color: AppTheme.textSecondary,
                    ),
                  ),
                  Text(
                    AppTheme.formatRupiahSpaced(order.total),
                    style: const TextStyle(
                      fontSize: 16,
                      fontWeight: FontWeight.w800,
                      color: AppTheme.text,
                    ),
                  ),
                ],
              ),
            ),
            const SizedBox(width: 8),
            if (isMasuk || isDimasak)
              SizedBox(
                width: 150,
                child: ElevatedButton.icon(
                  style: ElevatedButton.styleFrom(
                    minimumSize: const Size(150, 42),
                    padding: const EdgeInsets.symmetric(horizontal: 8),
                    backgroundColor: AppTheme.primary,
                  ),
                  onPressed: isUpdating
                      ? null
                      : () => _changeOrderStatus(order, nextStatus),
                  icon: isUpdating
                      ? const SizedBox(
                          width: 16,
                          height: 16,
                          child: CircularProgressIndicator(
                            strokeWidth: 2,
                            color: Colors.white,
                          ),
                        )
                      : Icon(actionIcon, size: 17),
                  label: Text(
                    isUpdating ? 'Memperbarui...' : actionLabel,
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                  ),
                ),
              )
            else if (isSiap)
              SizedBox(
                width: 150,
                child: OutlinedButton.icon(
                  style: OutlinedButton.styleFrom(
                    minimumSize: const Size(150, 42),
                    padding: const EdgeInsets.symmetric(horizontal: 8),
                  ),
                  onPressed: null,
                  icon: const Icon(Icons.hourglass_bottom, size: 17),
                  label: const Text(
                    'Menunggu Diambil',
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                  ),
                ),
              ),
          ],
        ),
      ]),
    );
  }
}
