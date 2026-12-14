import 'dart:typed_data';
import 'package:flutter/foundation.dart' show kIsWeb;
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:image_picker/image_picker.dart';
import '../../../app/theme/app_colors.dart';
import '../../../core/constants/app_constants.dart';
import '../../../core/utils/validators.dart';
import '../../../core/widgets/app_button.dart';
import '../../../core/widgets/app_text_field.dart';
import '../../../core/widgets/findit_logo.dart';
import '../../../core/widgets/neo_grid_background.dart';
import '../../../shared/models/category_model.dart';
import '../../../shared/providers/common_providers.dart';
import '../../auth/domain/user_profile.dart';
import 'admin_providers.dart';
import 'widgets/admin_pos_dialogs.dart';

class AdminCreateReportScreen extends ConsumerStatefulWidget {
  final String initialReportType; // 'found' | 'lost'

  const AdminCreateReportScreen({
    super.key,
    this.initialReportType = 'found',
  });

  @override
  ConsumerState<AdminCreateReportScreen> createState() =>
      _AdminCreateReportScreenState();
}

class _AdminCreateReportScreenState
    extends ConsumerState<AdminCreateReportScreen> {
  final _formKey = GlobalKey<FormState>();
  late String _reportType;

  final _nimSearchController = TextEditingController();
  final _itemNameController = TextEditingController();
  final _locationController = TextEditingController();
  final _descriptionController = TextEditingController();
  final _secretNoteController = TextEditingController();

  CategoryModel? _selectedCategory;
  String? _selectedLocker; // null = akan di-set ke BOX kosong pertama saat data loaded
  bool _printBarcodeAfterSave = true;

  UserProfile? _matchedStudent;
  bool _isCheckingNim = false;
  bool _nimNotFound = false;

  final List<({XFile file, Uint8List bytes})> _selectedImages = [];
  final ImagePicker _picker = ImagePicker();
  bool _isSubmitting = false;

  static const List<String> _lockerBoxes = [
    'BOX 01',
    'BOX 02',
    'BOX 03',
    'BOX 04',
    'BOX 05',
    'BOX 06',
    'BOX 07',
    'BOX 08',
  ];

  @override
  void initState() {
    super.initState();
    _reportType = widget.initialReportType == 'lost' ? 'lost' : 'found';
  }

  @override
  void dispose() {
    _nimSearchController.dispose();
    _itemNameController.dispose();
    _locationController.dispose();
    _descriptionController.dispose();
    _secretNoteController.dispose();
    super.dispose();
  }

  Future<void> _lookupStudent() async {
    final q = _nimSearchController.text.trim();
    if (q.isEmpty) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Masukkan NIM atau nama mahasiswa dulu.')),
      );
      return;
    }

    setState(() {
      _isCheckingNim = true;
      _nimNotFound = false;
    });

    final result =
        await ref.read(adminRepositoryProvider).lookupStudentByNim(q);

    if (!mounted) return;
    setState(() {
      _isCheckingNim = false;
      _matchedStudent = result;
      _nimNotFound = result == null;
    });
  }

  Future<void> _pickImage(ImageSource source) async {
    if (_selectedImages.length >= 3) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Maksimal 3 foto per laporan.')),
      );
      return;
    }

    try {
      final picked = await _picker.pickImage(
        source: source,
        maxWidth: 1200,
        maxHeight: 1200,
        imageQuality: 80,
      );
      if (picked == null) return;

      final bytes = await picked.readAsBytes();
      if (bytes.length > AppConstants.maxImageSizeBytes) {
        if (!mounted) return;
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(
            content: Text('Ukuran foto maksimal 5MB.'),
            backgroundColor: AppColors.error,
          ),
        );
        return;
      }
      if (!mounted) return;
      setState(() => _selectedImages.add((file: picked, bytes: bytes)));
    } catch (e) {
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text('Gagal memilih foto: $e')),
      );
    }
  }

  void _openImagePicker() {
    if (kIsWeb) {
      _pickImage(ImageSource.gallery);
      return;
    }
    showModalBottomSheet(
      context: context,
      backgroundColor: AppColors.surface,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(20)),
        side: BorderSide(color: AppColors.neoBorder, width: 2),
      ),
      builder: (ctx) => SafeArea(
        child: Padding(
          padding: const EdgeInsets.all(16),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              ListTile(
                leading: const Icon(Icons.camera_alt_outlined,
                    color: AppColors.primary),
                title: const Text('Ambil Foto Kamera Pos',
                    style: TextStyle(fontWeight: FontWeight.w700)),
                onTap: () {
                  Navigator.pop(ctx);
                  _pickImage(ImageSource.camera);
                },
              ),
              ListTile(
                leading: const Icon(Icons.photo_library_outlined,
                    color: AppColors.primary),
                title: const Text('Pilih dari Galeri',
                    style: TextStyle(fontWeight: FontWeight.w700)),
                onTap: () {
                  Navigator.pop(ctx);
                  _pickImage(ImageSource.gallery);
                },
              ),
            ],
          ),
        ),
      ),
    );
  }

  Future<void> _submitReport({required bool publishImmediately}) async {
    if (!_formKey.currentState!.validate()) return;

    setState(() => _isSubmitting = true);

    try {
      final repo = ref.read(adminRepositoryProvider);
      final desc = _descriptionController.text.trim().isNotEmpty
          ? _descriptionController.text.trim()
          : (_reportType == 'found'
              ? 'Barang temuan dicatat langsung di Meja Layanan Pos BAAK Kaliabang.'
              : 'Laporan kehilangan dicatat langsung melalui Pos BAAK Kaliabang.');

      final created = await repo.adminCreateReport(
        reportType: _reportType,
        itemName: _itemNameController.text,
        categoryId: _selectedCategory?.id,
        location: _locationController.text,
        description: desc,
        secretNote: _secretNoteController.text,
        lockerCode: _reportType == 'found' ? _selectedLocker : null,
        studentProfile: _matchedStudent,
        walkInNim: _nimSearchController.text,
        imageFiles: _selectedImages.map((e) => e.file).toList(),
        publishImmediately: publishImmediately,
      );

      invalidateAllAdminReportProviders(ref);

      if (!mounted) return;

      if (_printBarcodeAfterSave) {
        await showAdminBarcodeTicketDialog(
          context,
          created,
          lockerCode: _reportType == 'found' ? _selectedLocker : null,
        );
      }

      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text(
            publishImmediately
                ? 'Laporan ${created.reportCode} berhasil disimpan & diterbitkan!'
                : 'Draf ${created.reportCode} disimpan ke Antrean Verifikasi Pos.',
          ),
          backgroundColor: AppColors.success,
        ),
      );
      context.pop();
    } catch (e) {
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text('Gagal menyimpan laporan: $e'),
          backgroundColor: AppColors.error,
        ),
      );
    } finally {
      if (mounted) setState(() => _isSubmitting = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final categoriesAsync = ref.watch(categoriesProvider);
    final occupiedAsync = ref.watch(adminOccupiedLockersProvider);
    final occupiedSet = occupiedAsync.asData?.value ?? <String>{};

    // Auto-pilih BOX kosong pertama (inisialisasi atau jika loker terpilih terisi)
    if (occupiedAsync.hasValue) {
      if (_selectedLocker == null || occupiedSet.contains(_selectedLocker)) {
        final free = _lockerBoxes.firstWhere(
          (b) => !occupiedSet.contains(b),
          orElse: () => _lockerBoxes.first,
        );
        // Gunakan post-frame agar tidak set state di tengah build
        WidgetsBinding.instance.addPostFrameCallback((_) {
          if (mounted && _selectedLocker != free) {
            setState(() => _selectedLocker = free);
          }
        });
      }
    }
    final emptyLockerCount =
        _lockerBoxes.where((b) => !occupiedSet.contains(b)).length;

    return Scaffold(
      backgroundColor: AppColors.background,
      appBar: AppBar(
        titleSpacing: 8,
        title: const Row(
          children: [
            FindItLogo(size: 30, withHardShadow: false),
            SizedBox(width: 10),
            Text('Input Pos BAAK'),
          ],
        ),
      ),
      body: NeoGridBackground(
        child: SafeArea(
          child: Form(
            key: _formKey,
            child: ListView(
              padding: const EdgeInsets.fromLTRB(16, 12, 16, 28),
              children: [
                // 1. Operational Mode Header Card
                Container(
                  padding: const EdgeInsets.all(16),
                  decoration: AppColors.neoBox(
                    color: AppColors.surface,
                    radius: 16,
                    borderWidth: 2,
                    shadowOffset: const Offset(3.5, 3.5),
                  ),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Row(
                        children: [
                          Container(
                            padding: const EdgeInsets.symmetric(
                              horizontal: 9,
                              vertical: 4,
                            ),
                            decoration: AppColors.neoBox(
                              color: AppColors.accentYellow,
                              radius: 8,
                              borderWidth: 1.5,
                              shadowOffset: const Offset(1.5, 1.5),
                            ),
                            child: const Row(
                              mainAxisSize: MainAxisSize.min,
                              children: [
                                Icon(
                                  Icons.circle,
                                  size: 8,
                                  color: AppColors.success,
                                ),
                                SizedBox(width: 5),
                                Text(
                                  'MODE OPERASIONAL PETUGAS',
                                  style: TextStyle(
                                    fontSize: 9.5,
                                    fontWeight: FontWeight.w900,
                                    color: AppColors.neoBorder,
                                  ),
                                ),
                              ],
                            ),
                          ),
                          const Spacer(),
                          const Text(
                            'POS BAAK-01',
                            style: TextStyle(
                              fontSize: 10.5,
                              fontWeight: FontWeight.w800,
                              color: AppColors.textSecondary,
                            ),
                          ),
                        ],
                      ),
                      const SizedBox(height: 10),
                      const Text(
                        'Input Cepat Inventaris',
                        style: TextStyle(
                          fontSize: 19,
                          fontWeight: FontWeight.w900,
                          color: AppColors.textPrimary,
                        ),
                      ),
                      const SizedBox(height: 2),
                      const Text(
                        'Meja Layanan Terpadu Lt. 1 Kampus BSI Kaliabang (Bekasi Utara)',
                        style: TextStyle(
                          fontSize: 11.5,
                          color: AppColors.textSecondary,
                        ),
                      ),
                    ],
                  ),
                ),
                const SizedBox(height: 16),

                // 2. PILIH JENIS PELAYANAN MEJA BAAK
                const Text(
                  'PILIH JENIS PELAYANAN MEJA BAAK',
                  style: TextStyle(
                    fontSize: 11,
                    fontWeight: FontWeight.w900,
                    letterSpacing: 0.6,
                    color: AppColors.textSecondary,
                  ),
                ),
                const SizedBox(height: 8),

                _ServiceTypeCard(
                  title: 'Titipan Barang Temuan',
                  subtitle:
                      'Mahasiswa/dosen/OB menyerahkan barang yang ditemukan di area kampus ke pos BAAK.',
                  badgeText: '+10 POIN CIVITAS',
                  badgeColor: AppColors.accentMint,
                  badgeFg: AppColors.neoBorder,
                  assetPath: AppConstants.iconTitipTemuan,
                  isSelected: _reportType == 'found',
                  selectedBg: AppColors.accentYellowLight,
                  onTap: () => setState(() => _reportType = 'found'),
                ),
                const SizedBox(height: 10),
                _ServiceTypeCard(
                  title: 'Laporan Kehilangan Civitas',
                  subtitle:
                      'Bantu civitas kampus yang mencari barangnya dengan membuat tiket resmi pencarian.',
                  badgeText: 'WALK-IN POS',
                  badgeColor: AppColors.error,
                  badgeFg: Colors.white,
                  assetPath: AppConstants.iconLaporHilang,
                  isSelected: _reportType == 'lost',
                  selectedBg: const Color(0xFFFEF08A),
                  onTap: () => setState(() => _reportType = 'lost'),
                ),
                const SizedBox(height: 16),

                // 3. DATA PENEMU / PELAPOR (SIVITAS BSI)
                Container(
                  padding: const EdgeInsets.all(16),
                  decoration: AppColors.neoBox(
                    color: AppColors.surface,
                    radius: 16,
                    borderWidth: 2,
                    shadowOffset: const Offset(3, 3),
                  ),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Row(
                        children: [
                          const Icon(
                            Icons.badge_outlined,
                            size: 18,
                            color: AppColors.primary,
                          ),
                          const SizedBox(width: 8),
                          Expanded(
                            child: Text(
                              _reportType == 'found'
                                  ? 'Data Penemu (Sivitas BSI)'
                                  : 'Data Pelapor (Sivitas BSI)',
                              style: const TextStyle(
                                fontSize: 14,
                                fontWeight: FontWeight.w900,
                                color: AppColors.textPrimary,
                              ),
                            ),
                          ),
                          Container(
                            padding: const EdgeInsets.symmetric(
                              horizontal: 7,
                              vertical: 3,
                            ),
                            decoration: BoxDecoration(
                              color: AppColors.surfaceContainerLow,
                              borderRadius: BorderRadius.circular(6),
                              border: Border.all(
                                color: AppColors.neoBorder,
                                width: 1.2,
                              ),
                            ),
                            child: const Text(
                              'CARI CIVITAS',
                              style: TextStyle(
                                fontSize: 9,
                                fontWeight: FontWeight.w900,
                                color: AppColors.textSecondary,
                              ),
                            ),
                          ),
                        ],
                      ),
                      const SizedBox(height: 12),
                      const Text(
                        'NIM / NIP / NAMA CIVITAS (OPSIONAL)',
                        style: TextStyle(
                          fontSize: 10.5,
                          fontWeight: FontWeight.w900,
                          color: AppColors.textSecondary,
                        ),
                      ),
                      const SizedBox(height: 6),
                      Row(
                        children: [
                          Expanded(
                            child: TextField(
                              controller: _nimSearchController,
                              decoration: const InputDecoration(
                                hintText: 'Contoh: 12210892 atau Rian',
                                prefixIcon: Icon(Icons.search_rounded, size: 19),
                                contentPadding: EdgeInsets.symmetric(
                                  horizontal: 12,
                                  vertical: 12,
                                ),
                              ),
                              onSubmitted: (_) => _lookupStudent(),
                            ),
                          ),
                          const SizedBox(width: 8),
                          GestureDetector(
                            onTap: _isCheckingNim ? null : _lookupStudent,
                            child: Container(
                              height: 46,
                              padding:
                                  const EdgeInsets.symmetric(horizontal: 14),
                              decoration: AppColors.neoBox(
                                color: AppColors.primary,
                                radius: 12,
                                borderWidth: 2,
                                shadowOffset: const Offset(2.5, 2.5),
                              ),
                              child: Center(
                                child: _isCheckingNim
                                    ? const SizedBox(
                                        width: 16,
                                        height: 16,
                                        child: CircularProgressIndicator(
                                          strokeWidth: 2,
                                          color: Colors.white,
                                        ),
                                      )
                                    : const Row(
                                        children: [
                                          Icon(
                                            Icons.verified_outlined,
                                            size: 16,
                                            color: Colors.white,
                                          ),
                                          SizedBox(width: 4),
                                          Text(
                                            'Cek',
                                            style: TextStyle(
                                              fontSize: 12.5,
                                              fontWeight: FontWeight.w900,
                                              color: Colors.white,
                                            ),
                                          ),
                                        ],
                                      ),
                              ),
                            ),
                          ),
                        ],
                      ),
                      if (_matchedStudent != null) ...[
                        const SizedBox(height: 10),
                        Container(
                          padding: const EdgeInsets.all(10),
                          decoration: AppColors.neoBox(
                            color: AppColors.successContainer,
                            radius: 12,
                            borderWidth: 1.6,
                            shadowOffset: const Offset(1.5, 1.5),
                          ),
                          child: Row(
                            children: [
                              CircleAvatar(
                                radius: 17,
                                backgroundColor: AppColors.primary,
                                child: Text(
                                  _matchedStudent!.fullName.isNotEmpty
                                      ? _matchedStudent!.fullName[0]
                                          .toUpperCase()
                                      : 'M',
                                  style: const TextStyle(
                                    color: Colors.white,
                                    fontWeight: FontWeight.w900,
                                    fontSize: 13,
                                  ),
                                ),
                              ),
                              const SizedBox(width: 10),
                              Expanded(
                                child: Column(
                                  crossAxisAlignment: CrossAxisAlignment.start,
                                  children: [
                                    Text(
                                      _matchedStudent!.fullName,
                                      style: const TextStyle(
                                        fontSize: 13,
                                        fontWeight: FontWeight.w900,
                                        color: AppColors.textPrimary,
                                      ),
                                    ),
                                    Text(
                                      'NIM ${_matchedStudent!.nim ?? '-'} • ${_matchedStudent!.jurusan ?? 'UBSI Kaliabang'}',
                                      maxLines: 1,
                                      overflow: TextOverflow.ellipsis,
                                      style: const TextStyle(
                                        fontSize: 11,
                                        color: AppColors.textSecondary,
                                      ),
                                    ),
                                  ],
                                ),
                              ),
                              IconButton(
                                icon: const Icon(Icons.close_rounded, size: 18),
                                tooltip: 'Hapus pilihan',
                                onPressed: () {
                                  setState(() {
                                    _matchedStudent = null;
                                    _nimSearchController.clear();
                                  });
                                },
                              ),
                            ],
                          ),
                        ),
                      ] else if (_nimNotFound) ...[
                        const SizedBox(height: 8),
                        Container(
                          padding: const EdgeInsets.all(9),
                          decoration: BoxDecoration(
                            color: AppColors.warningContainer,
                            borderRadius: BorderRadius.circular(10),
                            border: Border.all(
                              color: AppColors.neoBorder,
                              width: 1.4,
                            ),
                          ),
                          child: const Text(
                            'NIM belum terdaftar di aplikasi. Laporan tetap dapat disimpan sebagai catatan Walk-In Petugas Pos.',
                            style: TextStyle(
                              fontSize: 11,
                              fontWeight: FontWeight.w700,
                              color: AppColors.textPrimary,
                            ),
                          ),
                        ),
                      ],
                    ],
                  ),
                ),
                const SizedBox(height: 16),

                // 4. SPESIFIKASI & RINCIAN BARANG
                Container(
                  padding: const EdgeInsets.all(16),
                  decoration: AppColors.neoBox(
                    color: AppColors.surface,
                    radius: 16,
                    borderWidth: 2,
                    shadowOffset: const Offset(3, 3),
                  ),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      const Row(
                        children: [
                          Icon(
                            Icons.inventory_2_outlined,
                            size: 18,
                            color: AppColors.primary,
                          ),
                          SizedBox(width: 8),
                          Text(
                            'Spesifikasi & Rincian Barang',
                            style: TextStyle(
                              fontSize: 14,
                              fontWeight: FontWeight.w900,
                              color: AppColors.textPrimary,
                            ),
                          ),
                        ],
                      ),
                      const SizedBox(height: 14),
                      AppTextField(
                        controller: _itemNameController,
                        label: 'Nama Ringkas Barang',
                        hint: 'Contoh: Kunci Motor Honda Vario 160',
                        validator: (v) =>
                            FormValidators.requiredField(v, 'Nama barang'),
                      ),
                      const SizedBox(height: 14),
                      const Text(
                        'KATEGORI BARANG',
                        style: TextStyle(
                          fontSize: 11.5,
                          fontWeight: FontWeight.w900,
                          color: AppColors.textPrimary,
                          letterSpacing: 0.6,
                        ),
                      ),
                      const SizedBox(height: 6),
                      categoriesAsync.when(
                        data: (cats) => DropdownButtonFormField<CategoryModel>(
                          initialValue: _selectedCategory,
                          decoration: const InputDecoration(
                            hintText: 'Pilih kategori barang',
                          ),
                          items: cats
                              .map(
                                (c) => DropdownMenuItem(
                                  value: c,
                                  child: Text(c.name),
                                ),
                              )
                              .toList(),
                          onChanged: (c) =>
                              setState(() => _selectedCategory = c),
                          validator: (v) =>
                              v == null ? 'Kategori wajib dipilih.' : null,
                        ),
                        loading: () => const LinearProgressIndicator(),
                        error: (_, _) =>
                            const Text('Gagal memuat kategori master.'),
                      ),
                      const SizedBox(height: 14),
                      AppTextField(
                        controller: _locationController,
                        label: _reportType == 'found'
                            ? 'Titik Lokasi Ditemukan (Kaliabang)'
                            : 'Titik Lokasi Perkiraan Hilang',
                        hint: 'Contoh: Parkiran Motor Barat / Lab Komputer 304',
                        validator: (v) =>
                            FormValidators.requiredField(v, 'Lokasi'),
                      ),
                      const SizedBox(height: 14),
                      AppTextField(
                        controller: _descriptionController,
                        label: 'Deskripsi Umum Barang',
                        hint: 'Warna, merk, kondisi fisik yang tampil di publik...',
                        maxLines: 3,
                        validator: (v) =>
                            FormValidators.requiredField(v, 'Deskripsi'),
                      ),
                    ],
                  ),
                ),
                const SizedBox(height: 16),

                // 5. ALOKASI LOKER FISIK BAAK LT. 1 (khusus Temuan)
                if (_reportType == 'found') ...[
                  Container(
                    padding: const EdgeInsets.all(16),
                    decoration: AppColors.neoBox(
                      color: AppColors.surface,
                      radius: 16,
                      borderWidth: 2,
                      shadowOffset: const Offset(3, 3),
                    ),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Row(
                          children: [
                            const Icon(
                              Icons.lock_outline_rounded,
                              size: 18,
                              color: AppColors.primary,
                            ),
                            const SizedBox(width: 8),
                            const Expanded(
                              child: Text(
                                'Alokasi Loker Fisik BAAK Lt. 1',
                                style: TextStyle(
                                  fontSize: 14,
                                  fontWeight: FontWeight.w900,
                                  color: AppColors.textPrimary,
                                ),
                              ),
                            ),
                            Text(
                              '$emptyLockerCount KOSONG',
                              style: const TextStyle(
                                fontSize: 11,
                                fontWeight: FontWeight.w900,
                                color: AppColors.primary,
                              ),
                            ),
                          ],
                        ),
                        const SizedBox(height: 6),
                        const Text(
                          'Pilih kompartemen lemari besi pos untuk penyimpanan fisik sementara:',
                          style: TextStyle(
                            fontSize: 11.5,
                            color: AppColors.textSecondary,
                          ),
                        ),
                        const SizedBox(height: 12),
                        GridView.builder(
                          shrinkWrap: true,
                          physics: const NeverScrollableScrollPhysics(),
                          itemCount: _lockerBoxes.length,
                          gridDelegate:
                              const SliverGridDelegateWithFixedCrossAxisCount(
                            crossAxisCount: 4,
                            mainAxisSpacing: 8,
                            crossAxisSpacing: 8,
                            childAspectRatio: 1.35,
                          ),
                          itemBuilder: (ctx, idx) {
                            final box = _lockerBoxes[idx];
                            final isOccupied = occupiedSet.contains(box);
                            final isSelected = _selectedLocker == box;

                            return GestureDetector(
                              onTap: isOccupied
                                  ? () {
                                      ScaffoldMessenger.of(context)
                                          .showSnackBar(
                                        SnackBar(
                                          content: Text(
                                            '$box sedang terisi oleh barang aktif lain.',
                                          ),
                                        ),
                                      );
                                    }
                                  : () => setState(() => _selectedLocker = box),
                              child: Container(
                                decoration: AppColors.neoBox(
                                  color: isOccupied
                                      ? AppColors.surfaceContainerLow
                                      : (isSelected
                                          ? AppColors.accentYellowLight
                                          : AppColors.surface),
                                  radius: 10,
                                  borderWidth: isSelected ? 2.2 : 1.5,
                                  shadowOffset: isSelected
                                      ? const Offset(2, 2)
                                      : Offset.zero,
                                  borderColor: isOccupied
                                      ? AppColors.outlineVariant
                                      : AppColors.neoBorder,
                                ),
                                child: Column(
                                  mainAxisAlignment: MainAxisAlignment.center,
                                  children: [
                                    Text(
                                      box,
                                      style: TextStyle(
                                        fontSize: 11,
                                        fontWeight: FontWeight.w900,
                                        color: isOccupied
                                            ? AppColors.textTertiary
                                            : AppColors.textPrimary,
                                      ),
                                    ),
                                    const SizedBox(height: 2),
                                    Text(
                                      isOccupied
                                          ? 'TERISI'
                                          : (isSelected
                                              ? '✓ DIPILIH'
                                              : 'KOSONG'),
                                      style: TextStyle(
                                        fontSize: 8.5,
                                        fontWeight: FontWeight.w900,
                                        color: isOccupied
                                            ? AppColors.error
                                            : (isSelected
                                                ? AppColors.neoBorder
                                                : AppColors.success),
                                      ),
                                    ),
                                  ],
                                ),
                              ),
                            );
                          },
                        ),
                      ],
                    ),
                  ),
                  const SizedBox(height: 16),
                ],

                // 6. DOKUMENTASI FISIK & BARCODE + CIRI RAHASIA
                Container(
                  padding: const EdgeInsets.all(16),
                  decoration: AppColors.neoBox(
                    color: AppColors.surface,
                    radius: 16,
                    borderWidth: 2,
                    shadowOffset: const Offset(3, 3),
                  ),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      const Row(
                        children: [
                          Icon(
                            Icons.photo_camera_outlined,
                            size: 18,
                            color: AppColors.primary,
                          ),
                          SizedBox(width: 8),
                          Text(
                            'Dokumentasi Fisik & Barcode',
                            style: TextStyle(
                              fontSize: 14,
                              fontWeight: FontWeight.w900,
                              color: AppColors.textPrimary,
                            ),
                          ),
                        ],
                      ),
                      const SizedBox(height: 12),

                      Wrap(
                        spacing: 10,
                        runSpacing: 10,
                        children: [
                          InkWell(
                            onTap: _openImagePicker,
                            borderRadius: BorderRadius.circular(12),
                            child: Container(
                              width: 116,
                              height: 88,
                              decoration: AppColors.neoBox(
                                color: AppColors.infoContainer,
                                radius: 12,
                                borderWidth: 1.8,
                                shadowOffset: const Offset(2, 2),
                              ),
                              child: const Column(
                                mainAxisAlignment: MainAxisAlignment.center,
                                children: [
                                  Icon(
                                    Icons.add_a_photo_outlined,
                                    color: AppColors.primary,
                                    size: 26,
                                  ),
                                  SizedBox(height: 5),
                                  Text(
                                    'Foto Fisik Pos',
                                    style: TextStyle(
                                      fontSize: 11,
                                      fontWeight: FontWeight.w900,
                                      color: AppColors.textPrimary,
                                    ),
                                  ),
                                ],
                              ),
                            ),
                          ),
                          ..._selectedImages.asMap().entries.map((entry) {
                            final idx = entry.key;
                            return Stack(
                              clipBehavior: Clip.none,
                              children: [
                                Container(
                                  width: 108,
                                  height: 88,
                                  decoration: AppColors.neoBox(
                                    color: AppColors.surfaceContainerLow,
                                    radius: 12,
                                    borderWidth: 1.8,
                                    shadowOffset: const Offset(2, 2),
                                  ),
                                  clipBehavior: Clip.antiAlias,
                                  child: Image.memory(
                                    entry.value.bytes,
                                    fit: BoxFit.cover,
                                  ),
                                ),
                                Positioned(
                                  top: -6,
                                  right: -6,
                                  child: GestureDetector(
                                    onTap: () => setState(
                                      () => _selectedImages.removeAt(idx),
                                    ),
                                    child: Container(
                                      padding: const EdgeInsets.all(4),
                                      decoration: BoxDecoration(
                                        color: AppColors.error,
                                        shape: BoxShape.circle,
                                        border: Border.all(
                                          color: AppColors.neoBorder,
                                          width: 1.5,
                                        ),
                                      ),
                                      child: const Icon(
                                        Icons.close_rounded,
                                        size: 13,
                                        color: Colors.white,
                                      ),
                                    ),
                                  ),
                                ),
                              ],
                            );
                          }),
                        ],
                      ),
                      const SizedBox(height: 14),

                      // Checkbox Cetak Stiker Label Barcode Otomatis
                      InkWell(
                        onTap: () => setState(
                          () => _printBarcodeAfterSave = !_printBarcodeAfterSave,
                        ),
                        borderRadius: BorderRadius.circular(12),
                        child: Container(
                          padding: const EdgeInsets.symmetric(
                            horizontal: 10,
                            vertical: 10,
                          ),
                          decoration: AppColors.neoBox(
                            color: AppColors.infoContainer,
                            radius: 12,
                            borderWidth: 1.6,
                            shadowOffset: const Offset(1.5, 1.5),
                          ),
                          child: Row(
                            children: [
                              Checkbox(
                                value: _printBarcodeAfterSave,
                                activeColor: AppColors.primary,
                                onChanged: (v) => setState(
                                  () => _printBarcodeAfterSave = v ?? true,
                                ),
                              ),
                              const Expanded(
                                child: Column(
                                  crossAxisAlignment: CrossAxisAlignment.start,
                                  children: [
                                    Text(
                                      'Tampilkan Stiker Label Barcode Pos',
                                      style: TextStyle(
                                        fontSize: 12.5,
                                        fontWeight: FontWeight.w900,
                                        color: AppColors.textPrimary,
                                      ),
                                    ),
                                    Text(
                                      'Buat kode tiket & Berita Acara POS BAAK otomatis setelah simpan',
                                      style: TextStyle(
                                        fontSize: 10.5,
                                        color: AppColors.textSecondary,
                                      ),
                                    ),
                                  ],
                                ),
                              ),
                            ],
                          ),
                        ),
                      ),
                      const SizedBox(height: 14),

                      AppTextField(
                        controller: _secretNoteController,
                        label: 'Catatan Ciri Khusus / Kunci Verifikasi',
                        hint:
                            'Contoh: Gantungan kelinci cokelat, goresan cat putih di pangkal kunci...',
                        maxLines: 3,
                      ),
                    ],
                  ),
                ),
                const SizedBox(height: 20),

                // 7. Submit Buttons
                AppButton(
                  label: 'SIMPAN & CETAK BERITA ACARA',
                  icon: const Icon(
                    Icons.receipt_long_rounded,
                    size: 18,
                    color: Colors.white,
                  ),
                  isLoading: _isSubmitting,
                  onPressed: () => _submitReport(publishImmediately: true),
                ),
                const SizedBox(height: 10),
                AppButton(
                  label: 'Simpan Sebagai Draf Antrean Pos',
                  variant: AppButtonVariant.secondary,
                  icon: const Icon(
                    Icons.save_outlined,
                    size: 18,
                    color: AppColors.primary,
                  ),
                  onPressed: _isSubmitting
                      ? null
                      : () => _submitReport(publishImmediately: false),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}

class _ServiceTypeCard extends StatelessWidget {
  final String title;
  final String subtitle;
  final String badgeText;
  final Color badgeColor;
  final Color badgeFg;
  final String assetPath;
  final bool isSelected;
  final Color selectedBg;
  final VoidCallback onTap;

  const _ServiceTypeCard({
    required this.title,
    required this.subtitle,
    required this.badgeText,
    required this.badgeColor,
    required this.badgeFg,
    required this.assetPath,
    required this.isSelected,
    required this.selectedBg,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    return GestureDetector(
      onTap: onTap,
      child: Container(
        padding: const EdgeInsets.all(14),
        decoration: AppColors.neoBox(
          color: isSelected ? selectedBg : AppColors.surface,
          radius: 16,
          borderWidth: 2,
          shadowOffset: isSelected ? const Offset(4, 4) : const Offset(2.5, 2.5),
        ),
        child: Row(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            SizedBox(
              width: 48,
              height: 48,
              child: Image.asset(assetPath, fit: BoxFit.contain),
            ),
            const SizedBox(width: 12),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Row(
                    children: [
                      Expanded(
                        child: Text(
                          title,
                          style: const TextStyle(
                            fontSize: 15,
                            fontWeight: FontWeight.w900,
                            color: AppColors.textPrimary,
                          ),
                        ),
                      ),
                      Container(
                        width: 22,
                        height: 22,
                        decoration: AppColors.neoBox(
                          color:
                              isSelected ? AppColors.primary : AppColors.surface,
                          radius: 6,
                          borderWidth: 1.6,
                          shadowOffset: Offset.zero,
                        ),
                        child: isSelected
                            ? const Icon(
                                Icons.check_rounded,
                                size: 15,
                                color: Colors.white,
                              )
                            : null,
                      ),
                    ],
                  ),
                  const SizedBox(height: 4),
                  Container(
                    padding: const EdgeInsets.symmetric(
                      horizontal: 7,
                      vertical: 2,
                    ),
                    decoration: BoxDecoration(
                      color: badgeColor,
                      borderRadius: BorderRadius.circular(5),
                      border: Border.all(
                        color: AppColors.neoBorder,
                        width: 1.2,
                      ),
                    ),
                    child: Text(
                      badgeText,
                      style: TextStyle(
                        fontSize: 9,
                        fontWeight: FontWeight.w900,
                        color: badgeFg,
                      ),
                    ),
                  ),
                  const SizedBox(height: 6),
                  Text(
                    subtitle,
                    style: const TextStyle(
                      fontSize: 11.5,
                      color: AppColors.textSecondary,
                      height: 1.35,
                    ),
                  ),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }
}
