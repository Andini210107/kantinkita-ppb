import 'dart:io';

import 'package:flutter/material.dart';
import 'package:image_picker/image_picker.dart';
import 'package:supabase_flutter/supabase_flutter.dart';

import '../../models/food.dart';
import '../../services/supabase_service.dart';
import '../../state/kantin_controller.dart';
import '../../theme/app_theme.dart';
import '../../widgets/kantin_network_image.dart';

class SellerMenuScreen extends StatefulWidget {
  const SellerMenuScreen({super.key});

  @override
  State<SellerMenuScreen> createState() => _SellerMenuScreenState();
}

class _SellerMenuScreenState extends State<SellerMenuScreen> {
  final KantinController app = KantinController.instance;
  final TextEditingController searchController = TextEditingController();

  String _selectedCat = 'Semua';
  bool _saving = false;

  static const String _bucketName = 'food-images';

  @override
  void dispose() {
    searchController.dispose();
    super.dispose();
  }

  void _showMessage(String message) {
    if (!mounted) return;

    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(content: Text(message)),
    );
  }

  List<Food> get _sellerFoods {
    final stall = app.myStall;

    if (stall == null) return [];

    return app.foods.where((food) => food.stallId == stall.id).toList();
  }

  Future<void> _toggleAvailability(Food food) async {
    if (_saving) return;

    final newStock = food.stock > 0 ? 0 : 15;

    setState(() => _saving = true);

    try {
      await app.changeFoodStockOnSupabase(food.id, newStock);

      _showMessage(
        newStock > 0
            ? 'Menu berhasil diaktifkan.'
            : 'Menu berhasil dinonaktifkan.',
      );
    } catch (e) {
      _showMessage('Gagal mengubah stok: $e');
    } finally {
      if (mounted) {
        setState(() => _saving = false);
      }
    }
  }

  Future<void> _deleteFood(Food food) async {
    if (_saving) return;

    final confirm = await showDialog<bool>(
      context: context,
      builder: (dialogContext) {
        return AlertDialog(
          title: const Text('Hapus Menu'),
          content: Text('Yakin ingin menghapus "${food.name}"?'),
          actions: [
            TextButton(
              onPressed: () => Navigator.pop(dialogContext, false),
              child: const Text('Batal'),
            ),
            ElevatedButton(
              onPressed: () => Navigator.pop(dialogContext, true),
              child: const Text('Hapus'),
            ),
          ],
        );
      },
    );

    if (!mounted || confirm != true) return;

    setState(() => _saving = true);

    try {
      await app.deleteFoodFromSupabase(food.id);
      _showMessage('Menu berhasil dihapus.');
    } catch (e) {
      _showMessage('Gagal menghapus menu: $e');
    } finally {
      if (mounted) {
        setState(() => _saving = false);
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    return AnimatedBuilder(
      animation: app,
      builder: (context, _) {
        final sellerFoods = _sellerFoods;
        final q = searchController.text.trim().toLowerCase();

        final availableCount =
            sellerFoods.where((food) => food.stock > 0).length;

        final filtered = sellerFoods.where((food) {
          final categoryMatch = _selectedCat == 'Semua' ||
              food.category == _selectedCat ||
              (_selectedCat == 'Makanan Berat' &&
                  food.category == 'Makanan');

          final queryMatch = q.isEmpty ||
              food.name.toLowerCase().contains(q) ||
              food.description.toLowerCase().contains(q) ||
              food.price.toString().contains(q);

          return categoryMatch && queryMatch;
        }).toList();

        return ListView(
          padding: const EdgeInsets.fromLTRB(16, 16, 16, 28),
          children: [
            Row(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      const Text(
                        'Manajemen Menu & Stok',
                        style: TextStyle(
                          fontSize: 22,
                          fontWeight: FontWeight.w800,
                          color: AppTheme.text,
                          letterSpacing: -0.3,
                        ),
                      ),
                      const SizedBox(height: 2),
                      Text(
                        app.myStall?.name ?? 'Stan belum terdaftar',
                        style: const TextStyle(
                          fontSize: 12.5,
                          color: AppTheme.textSecondary,
                        ),
                      ),
                    ],
                  ),
                ),
                Column(
                  crossAxisAlignment: CrossAxisAlignment.end,
                  children: [
                    Text(
                      '$availableCount/${sellerFoods.length} Tersedia',
                      style: const TextStyle(
                        fontSize: 13.5,
                        fontWeight: FontWeight.w800,
                        color: AppTheme.primary,
                      ),
                    ),
                    const Text(
                      'Aktif',
                      style: TextStyle(
                        fontSize: 11.5,
                        color: AppTheme.textSecondary,
                      ),
                    ),
                  ],
                ),
              ],
            ),
            const SizedBox(height: 14),
            ElevatedButton.icon(
              onPressed: app.myStall == null || _saving
                  ? null
                  : () => _showFoodBottomSheet(),
              icon: const Icon(Icons.add, size: 20),
              label: const Text('Tambah Menu Baru'),
            ),
            if (app.myStall == null) ...[
              const SizedBox(height: 10),
              const Text(
                'Daftarkan stan terlebih dahulu melalui profil seller sebelum menambahkan menu.',
                style: TextStyle(
                  fontSize: 12,
                  color: AppTheme.textSecondary,
                ),
              ),
            ],
            const SizedBox(height: 14),
            TextField(
              controller: searchController,
              onChanged: (_) => setState(() {}),
              decoration: InputDecoration(
                hintText: 'Cari nama menu, deskripsi, atau harga...',
                prefixIcon: const Icon(
                  Icons.search,
                  color: AppTheme.textMuted,
                  size: 20,
                ),
                suffixIcon: searchController.text.isNotEmpty
                    ? IconButton(
                        onPressed: () {
                          searchController.clear();
                          setState(() {});
                        },
                        icon: const Icon(Icons.close, size: 18),
                      )
                    : null,
              ),
            ),
            const SizedBox(height: 12),
            SizedBox(
              height: 36,
              child: ListView(
                scrollDirection: Axis.horizontal,
                children: [
                  'Semua',
                  'Makanan Berat',
                  'Minuman',
                  'Camilan',
                ].map((cat) {
                  final selected = _selectedCat == cat;

                  return Padding(
                    padding: const EdgeInsets.only(right: 8),
                    child: GestureDetector(
                      onTap: () {
                        setState(() => _selectedCat = cat);
                      },
                      child: Container(
                        padding: const EdgeInsets.symmetric(
                          horizontal: 14,
                          vertical: 7,
                        ),
                        decoration: BoxDecoration(
                          color: selected
                              ? AppTheme.text
                              : AppTheme.surface,
                          borderRadius: BorderRadius.circular(999),
                          border: selected
                              ? null
                              : Border.all(color: AppTheme.border),
                        ),
                        alignment: Alignment.center,
                        child: Text(
                          cat,
                          style: TextStyle(
                            fontSize: 12,
                            fontWeight: FontWeight.w600,
                            color: selected
                                ? Colors.white
                                : AppTheme.text,
                          ),
                        ),
                      ),
                    ),
                  );
                }).toList(),
              ),
            ),
            const SizedBox(height: 14),
            if (filtered.isEmpty)
              Container(
                padding: const EdgeInsets.all(28),
                decoration: BoxDecoration(
                  color: AppTheme.surface,
                  borderRadius: BorderRadius.circular(14),
                  border: Border.all(color: AppTheme.border),
                ),
                child: Column(
                  children: [
                    const Icon(
                      Icons.restaurant_menu,
                      size: 38,
                      color: AppTheme.textMuted,
                    ),
                    const SizedBox(height: 8),
                    Text(
                      sellerFoods.isEmpty
                          ? 'Belum ada menu'
                          : 'Menu tidak ditemukan',
                      style: const TextStyle(
                        fontWeight: FontWeight.w700,
                      ),
                    ),
                    const SizedBox(height: 4),
                    Text(
                      sellerFoods.isEmpty
                          ? 'Tambahkan menu pertama untuk kantin kamu.'
                          : 'Coba ubah kata kunci pencarian atau filter kategori.',
                      textAlign: TextAlign.center,
                      style: const TextStyle(
                        fontSize: 12,
                        color: AppTheme.textSecondary,
                      ),
                    ),
                  ],
                ),
              )
            else
              ...filtered.map(_menuCard),
          ],
        );
      },
    );
  }

  Widget _menuCard(Food food) {
    final available = food.stock > 0;

    return Opacity(
      opacity: available ? 1 : 0.78,
      child: Container(
        margin: const EdgeInsets.only(bottom: 12),
        padding: const EdgeInsets.all(12),
        decoration: BoxDecoration(
          color: AppTheme.surface,
          borderRadius: BorderRadius.circular(14),
          border: Border.all(color: AppTheme.border),
          boxShadow: AppTheme.cardShadow,
        ),
        child: Row(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Stack(
              children: [
                ClipRRect(
                  borderRadius: BorderRadius.circular(10),
                  child: KantinNetworkImage(
                    url: food.imageUrl,
                    width: 88,
                    height: 88,
                  ),
                ),
                Positioned(
                  top: 6,
                  left: 6,
                  child: Container(
                    padding: const EdgeInsets.symmetric(
                      horizontal: 6,
                      vertical: 2,
                    ),
                    decoration: BoxDecoration(
                      color: available
                          ? Colors.white.withValues(alpha: 0.92)
                          : AppTheme.primaryFixed,
                      borderRadius: BorderRadius.circular(5),
                    ),
                    child: Text(
                      available ? 'Tersedia' : 'Habis',
                      style: TextStyle(
                        fontSize: 9.5,
                        fontWeight: FontWeight.w700,
                        color: available
                            ? AppTheme.text
                            : AppTheme.primaryFixedVariant,
                      ),
                    ),
                  ),
                ),
              ],
            ),
            const SizedBox(width: 12),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Container(
                    padding: const EdgeInsets.symmetric(
                      horizontal: 8,
                      vertical: 2,
                    ),
                    decoration: BoxDecoration(
                      color: AppTheme.surfaceSubtle,
                      borderRadius: BorderRadius.circular(999),
                    ),
                    child: Text(
                      food.category == 'Makanan'
                          ? 'Makanan Berat'
                          : food.category,
                      style: const TextStyle(
                        fontSize: 10,
                        fontWeight: FontWeight.w700,
                        color: AppTheme.textSecondary,
                      ),
                    ),
                  ),
                  const SizedBox(height: 4),
                  Text(
                    food.name,
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: const TextStyle(
                      fontSize: 15,
                      fontWeight: FontWeight.w700,
                      color: AppTheme.text,
                    ),
                  ),
                  const SizedBox(height: 2),
                  Text(
                    '${AppTheme.formatRupiahSpaced(food.price)} • Stok ${food.stock}',
                    style: const TextStyle(
                      fontSize: 13.5,
                      fontWeight: FontWeight.w800,
                      color: AppTheme.primary,
                    ),
                  ),
                  const SizedBox(height: 8),
                  Wrap(
  crossAxisAlignment: WrapCrossAlignment.center,
  spacing: 6,
  runSpacing: 6,
  children: [
    SizedBox(
      height: 28,
      child: Switch(
        value: available,
        onChanged: _saving
            ? null
            : (_) => _toggleAvailability(food),
      ),
    ),
    Text(
      available ? 'Tersedia' : 'Habis',
      style: TextStyle(
        fontSize: 11.5,
        fontWeight: FontWeight.w600,
        color: available
            ? AppTheme.text
            : AppTheme.textSecondary,
      ),
    ),
    InkWell(
      onTap: _saving
          ? null
          : () => _showFoodBottomSheet(food: food),
      borderRadius: BorderRadius.circular(8),
      child: Container(
        padding: const EdgeInsets.symmetric(horizontal: 9, vertical: 6),
        decoration: BoxDecoration(
          color: AppTheme.surfaceSubtle,
          borderRadius: BorderRadius.circular(8),
        ),
        child: const Row(
          mainAxisSize: MainAxisSize.min,
          children: [
            Icon(Icons.edit_outlined, size: 14, color: AppTheme.text),
            SizedBox(width: 3),
            Text(
              'Edit',
              style: TextStyle(
                fontSize: 11.5,
                fontWeight: FontWeight.w700,
                color: AppTheme.text,
              ),
            ),
          ],
        ),
      ),
    ),
    InkWell(
      onTap: _saving ? null : () => _deleteFood(food),
      borderRadius: BorderRadius.circular(8),
      child: Container(
        padding: const EdgeInsets.symmetric(horizontal: 9, vertical: 6),
        decoration: BoxDecoration(
          color: AppTheme.primaryFixed,
          borderRadius: BorderRadius.circular(8),
        ),
        child: const Row(
          mainAxisSize: MainAxisSize.min,
          children: [
            Icon(
              Icons.delete_outline,
              size: 14,
              color: AppTheme.primaryFixedVariant,
            ),
            SizedBox(width: 3),
            Text(
              'Hapus',
              style: TextStyle(
                fontSize: 11.5,
                fontWeight: FontWeight.w700,
                color: AppTheme.primaryFixedVariant,
              ),
            ),
          ],
        ),
      ),
    ),
  ],
),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }

  Future<String> _uploadFoodImage({
    required XFile image,
    required String stallId,
  }) async {
    final client = SupabaseService.clientOrNull;

    if (client == null) {
      throw Exception('Supabase belum terhubung.');
    }

final session = client.auth.currentSession;

if (session == null) {
  throw Exception(
    'Sesi login Supabase tidak ditemukan. Silakan login kembali.',
  );
}

client.storage.setAuth(session.accessToken);

    final extension = image.name.contains('.')
        ? image.name.split('.').last.toLowerCase()
        : 'jpg';

    const allowedExtensions = ['jpg', 'jpeg', 'png', 'webp'];

    if (!allowedExtensions.contains(extension)) {
      throw Exception('Format foto harus JPG, JPEG, PNG, atau WEBP.');
    }

    final contentType = switch (extension) {
      'png' => 'image/png',
      'webp' => 'image/webp',
      _ => 'image/jpeg',
    };

    final fileName = '${DateTime.now().microsecondsSinceEpoch}.$extension';
    final storagePath = '$stallId/$fileName';

    await client.storage.from(_bucketName).uploadBinary(
          storagePath,
          await image.readAsBytes(),
          fileOptions: FileOptions(
            contentType: contentType,
            upsert: false,
          ),
        );

    return client.storage.from(_bucketName).getPublicUrl(storagePath);
  }

  Future<void> _showFoodBottomSheet({Food? food}) async {
    final stall = app.myStall;

    if (stall == null) {
      _showMessage('Daftarkan stan terlebih dahulu.');
      return;
    }

    final nameController = TextEditingController(text: food?.name ?? '');
    final descriptionController =
        TextEditingController(text: food?.description ?? '');
    final priceController =
        TextEditingController(text: food?.price.toString() ?? '');
    final stockController =
        TextEditingController(text: food?.stock.toString() ?? '15');

    XFile? selectedImage;
    String currentImageUrl = food?.imageUrl ?? '';

    String category = [
      'Makanan',
      'Minuman',
      'Camilan',
    ].contains(food?.category)
        ? food!.category
        : 'Makanan';

    bool isAvailable = (food?.stock ?? 15) > 0;
    bool isSubmitting = false;

    final messenger = ScaffoldMessenger.of(context);

    try {
      await showModalBottomSheet<void>(
        context: context,
        isScrollControlled: true,
        backgroundColor: AppTheme.surface,
        shape: const RoundedRectangleBorder(
          borderRadius: BorderRadius.vertical(
            top: Radius.circular(20),
          ),
        ),
        builder: (sheetContext) {
          return StatefulBuilder(
            builder: (builderContext, setSheetState) {
              Future<void> pickImage() async {
                try {
                  final picker = ImagePicker();

                  final image = await picker.pickImage(
                    source: ImageSource.gallery,
                    imageQuality: 85,
                    maxWidth: 1600,
                  );

                  if (image != null && sheetContext.mounted) {
                    setSheetState(() {
                      selectedImage = image;
                    });
                  }
                } catch (e) {
                  if (messenger.mounted) {
                    messenger.showSnackBar(
                      SnackBar(
                        content: Text('Gagal membuka galeri: $e'),
                      ),
                    );
                  }
                }
              }

              Widget imagePreview() {
                if (selectedImage != null) {
                  return Image.file(
                    File(selectedImage!.path),
                    width: double.infinity,
                    height: 160,
                    fit: BoxFit.cover,
                  );
                }

                if (currentImageUrl.isNotEmpty) {
                  return KantinNetworkImage(
                    url: currentImageUrl,
                    width: double.infinity,
                    height: 160,
                  );
                }

                return Container(
                  height: 160,
                  width: double.infinity,
                  color: AppTheme.surfaceSubtle,
                  child: const Column(
                    mainAxisAlignment: MainAxisAlignment.center,
                    children: [
                      Icon(
                        Icons.add_photo_alternate_outlined,
                        size: 42,
                        color: AppTheme.textMuted,
                      ),
                      SizedBox(height: 8),
                      Text(
                        'Belum ada foto menu',
                        style: TextStyle(
                          fontSize: 12,
                          color: AppTheme.textSecondary,
                        ),
                      ),
                    ],
                  ),
                );
              }

              return Padding(
                padding: EdgeInsets.fromLTRB(
                  20,
                  18,
                  20,
                  MediaQuery.of(builderContext).viewInsets.bottom + 20,
                ),
                child: SingleChildScrollView(
                  child: Column(
                    mainAxisSize: MainAxisSize.min,
                    crossAxisAlignment: CrossAxisAlignment.stretch,
                    children: [
                      Row(
                        mainAxisAlignment: MainAxisAlignment.spaceBetween,
                        children: [
                          Text(
                            food == null ? 'Tambah Menu Baru' : 'Edit Menu',
                            style: const TextStyle(
                              fontSize: 18,
                              fontWeight: FontWeight.w700,
                              color: AppTheme.text,
                            ),
                          ),
                          IconButton(
                            onPressed: isSubmitting
                                ? null
                                : () => Navigator.pop(sheetContext),
                            icon: const Icon(Icons.close),
                          ),
                        ],
                      ),
                      const SizedBox(height: 12),
                      TextField(
                        controller: nameController,
                        textCapitalization: TextCapitalization.words,
                        decoration: const InputDecoration(
                          labelText: 'Nama Menu',
                          hintText: 'Contoh: Nasi Ayam Geprek',
                        ),
                      ),
                      const SizedBox(height: 12),
                      Row(
                        children: [
                          Expanded(
                            child: TextField(
                              controller: priceController,
                              keyboardType: TextInputType.number,
                              decoration: const InputDecoration(
                                labelText: 'Harga (Rp)',
                                hintText: '15000',
                              ),
                            ),
                          ),
                          const SizedBox(width: 10),
                          Expanded(
                            child: TextField(
                              controller: stockController,
                              keyboardType: TextInputType.number,
                              decoration: const InputDecoration(
                                labelText: 'Stok',
                                hintText: '15',
                              ),
                            ),
                          ),
                        ],
                      ),
                      const SizedBox(height: 12),
                      DropdownButtonFormField<String>(
                        initialValue: category,
                        decoration: const InputDecoration(
                          labelText: 'Kategori',
                        ),
                        items: const [
                          DropdownMenuItem(
                            value: 'Makanan',
                            child: Text('Makanan Berat'),
                          ),
                          DropdownMenuItem(
                            value: 'Minuman',
                            child: Text('Minuman'),
                          ),
                          DropdownMenuItem(
                            value: 'Camilan',
                            child: Text('Camilan'),
                          ),
                        ],
                        onChanged: isSubmitting
                            ? null
                            : (value) {
                                if (value == null) return;
                                setSheetState(() => category = value);
                              },
                      ),
                      const SizedBox(height: 12),
                      TextField(
                        controller: descriptionController,
                        maxLines: 3,
                        minLines: 2,
                        textCapitalization: TextCapitalization.sentences,
                        decoration: const InputDecoration(
                          labelText: 'Deskripsi Menu',
                          hintText: 'Jelaskan bahan atau keunggulan menu...',
                          alignLabelWithHint: true,
                        ),
                      ),
                      const SizedBox(height: 14),

                      // Foto menu dari galeri.
                      const Text(
                        'Foto Menu (opsional)',
                        style: TextStyle(
                          fontSize: 12,
                          fontWeight: FontWeight.w600,
                          color: AppTheme.textSecondary,
                        ),
                      ),
                      const SizedBox(height: 7),
                      ClipRRect(
                        borderRadius: BorderRadius.circular(12),
                        child: imagePreview(),
                      ),
                      const SizedBox(height: 8),
                      Row(
                        children: [
                          Expanded(
                            child: OutlinedButton.icon(
                              onPressed: isSubmitting ? null : pickImage,
                              icon: const Icon(
                                Icons.photo_library_outlined,
                                size: 18,
                              ),
                              label: const Text('Pilih dari Galeri'),
                            ),
                          ),
                          if (selectedImage != null ||
                              currentImageUrl.isNotEmpty) ...[
                            const SizedBox(width: 8),
                            IconButton(
                              tooltip: 'Hapus foto',
                              onPressed: isSubmitting
                                  ? null
                                  : () {
                                      setSheetState(() {
                                        selectedImage = null;
                                        currentImageUrl = '';
                                      });
                                    },
                              icon: const Icon(
                                Icons.delete_outline,
                                color: AppTheme.primary,
                              ),
                            ),
                          ],
                        ],
                      ),
                      const SizedBox(height: 10),
                      Row(
                        mainAxisAlignment: MainAxisAlignment.spaceBetween,
                        children: [
                          const Text(
                            'Status Ketersediaan',
                            style: TextStyle(
                              fontWeight: FontWeight.w600,
                              color: AppTheme.text,
                            ),
                          ),
                          Switch(
                            value: isAvailable,
                            onChanged: isSubmitting
                                ? null
                                : (value) {
                                    setSheetState(() {
                                      isAvailable = value;
                                    });
                                  },
                          ),
                        ],
                      ),
                      const SizedBox(height: 14),
                      Row(
                        children: [
                          Expanded(
                            child: OutlinedButton(
                              onPressed: isSubmitting
                                  ? null
                                  : () => Navigator.pop(sheetContext),
                              child: const Text('Batal'),
                            ),
                          ),
                          const SizedBox(width: 10),
                          Expanded(
                            child: ElevatedButton(
                              onPressed: isSubmitting
                                  ? null
                                  : () async {
                                      final menuName =
                                          nameController.text.trim();

                                      final parsedPrice = int.tryParse(
                                        priceController.text.trim(),
                                      );

                                      final parsedStock = int.tryParse(
                                        stockController.text.trim(),
                                      );

                                      if (menuName.isEmpty ||
                                          parsedPrice == null ||
                                          parsedPrice <= 0 ||
                                          parsedStock == null ||
                                          parsedStock < 0) {
                                        messenger.showSnackBar(
                                          const SnackBar(
                                            content: Text(
                                              'Nama, harga, dan stok harus valid.',
                                            ),
                                          ),
                                        );
                                        return;
                                      }

                                      final finalStock = isAvailable
                                          ? (parsedStock > 0 ? parsedStock : 15)
                                          : 0;

                                      setSheetState(() {
                                        isSubmitting = true;
                                      });

                                      try {
                                        var finalImageUrl = currentImageUrl;

                                        if (selectedImage != null) {
                                          finalImageUrl =
                                              await _uploadFoodImage(
                                            image: selectedImage!,
                                            stallId: stall.id,
                                          );
                                        }

                                        final newFood = Food(
                                          id: food?.id ?? '',
                                          name: menuName,
                                          description:
                                              descriptionController.text.trim(),
                                          category: category,
                                          stallId: stall.id,
                                          price: parsedPrice,
                                          stock: finalStock,
                                          rating: food?.rating ?? 0,
                                          reviewCount:
                                              food?.reviewCount ?? 0,
                                          isHalal: food?.isHalal ?? true,
                                          isBestSeller:
                                              food?.isBestSeller ?? false,
                                          imageUrl: finalImageUrl,
                                        );

                                        await app.saveFoodToSupabase(newFood);

                                        if (!sheetContext.mounted) return;

                                        Navigator.pop(sheetContext);

                                        if (messenger.mounted) {
                                          messenger.showSnackBar(
                                            SnackBar(
                                              content: Text(
                                                food == null
                                                    ? 'Menu berhasil ditambahkan.'
                                                    : 'Menu berhasil diperbarui.',
                                              ),
                                            ),
                                          );
                                        }
                                      } catch (e) {
                                        if (sheetContext.mounted) {
                                          setSheetState(() {
                                            isSubmitting = false;
                                          });
                                        }

                                        if (messenger.mounted) {
                                          messenger.showSnackBar(
                                            SnackBar(
                                              content: Text(
                                                'Gagal menyimpan menu: $e',
                                              ),
                                            ),
                                          );
                                        }
                                      }
                                    },
                              child: isSubmitting
                                  ? const SizedBox(
                                      height: 18,
                                      width: 18,
                                      child: CircularProgressIndicator(
                                        strokeWidth: 2,
                                      ),
                                    )
                                  : const Text('Simpan Menu'),
                            ),
                          ),
                        ],
                      ),
                    ],
                  ),
                ),
              );
            },
          );
        },
      );
    } finally {
      await Future.delayed(const Duration(milliseconds: 300));

      nameController.dispose();
      descriptionController.dispose();
      priceController.dispose();
      stockController.dispose();
    }
  }
}