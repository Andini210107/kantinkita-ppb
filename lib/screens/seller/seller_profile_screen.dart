import 'package:flutter/material.dart';

import '../../models/stall.dart';
import '../../services/auth_service.dart';
import '../../state/kantin_controller.dart';
import '../../theme/app_theme.dart';
import '../auth/login_screen.dart';

class SellerProfileScreen extends StatefulWidget {
  const SellerProfileScreen({super.key});

  @override
  State<SellerProfileScreen> createState() => _SellerProfileScreenState();
}

class _SellerProfileScreenState extends State<SellerProfileScreen> {
  final app = KantinController.instance;

  final nameController = TextEditingController();
  final locationController = TextEditingController();
  final descriptionController = TextEditingController();
  final phoneController = TextEditingController();

  bool _saving = false;
  bool _loggingOut = false;

  @override
  void initState() {
    super.initState();
    _loadForm();
  }

  void _loadForm() {
    final stall = app.myStall;

    nameController.text = stall?.name ?? '';
    locationController.text = stall?.location ?? '';
    descriptionController.text = stall?.description ?? '';
    phoneController.text = stall?.whatsapp ?? '';
  }

  @override
  void dispose() {
    nameController.dispose();
    locationController.dispose();
    descriptionController.dispose();
    phoneController.dispose();
    super.dispose();
  }

  void _message(String value) {
    if (!mounted) return;

    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(content: Text(value)),
    );
  }

  Future<void> _saveStall() async {
    if (_saving) return;

    if (nameController.text.trim().isEmpty ||
        locationController.text.trim().isEmpty) {
      _message('Nama stan dan lokasi wajib diisi.');
      return;
    }

    setState(() => _saving = true);

    try {
      final oldStall = app.myStall;

      final stall = Stall(
        id: oldStall?.id ?? '',
        name: nameController.text.trim(),
        location: locationController.text.trim(),
        description: descriptionController.text.trim(),
        whatsapp: phoneController.text.trim(),
        imageUrl: oldStall?.imageUrl ?? '',
        qrisUrl: oldStall?.qrisUrl ?? '',
        isOpen: oldStall?.isOpen ?? true,
        ownerId: oldStall?.ownerId ?? '',
        rating: oldStall?.rating ?? 0,
        reviewCount: oldStall?.reviewCount ?? 0,
        prepTime: oldStall?.prepTime ?? '15-20 mnt',
        openHours: oldStall?.openHours ?? '07.00 - 17.00 WIB',
        statusTag: oldStall?.statusTag ?? 'Buka',
      );

      await app.saveStallToSupabase(stall);

      _message('Profil stan berhasil disimpan.');
    } catch (e) {
      _message('Gagal menyimpan profil stan: $e');
    } finally {
      if (mounted) setState(() => _saving = false);
    }
  }

  Future<void> _logout() async {
    if (_loggingOut) return;

    final confirmed = await showDialog<bool>(
      context: context,
      builder: (dialogContext) {
        return AlertDialog(
          title: const Text('Keluar dari akun?'),
          content: const Text(
            'Apakah kamu yakin ingin keluar dari akun penjual?',
          ),
          actions: [
            TextButton(
              onPressed: () => Navigator.pop(dialogContext, false),
              child: const Text('Batal'),
            ),
            ElevatedButton(
              onPressed: () => Navigator.pop(dialogContext, true),
              style: ElevatedButton.styleFrom(
                backgroundColor: Colors.red,
                foregroundColor: Colors.white,
              ),
              child: const Text('Keluar'),
            ),
          ],
        );
      },
    );

    if (confirmed != true || !mounted) return;

    setState(() => _loggingOut = true);

    try {
      await AuthService.logout();

      if (!mounted) return;

      Navigator.of(context).pushAndRemoveUntil(
        MaterialPageRoute(
          builder: (_) => const LoginScreen(),
        ),
        (route) => false,
      );
    } catch (e) {
      if (!mounted) return;

      setState(() => _loggingOut = false);
      _message('Gagal keluar dari akun: $e');
    }
  }

  @override
  Widget build(BuildContext context) {
    return AnimatedBuilder(
      animation: app,
      builder: (context, _) {
        return ListView(
          padding: const EdgeInsets.fromLTRB(16, 16, 16, 28),
          children: [
            const Text(
              'Profil Stan',
              style: TextStyle(
                fontSize: 22,
                fontWeight: FontWeight.w800,
                color: AppTheme.text,
              ),
            ),
            const SizedBox(height: 4),
            const Text(
              'Kelola informasi usaha dan identitas kantin.',
              style: TextStyle(
                fontSize: 12.5,
                color: AppTheme.textSecondary,
              ),
            ),
            const SizedBox(height: 18),

            // INFORMASI STAN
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
                    'Informasi Stan',
                    style: TextStyle(
                      fontSize: 16,
                      fontWeight: FontWeight.w800,
                      color: AppTheme.text,
                    ),
                  ),
                  const SizedBox(height: 16),
                  TextField(
                    controller: nameController,
                    decoration: const InputDecoration(
                      labelText: 'Nama Stan',
                      prefixIcon: Icon(Icons.store_outlined),
                    ),
                  ),
                  const SizedBox(height: 12),
                  TextField(
                    controller: locationController,
                    decoration: const InputDecoration(
                      labelText: 'Lokasi Stan',
                      prefixIcon: Icon(Icons.location_on_outlined),
                    ),
                  ),
                  const SizedBox(height: 12),
                  TextField(
                    controller: descriptionController,
                    maxLines: 3,
                    decoration: const InputDecoration(
                      labelText: 'Deskripsi Stan',
                      prefixIcon: Icon(Icons.description_outlined),
                    ),
                  ),
                  const SizedBox(height: 12),
                  TextField(
                    controller: phoneController,
                    keyboardType: TextInputType.phone,
                    decoration: const InputDecoration(
                      labelText: 'Nomor WhatsApp',
                      prefixIcon: Icon(Icons.phone_outlined),
                    ),
                  ),
                  const SizedBox(height: 18),
                  SizedBox(
                    width: double.infinity,
                    child: ElevatedButton.icon(
                      onPressed: _saving ? null : _saveStall,
                      icon: _saving
                          ? const SizedBox(
                              width: 18,
                              height: 18,
                              child: CircularProgressIndicator(
                                strokeWidth: 2,
                                color: Colors.white,
                              ),
                            )
                          : const Icon(Icons.save_outlined),
                      label: Text(
                        _saving ? 'Menyimpan...' : 'Simpan Perubahan',
                      ),
                    ),
                  ),
                ],
              ),
            ),

            const SizedBox(height: 16),

            // STATUS STAN
            Container(
              padding: const EdgeInsets.all(16),
              decoration: BoxDecoration(
                color: AppTheme.surface,
                borderRadius: BorderRadius.circular(16),
                border: Border.all(color: AppTheme.border),
              ),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  const Text(
                    'Status Stan',
                    style: TextStyle(
                      fontSize: 15,
                      fontWeight: FontWeight.w800,
                      color: AppTheme.text,
                    ),
                  ),
                  const SizedBox(height: 10),
                  Row(
                    children: [
                      Icon(
                        Icons.circle,
                        size: 11,
                        color: app.myStall?.isOpen == true
                            ? Colors.green
                            : Colors.grey,
                      ),
                      const SizedBox(width: 8),
                      Expanded(
                        child: Text(
                          app.myStall == null
                              ? 'Stan belum terdaftar'
                              : app.myStall!.isOpen
                                  ? 'Stan sedang buka'
                                  : 'Stan sedang tutup',
                          style: const TextStyle(
                            fontWeight: FontWeight.w600,
                            color: AppTheme.text,
                          ),
                        ),
                      ),
                      Switch(
                        value: app.myStall?.isOpen ?? false,
                        onChanged: app.myStall == null
                            ? null
                            : (value) async {
                                try {
                                  await app.updateStallStatusRemote(value);
                                } catch (e) {
                                  _message(
                                    'Gagal mengubah status: $e',
                                  );
                                }
                              },
                      ),
                    ],
                  ),
                ],
              ),
            ),

            const SizedBox(height: 24),

            // LOGOUT
            SizedBox(
              width: double.infinity,
              child: OutlinedButton.icon(
                onPressed: _loggingOut ? null : _logout,
                icon: _loggingOut
                    ? const SizedBox(
                        width: 18,
                        height: 18,
                        child: CircularProgressIndicator(
                          strokeWidth: 2,
                          color: Colors.red,
                        ),
                      )
                    : const Icon(
                        Icons.logout_rounded,
                        color: Colors.red,
                      ),
                label: Text(
                  _loggingOut ? 'Sedang keluar...' : 'Keluar dari Akun',
                  style: const TextStyle(
                    color: Colors.red,
                    fontWeight: FontWeight.w700,
                  ),
                ),
                style: OutlinedButton.styleFrom(
                  side: const BorderSide(color: Colors.red),
                  padding: const EdgeInsets.symmetric(vertical: 14),
                ),
              ),
            ),
          ],
        );
      },
    );
  }
}