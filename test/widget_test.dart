import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';

import 'package:kantinkita_ppb/main.dart';
import 'package:kantinkita_ppb/screens/buyer/buyer_home.dart';
import 'package:kantinkita_ppb/screens/seller/seller_dashboard_screen.dart';
import 'package:kantinkita_ppb/state/kantin_controller.dart';

void main() {
  testWidgets('Login screen tampil sesuai desain KantinKita',
      (WidgetTester tester) async {
    await tester.pumpWidget(const KantinKitaApp());

    expect(find.byType(MaterialApp), findsOneWidget);
    expect(find.text('KantinKita'), findsOneWidget);
    expect(find.text('Selamat Datang Kembali!'), findsOneWidget);
    expect(find.text('Pembeli'), findsOneWidget);
    expect(find.text('Penjual'), findsOneWidget);
    expect(find.text('Masuk Sekarang'), findsOneWidget);
  });

  testWidgets('Navigasi masuk ke beranda pembeli dan tambah ke keranjang',
      (WidgetTester tester) async {
    final app = KantinController.instance;
    app.clearCart();

    await tester.pumpWidget(const MaterialApp(home: BuyerHome()));

    expect(find.text('Self-Pickup Fast-Lane'), findsOneWidget);
    expect(find.text('Stan Kantin'), findsOneWidget);
    expect(find.text('Kantin Neo 1'), findsWidgets);
    expect(find.text('Menu Populer Favorit Mahasiswa'), findsOneWidget);

    await tester.tap(find.text('Tambah').first);
    await tester.pump();

    expect(app.cartCount, 1);
    expect(find.text('Checkout'), findsOneWidget);
    app.clearCart();
  });

  testWidgets('Dashboard penjual menampilkan antrean dapur dan tab navigasi',
      (WidgetTester tester) async {
    await tester.pumpWidget(const MaterialApp(home: SellerDashboardScreen()));

    expect(find.text('Mode Dapur'), findsOneWidget);
    expect(find.text('Ringkasan Hari Ini'), findsOneWidget);
    expect(find.text('Antrean'), findsOneWidget);
    expect(find.text('Menu'), findsOneWidget);
    expect(find.text('Buku Kas'), findsOneWidget);
    expect(find.text('Profil'), findsOneWidget);
  });

  test('Controller checkout mengurangi stok dan payout memvalidasi saldo', () {
    final app = KantinController.instance;
    app.clearCart();
    final food = app.foods.first;
    final initialStock = food.stock;
    final initialBalance = app.availableBalance;

    app.addToCart(food, quantity: 2);
    final order = app.createOrder(paymentMethod: 'QRIS Instan');

    expect(order, isNotNull);
    expect(food.stock, initialStock - 2);
    expect(app.availableBalance, initialBalance + order!.total);

    expect(app.requestPayout(10000), isFalse);
    expect(app.requestPayout(50000), isTrue);
  });
}
