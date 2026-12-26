import 'package:flutter/material.dart';

import 'screens/auth/login_screen.dart';
import 'services/supabase_service.dart';
import 'theme/app_theme.dart';

Future<void> main() async {
  WidgetsFlutterBinding.ensureInitialized();

  debugPrint('===== CEK SUPABASE =====');
  debugPrint('Konfigurasi tersedia: ${SupabaseService.isConfigured}');

  await SupabaseService.initializeIfConfigured();

  debugPrint('Supabase berhasil aktif: ${SupabaseService.isInitialized}');
  debugPrint('========================');

  runApp(const KantinKitaApp());
}

class KantinKitaApp extends StatelessWidget {
  const KantinKitaApp({super.key});

  @override
  Widget build(BuildContext context) {
    return MaterialApp(
      title: 'KantinKita',
      debugShowCheckedModeBanner: false,
      theme: AppTheme.light,
      home: const LoginScreen(),
    );
  }
}