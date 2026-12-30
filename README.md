# KantinKita — Aplikasi Pemesanan Makanan Kantin Kampus (PPB)

Aplikasi mobile **Flutter** untuk sistem pemesanan makanan kantin kampus (*self-pickup* tanpa antre) yang terintegrasi dengan Capstone Project (Proyek Tingkat 3, Perancangan & Pemrograman Web, dan Pemrograman Perangkat Bergerak — S1 Rekayasa Perangkat Lunak, Universitas Telkom).

## Anggota Tim
- Nama Proyek: **KantinKita**
- Tim Pengembang: *(Andini Pratiwi - 103122400060)*
                  *(Fathan Ghani - 103122400053)*
                  *(Jovanov Alvin Bertram - 103122400045)*
## Fitur Utama
### Mode Pembeli (Mahasiswa)
- **Autentikasi & Registrasi**: Login dan daftar akun dengan validasi email/nomor HP, kata sandi minimal 8 karakter, konfirmasi kata sandi, dan pemilihan mode Pembeli/Penjual.
- **Beranda Kantin**: Pemilihan lokasi kampus, pencarian menu/stan, filter kategori (`Semua`, `Makanan`, `Minuman`, `Camilan`), banner *Self-Pickup Fast-Lane*, daftar stan kantin, grid menu populer, dan *floating cart bar*.
- **Katalog Stan & Detail Menu**: Hero info stan, daftar menu per stan, kustomisasi level pedas, porsi nasi (`Porsi Normal` / `Nasi Jumbo`), catatan penjual, serta pengaturan jumlah pesanan.
- **Keranjang & Checkout**: Ringkasan lokasi ambil mandiri, ubah jumlah item, jadwal pengambilan (`Sekarang` / `Jadwalkan Nanti`), metode pembayaran (`QRIS Instan` / `Tunai di Kantin`), dan rincian biaya.
- **Pelacakan Pesanan & Ulasan**: Kartu kode ambil mandiri (`A-24`) beserta barcode, linimasa progres real-time (`Pesanan Diterima` → `Sedang Disiapkan` → `Siap Diambil` → `Selesai`), petunjuk pengambilan, konfirmasi pengambilan, dan form ulasan bintang.
- **Edit Profil & Pengaturan Akun**: Pembaruan data diri, ubah kata sandi, serta preferensi notifikasi pesanan.

### Mode Penjual (Pengelola Stan)
- **Dashboard Antrean Dapur**: Ringkasan status harian (`Pesanan Masuk`, `Sedang Dimasak`, `Siap Diambil`), filter tiket antrean, dan tombol aksi cepat perbarui status pesanan.
- **Manajemen Menu & Stok**: Pencarian & filter kategori menu, tambah/edit/hapus menu, serta toggle ketersediaan stok (`Tersedia` / `Habis`).
- **Buku Kas & Payout**: Ringkasan saldo tersedia, pendapatan hari ini, rasio pembayaran QRIS vs Tunai, riwayat transaksi, dan pengajuan penarikan dana (*payout*).
- **Jam Operasional & Ulasan**: Toggle buka/tutup stan, jadwal operasional harian (Senin–Sabtu), ringkasan rating, dan balas ulasan pembeli.
- **Profil & Pengaturan Stan**: Kelola nama kedai, lokasi gedung/lantai, deskripsi singkat (maks. 160 karakter), dan nomor WhatsApp pengelola.

## Arsitektur & Teknologi
- **Framework**: Flutter (Dart SDK >= 3.3.0)
- **Backend Ready**: `supabase_flutter` dengan skema SQL pada [`supabase/schema.sql`](supabase/schema.sql) dan fallback data lokal untuk demonstrasi offline/emulator.
- **Struktur Modul (`lib/`)**:
  - `theme/app_theme.dart`: Token warna dan tipografi *Campus Pulse Dining* (`#CC0000`, `#F8F9FB`, `#FFFFFF`, `#0F172A`, `#E2E8F0`).
  - `models/`: Model data `Food`, `Stall`, `OrderModel`, `OrderItem`, `CashTransaction`, `StallReview`.
  - `services/supabase_service.dart`: Inisialisasi opsional Supabase via `--dart-define` (tanpa menyimpan credential di source code).
  - `state/kantin_controller.dart`: State management (`ChangeNotifier`) dan logika bisnis keranjang, stok, pesanan, kas, serta ulasan.
  - `widgets/`: Komponen UI reusable (`KantinTopBar`, `AppBottomNav`, `FoodCard`, `PickupBarcode`, `KantinNetworkImage`, `PrimaryButton`).
  - `screens/auth/`, `screens/buyer/`, `screens/seller/`: Seluruh halaman aplikasi sesuai desain.

## Cara Menjalankan Aplikasi
1. Pastikan Flutter SDK telah terpasang dan emulator/perangkat Android aktif.
2. Masuk ke folder project dan unduh dependensi:
   ```bash
   flutter pub get
   ```
3. Jalankan aplikasi (mode demo lokal):
   ```bash
   flutter run
   ```
4. Untuk menghubungkan dengan proyek Supabase tanpa menaruh key di kode:
   ```bash
   flutter run --dart-define=SUPABASE_URL=https://PROJECT.supabase.co --dart-define=SUPABASE_ANON_KEY=YOUR_ANON_KEY
   ```
5. Jalankan analisis dan pengujian:
   ```bash
   flutter analyze
   flutter test
   ```
