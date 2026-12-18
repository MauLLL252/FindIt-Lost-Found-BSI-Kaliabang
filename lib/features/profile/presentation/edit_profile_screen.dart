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
import '../../../core/widgets/neo_grid_background.dart';
import '../../auth/domain/user_profile.dart';
import '../../auth/presentation/auth_providers.dart';

class EditProfileScreen extends ConsumerStatefulWidget {
  const EditProfileScreen({super.key});

  @override
  ConsumerState<EditProfileScreen> createState() => _EditProfileScreenState();
}

class _EditProfileScreenState extends ConsumerState<EditProfileScreen> {
  final _formKey = GlobalKey<FormState>();
  final _nameController = TextEditingController();
  final _nimController = TextEditingController();
  final _customJurusanController = TextEditingController();

  String? _selectedJurusan;
  XFile? _pickedImageFile;
  Uint8List? _pickedImageBytes;
  bool _isLoading = false;
  bool _hasInitialized = false;

  @override
  void initState() {
    super.initState();
    final profile = ref.read(currentUserProfileProvider).asData?.value;
    if (profile != null) {
      _syncFromProfile(profile);
    }
  }

  void _syncFromProfile(UserProfile profile) {
    _hasInitialized = true;
    _nameController.text = profile.fullName;
    _nimController.text = profile.nim ?? '';

    final savedJurusan = profile.jurusan?.trim();
    if (savedJurusan != null && savedJurusan.isNotEmpty) {
      if (AppConstants.campusMajors.contains(savedJurusan) &&
          savedJurusan != 'Lainnya') {
        _selectedJurusan = savedJurusan;
        _customJurusanController.clear();
      } else {
        _selectedJurusan = 'Lainnya';
        _customJurusanController.text = savedJurusan;
      }
    }
  }

  @override
  void dispose() {
    _nameController.dispose();
    _nimController.dispose();
    _customJurusanController.dispose();
    super.dispose();
  }

  Future<void> _pickImage() async {
    final ImageSource? source =
        kIsWeb ? ImageSource.gallery : await _showImageSourceDialog();
    if (source == null) return;

    final picker = ImagePicker();
    final picked = await picker.pickImage(
      source: source,
      maxWidth: 800,
      maxHeight: 800,
      imageQuality: 85,
    );

    if (picked == null) return;

    final bytes = await picked.readAsBytes();
    if (bytes.length > AppConstants.maxImageSizeBytes) {
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text('Ukuran gambar maksimal 5MB.'),
          backgroundColor: AppColors.error,
        ),
      );
      return;
    }

    if (!mounted) return;
    setState(() {
      _pickedImageFile = picked;
      _pickedImageBytes = bytes;
    });
  }

  Future<ImageSource?> _showImageSourceDialog() {
    return showDialog<ImageSource>(
      context: context,
      builder: (ctx) => AlertDialog(
        title: const Text(
          'PILIH SUMBER FOTO',
          style: TextStyle(fontWeight: FontWeight.w900, fontSize: 15),
        ),
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(16),
          side: const BorderSide(color: AppColors.neoBorder, width: 2),
        ),
        actions: [
          TextButton.icon(
            icon: const Icon(Icons.camera_alt_rounded),
            label: const Text('Kamera'),
            onPressed: () => Navigator.pop(ctx, ImageSource.camera),
          ),
          TextButton.icon(
            icon: const Icon(Icons.photo_library_rounded),
            label: const Text('Galeri'),
            onPressed: () => Navigator.pop(ctx, ImageSource.gallery),
          ),
        ],
      ),
    );
  }

  Future<void> _handleSave() async {
    if (!_formKey.currentState!.validate()) return;

    final user = ref.read(currentAuthUserProvider);
    if (user == null) return;

    final currentProfile =
        ref.read(currentUserProfileProvider).asData?.value;
    final isAdmin = currentProfile?.isAdmin ?? false;

    setState(() => _isLoading = true);

    try {
      final repo = ref.read(profileRepositoryProvider);
      String? newAvatarUrl;

      if (_pickedImageFile != null) {
        newAvatarUrl = await repo.uploadAvatar(
          userId: user.id,
          imageFile: _pickedImageFile!,
        );
      }

      final resolvedJurusan = isAdmin
          ? null
          : (_selectedJurusan == 'Lainnya'
              ? _customJurusanController.text.trim()
              : _selectedJurusan);

      await repo.updateProfile(
        userId: user.id,
        fullName: _nameController.text,
        nim: isAdmin ? null : _nimController.text,
        jurusan: resolvedJurusan,
        avatarUrl: newAvatarUrl,
      );

      ref.invalidate(currentUserProfileProvider);

      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text('Profil berhasil diperbarui!'),
          backgroundColor: AppColors.success,
        ),
      );
      context.pop();
    } catch (e) {
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text('Gagal menyimpan: $e'),
          backgroundColor: AppColors.error,
        ),
      );
    } finally {
      if (mounted) setState(() => _isLoading = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    ref.listen<AsyncValue<UserProfile?>>(currentUserProfileProvider,
        (_, next) {
      final prof = next.asData?.value;
      if (!_hasInitialized && prof != null) {
        setState(() => _syncFromProfile(prof));
      }
    });

    final profileAsync = ref.watch(currentUserProfileProvider);
    final currentProfile = profileAsync.asData?.value;
    final currentAvatarUrl = currentProfile?.avatarUrl;
    final fallbackInitial =
        (currentProfile?.fullName.isNotEmpty ?? false)
            ? currentProfile!.fullName[0].toUpperCase()
            : 'M';
    final isAdmin = currentProfile?.isAdmin ?? false;

    return Scaffold(
      backgroundColor: AppColors.background,
      appBar: AppBar(
        title: const Text('EDIT PROFIL'),
        leading: IconButton(
          icon: const Icon(Icons.arrow_back_rounded),
          onPressed: () => context.pop(),
        ),
      ),
      body: NeoGridBackground(
        child: SafeArea(
          child: SingleChildScrollView(
            padding: const EdgeInsets.all(20),
            child: Form(
              key: _formKey,
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  // ── FOTO PROFIL ──────────────────────────────────
                  _PhotoPickerCard(
                    pickedBytes: _pickedImageBytes,
                    networkUrl: currentAvatarUrl,
                    fallbackInitial: fallbackInitial,
                    onTap: _pickImage,
                  ),
                  const SizedBox(height: 24),

                  // ── LABEL SECTION ────────────────────────────────
                  Text(
                    isAdmin ? 'DATA PETUGAS POSKO BAAK' : 'DATA CIVITAS',
                    style: const TextStyle(
                      fontSize: 11,
                      fontWeight: FontWeight.w900,
                      letterSpacing: 1.2,
                      color: AppColors.textSecondary,
                    ),
                  ),
                  const SizedBox(height: 12),

                  // Nama Lengkap
                  AppTextField(
                    controller: _nameController,
                    label: isAdmin ? 'Nama Petugas' : 'Nama Lengkap',
                    hint: isAdmin
                        ? 'Nama petugas Posko BAAK'
                        : 'Sesuai kartu tanda mahasiswa',
                    prefixIcon: const Icon(
                      Icons.person_outline_rounded,
                      size: 20,
                      color: AppColors.textPrimary,
                    ),
                    validator: (v) =>
                        FormValidators.requiredField(v, 'Nama lengkap'),
                  ),
                  const SizedBox(height: 14),

                  if (isAdmin) ...[
                    Container(
                      padding: const EdgeInsets.all(14),
                      decoration: AppColors.neoBox(
                        color: AppColors.surface,
                        radius: 12,
                        borderWidth: 2,
                        shadowOffset: const Offset(2.5, 2.5),
                      ),
                      child: Row(
                        children: [
                          Container(
                            padding: const EdgeInsets.all(8),
                            decoration: AppColors.neoBox(
                              color: AppColors.primary,
                              radius: 8,
                              borderWidth: 1.5,
                              shadowOffset: const Offset(1.5, 1.5),
                            ),
                            child: const Icon(
                              Icons.admin_panel_settings_outlined,
                              size: 18,
                              color: Colors.white,
                            ),
                          ),
                          const SizedBox(width: 12),
                          const Expanded(
                            child: Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                Text(
                                  'PERAN & UNIT TUGAS',
                                  style: TextStyle(
                                    fontSize: 10,
                                    fontWeight: FontWeight.w900,
                                    letterSpacing: 0.8,
                                    color: AppColors.textSecondary,
                                  ),
                                ),
                                SizedBox(height: 2),
                                Text(
                                  'Admin Posko BAAK • Kampus Kaliabang',
                                  style: TextStyle(
                                    fontSize: 13,
                                    fontWeight: FontWeight.w900,
                                    color: AppColors.textPrimary,
                                  ),
                                ),
                              ],
                            ),
                          ),
                        ],
                      ),
                    ),
                  ] else ...[
                    // NIM — hanya untuk mahasiswa, bukan admin
                    AppTextField(
                      controller: _nimController,
                      label: 'NIM',
                      trailingLabel: 'Nomor Induk Mahasiswa',
                      hint: 'Contoh: 12210892',
                      keyboardType: TextInputType.number,
                      prefixIcon: const Icon(
                        Icons.badge_outlined,
                        size: 20,
                        color: AppColors.textPrimary,
                      ),
                      validator: FormValidators.nim,
                    ),
                    const SizedBox(height: 14),

                    // Jurusan dropdown — hanya untuk mahasiswa, bukan admin
                    _JurusanDropdown(
                      value: _selectedJurusan,
                      onChanged: (val) =>
                          setState(() => _selectedJurusan = val),
                    ),

                    if (_selectedJurusan == 'Lainnya') ...[
                      const SizedBox(height: 12),
                      AppTextField(
                        controller: _customJurusanController,
                        label: 'Nama Jurusan / Program Studi',
                        hint: 'Contoh: Sains Data (S1)',
                        prefixIcon: const Icon(
                          Icons.school_outlined,
                          size: 20,
                          color: AppColors.textPrimary,
                        ),
                        validator: (v) {
                          if (_selectedJurusan == 'Lainnya') {
                            return FormValidators.requiredField(
                                v, 'Nama jurusan');
                          }
                          return null;
                        },
                      ),
                    ],
                  ],

                  const SizedBox(height: 14),

                  // Info: email tidak bisa diubah
                  Container(
                    padding: const EdgeInsets.symmetric(
                        horizontal: 14, vertical: 10),
                    decoration: AppColors.neoBox(
                      color: AppColors.accentYellowLight,
                      radius: 10,
                      borderWidth: 1.5,
                      shadowOffset: Offset.zero,
                    ),
                    child: Row(
                      children: [
                        const Icon(
                          Icons.info_outline_rounded,
                          size: 16,
                          color: AppColors.neoBorder,
                        ),
                        const SizedBox(width: 8),
                        Expanded(
                          child: Text(
                            isAdmin
                                ? 'Email terhubung dengan akun Petugas Posko BAAK dan tidak dapat diubah di sini.'
                                : 'Email terdaftar sebagai identitas akun FindIt dan tidak dapat diubah di sini.',
                            style: const TextStyle(
                              fontSize: 12,
                              fontWeight: FontWeight.w600,
                              color: AppColors.neoBorder,
                            ),
                          ),
                        ),
                      ],
                    ),
                  ),

                  const SizedBox(height: 28),

                  AppButton(
                    label: 'SIMPAN PERUBAHAN',
                    icon: const Icon(Icons.check_rounded,
                        size: 18, color: Colors.white),
                    isLoading: _isLoading,
                    onPressed: _handleSave,
                  ),
                  const SizedBox(height: 20),
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }
}

// ── PHOTO PICKER CARD ──────────────────────────────────────────────────────
class _PhotoPickerCard extends StatelessWidget {
  final Uint8List? pickedBytes;
  final String? networkUrl;
  final String fallbackInitial;
  final VoidCallback onTap;

  const _PhotoPickerCard({
    required this.pickedBytes,
    required this.networkUrl,
    required this.fallbackInitial,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    return Center(
      child: Column(
        children: [
          GestureDetector(
            onTap: onTap,
            child: Stack(
              clipBehavior: Clip.none,
              children: [
                Container(
                  width: 108,
                  height: 108,
                  decoration: AppColors.neoBox(
                    color: AppColors.primary,
                    radius: 22,
                    borderWidth: 2.5,
                    shadowOffset: const Offset(4, 4),
                  ),
                  clipBehavior: Clip.antiAlias,
                  child: _buildAvatarImage(),
                ),
                Positioned(
                  right: -6,
                  bottom: -6,
                  child: Container(
                    padding: const EdgeInsets.all(8),
                    decoration: AppColors.neoBox(
                      color: AppColors.accentYellow,
                      radius: 12,
                      borderWidth: 2,
                      shadowOffset: const Offset(2, 2),
                    ),
                    child: const Icon(
                      Icons.camera_alt_rounded,
                      size: 16,
                      color: AppColors.neoBorder,
                    ),
                  ),
                ),
              ],
            ),
          ),
          const SizedBox(height: 12),
          GestureDetector(
            onTap: onTap,
            child: Container(
              padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 6),
              decoration: AppColors.neoBox(
                color: AppColors.surface,
                radius: 8,
                borderWidth: 1.8,
                shadowOffset: const Offset(2, 2),
              ),
              child: Row(
                mainAxisSize: MainAxisSize.min,
                children: [
                  const Icon(
                    Icons.add_a_photo_outlined,
                    size: 14,
                    color: AppColors.primary,
                  ),
                  const SizedBox(width: 6),
                  Text(
                    pickedBytes != null
                        ? 'Foto Baru Siap Disimpan • Ganti'
                        : 'Ubah Foto Profil (Maks 5MB)',
                    style: const TextStyle(
                      fontSize: 11.5,
                      fontWeight: FontWeight.w800,
                      color: AppColors.textPrimary,
                    ),
                  ),
                ],
              ),
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildAvatarImage() {
    if (pickedBytes != null) {
      return Image.memory(pickedBytes!, fit: BoxFit.cover);
    }
    if (networkUrl != null && networkUrl!.isNotEmpty) {
      return Image.network(
        networkUrl!,
        fit: BoxFit.cover,
        errorBuilder: (_, _, _) => _placeholder(),
        loadingBuilder: (_, child, loadingProgress) {
          if (loadingProgress == null) return child;
          return const Center(
            child: CircularProgressIndicator(
              strokeWidth: 2.5,
              color: Colors.white,
            ),
          );
        },
      );
    }
    return _placeholder();
  }

  Widget _placeholder() {
    return Container(
      color: AppColors.primary,
      child: Center(
        child: Text(
          fallbackInitial,
          style: const TextStyle(
            fontSize: 40,
            fontWeight: FontWeight.w900,
            color: Colors.white,
          ),
        ),
      ),
    );
  }
}

// ── JURUSAN DROPDOWN ───────────────────────────────────────────────────────
class _JurusanDropdown extends StatelessWidget {
  final String? value;
  final ValueChanged<String?> onChanged;

  const _JurusanDropdown({required this.value, required this.onChanged});

  @override
  Widget build(BuildContext context) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        const Row(
          children: [
            Text(
              'JURUSAN / PRODI',
              style: TextStyle(
                fontSize: 11.5,
                fontWeight: FontWeight.w900,
                letterSpacing: 0.6,
                color: AppColors.textPrimary,
              ),
            ),
            Spacer(),
            Text(
              'UBSI Kaliabang',
              style: TextStyle(
                fontSize: 11,
                fontWeight: FontWeight.w700,
                color: AppColors.primary,
              ),
            ),
          ],
        ),
        const SizedBox(height: 6),
        Container(
          decoration: AppColors.neoBox(
            color: AppColors.surface,
            radius: 12,
            borderWidth: 2,
            shadowOffset: const Offset(3, 3),
          ),
          child: DropdownButtonHideUnderline(
            child: DropdownButton<String>(
              value: value,
              isExpanded: true,
              hint: const Padding(
                padding: EdgeInsets.symmetric(horizontal: 14),
                child: Row(
                  children: [
                    Icon(
                      Icons.school_outlined,
                      size: 19,
                      color: AppColors.textSecondary,
                    ),
                    SizedBox(width: 10),
                    Text(
                      'Pilih jurusan / program studi',
                      style: TextStyle(
                        fontSize: 14,
                        color: AppColors.textSecondary,
                      ),
                    ),
                  ],
                ),
              ),
              padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 2),
              borderRadius: BorderRadius.circular(12),
              dropdownColor: AppColors.surface,
              items: AppConstants.campusMajors
                  .map(
                    (j) => DropdownMenuItem(
                      value: j,
                      child: Row(
                        children: [
                          const Icon(
                            Icons.school_outlined,
                            size: 18,
                            color: AppColors.primary,
                          ),
                          const SizedBox(width: 10),
                          Expanded(
                            child: Text(
                              j,
                              overflow: TextOverflow.ellipsis,
                              style: const TextStyle(
                                fontSize: 14,
                                fontWeight: FontWeight.w700,
                                color: AppColors.textPrimary,
                              ),
                            ),
                          ),
                        ],
                      ),
                    ),
                  )
                  .toList(),
              onChanged: onChanged,
            ),
          ),
        ),
      ],
    );
  }
}
