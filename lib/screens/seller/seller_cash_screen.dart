
import 'package:flutter/material.dart';

import '../../state/kantin_controller.dart';
import '../../theme/app_theme.dart';
import '../../widgets/kantin_top_bar.dart';
import '../../services/cash_transaction_service.dart';

class SellerCashScreen extends StatelessWidget {
  const SellerCashScreen({super.key});

  @override
  Widget build(BuildContext context) {
    return const Scaffold(
      backgroundColor: AppTheme.background,
      appBar: KantinTopBar(
        showBackButton: true,
        modeBadge: 'Mode Penjual',
      ),
      body: SellerCashBody(),
    );
  }
}

class SellerCashBody extends StatefulWidget {
  const SellerCashBody({super.key});

  @override
  State<SellerCashBody> createState() => _SellerCashBodyState();
}

class _SellerCashBodyState extends State<SellerCashBody> {
  final app = KantinController.instance;

  bool _loading = true;
  String? _error;

  List<Map<String, dynamic>> _transactions = [];
  List<Map<String, dynamic>> _todayOrders = [];

  String? get _stallId => app.myStall?.id;

  int get _totalIncome {
    return _transactions.fold<int>(
      0,
      (sum, tx) => sum + ((tx['amount'] as num?)?.toInt() ?? 0),
    );
  }

  int _orderTotal(bool qris) {
    return _todayOrders.where((order) {
      final method =
          (order['payment_method'] ?? '').toString().toUpperCase();
      return qris ? method.contains('QRIS') : !method.contains('QRIS');
    }).fold<int>(
      0,
      (sum, order) => sum + ((order['total'] as num?)?.toInt() ?? 0),
    );
  }

  int _orderCount(bool qris) {
    return _todayOrders.where((order) {
      final method =
          (order['payment_method'] ?? '').toString().toUpperCase();
      return qris ? method.contains('QRIS') : !method.contains('QRIS');
    }).length;
  }

  int get _totalToday => _orderTotal(true) + _orderTotal(false);

  @override
  void initState() {
    super.initState();
    _loadData();
  }

  Future<void> _loadData() async {
    if (!mounted) return;

    setState(() {
      _loading = true;
      _error = null;
    });

    try {
      final stallId = _stallId;

      if (stallId == null || stallId.isEmpty) {
        throw Exception(
          'Data stan belum tersedia. Pastikan akun penjual sudah memiliki stan.',
        );
      }

      final results = await Future.wait([
        CashTransactionService.fetchTransactions(stallId),
        CashTransactionService.fetchTodayOrders(stallId),
      ]);

      if (!mounted) return;

      setState(() {
        _transactions = results[0];
        _todayOrders = results[1];
        _loading = false;
      });
    } catch (e) {
      if (!mounted) return;

      setState(() {
        _loading = false;
        _error = e.toString().replaceFirst('Exception: ', '');
      });
    }
  }

  String _formatDate(dynamic value) {
    if (value == null) return '-';

    final date = DateTime.tryParse(value.toString())?.toLocal();
    if (date == null) return '-';

    final day = date.day.toString().padLeft(2, '0');
    final month = date.month.toString().padLeft(2, '0');
    final hour = date.hour.toString().padLeft(2, '0');
    final minute = date.minute.toString().padLeft(2, '0');

    return '$day/$month/${date.year} • $hour:$minute';
  }

  @override
  Widget build(BuildContext context) {
    return RefreshIndicator(
      onRefresh: _loadData,
      child: _loading
          ? ListView(
              physics: const AlwaysScrollableScrollPhysics(),
              children: const [
                SizedBox(height: 220),
                Center(child: CircularProgressIndicator()),
              ],
            )
          : _error != null
              ? ListView(
                  physics: const AlwaysScrollableScrollPhysics(),
                  padding: const EdgeInsets.all(24),
                  children: [
                    const SizedBox(height: 100),
                    const Icon(
                      Icons.cloud_off_outlined,
                      size: 48,
                      color: AppTheme.textSecondary,
                    ),
                    const SizedBox(height: 12),
                    const Text(
                      'Gagal Memuat Buku Kas',
                      textAlign: TextAlign.center,
                      style: TextStyle(
                        fontWeight: FontWeight.w800,
                        fontSize: 17,
                        color: AppTheme.text,
                      ),
                    ),
                    const SizedBox(height: 8),
                    Text(
                      _error!,
                      textAlign: TextAlign.center,
                      style: const TextStyle(
                        color: AppTheme.textSecondary,
                      ),
                    ),
                    const SizedBox(height: 16),
                    Center(
                      child: ElevatedButton.icon(
                        onPressed: _loadData,
                        icon: const Icon(Icons.refresh),
                        label: const Text('Coba Lagi'),
                      ),
                    ),
                  ],
                )
              : AnimatedBuilder(
                  animation: app,
                  builder: (context, _) {
                    final totalQris = _orderTotal(true);
                    final totalCash = _orderTotal(false);
                    final totalToday = _totalToday;

                    final qrisPct = totalToday > 0
                        ? ((totalQris / totalToday) * 100).round()
                        : 0;
                    final cashPct = totalToday > 0 ? 100 - qrisPct : 0;

                    return ListView(
                      physics: const AlwaysScrollableScrollPhysics(),
                      padding: const EdgeInsets.fromLTRB(16, 16, 16, 28),
                      children: [
                        Row(
                          mainAxisAlignment: MainAxisAlignment.spaceBetween,
                          crossAxisAlignment: CrossAxisAlignment.end,
                          children: [
                            const Expanded(
                              child: Column(
                                crossAxisAlignment: CrossAxisAlignment.start,
                                children: [
                                  Text(
                                    'MODE PENJUAL • KANTINKITA',
                                    style: TextStyle(
                                      fontSize: 10.5,
                                      fontWeight: FontWeight.w700,
                                      color: AppTheme.primary,
                                    ),
                                  ),
                                  SizedBox(height: 6),
                                  Text(
                                    'Buku Kas',
                                    style: TextStyle(
                                      fontSize: 24,
                                      fontWeight: FontWeight.w800,
                                      color: AppTheme.text,
                                      letterSpacing: -0.4,
                                    ),
                                  ),
                                ],
                              ),
                            ),
                            Container(
                              padding: const EdgeInsets.symmetric(
                                horizontal: 10,
                                vertical: 7,
                              ),
                              decoration: BoxDecoration(
                                color: AppTheme.surface,
                                borderRadius: BorderRadius.circular(10),
                                border: Border.all(color: AppTheme.border),
                              ),
                              child: const Row(
                                mainAxisSize: MainAxisSize.min,
                                children: [
                                  Icon(
                                    Icons.calendar_today,
                                    size: 14,
                                    color: AppTheme.textSecondary,
                                  ),
                                  SizedBox(width: 5),
                                  Text(
                                    'Hari Ini',
                                    style: TextStyle(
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

                        // Kartu total uang masuk.
                        Container(
                          padding: const EdgeInsets.all(18),
                          decoration: BoxDecoration(
                            gradient: const LinearGradient(
                              begin: Alignment.topLeft,
                              end: Alignment.bottomRight,
                              colors: [
                                AppTheme.primaryDark,
                                AppTheme.primaryBright,
                              ],
                            ),
                            borderRadius: BorderRadius.circular(16),
                            boxShadow: AppTheme.floatingShadow,
                          ),
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              const Text(
                                'Total Uang Masuk',
                                style: TextStyle(
                                  fontSize: 12.5,
                                  fontWeight: FontWeight.w600,
                                  color: AppTheme.primaryFixed,
                                ),
                              ),
                              const SizedBox(height: 4),
                              Text(
                                AppTheme.formatRupiahSpaced(_totalIncome),
                                style: const TextStyle(
                                  fontSize: 28,
                                  fontWeight: FontWeight.w800,
                                  color: Colors.white,
                                  letterSpacing: -0.5,
                                ),
                              ),
                              const SizedBox(height: 14),
                              Container(
                                padding: const EdgeInsets.symmetric(
                                  horizontal: 12,
                                  vertical: 10,
                                ),
                                decoration: BoxDecoration(
                                  color: Colors.white.withValues(alpha: 0.12),
                                  borderRadius: BorderRadius.circular(10),
                                ),
                                child: Row(
                                  mainAxisAlignment:
                                      MainAxisAlignment.spaceBetween,
                                  children: [
                                    Column(
                                      crossAxisAlignment:
                                          CrossAxisAlignment.start,
                                      children: [
                                        const Text(
                                          'Pendapatan Hari Ini',
                                          style: TextStyle(
                                            fontSize: 10.5,
                                            fontWeight: FontWeight.w600,
                                            color: AppTheme.primaryFixed,
                                          ),
                                        ),
                                        const SizedBox(height: 2),
                                        Text(
                                          AppTheme.formatRupiahSpaced(
                                            totalToday,
                                          ),
                                          style: const TextStyle(
                                            fontSize: 16,
                                            fontWeight: FontWeight.w700,
                                            color: Colors.white,
                                          ),
                                        ),
                                      ],
                                    ),
                                    Text(
                                      '${_todayOrders.length} Pesanan',
                                      style: const TextStyle(
                                        fontSize: 10.5,
                                        fontWeight: FontWeight.w700,
                                        color: Colors.white,
                                      ),
                                    ),
                                  ],
                                ),
                              ),
                            ],
                          ),
                        ),

                        const SizedBox(height: 16),

                        // Ringkasan QRIS dan tunai.
                        Container(
                          padding: const EdgeInsets.all(16),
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
                                mainAxisAlignment:
                                    MainAxisAlignment.spaceBetween,
                                children: [
                                  const Text(
                                    'Ringkasan Metode Bayar',
                                    style: TextStyle(
                                      fontSize: 15.5,
                                      fontWeight: FontWeight.w700,
                                      color: AppTheme.text,
                                    ),
                                  ),
                                  Flexible(
                                    child: Text(
                                      AppTheme.formatRupiahSpaced(totalToday),
                                      style: const TextStyle(
                                        fontSize: 11.5,
                                        fontWeight: FontWeight.w600,
                                        color: AppTheme.textSecondary,
                                      ),
                                    ),
                                  ),
                                ],
                              ),
                              const SizedBox(height: 12),
                              ClipRRect(
                                borderRadius: BorderRadius.circular(999),
                                child: SizedBox(
                                  height: 9,
                                  child: Row(
                                    children: [
                                      if (qrisPct > 0)
                                        Expanded(
                                          flex: qrisPct,
                                          child: Container(
                                            color: AppTheme.primary,
                                          ),
                                        ),
                                      if (cashPct > 0)
                                        Expanded(
                                          flex: cashPct,
                                          child: Container(
                                            color: const Color(0xFF545F73),
                                          ),
                                        ),
                                      if (totalToday == 0)
                                        Expanded(
                                          child: Container(
                                            color: AppTheme.border,
                                          ),
                                        ),
                                    ],
                                  ),
                                ),
                              ),
                              const SizedBox(height: 14),
                              Row(
                                children: [
                                  Expanded(
                                    child: _methodBox(
                                      dotColor: AppTheme.primary,
                                      label: 'QRIS',
                                      amount: AppTheme.formatRupiahSpaced(
                                        totalQris,
                                      ),
                                      sub:
                                          '${_orderCount(true)} transaksi ($qrisPct%)',
                                    ),
                                  ),
                                  const SizedBox(width: 10),
                                  Expanded(
                                    child: _methodBox(
                                      dotColor: const Color(0xFF545F73),
                                      label: 'Tunai',
                                      amount: AppTheme.formatRupiahSpaced(
                                        totalCash,
                                      ),
                                      sub:
                                          '${_orderCount(false)} transaksi ($cashPct%)',
                                    ),
                                  ),
                                ],
                              ),
                            ],
                          ),
                        ),

                        const SizedBox(height: 18),

                        // Riwayat uang masuk saja.
                        Row(
                          mainAxisAlignment: MainAxisAlignment.spaceBetween,
                          children: [
                            const Text(
                              'Riwayat Uang Masuk',
                              style: TextStyle(
                                fontSize: 15.5,
                                fontWeight: FontWeight.w700,
                                color: AppTheme.text,
                              ),
                            ),
                            Text(
                              '${_transactions.length} transaksi',
                              style: const TextStyle(
                                fontSize: 11,
                                color: AppTheme.textSecondary,
                              ),
                            ),
                          ],
                        ),
                        const SizedBox(height: 12),

                        if (_transactions.isEmpty)
                          Container(
                            padding: const EdgeInsets.all(24),
                            decoration: BoxDecoration(
                              color: AppTheme.surface,
                              borderRadius: BorderRadius.circular(14),
                              border: Border.all(color: AppTheme.border),
                            ),
                            child: const Column(
                              children: [
                                Icon(
                                  Icons.receipt_long_outlined,
                                  size: 36,
                                  color: AppTheme.textMuted,
                                ),
                                SizedBox(height: 8),
                                Text(
                                  'Belum ada uang masuk',
                                  style: TextStyle(
                                    fontWeight: FontWeight.w700,
                                    color: AppTheme.text,
                                  ),
                                ),
                                SizedBox(height: 4),
                                Text(
                                  'Pemasukan transaksi stan akan muncul di sini.',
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
                          ..._transactions.map((tx) {
                            final title =
                                (tx['title'] ?? 'Uang Masuk').toString();
                            final description =
                                (tx['description'] ?? '').toString();
                            final amount =
                                (tx['amount'] as num?)?.toInt() ?? 0;
                            final date = _formatDate(tx['created_at']);

                            final isQris =
                                title.toUpperCase().contains('QRIS') ||
                                description.toUpperCase().contains('QRIS');

                            return Container(
                              margin: const EdgeInsets.only(bottom: 10),
                              padding: const EdgeInsets.all(13),
                              decoration: BoxDecoration(
                                color: AppTheme.surface,
                                borderRadius: BorderRadius.circular(14),
                                border: Border.all(color: AppTheme.border),
                              ),
                              child: Row(
                                children: [
                                  Container(
                                    width: 40,
                                    height: 40,
                                    decoration: BoxDecoration(
                                      color: AppTheme.primaryFixed,
                                      borderRadius: BorderRadius.circular(10),
                                    ),
                                    child: Icon(
                                      isQris
                                          ? Icons.qr_code_2
                                          : Icons.payments_outlined,
                                      color: AppTheme.primary,
                                      size: 20,
                                    ),
                                  ),
                                  const SizedBox(width: 12),
                                  Expanded(
                                    child: Column(
                                      crossAxisAlignment:
                                          CrossAxisAlignment.start,
                                      children: [
                                        Text(
                                          title,
                                          maxLines: 1,
                                          overflow: TextOverflow.ellipsis,
                                          style: const TextStyle(
                                            fontSize: 13.5,
                                            fontWeight: FontWeight.w700,
                                            color: AppTheme.text,
                                          ),
                                        ),
                                        const SizedBox(height: 3),
                                        Text(
                                          description.isEmpty
                                              ? date
                                              : '$description • $date',
                                          maxLines: 2,
                                          overflow: TextOverflow.ellipsis,
                                          style: const TextStyle(
                                            fontSize: 11,
                                            color: AppTheme.textSecondary,
                                          ),
                                        ),
                                      ],
                                    ),
                                  ),
                                  const SizedBox(width: 8),
                                  Text(
                                    '+${AppTheme.formatRupiahSpaced(amount)}',
                                    style: const TextStyle(
                                      fontSize: 12.5,
                                      fontWeight: FontWeight.w800,
                                      color: AppTheme.primary,
                                    ),
                                  ),
                                ],
                              ),
                            );
                          }),
                      ],
                    );
                  },
                ),
    );
  }

  Widget _methodBox({
    required Color dotColor,
    required String label,
    required String amount,
    required String sub,
  }) {
    return Container(
      padding: const EdgeInsets.all(12),
      decoration: BoxDecoration(
        color: AppTheme.surfaceSubtle,
        borderRadius: BorderRadius.circular(10),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Container(
                width: 9,
                height: 9,
                decoration: BoxDecoration(
                  color: dotColor,
                  shape: BoxShape.circle,
                ),
              ),
              const SizedBox(width: 6),
              Text(
                label,
                style: const TextStyle(
                  fontSize: 12,
                  fontWeight: FontWeight.w600,
                  color: AppTheme.textSecondary,
                ),
              ),
            ],
          ),
          const SizedBox(height: 6),
          Text(
            amount,
            style: const TextStyle(
              fontSize: 15,
              fontWeight: FontWeight.w800,
              color: AppTheme.text,
            ),
          ),
          const SizedBox(height: 2),
          Text(
            sub,
            style: const TextStyle(
              fontSize: 10.5,
              color: AppTheme.textSecondary,
            ),
          ),
        ],
      ),
    );
  }
}