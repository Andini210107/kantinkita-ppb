import 'package:flutter/material.dart';

import '../../services/auth_service.dart';
import '../../state/kantin_controller.dart';
import '../../theme/app_theme.dart';
import '../buyer/buyer_home.dart';
import '../seller/seller_dashboard_screen.dart';

class RegisterScreen extends StatefulWidget {
  const RegisterScreen({super.key});

  @override
  State<RegisterScreen> createState() => _RegisterScreenState();
}

class _RegisterScreenState extends State<RegisterScreen> {
  final _name = TextEditingController();
  final _email = TextEditingController();
  final _password = TextEditingController();
  final _confirm = TextEditingController();

  bool _agree = false;
  bool _hidePassword = true;
  bool _hideConfirm = true;
  bool _loading = false;

  String _role = 'buyer';
  String? _errorText;

  @override
  void dispose() {
    _name.dispose();
    _email.dispose();
    _password.dispose();
    _confirm.dispose();
    super.dispose();
  }

  String _friendlyError(Object error) {
    final message = error.toString();

    if (message.contains('User already registered')) {
      return 'Email ini sudah terdaftar. Silakan masuk.';
    }

    if (message.contains('Password should be at least')) {
      return 'Kata sandi terlalu pendek.';
    }

    if (message.contains('Invalid email')) {
      return 'Format email tidak valid.';
    }

    if (message.contains('SocketException') ||
        message.contains('Failed host lookup')) {
      return 'Tidak dapat terhubung ke internet atau Supabase.';
    }

    if (message.contains('Supabase belum terhubung')) {
      return 'Supabase belum terhubung. Periksa konfigurasi aplikasi.';
    }

    return message.replaceFirst('Exception: ', '');
  }

  Future<void> _register() async {
    final name = _name.text.trim();
    final email = _email.text.trim();
    final pass = _password.text;
    final confirm = _confirm.text;

    if (name.isEmpty || email.isEmpty) {
      setState(() {
        _errorText = 'Mohon lengkapi nama lengkap dan email Anda.';
      });
      return;
    }

    if (name.length < 3) {
      setState(() {
        _errorText = 'Nama lengkap minimal 3 karakter.';
      });
      return;
    }

    if (!RegExp(r'^[^@\s]+@[^@\s]+\.[^@\s]+$').hasMatch(email)) {
      setState(() {
        _errorText = 'Masukkan alamat email yang valid.';
      });
      return;
    }

    if (pass.length < 8) {
      setState(() {
        _errorText = 'Kata sandi harus terdiri dari minimal 8 karakter.';
      });
      return;
    }

    if (pass != confirm) {
      setState(() {
        _errorText = 'Konfirmasi kata sandi tidak cocok.';
      });
      return;
    }

    if (!_agree) {
      setState(() {
        _errorText =
            'Anda harus menyetujui Ketentuan Layanan dan Kebijakan Privasi KantinKita.';
      });
      return;
    }

    setState(() {
      _loading = true;
      _errorText = null;
    });

    try {
      final response = await AuthService.register(
        name: name,
        email: email,
        password: pass,
        role: _role,
      );

      if (!mounted) return;

      if (response.user == null) {
        throw Exception('Pendaftaran gagal. Silakan coba kembali.');
      }

      // Jika konfirmasi email aktif, session belum tersedia.
      if (response.session == null) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(
            content: Text(
              'Akun berhasil dibuat. Silakan periksa email untuk verifikasi, lalu masuk.',
            ),
            duration: Duration(seconds: 5),
          ),
        );

        Navigator.pop(context);
        return;
      }

      // Ambil profil yang dibuat otomatis oleh database trigger.
      final profile = await AuthService.getCurrentProfile();

      if (!mounted) return;

      if (profile == null) {
        await AuthService.logout();

        throw Exception(
          'Akun berhasil dibuat, tetapi profil belum tersedia. Silakan coba masuk kembali.',
        );
      }

      final actualRole = profile['role'] as String? ?? 'buyer';
      final registeredName =
          profile['full_name'] as String? ?? name;
      final registeredEmail =
          profile['email'] as String? ?? email;

      KantinController.instance.setUser(
        name: registeredName,
        email: registeredEmail,
        role: actualRole,
      );

      Navigator.pushAndRemoveUntil(
        context,
        MaterialPageRoute(
          builder: (_) => actualRole == 'seller'
              ? const SellerDashboardScreen()
              : const BuyerHome(),
        ),
        (route) => false,
      );
    } catch (e) {
      if (!mounted) return;

      setState(() {
        _errorText = _friendlyError(e);
      });
    } finally {
      if (mounted) {
        setState(() => _loading = false);
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: AppTheme.background,
      body: SafeArea(
        child: SingleChildScrollView(
          padding: const EdgeInsets.symmetric(
            horizontal: 20,
            vertical: 16,
          ),
          child: Center(
            child: ConstrainedBox(
              constraints: const BoxConstraints(maxWidth: 420),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  Align(
                    alignment: Alignment.centerLeft,
                    child: InkWell(
                      onTap: () => Navigator.maybePop(context),
                      borderRadius: BorderRadius.circular(10),
                      child: Container(
                        width: 40,
                        height: 40,
                        decoration: BoxDecoration(
                          color: AppTheme.surface,
                          borderRadius: BorderRadius.circular(10),
                          border: Border.all(color: AppTheme.border),
                          boxShadow: AppTheme.cardShadow,
                        ),
                        child: const Icon(
                          Icons.arrow_back,
                          size: 20,
                          color: AppTheme.text,
                        ),
                      ),
                    ),
                  ),
                  const SizedBox(height: 20),
                  Row(
                    children: [
                      Container(
                        width: 40,
                        height: 40,
                        decoration: BoxDecoration(
                          color: AppTheme.primary,
                          borderRadius: BorderRadius.circular(12),
                        ),
                        child: const Icon(
                          Icons.restaurant,
                          color: Colors.white,
                          size: 22,
                        ),
                      ),
                      const SizedBox(width: 10),
                      const Text(
                        'KantinKita',
                        style: TextStyle(
                          color: AppTheme.primary,
                          fontSize: 22,
                          fontWeight: FontWeight.w800,
                          letterSpacing: -0.4,
                        ),
                      ),
                    ],
                  ),
                  const SizedBox(height: 16),
                  const Text(
                    'Buat Akun Baru',
                    style: TextStyle(
                      fontSize: 26,
                      fontWeight: FontWeight.w800,
                      color: AppTheme.text,
                      letterSpacing: -0.5,
                    ),
                  ),
                  const SizedBox(height: 6),
                  const Text(
                    'Daftar praktis dengan email pribadi untuk pesan makanan tanpa antre.',
                    style: TextStyle(
                      fontSize: 13.5,
                      color: AppTheme.textSecondary,
                      height: 1.4,
                    ),
                  ),
                  const SizedBox(height: 20),
                  Container(
                    padding: const EdgeInsets.all(20),
                    decoration: BoxDecoration(
                      color: AppTheme.surface,
                      borderRadius: BorderRadius.circular(16),
                      border: Border.all(color: AppTheme.border),
                      boxShadow: AppTheme.cardShadow,
                    ),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.stretch,
                      children: [
                        Container(
                          padding: const EdgeInsets.all(4),
                          decoration: BoxDecoration(
                            color: AppTheme.surfaceSubtle,
                            borderRadius: BorderRadius.circular(10),
                          ),
                          child: Row(
                            children: [
                              Expanded(
                                child: _roleOption(
                                  label: 'Pembeli',
                                  selected: _role == 'buyer',
                                  onTap: () {
                                    setState(() {
                                      _role = 'buyer';
                                      _errorText = null;
                                    });
                                  },
                                ),
                              ),
                              const SizedBox(width: 4),
                              Expanded(
                                child: _roleOption(
                                  label: 'Penjual',
                                  selected: _role == 'seller',
                                  onTap: () {
                                    setState(() {
                                      _role = 'seller';
                                      _errorText = null;
                                    });
                                  },
                                ),
                              ),
                            ],
                          ),
                        ),
                        const SizedBox(height: 16),
                        _fieldLabel('Nama Lengkap'),
                        TextField(
                          controller: _name,
                          textCapitalization: TextCapitalization.words,
                          decoration: const InputDecoration(
                            prefixIcon: Icon(
                              Icons.person_outline,
                              color: AppTheme.textMuted,
                              size: 20,
                            ),
                            hintText: 'Masukkan nama lengkap Anda',
                          ),
                        ),
                        const SizedBox(height: 14),
                        _fieldLabel('Email Pribadi'),
                        TextField(
                          controller: _email,
                          keyboardType: TextInputType.emailAddress,
                          autocorrect: false,
                          decoration: const InputDecoration(
                            prefixIcon: Icon(
                              Icons.alternate_email,
                              color: AppTheme.textMuted,
                              size: 20,
                            ),
                            hintText: 'contoh: nama@gmail.com',
                          ),
                        ),
                        const SizedBox(height: 6),
                        const Text(
                          'Digunakan untuk login, konfirmasi pesanan, dan notifikasi.',
                          style: TextStyle(
                            fontSize: 11.5,
                            color: AppTheme.textSecondary,
                          ),
                        ),
                        const SizedBox(height: 14),
                        _fieldLabel('Kata Sandi'),
                        TextField(
                          controller: _password,
                          obscureText: _hidePassword,
                          decoration: InputDecoration(
                            prefixIcon: const Icon(
                              Icons.lock_outline,
                              color: AppTheme.textMuted,
                              size: 20,
                            ),
                            hintText: 'Minimal 8 karakter',
                            suffixIcon: IconButton(
                              onPressed: () => setState(
                                () => _hidePassword = !_hidePassword,
                              ),
                              icon: Icon(
                                _hidePassword
                                    ? Icons.visibility_off_outlined
                                    : Icons.visibility_outlined,
                                color: AppTheme.textMuted,
                                size: 20,
                              ),
                            ),
                          ),
                        ),
                        const SizedBox(height: 14),
                        _fieldLabel('Konfirmasi Kata Sandi'),
                        TextField(
                          controller: _confirm,
                          obscureText: _hideConfirm,
                          decoration: InputDecoration(
                            prefixIcon: const Icon(
                              Icons.lock_reset,
                              color: AppTheme.textMuted,
                              size: 20,
                            ),
                            hintText: 'Ulangi kata sandi Anda',
                            suffixIcon: IconButton(
                              onPressed: () => setState(
                                () => _hideConfirm = !_hideConfirm,
                              ),
                              icon: Icon(
                                _hideConfirm
                                    ? Icons.visibility_off_outlined
                                    : Icons.visibility_outlined,
                                color: AppTheme.textMuted,
                                size: 20,
                              ),
                            ),
                          ),
                        ),
                        const SizedBox(height: 14),
                        InkWell(
                          onTap: () => setState(
                            () => _agree = !_agree,
                          ),
                          child: Row(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              SizedBox(
                                width: 22,
                                height: 22,
                                child: Checkbox(
                                  value: _agree,
                                  activeColor: AppTheme.primary,
                                  shape: RoundedRectangleBorder(
                                    borderRadius: BorderRadius.circular(5),
                                  ),
                                  onChanged: (v) => setState(
                                    () => _agree = v ?? false,
                                  ),
                                ),
                              ),
                              const SizedBox(width: 8),
                              const Expanded(
                                child: Text.rich(
                                  TextSpan(
                                    text: 'Saya menyetujui ',
                                    style: TextStyle(
                                      fontSize: 12,
                                      color: AppTheme.textSecondary,
                                      height: 1.4,
                                    ),
                                    children: [
                                      TextSpan(
                                        text: 'Ketentuan Layanan',
                                        style: TextStyle(
                                          color: AppTheme.primary,
                                          fontWeight: FontWeight.w700,
                                        ),
                                      ),
                                      TextSpan(text: ' dan '),
                                      TextSpan(
                                        text: 'Kebijakan Privasi',
                                        style: TextStyle(
                                          color: AppTheme.primary,
                                          fontWeight: FontWeight.w700,
                                        ),
                                      ),
                                      TextSpan(text: ' KantinKita'),
                                    ],
                                  ),
                                ),
                              ),
                            ],
                          ),
                        ),
                        if (_errorText != null) ...[
                          const SizedBox(height: 12),
                          Container(
                            padding: const EdgeInsets.symmetric(
                              horizontal: 12,
                              vertical: 10,
                            ),
                            decoration: BoxDecoration(
                              color: AppTheme.badgeRedTint,
                              borderRadius: BorderRadius.circular(8),
                              border: Border.all(
                                color: AppTheme.badgeRedBorder,
                              ),
                            ),
                            child: Text(
                              _errorText!,
                              style: const TextStyle(
                                color: AppTheme.primary,
                                fontSize: 12.5,
                                fontWeight: FontWeight.w600,
                              ),
                            ),
                          ),
                        ],
                        const SizedBox(height: 16),
                        ElevatedButton(
                          onPressed: _loading ? null : _register,
                          child: _loading
                              ? const SizedBox(
                                  width: 21,
                                  height: 21,
                                  child: CircularProgressIndicator(
                                    strokeWidth: 2,
                                    color: Colors.white,
                                  ),
                                )
                              : const Text('Daftar Akun Sekarang'),
                        ),
                      ],
                    ),
                  ),
                  const SizedBox(height: 20),
                  Row(
                    mainAxisAlignment: MainAxisAlignment.center,
                    children: [
                      const Text(
                        'Sudah memiliki akun? ',
                        style: TextStyle(
                          fontSize: 13.5,
                          color: AppTheme.textSecondary,
                        ),
                      ),
                      GestureDetector(
                        onTap: () => Navigator.maybePop(context),
                        child: const Text(
                          'Masuk di Sini',
                          style: TextStyle(
                            fontSize: 13.5,
                            fontWeight: FontWeight.w700,
                            color: AppTheme.primary,
                          ),
                        ),
                      ),
                    ],
                  ),
                  const SizedBox(height: 12),
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }

  Widget _fieldLabel(String text) {
    return Padding(
      padding: const EdgeInsets.only(bottom: 6),
      child: Text(
        text,
        style: const TextStyle(
          fontSize: 13,
          fontWeight: FontWeight.w700,
          color: AppTheme.text,
        ),
      ),
    );
  }

  Widget _roleOption({
    required String label,
    required bool selected,
    required VoidCallback onTap,
  }) {
    return GestureDetector(
      onTap: onTap,
      child: AnimatedContainer(
        duration: const Duration(milliseconds: 160),
        padding: const EdgeInsets.symmetric(vertical: 9),
        alignment: Alignment.center,
        decoration: BoxDecoration(
          color: selected ? AppTheme.surface : Colors.transparent,
          borderRadius: BorderRadius.circular(8),
          boxShadow: selected ? AppTheme.cardShadow : null,
        ),
        child: Text(
          label,
          style: TextStyle(
            fontSize: 13,
            fontWeight: FontWeight.w700,
            color: selected
                ? AppTheme.primary
                : AppTheme.textSecondary,
          ),
        ),
      ),
    );
  }
}