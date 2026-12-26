import 'package:flutter/material.dart';
import 'package:supabase_flutter/supabase_flutter.dart';

import '../../theme/app_theme.dart';

class SellerOrdersScreen extends StatefulWidget {
  const SellerOrdersScreen({super.key});

  @override
  State<SellerOrdersScreen> createState() => _SellerOrdersScreenState();
}

class _SellerOrdersScreenState extends State<SellerOrdersScreen> {
  bool _isLoading = true;
  bool _isUpdating = false;
  String? _errorMessage;

  String? _stallId;
  String? _stallName;

  List<Map<String, dynamic>> _orders = [];

  static const List<String> statuses = [
    'Menunggu Konfirmasi',
    'Diproses',
    'Siap Diambil',
    'Selesai',
  ];

  SupabaseClient get _client => Supabase.instance.client;

  @override
  void initState() {
    super.initState();
    _loadOrders();
  }

  Future<void> _loadOrders() async {
    if (!mounted) return;

    setState(() {
      _isLoading = true;
      _errorMessage = null;
    });

    try {
      final user = _client.auth.currentUser;

      if (user == null) {
        throw Exception('Akun penjual belum login.');
      }

      debugPrint('========== ANTREAN PENJUAL ==========');
      debugPrint('UID LOGIN: ${user.id}');
      debugPrint('EMAIL: ${user.email}');

      // 1. Cari kantin milik akun yang sedang login.
      final stallResponse = await _client
          .from('stalls')
          .select('id, name, owner_id')
          .eq('owner_id', user.id)
          .maybeSingle();

      if (stallResponse == null) {
        throw Exception(
          'Kantin tidak ditemukan untuk akun ${user.email}.',
        );
      }

      final stallId = stallResponse['id'].toString();
      final stallName = stallResponse['name']?.toString() ?? '';

      debugPrint('KANTIN: $stallName');
      debugPrint('STALL ID: $stallId');

      // 2. Ambil pesanan langsung dari tabel orders.
      final orderResponse = await _client
          .from('orders')
          .select(
            'id, buyer_id, buyer_name, stall_id, stall_name, '
            'payment_method, pickup_code, total, note, '
            'pickup_now, status, created_at',
          )
          .eq('stall_id', stallId)
          .order('created_at', ascending: false);

      debugPrint('JUMLAH PESANAN: ${orderResponse.length}');

      final List<Map<String, dynamic>> result = [];

      // 3. Ambil detail item setiap pesanan.
      for (final orderRow in orderResponse) {
        final order = Map<String, dynamic>.from(orderRow);

        final itemResponse = await _client
            .from('order_items')
            .select(
              'id, order_id, food_id, food_name, quantity, '
              'unit_price, spice_level, portion, note, '
              'extra_price, subtotal',
            )
            .eq('order_id', order['id'].toString());

        order['items'] = itemResponse
            .map((item) => Map<String, dynamic>.from(item))
            .toList();

        result.add(order);

        debugPrint(
          'ORDER ${order['id']} | '
          '${order['buyer_name']} | '
          '${order['status']} | '
          'ITEM: ${itemResponse.length}',
        );
      }

      if (!mounted) return;

      setState(() {
        _stallId = stallId;
        _stallName = stallName;
        _orders = result;
        _isLoading = false;
      });

      debugPrint('TOTAL ANTREAN DITAMPILKAN: ${_orders.length}');
      debugPrint('====================================');
    } catch (e, stackTrace) {
      debugPrint('GAGAL MEMUAT ANTREAN: $e');
      debugPrintStack(stackTrace: stackTrace);

      if (!mounted) return;

      setState(() {
        _isLoading = false;
        _errorMessage = e.toString();
      });
    }
  }

  Future<void> _updateStatus(
    String orderId,
    String status,
  ) async {
    if (_isUpdating) return;

    setState(() {
      _isUpdating = true;
    });

    try {
      final user = _client.auth.currentUser;

      if (user == null) {
        throw Exception('Sesi login telah berakhir.');
      }

      if (_stallId == null) {
        throw Exception('ID kantin tidak ditemukan.');
      }

      // Update status langsung di Supabase.
      final response = await _client
          .from('orders')
          .update({'status': status})
          .eq('id', orderId)
          .eq('stall_id', _stallId!)
          .select('id, status');

      if (response.isEmpty) {
        throw Exception(
          'Pesanan tidak ditemukan atau tidak memiliki izin untuk diubah.',
        );
      }

      if (!mounted) return;

      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text('Status pesanan berhasil diubah menjadi $status.'),
          backgroundColor: Colors.green,
        ),
      );

      await _loadOrders();
    } catch (e) {
      if (!mounted) return;

      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text('Gagal mengubah status: $e'),
          backgroundColor: Colors.red,
        ),
      );
    } finally {
      if (mounted) {
        setState(() {
          _isUpdating = false;
        });
      }
    }
  }

  Color _statusColor(String status) {
    switch (status) {
      case 'Menunggu Konfirmasi':
        return Colors.orange;
      case 'Diproses':
        return Colors.blue;
      case 'Siap Diambil':
        return Colors.green;
      case 'Selesai':
        return Colors.grey;
      case 'Dibatalkan':
        return Colors.red;
      default:
        return AppTheme.primary;
    }
  }

  String _rupiah(dynamic value) {
    final amount = (value as num?)?.toInt() ?? 0;
    return AppTheme.formatRupiah(amount);
  }

  Widget _buildEmptyState() {
    return Center(
      child: Padding(
        padding: const EdgeInsets.all(32),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            const Icon(
              Icons.receipt_long_outlined,
              size: 65,
              color: AppTheme.muted,
            ),
            const SizedBox(height: 14),
            const Text(
              'Belum Ada Pesanan',
              style: TextStyle(
                fontSize: 17,
                fontWeight: FontWeight.w800,
                color: AppTheme.text,
              ),
            ),
            const SizedBox(height: 6),
            const Text(
              'Pesanan dari pembeli akan muncul di halaman ini.',
              textAlign: TextAlign.center,
              style: TextStyle(color: AppTheme.textSecondary),
            ),
            const SizedBox(height: 16),
            OutlinedButton.icon(
              onPressed: _loadOrders,
              icon: const Icon(Icons.refresh),
              label: const Text('Muat Ulang'),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildErrorState() {
    return Center(
      child: SingleChildScrollView(
        padding: const EdgeInsets.all(24),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            const Icon(
              Icons.error_outline,
              size: 55,
              color: Colors.red,
            ),
            const SizedBox(height: 12),
            const Text(
              'Gagal Memuat Antrean',
              style: TextStyle(
                fontSize: 17,
                fontWeight: FontWeight.bold,
                color: AppTheme.text,
              ),
            ),
            const SizedBox(height: 8),
            SelectableText(
              _errorMessage ?? 'Terjadi kesalahan.',
              textAlign: TextAlign.center,
              style: const TextStyle(
                color: AppTheme.textSecondary,
              ),
            ),
            const SizedBox(height: 16),
            ElevatedButton.icon(
              onPressed: _loadOrders,
              icon: const Icon(Icons.refresh),
              label: const Text('Coba Lagi'),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildOrderCard(Map<String, dynamic> order) {
    final orderId = order['id'].toString();
    final buyerName = order['buyer_name']?.toString() ?? 'Pembeli';
    final pickupCode = order['pickup_code']?.toString() ?? '-';
    final currentStatus = order['status']?.toString() ?? '-';
    final paymentMethod = order['payment_method']?.toString() ?? '-';
    final note = order['note']?.toString() ?? '';
    final total = order['total'] ?? 0;

    final items = (order['items'] as List<dynamic>?) ?? [];

    final statusColor = _statusColor(currentStatus);

    final dropdownStatus = statuses.contains(currentStatus)
        ? currentStatus
        : null;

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
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Container(
                padding: const EdgeInsets.symmetric(
                  horizontal: 9,
                  vertical: 7,
                ),
                decoration: BoxDecoration(
                  color: AppTheme.primary,
                  borderRadius: BorderRadius.circular(7),
                ),
                child: Text(
                  pickupCode,
                  style: const TextStyle(
                    color: Colors.white,
                    fontWeight: FontWeight.w800,
                    fontSize: 12,
                  ),
                ),
              ),
              const SizedBox(width: 9),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      buyerName,
                      style: const TextStyle(
                        fontWeight: FontWeight.w800,
                        color: AppTheme.text,
                      ),
                    ),
                    const SizedBox(height: 3),
                    Text(
                      '#$orderId',
                      style: const TextStyle(
                        fontSize: 10,
                        color: AppTheme.textSecondary,
                      ),
                    ),
                  ],
                ),
              ),
            ],
          ),

          const SizedBox(height: 12),

          Container(
            padding: const EdgeInsets.symmetric(
              horizontal: 10,
              vertical: 6,
            ),
            decoration: BoxDecoration(
              color: statusColor.withValues(alpha: 0.10),
              borderRadius: BorderRadius.circular(8),
            ),
            child: Text(
              currentStatus,
              style: TextStyle(
                color: statusColor,
                fontWeight: FontWeight.w700,
                fontSize: 12,
              ),
            ),
          ),

          const Divider(height: 22),

          if (items.isEmpty)
            const Text(
              'Detail makanan tidak ditemukan.',
              style: TextStyle(
                color: AppTheme.textSecondary,
              ),
            )
          else
            ...items.map((rawItem) {
              final item = Map<String, dynamic>.from(rawItem);

              final foodName =
                  item['food_name']?.toString() ?? 'Menu';
              final quantity =
                  (item['quantity'] as num?)?.toInt() ?? 0;
              final subtotal = item['subtotal'] ?? 0;

              final spice = item['spice_level']?.toString() ?? '';
              final portion = item['portion']?.toString() ?? '';
              final itemNote = item['note']?.toString() ?? '';

              final details = [
                if (portion.isNotEmpty) portion,
                if (spice.isNotEmpty) spice,
              ].join(' • ');

              return Padding(
                padding: const EdgeInsets.symmetric(vertical: 6),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Row(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Expanded(
                          child: Text(
                            '${quantity}x $foodName',
                            style: const TextStyle(
                              color: AppTheme.text,
                              fontWeight: FontWeight.w600,
                            ),
                          ),
                        ),
                        const SizedBox(width: 8),
                        Text(
                          _rupiah(subtotal),
                          style: const TextStyle(
                            fontWeight: FontWeight.w700,
                            color: AppTheme.text,
                          ),
                        ),
                      ],
                    ),
                    if (details.isNotEmpty) ...[
                      const SizedBox(height: 3),
                      Text(
                        details,
                        style: const TextStyle(
                          fontSize: 11,
                          color: AppTheme.textSecondary,
                        ),
                      ),
                    ],
                    if (itemNote.trim().isNotEmpty) ...[
                      const SizedBox(height: 3),
                      Text(
                        'Catatan menu: $itemNote',
                        style: const TextStyle(
                          fontSize: 11,
                          color: AppTheme.textSecondary,
                        ),
                      ),
                    ],
                  ],
                ),
              );
            }),

          const Divider(height: 22),

          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              const Text(
                'Total pembayaran',
                style: TextStyle(
                  color: AppTheme.textSecondary,
                  fontWeight: FontWeight.w600,
                ),
              ),
              Text(
                _rupiah(total),
                style: const TextStyle(
                  fontSize: 16,
                  fontWeight: FontWeight.w800,
                  color: AppTheme.primary,
                ),
              ),
            ],
          ),

          const SizedBox(height: 8),

          Text(
            'Metode bayar: $paymentMethod',
            style: const TextStyle(
              fontSize: 12.5,
              color: AppTheme.textSecondary,
            ),
          ),

          if (note.trim().isNotEmpty) ...[
            const SizedBox(height: 7),
            Text(
              'Catatan: $note',
              style: const TextStyle(
                fontSize: 12.5,
                color: AppTheme.textSecondary,
              ),
            ),
          ],

          const SizedBox(height: 14),

          if (currentStatus != 'Selesai' &&
              currentStatus != 'Dibatalkan')
            DropdownButtonFormField<String>(
              initialValue: dropdownStatus,
              isExpanded: true,
              decoration: const InputDecoration(
                labelText: 'Perbarui status pesanan',
                border: OutlineInputBorder(),
                contentPadding: EdgeInsets.symmetric(
                  horizontal: 12,
                  vertical: 10,
                ),
              ),
              items: statuses.map((status) {
                return DropdownMenuItem<String>(
                  value: status,
                  child: Text(
                    status,
                    overflow: TextOverflow.ellipsis,
                  ),
                );
              }).toList(),
              onChanged: _isUpdating
                  ? null
                  : (value) {
                      if (value == null || value == currentStatus) {
                        return;
                      }

                      _updateStatus(orderId, value);
                    },
            ),

          if (currentStatus == 'Selesai')
            const Text(
              'Pesanan telah selesai.',
              style: TextStyle(
                color: Colors.green,
                fontWeight: FontWeight.w700,
              ),
            ),

          if (currentStatus == 'Dibatalkan')
            const Text(
              'Pesanan dibatalkan.',
              style: TextStyle(
                color: Colors.red,
                fontWeight: FontWeight.w700,
              ),
            ),
        ],
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    return Column(
      children: [
        Padding(
          padding: const EdgeInsets.fromLTRB(16, 16, 16, 8),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              const Text(
                'Pesanan Masuk',
                style: TextStyle(
                  fontSize: 22,
                  fontWeight: FontWeight.w800,
                  color: AppTheme.text,
                ),
              ),
              const SizedBox(height: 4),
              Text(
                _stallName == null
                    ? 'Periksa pesanan dan perbarui status antrean dapur.'
                    : '$_stallName • Periksa dan kelola antrean pesanan.',
                style: const TextStyle(
                  color: AppTheme.textSecondary,
                ),
              ),
              const SizedBox(height: 8),
              Row(
                children: [
                  Text(
                    '${_orders.length} pesanan masuk',
                    style: const TextStyle(
                      fontWeight: FontWeight.w700,
                      color: AppTheme.primary,
                    ),
                  ),
                  const Spacer(),
                  IconButton(
                    onPressed: _isLoading ? null : _loadOrders,
                    icon: const Icon(Icons.refresh),
                    tooltip: 'Muat ulang pesanan',
                  ),
                ],
              ),
            ],
          ),
        ),
        Expanded(
          child: _isLoading
              ? const Center(
                  child: CircularProgressIndicator(),
                )
              : _errorMessage != null
                  ? _buildErrorState()
                  : _orders.isEmpty
                      ? _buildEmptyState()
                      : RefreshIndicator(
                          onRefresh: _loadOrders,
                          child: ListView.builder(
                            physics:
                                const AlwaysScrollableScrollPhysics(),
                            padding: const EdgeInsets.fromLTRB(
                              16,
                              4,
                              16,
                              20,
                            ),
                            itemCount: _orders.length,
                            itemBuilder: (context, index) {
                              return _buildOrderCard(_orders[index]);
                            },
                          ),
                        ),
        ),
      ],
    );
  }
}