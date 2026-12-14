import 'dart:typed_data';
import 'package:flutter/foundation.dart' show kIsWeb;
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:image_picker/image_picker.dart';
import '../../../app/theme/app_colors.dart';
import '../../../core/constants/app_constants.dart';
import '../../../core/utils/date_formatter.dart';
import '../../../core/utils/validators.dart';
import '../../../core/widgets/app_button.dart';
import '../../../core/widgets/app_text_field.dart';
import '../../../core/widgets/neo_grid_background.dart';
import '../../../shared/models/category_model.dart';
import '../../../shared/providers/common_providers.dart';
import '../../auth/presentation/auth_providers.dart';
import 'report_providers.dart';

class FormReportScreen extends ConsumerStatefulWidget {
  final String initialReportType; // 'lost' | 'found'
  final String? initialItemName;
  final String? initialDescription;

  const FormReportScreen({
    super.key,
    this.initialReportType = 'lost',
    this.initialItemName,
    this.initialDescription,
  });

  @override
  ConsumerState<FormReportScreen> createState() => _FormReportScreenState();
}

class _FormReportScreenState extends ConsumerState<FormReportScreen> {
  final _formKey = GlobalKey<FormState>();
  late String _reportType;
  final _itemNameController = TextEditingController();
  final _locationController = TextEditingController();
  final _descriptionController = TextEditingController();

  CategoryModel? _selectedCategory;
  DateTime _incidentDate = DateTime.now();
  TimeOfDay _incidentTime = TimeOfDay.now();

  final List<({XFile file, Uint8List bytes})> _selectedImages = [];
  final ImagePicker _picker = ImagePicker();
  bool _isSubmitting = false;

  @override
  void initState() {
    super.initState();
    _reportType = widget.initialReportType;
    if (widget.initialItemName != null &&
        widget.initialItemName!.trim().isNotEmpty) {
      _itemNameController.text = widget.initialItemName!.trim();
    }
    if (widget.initialDescription != null &&
        widget.initialDescription!.trim().isNotEmpty) {
      _descriptionController.text = widget.initialDescription!.trim();
    }
  }

  @override
  void dispose() {
    _itemNameController.dispose();
    _locationController.dispose();
    _descriptionController.dispose();
    super.dispose();
  }

  DateTime get _combinedIncidentDateTime {
    return DateTime(
      _incidentDate.year,
      _incidentDate.month,
      _incidentDate.day,
      _incidentTime.hour,
      _incidentTime.minute,
    );
  }

  Future<void> _pickImage(ImageSource source) async {
    if (_selectedImages.length >= 3) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Maksimal 3 foto untuk setiap laporan.')),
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

      if (picked != null) {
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
        setState(() {
          _selectedImages.add((file: picked, bytes: bytes));
        });
      }
    } catch (e) {
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text('Gagal memilih foto: $e')),
      );
    }
  }

  Future<void> _selectDate() async {
    final picked = await showDatePicker(
      context: context,
      initialDate: _incidentDate,
      firstDate: DateTime.now().subtract(const Duration(days: 90)),
      lastDate: DateTime.now(),
      builder: (context, child) {
        return Theme(
          data: Theme.of(context).copyWith(
            colorScheme: const ColorScheme.light(
              primary: AppColors.primary,
              onPrimary: Colors.white,
              onSurface: AppColors.textPrimary,
            ),
          ),
          child: child!,
        );
      },
    );

    if (picked != null) {
      setState(() {
        _incidentDate = picked;
      });
    }
  }

  Future<void> _selectTime() async {
    final picked = await showTimePicker(
      context: context,
      initialTime: _incidentTime,
      builder: (context, child) {
        return Theme(
          data: Theme.of(context).copyWith(
            colorScheme: const ColorScheme.light(
              primary: AppColors.primary,
              onPrimary: Colors.white,
              onSurface: AppColors.textPrimary,
            ),
          ),
          child: child!,
        );
      },
    );

    if (picked != null) {
      setState(() {
        _incidentTime = picked;
      });
    }
  }

  Future<void> _handleSubmit() async {
    if (!_formKey.currentState!.validate()) return;

    final user = ref.read(currentAuthUserProvider);
    if (user == null) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text('Sesi telah berakhir. Silakan login kembali.'),
        ),
      );
      return;
    }

    if (_reportType == 'found' && _selectedImages.isEmpty) {
      final proceed = await showDialog<bool>(
        context: context,
        builder: (ctx) => AlertDialog(
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(18),
            side: const BorderSide(color: AppColors.neoBorder, width: 2),
          ),
          title: const Text(
            'Foto Disarankan',
            style: TextStyle(fontWeight: FontWeight.w900),
          ),
          content: const Text(
            'Untuk barang temuan, foto barang sangat disarankan agar pemilik mudah mengenali. Tetap lanjutkan tanpa foto?',
          ),
          actions: [
            TextButton(
              onPressed: () => Navigator.pop(ctx, false),
              child: const Text('Tambah Foto'),
            ),
            ElevatedButton(
              onPressed: () => Navigator.pop(ctx, true),
              child: const Text('Lanjutkan'),
            ),
          ],
        ),
      );

      if (proceed != true) return;
    }

    setState(() => _isSubmitting = true);

    try {
      final repo = ref.read(reportRepositoryProvider);
      final newReport = await repo.createReport(
        userId: user.id,
        reportType: _reportType,
        itemName: _itemNameController.text,
        categoryId: _selectedCategory?.id,
        description: _descriptionController.text,
        location: _locationController.text,
        incidentAt: _combinedIncidentDateTime,
        imageFiles: _selectedImages.map((e) => e.file).toList(),
      );

      ref.invalidate(publicReportsProvider);
      ref.invalidate(userReportsProvider);
      ref.invalidate(caseHistoryReportsProvider);

      if (!mounted) return;

      await showDialog(
        context: context,
        barrierDismissible: false,
        builder: (ctx) => AlertDialog(
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(20),
            side: const BorderSide(color: AppColors.neoBorder, width: 2.2),
          ),
          content: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              Container(
                width: 68,
                height: 68,
                padding: const EdgeInsets.all(6),
                decoration: AppColors.neoBox(
                  color: _reportType == 'lost'
                      ? AppColors.accentYellowLight
                      : AppColors.infoContainer,
                  radius: 18,
                  borderWidth: 2,
                  shadowOffset: const Offset(3, 3),
                ),
                child: Image.asset(
                  _reportType == 'lost'
                      ? AppConstants.iconLaporHilang
                      : AppConstants.iconTitipTemuan,
                  fit: BoxFit.contain,
                ),
              ),
              const SizedBox(height: 16),
              const Text(
                'Laporan Diterima!',
                style: TextStyle(
                  fontSize: 18,
                  fontWeight: FontWeight.w900,
                  color: AppColors.textPrimary,
                ),
              ),
              const SizedBox(height: 8),
              Text(
                'Kode laporan Anda adalah ${newReport.reportCode}. '
                'Laporan sedang menunggu verifikasi admin sebelum dipublikasikan.',
                textAlign: TextAlign.center,
                style: const TextStyle(
                  fontSize: 13,
                  color: AppColors.textSecondary,
                  height: 1.4,
                ),
              ),
              const SizedBox(height: 20),
              AppButton(
                label: 'Lihat Laporan Saya',
                onPressed: () {
                  Navigator.pop(ctx);
                  context.go('/my-reports');
                },
              ),
            ],
          ),
        ),
      );
    } catch (e) {
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text('Gagal membuat laporan: $e'),
          backgroundColor: AppColors.error,
        ),
      );
    } finally {
      if (mounted) setState(() => _isSubmitting = false);
    }
  }

  void _openImagePickerModal() {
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
                leading: const Icon(
                  Icons.photo_library_outlined,
                  color: AppColors.primary,
                ),
                title: const Text(
                  'Pilih dari Galeri',
                  style: TextStyle(fontWeight: FontWeight.w700),
                ),
                onTap: () {
                  Navigator.pop(ctx);
                  _pickImage(ImageSource.gallery);
                },
              ),
              ListTile(
                leading: const Icon(
                  Icons.camera_alt_outlined,
                  color: AppColors.primary,
                ),
                title: const Text(
                  'Ambil Foto Kamera',
                  style: TextStyle(fontWeight: FontWeight.w700),
                ),
                onTap: () {
                  Navigator.pop(ctx);
                  _pickImage(ImageSource.camera);
                },
              ),
            ],
          ),
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final categoriesAsync = ref.watch(categoriesProvider);

    return Scaffold(
      backgroundColor: AppColors.background,
      appBar: AppBar(
        title: Text(
          _reportType == 'lost' ? 'LAPOR BARANG HILANG' : 'TITIP BARANG TEMUAN',
        ),
      ),
      body: NeoGridBackground(
        child: SafeArea(
          child: SingleChildScrollView(
            padding: const EdgeInsets.all(16),
            child: Form(
              key: _formKey,
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  // Report Type Selector with Custom Neo-Brutalist Icons
                  Row(
                    children: [
                      Expanded(
                        child: _TypeSelectionButton(
                          label: 'Barang Hilang',
                          subtitle: 'Buat pencarian',
                          assetPath: AppConstants.iconLaporHilang,
                          isSelected: _reportType == 'lost',
                          activeColor: AppColors.accentYellow,
                          selectedFg: AppColors.neoBorder,
                          onTap: () => setState(() => _reportType = 'lost'),
                        ),
                      ),
                      const SizedBox(width: 12),
                      Expanded(
                        child: _TypeSelectionButton(
                          label: 'Barang Temuan',
                          subtitle: 'Titip ke posko',
                          assetPath: AppConstants.iconTitipTemuan,
                          isSelected: _reportType == 'found',
                          activeColor: AppColors.primary,
                          selectedFg: Colors.white,
                          onTap: () => setState(() => _reportType = 'found'),
                        ),
                      ),
                    ],
                  ),
                  const SizedBox(height: 18),

                  // Form Container
                  Container(
                    padding: const EdgeInsets.all(18),
                    decoration: AppColors.neoBox(
                      color: AppColors.surface,
                      radius: 18,
                      borderWidth: 2,
                      shadowOffset: const Offset(4, 4),
                    ),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        AppTextField(
                          controller: _itemNameController,
                          label: 'Nama Barang',
                          hint: 'Contoh: Kunci Motor Honda, Tumbler Biru',
                          prefixIcon: const Icon(
                            Icons.inventory_2_outlined,
                            size: 20,
                            color: AppColors.textPrimary,
                          ),
                          validator: (v) =>
                              FormValidators.requiredField(v, 'Nama barang'),
                        ),
                        const SizedBox(height: 16),

                        const Text(
                          'KATEGORI BARANG',
                          style: TextStyle(
                            color: AppColors.textPrimary,
                            fontSize: 11.5,
                            fontWeight: FontWeight.w900,
                            letterSpacing: 0.6,
                          ),
                        ),
                        const SizedBox(height: 6),
                        categoriesAsync.when(
                          data: (categories) => DropdownButtonFormField<CategoryModel>(
                            initialValue: _selectedCategory,
                            decoration: const InputDecoration(
                              hintText: 'Pilih kategori barang',
                              prefixIcon: Icon(Icons.category_outlined, size: 20),
                            ),
                            items: categories.map((cat) {
                              return DropdownMenuItem(
                                value: cat,
                                child: Text(cat.name),
                              );
                            }).toList(),
                            onChanged: (cat) {
                              setState(() => _selectedCategory = cat);
                            },
                            validator: (val) {
                              if (val == null) return 'Kategori wajib dipilih.';
                              return null;
                            },
                          ),
                          loading: () => const LinearProgressIndicator(),
                          error: (_, _) => const Text(
                            'Gagal memuat kategori master.',
                            style: TextStyle(color: AppColors.error, fontSize: 12),
                          ),
                        ),
                        const SizedBox(height: 16),

                        AppTextField(
                          controller: _locationController,
                          label: _reportType == 'lost'
                              ? 'Perkiraan Lokasi Kehilangan'
                              : 'Lokasi Penemuan',
                          hint: 'Contoh: Ruang 304, Kantin UBSI Kaliabang, Lapangan',
                          prefixIcon: const Icon(
                            Icons.location_on_outlined,
                            size: 20,
                            color: AppColors.textPrimary,
                          ),
                          validator: (v) =>
                              FormValidators.requiredField(v, 'Lokasi'),
                        ),
                        const SizedBox(height: 16),

                        // Date and Time picker row
                        Row(
                          children: [
                            Expanded(
                              child: Column(
                                crossAxisAlignment: CrossAxisAlignment.start,
                                children: [
                                  const Text(
                                    'TANGGAL KEJADIAN',
                                    style: TextStyle(
                                      color: AppColors.textPrimary,
                                      fontSize: 11.5,
                                      fontWeight: FontWeight.w900,
                                      letterSpacing: 0.5,
                                    ),
                                  ),
                                  const SizedBox(height: 6),
                                  InkWell(
                                    onTap: _selectDate,
                                    borderRadius: BorderRadius.circular(12),
                                    child: Container(
                                      padding: const EdgeInsets.symmetric(
                                        horizontal: 12,
                                        vertical: 13,
                                      ),
                                      decoration: AppColors.neoBox(
                                        color: AppColors.surface,
                                        radius: 12,
                                        borderWidth: 1.8,
                                        shadowOffset: const Offset(2, 2),
                                      ),
                                      child: Row(
                                        children: [
                                          const Icon(
                                            Icons.calendar_today_outlined,
                                            size: 17,
                                            color: AppColors.primary,
                                          ),
                                          const SizedBox(width: 8),
                                          Expanded(
                                            child: Text(
                                              DateFormatter.formatDateOnly(
                                                _incidentDate,
                                              ),
                                              overflow: TextOverflow.ellipsis,
                                              style: const TextStyle(
                                                fontSize: 13,
                                                fontWeight: FontWeight.w700,
                                                color: AppColors.textPrimary,
                                              ),
                                            ),
                                          ),
                                        ],
                                      ),
                                    ),
                                  ),
                                ],
                              ),
                            ),
                            const SizedBox(width: 12),
                            Expanded(
                              child: Column(
                                crossAxisAlignment: CrossAxisAlignment.start,
                                children: [
                                  const Text(
                                    'WAKTU PERKIRAAN',
                                    style: TextStyle(
                                      color: AppColors.textPrimary,
                                      fontSize: 11.5,
                                      fontWeight: FontWeight.w900,
                                      letterSpacing: 0.5,
                                    ),
                                  ),
                                  const SizedBox(height: 6),
                                  InkWell(
                                    onTap: _selectTime,
                                    borderRadius: BorderRadius.circular(12),
                                    child: Container(
                                      padding: const EdgeInsets.symmetric(
                                        horizontal: 12,
                                        vertical: 13,
                                      ),
                                      decoration: AppColors.neoBox(
                                        color: AppColors.surface,
                                        radius: 12,
                                        borderWidth: 1.8,
                                        shadowOffset: const Offset(2, 2),
                                      ),
                                      child: Row(
                                        children: [
                                          const Icon(
                                            Icons.access_time_rounded,
                                            size: 17,
                                            color: AppColors.primary,
                                          ),
                                          const SizedBox(width: 8),
                                          Text(
                                            '${_incidentTime.hour.toString().padLeft(2, '0')}:${_incidentTime.minute.toString().padLeft(2, '0')} WIB',
                                            style: const TextStyle(
                                              fontSize: 13,
                                              fontWeight: FontWeight.w700,
                                              color: AppColors.textPrimary,
                                            ),
                                          ),
                                        ],
                                      ),
                                    ),
                                  ),
                                ],
                              ),
                            ),
                          ],
                        ),
                        const SizedBox(height: 16),

                        AppTextField(
                          controller: _descriptionController,
                          label: 'Deskripsi & Ciri Khusus',
                          hint: _reportType == 'found'
                              ? 'Sebutkan ciri umum tanpa menyebutkan detail rahasia kepemilikan...'
                              : 'Warna, merk, stiker, gantungan, atau ciri khusus lainnya...',
                          maxLines: 4,
                          validator: (v) =>
                              FormValidators.requiredField(v, 'Deskripsi'),
                        ),
                        const SizedBox(height: 20),

                        // Image Upload Section
                        Row(
                          mainAxisAlignment: MainAxisAlignment.spaceBetween,
                          children: [
                            const Text(
                              'FOTO BARANG (MAKS. 3)',
                              style: TextStyle(
                                color: AppColors.textPrimary,
                                fontSize: 11.5,
                                fontWeight: FontWeight.w900,
                                letterSpacing: 0.6,
                              ),
                            ),
                            Container(
                              padding: const EdgeInsets.symmetric(
                                horizontal: 8,
                                vertical: 3,
                              ),
                              decoration: AppColors.neoBox(
                                color: AppColors.accentYellowLight,
                                radius: 6,
                                borderWidth: 1.4,
                                shadowOffset: const Offset(1, 1),
                              ),
                              child: Text(
                                '${_selectedImages.length}/3 foto',
                                style: const TextStyle(
                                  fontSize: 11,
                                  fontWeight: FontWeight.w800,
                                  color: AppColors.neoBorder,
                                ),
                              ),
                            ),
                          ],
                        ),
                        const SizedBox(height: 10),

                        // Thumbnails Row
                        Wrap(
                          spacing: 10,
                          runSpacing: 10,
                          children: [
                            ..._selectedImages.asMap().entries.map((entry) {
                              final idx = entry.key;
                              final item = entry.value;
                              return Stack(
                                clipBehavior: Clip.none,
                                children: [
                                  Container(
                                    width: 80,
                                    height: 80,
                                    decoration: AppColors.neoBox(
                                      color: AppColors.surfaceContainerLow,
                                      radius: 12,
                                      borderWidth: 2,
                                      shadowOffset: const Offset(2, 2),
                                    ),
                                    clipBehavior: Clip.antiAlias,
                                    child: Image.memory(
                                      item.bytes,
                                      fit: BoxFit.cover,
                                    ),
                                  ),
                                  Positioned(
                                    top: -6,
                                    right: -6,
                                    child: GestureDetector(
                                      onTap: () {
                                        setState(() {
                                          _selectedImages.removeAt(idx);
                                        });
                                      },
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
                            if (_selectedImages.length < 3)
                              InkWell(
                                onTap: _openImagePickerModal,
                                borderRadius: BorderRadius.circular(12),
                                child: Container(
                                  width: 80,
                                  height: 80,
                                  decoration: AppColors.neoBox(
                                    color: AppColors.infoContainer,
                                    radius: 12,
                                    borderWidth: 2,
                                    shadowOffset: const Offset(2, 2),
                                  ),
                                  child: const Column(
                                    mainAxisAlignment: MainAxisAlignment.center,
                                    children: [
                                      Icon(
                                        Icons.add_a_photo_outlined,
                                        color: AppColors.primary,
                                        size: 24,
                                      ),
                                      SizedBox(height: 4),
                                      Text(
                                        'Tambah',
                                        style: TextStyle(
                                          fontSize: 10.5,
                                          fontWeight: FontWeight.w800,
                                          color: AppColors.primary,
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
                  const SizedBox(height: 24),

                  AppButton(
                    label: _reportType == 'lost'
                        ? 'KIRIM LAPORAN KEHILANGAN'
                        : 'KIRIM LAPORAN TEMUAN',
                    isLoading: _isSubmitting,
                    onPressed: _handleSubmit,
                  ),
                  const SizedBox(height: 24),
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }
}

class _TypeSelectionButton extends StatelessWidget {
  final String label;
  final String subtitle;
  final String assetPath;
  final bool isSelected;
  final Color activeColor;
  final Color selectedFg;
  final VoidCallback onTap;

  const _TypeSelectionButton({
    required this.label,
    required this.subtitle,
    required this.assetPath,
    required this.isSelected,
    required this.activeColor,
    required this.selectedFg,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    final titleColor = isSelected ? selectedFg : AppColors.textPrimary;
    final subColor = isSelected
        ? selectedFg.withValues(alpha: 0.85)
        : AppColors.textSecondary;

    return Container(
      decoration: AppColors.neoBox(
        color: isSelected ? activeColor : AppColors.surface,
        radius: 14,
        borderWidth: 2,
        shadowOffset: isSelected ? const Offset(3, 3) : const Offset(2, 2),
      ),
      clipBehavior: Clip.antiAlias,
      child: Material(
        color: Colors.transparent,
        child: InkWell(
          onTap: onTap,
          child: Padding(
            padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 10),
            child: Row(
              children: [
                SizedBox(
                  width: 38,
                  height: 38,
                  child: Image.asset(assetPath, fit: BoxFit.contain),
                ),
                const SizedBox(width: 8),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        label,
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: TextStyle(
                          fontSize: 12.5,
                          fontWeight: FontWeight.w900,
                          color: titleColor,
                        ),
                      ),
                      Text(
                        subtitle,
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: TextStyle(
                          fontSize: 10,
                          fontWeight: FontWeight.w600,
                          color: subColor,
                        ),
                      ),
                    ],
                  ),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}
