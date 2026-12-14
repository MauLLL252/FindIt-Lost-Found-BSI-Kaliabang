import 'dart:typed_data';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:image_picker/image_picker.dart';
import '../../../app/theme/app_colors.dart';
import '../../../core/constants/app_constants.dart';
import '../../../core/widgets/empty_state.dart';
import '../../../core/widgets/error_view.dart';
import '../../../core/widgets/loading_view.dart';
import '../../../core/widgets/neo_grid_background.dart';
import '../../rewards/domain/reward_model.dart';
import '../../rewards/presentation/reward_providers.dart';
import '../../rewards/presentation/widgets/reward_image_box.dart';

class AdminManageRewardsScreen extends ConsumerStatefulWidget {
  const AdminManageRewardsScreen({super.key});

  @override
  ConsumerState<AdminManageRewardsScreen> createState() =>
      _AdminManageRewardsScreenState();
}

class _AdminManageRewardsScreenState
    extends ConsumerState<AdminManageRewardsScreen> {
  final Set<String> _updatingIds = {};

  Future<void> _adjustStock(RewardModel reward, int delta) async {
    final target = (reward.stock + delta).clamp(0, 99999);
    if (target == reward.stock) return;
    setState(() => _updatingIds.add(reward.id));
    try {
      await ref.read(rewardRepositoryProvider).updateRewardStock(
            rewardId: reward.id,
            newStock: target,
          );
      ref.invalidate(adminRewardsListProvider);
      ref.invalidate(rewardCatalogProvider);
    } catch (e) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text('Gagal mengubah stok: $e'),
            backgroundColor: AppColors.error,
          ),
        );
      }
    } finally {
      if (mounted) setState(() => _updatingIds.remove(reward.id));
    }
  }

  Future<void> _openRewardEditor({RewardModel? existing}) async {
    await showModalBottomSheet<void>(
      context: context,
      isScrollControlled: true,
      backgroundColor: AppColors.surface,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(24)),
        side: BorderSide(color: AppColors.neoBorder, width: 2.5),
      ),
      builder: (_) => _RewardEditorSheet(existing: existing),
    );
  }

  @override
  Widget build(BuildContext context) {
    final rewardsAsync = ref.watch(adminRewardsListProvider);

    return Scaffold(
      backgroundColor: AppColors.background,
      appBar: AppBar(
        title: const Text('Kelola Stok Hadiah Kampus'),
      ),
      body: NeoGridBackground(
        child: SafeArea(
          child: RefreshIndicator(
            onRefresh: () async {
              ref.invalidate(adminRewardsListProvider);
            },
            child: rewardsAsync.when(
              loading: () =>
                  const LoadingView(message: 'Memuat katalog hadiah...'),
              error: (e, _) => ErrorView(
                message: 'Gagal memuat: $e',
                onRetry: () => ref.invalidate(adminRewardsListProvider),
              ),
              data: (rewards) {
                if (rewards.isEmpty) {
                  return ListView(
                    padding: const EdgeInsets.all(20),
                    children: [
                      EmptyState(
                        icon: Icons.card_giftcard_outlined,
                        title: 'Belum Ada Hadiah',
                        message:
                            'Tambahkan merchandise atau voucher kampus agar mahasiswa bisa menukarkan poin kejujuran.',
                        actionLabel: 'Tambah Hadiah Baru',
                        onAction: () => _openRewardEditor(),
                      ),
                    ],
                  );
                }

                final activeCount =
                    rewards.where((r) => r.isActive && r.stock > 0).length;
                final outOfStockCount =
                    rewards.where((r) => r.stock <= 0).length;

                return ListView(
                  padding: const EdgeInsets.fromLTRB(16, 14, 16, 88),
                  children: [
                    // Summary Strip
                    Row(
                      children: [
                        Expanded(
                          child: _SummaryPill(
                            value: '${rewards.length}',
                            label: 'TOTAL ITEM',
                            bgColor: AppColors.infoContainer,
                          ),
                        ),
                        const SizedBox(width: 8),
                        Expanded(
                          child: _SummaryPill(
                            value: '$activeCount',
                            label: 'TERSEDIA',
                            bgColor: AppColors.successContainer,
                          ),
                        ),
                        const SizedBox(width: 8),
                        Expanded(
                          child: _SummaryPill(
                            value: '$outOfStockCount',
                            label: 'STOK HABIS',
                            bgColor: outOfStockCount > 0
                                ? AppColors.errorContainer
                                : AppColors.surfaceContainerLow,
                          ),
                        ),
                      ],
                    ),
                    const SizedBox(height: 14),
                    ...rewards.map((reward) {
                      final isUpdating = _updatingIds.contains(reward.id);
                      return Padding(
                        padding: const EdgeInsets.only(bottom: 12),
                        child: Container(
                          padding: const EdgeInsets.all(14),
                          decoration: AppColors.neoBox(
                            color: AppColors.surface,
                            radius: 16,
                            borderWidth: 2,
                            shadowOffset: const Offset(3.5, 3.5),
                          ),
                          child: Column(
                            children: [
                              Row(
                                crossAxisAlignment: CrossAxisAlignment.start,
                                children: [
                                  RewardImageBox(
                                    imagePath: reward.imagePath,
                                    size: 72,
                                    radius: 12,
                                  ),
                                  const SizedBox(width: 12),
                                  Expanded(
                                    child: Column(
                                      crossAxisAlignment:
                                          CrossAxisAlignment.start,
                                      children: [
                                        Row(
                                          children: [
                                            Container(
                                              padding:
                                                  const EdgeInsets.symmetric(
                                                horizontal: 7,
                                                vertical: 2,
                                              ),
                                              decoration: BoxDecoration(
                                                color: reward.isActive
                                                    ? AppColors.successContainer
                                                    : AppColors.errorContainer,
                                                borderRadius:
                                                    BorderRadius.circular(6),
                                                border: Border.all(
                                                  color: AppColors.neoBorder,
                                                  width: 1.1,
                                                ),
                                              ),
                                              child: Text(
                                                reward.isActive
                                                    ? 'AKTIF'
                                                    : 'NONAKTIF',
                                                style: TextStyle(
                                                  fontSize: 9,
                                                  fontWeight: FontWeight.w900,
                                                  color: reward.isActive
                                                      ? AppColors.success
                                                      : AppColors.error,
                                                ),
                                              ),
                                            ),
                                            const SizedBox(width: 6),
                                            Container(
                                              padding:
                                                  const EdgeInsets.symmetric(
                                                horizontal: 7,
                                                vertical: 2,
                                              ),
                                              decoration: BoxDecoration(
                                                color:
                                                    AppColors.accentYellowLight,
                                                borderRadius:
                                                    BorderRadius.circular(6),
                                                border: Border.all(
                                                  color: AppColors.neoBorder,
                                                  width: 1.1,
                                                ),
                                              ),
                                              child: Text(
                                                '${reward.pointsCost} Pts',
                                                style: const TextStyle(
                                                  fontSize: 9.5,
                                                  fontWeight: FontWeight.w900,
                                                  color: AppColors.neoBorder,
                                                ),
                                              ),
                                            ),
                                          ],
                                        ),
                                        const SizedBox(height: 6),
                                        Text(
                                          reward.name,
                                          style: const TextStyle(
                                            fontSize: 14.5,
                                            fontWeight: FontWeight.w900,
                                            color: AppColors.textPrimary,
                                          ),
                                        ),
                                        if (reward.description != null &&
                                            reward.description!
                                                .trim()
                                                .isNotEmpty) ...[
                                          const SizedBox(height: 2),
                                          Text(
                                            reward.description!,
                                            maxLines: 2,
                                            overflow: TextOverflow.ellipsis,
                                            style: const TextStyle(
                                              fontSize: 11.5,
                                              color: AppColors.textSecondary,
                                            ),
                                          ),
                                        ],
                                      ],
                                    ),
                                  ),
                                ],
                              ),
                              const SizedBox(height: 12),
                              Container(
                                padding: const EdgeInsets.symmetric(
                                    horizontal: 10, vertical: 8),
                                decoration: BoxDecoration(
                                  color: AppColors.surfaceContainerLow,
                                  borderRadius: BorderRadius.circular(12),
                                  border: Border.all(
                                    color: AppColors.neoBorder,
                                    width: 1.4,
                                  ),
                                ),
                                child: Row(
                                  children: [
                                    const Text(
                                      'STOK:',
                                      style: TextStyle(
                                        fontSize: 10.5,
                                        fontWeight: FontWeight.w900,
                                        color: AppColors.textSecondary,
                                      ),
                                    ),
                                    const SizedBox(width: 8),
                                    _StockStepperButton(
                                      icon: Icons.remove_rounded,
                                      onTap: (isUpdating || reward.stock <= 0)
                                          ? null
                                          : () => _adjustStock(reward, -1),
                                    ),
                                    Padding(
                                      padding: const EdgeInsets.symmetric(
                                          horizontal: 12),
                                      child: Text(
                                        '${reward.stock} pcs',
                                        style: TextStyle(
                                          fontSize: 13,
                                          fontWeight: FontWeight.w900,
                                          color: reward.stock > 0
                                              ? AppColors.primary
                                              : AppColors.error,
                                        ),
                                      ),
                                    ),
                                    _StockStepperButton(
                                      icon: Icons.add_rounded,
                                      onTap: isUpdating
                                          ? null
                                          : () => _adjustStock(reward, 1),
                                    ),
                                    const Spacer(),
                                    OutlinedButton.icon(
                                      style: OutlinedButton.styleFrom(
                                        minimumSize: const Size(0, 34),
                                        padding: const EdgeInsets.symmetric(
                                            horizontal: 10),
                                      ),
                                      icon: const Icon(Icons.edit_outlined,
                                          size: 15),
                                      label: const Text(
                                        'Edit / Foto',
                                        style: TextStyle(fontSize: 11.5),
                                      ),
                                      onPressed: isUpdating
                                          ? null
                                          : () => _openRewardEditor(
                                              existing: reward),
                                    ),
                                  ],
                                ),
                              ),
                            ],
                          ),
                        ),
                      );
                    }),
                  ],
                );
              },
            ),
          ),
        ),
      ),
      floatingActionButton: FloatingActionButton.extended(
        backgroundColor: AppColors.accentYellow,
        foregroundColor: AppColors.neoBorder,
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(14),
          side: const BorderSide(color: AppColors.neoBorder, width: 2),
        ),
        icon: const Icon(Icons.add_rounded),
        label: const Text(
          'Tambah Hadiah',
          style: TextStyle(fontWeight: FontWeight.w900),
        ),
        onPressed: () => _openRewardEditor(),
      ),
    );
  }
}

class _SummaryPill extends StatelessWidget {
  final String value;
  final String label;
  final Color bgColor;

  const _SummaryPill({
    required this.value,
    required this.label,
    required this.bgColor,
  });

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(vertical: 10, horizontal: 8),
      decoration: AppColors.neoBox(
        color: bgColor,
        radius: 12,
        borderWidth: 1.8,
        shadowOffset: const Offset(2.5, 2.5),
      ),
      child: Column(
        children: [
          Text(
            value,
            style: const TextStyle(
              fontSize: 18,
              fontWeight: FontWeight.w900,
              color: AppColors.neoBorder,
            ),
          ),
          const SizedBox(height: 1),
          Text(
            label,
            style: const TextStyle(
              fontSize: 9,
              fontWeight: FontWeight.w900,
              color: AppColors.textPrimary,
            ),
          ),
        ],
      ),
    );
  }
}

class _StockStepperButton extends StatelessWidget {
  final IconData icon;
  final VoidCallback? onTap;

  const _StockStepperButton({required this.icon, this.onTap});

  @override
  Widget build(BuildContext context) {
    final enabled = onTap != null;
    return InkWell(
      onTap: onTap,
      borderRadius: BorderRadius.circular(8),
      child: Container(
        width: 28,
        height: 28,
        decoration: BoxDecoration(
          color: enabled ? AppColors.surface : AppColors.surfaceContainer,
          borderRadius: BorderRadius.circular(8),
          border: Border.all(
            color: enabled ? AppColors.neoBorder : AppColors.borderSubtle,
            width: 1.5,
          ),
        ),
        child: Icon(
          icon,
          size: 16,
          color: enabled ? AppColors.neoBorder : AppColors.textTertiary,
        ),
      ),
    );
  }
}

class _RewardEditorSheet extends ConsumerStatefulWidget {
  final RewardModel? existing;

  const _RewardEditorSheet({this.existing});

  @override
  ConsumerState<_RewardEditorSheet> createState() => _RewardEditorSheetState();
}

class _RewardEditorSheetState extends ConsumerState<_RewardEditorSheet> {
  final _formKey = GlobalKey<FormState>();
  late final TextEditingController _nameCtrl;
  late final TextEditingController _descCtrl;
  late final TextEditingController _pointsCtrl;
  late final TextEditingController _stockCtrl;

  late bool _isActive;
  XFile? _pickedImageFile;
  Uint8List? _pickedImageBytes;
  bool _removeExistingImage = false;
  bool _isSaving = false;

  @override
  void initState() {
    super.initState();
    final r = widget.existing;
    _nameCtrl = TextEditingController(text: r?.name ?? '');
    _descCtrl = TextEditingController(text: r?.description ?? '');
    _pointsCtrl = TextEditingController(text: '${r?.pointsCost ?? 50}');
    _stockCtrl = TextEditingController(text: '${r?.stock ?? 10}');
    _isActive = r?.isActive ?? true;
  }

  @override
  void dispose() {
    _nameCtrl.dispose();
    _descCtrl.dispose();
    _pointsCtrl.dispose();
    _stockCtrl.dispose();
    super.dispose();
  }

  Future<void> _pickImage(ImageSource source) async {
    try {
      final picker = ImagePicker();
      final picked = await picker.pickImage(
        source: source,
        maxWidth: 1024,
        maxHeight: 1024,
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
        _removeExistingImage = false;
      });
    } catch (e) {
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text('Gagal memilih gambar: $e')),
      );
    }
  }

  Future<void> _save() async {
    if (!_formKey.currentState!.validate()) return;
    final points = int.parse(_pointsCtrl.text.trim());
    final stock = int.parse(_stockCtrl.text.trim());

    setState(() => _isSaving = true);
    try {
      final repo = ref.read(rewardRepositoryProvider);
      if (widget.existing == null) {
        await repo.createReward(
          name: _nameCtrl.text.trim(),
          description: _descCtrl.text.trim(),
          pointsCost: points,
          stock: stock,
          isActive: _isActive,
          imageFile: _pickedImageFile,
        );
      } else {
        await repo.updateReward(
          rewardId: widget.existing!.id,
          name: _nameCtrl.text.trim(),
          description: _descCtrl.text.trim(),
          pointsCost: points,
          stock: stock,
          isActive: _isActive,
          newImageFile: _pickedImageFile,
          removeImage: _removeExistingImage,
        );
      }

      ref.invalidate(adminRewardsListProvider);
      ref.invalidate(rewardCatalogProvider);

      if (mounted) {
        Navigator.pop(context);
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text(
              widget.existing == null
                  ? 'Hadiah baru berhasil ditambahkan ke katalog!'
                  : 'Detail & stok hadiah berhasil diperbarui!',
            ),
            backgroundColor: AppColors.success,
          ),
        );
      }
    } catch (e) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text('Gagal menyimpan hadiah: $e'),
            backgroundColor: AppColors.error,
          ),
        );
      }
    } finally {
      if (mounted) setState(() => _isSaving = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final isEdit = widget.existing != null;
    final bottomInset = MediaQuery.of(context).viewInsets.bottom;

    return Padding(
      padding: EdgeInsets.fromLTRB(18, 12, 18, 20 + bottomInset),
      child: SingleChildScrollView(
        child: Form(
          key: _formKey,
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Center(
                child: Container(
                  width: 44,
                  height: 5,
                  decoration: BoxDecoration(
                    color: AppColors.neoBorder,
                    borderRadius: BorderRadius.circular(99),
                  ),
                ),
              ),
              const SizedBox(height: 14),
              Text(
                isEdit ? 'EDIT HADIAH KAMPUS' : 'TAMBAH HADIAH BARU',
                style: const TextStyle(
                  fontSize: 16,
                  fontWeight: FontWeight.w900,
                  color: AppColors.textPrimary,
                ),
              ),
              const SizedBox(height: 14),

              // Image Picker + Preview
              Row(
                children: [
                  if (_pickedImageBytes != null)
                    Container(
                      width: 82,
                      height: 82,
                      decoration: AppColors.neoBox(
                        color: AppColors.infoContainer,
                        radius: 14,
                        borderWidth: 2,
                        shadowOffset: const Offset(2, 2),
                      ),
                      clipBehavior: Clip.antiAlias,
                      child: Image.memory(_pickedImageBytes!, fit: BoxFit.cover),
                    )
                  else
                    RewardImageBox(
                      imagePath: _removeExistingImage
                          ? null
                          : widget.existing?.imagePath,
                      size: 82,
                      radius: 14,
                    ),
                  const SizedBox(width: 12),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        const Text(
                          'Foto Hadiah',
                          style: TextStyle(
                            fontSize: 12.5,
                            fontWeight: FontWeight.w800,
                            color: AppColors.textPrimary,
                          ),
                        ),
                        const SizedBox(height: 6),
                        Wrap(
                          spacing: 8,
                          runSpacing: 6,
                          children: [
                            OutlinedButton.icon(
                              style: OutlinedButton.styleFrom(
                                minimumSize: const Size(0, 34),
                                padding: const EdgeInsets.symmetric(
                                    horizontal: 10),
                              ),
                              icon: const Icon(Icons.photo_library_outlined,
                                  size: 15),
                              label: const Text('Galeri',
                                  style: TextStyle(fontSize: 11.5)),
                              onPressed: _isSaving
                                  ? null
                                  : () => _pickImage(ImageSource.gallery),
                            ),
                            OutlinedButton.icon(
                              style: OutlinedButton.styleFrom(
                                minimumSize: const Size(0, 34),
                                padding: const EdgeInsets.symmetric(
                                    horizontal: 10),
                              ),
                              icon: const Icon(Icons.camera_alt_outlined,
                                  size: 15),
                              label: const Text('Kamera',
                                  style: TextStyle(fontSize: 11.5)),
                              onPressed: _isSaving
                                  ? null
                                  : () => _pickImage(ImageSource.camera),
                            ),
                          ],
                        ),
                      ],
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 14),

              TextFormField(
                controller: _nameCtrl,
                decoration: const InputDecoration(
                  labelText: 'Nama Hadiah *',
                  hintText: 'Contoh: Tumbler Stainless FindIt',
                ),
                validator: (v) =>
                    (v == null || v.trim().isEmpty) ? 'Wajib diisi' : null,
              ),
              const SizedBox(height: 10),

              TextFormField(
                controller: _descCtrl,
                maxLines: 2,
                decoration: const InputDecoration(
                  labelText: 'Deskripsi Singkat (Opsional)',
                  hintText: 'Contoh: Botol minum 500ml edisi UBSI Kaliabang',
                ),
              ),
              const SizedBox(height: 10),

              Row(
                children: [
                  Expanded(
                    child: TextFormField(
                      controller: _pointsCtrl,
                      keyboardType: TextInputType.number,
                      decoration: const InputDecoration(
                        labelText: 'Biaya Poin *',
                      ),
                      validator: (v) {
                        final val = int.tryParse(v?.trim() ?? '');
                        if (val == null || val <= 0) return 'Harus > 0';
                        return null;
                      },
                    ),
                  ),
                  const SizedBox(width: 10),
                  Expanded(
                    child: TextFormField(
                      controller: _stockCtrl,
                      keyboardType: TextInputType.number,
                      decoration: const InputDecoration(
                        labelText: 'Stok (pcs) *',
                      ),
                      validator: (v) {
                        final val = int.tryParse(v?.trim() ?? '');
                        if (val == null || val < 0) return 'Minimal 0';
                        return null;
                      },
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 8),

              SwitchListTile.adaptive(
                contentPadding: EdgeInsets.zero,
                title: const Text(
                  'Tampilkan di Katalog Mahasiswa',
                  style: TextStyle(fontSize: 13, fontWeight: FontWeight.w700),
                ),
                value: _isActive,
                onChanged:
                    _isSaving ? null : (v) => setState(() => _isActive = v),
              ),
              const SizedBox(height: 12),

              Row(
                children: [
                  Expanded(
                    child: OutlinedButton(
                      onPressed:
                          _isSaving ? null : () => Navigator.pop(context),
                      child: const Text('Batal'),
                    ),
                  ),
                  const SizedBox(width: 10),
                  Expanded(
                    flex: 2,
                    child: ElevatedButton.icon(
                      icon: _isSaving
                          ? const SizedBox(
                              width: 16,
                              height: 16,
                              child: CircularProgressIndicator(
                                strokeWidth: 2,
                                color: Colors.white,
                              ),
                            )
                          : const Icon(Icons.save_outlined, size: 17),
                      label: Text(_isSaving
                          ? 'Menyimpan...'
                          : (isEdit ? 'Simpan Perubahan' : 'Tambah Hadiah')),
                      onPressed: _isSaving ? null : _save,
                    ),
                  ),
                ],
              ),
            ],
          ),
        ),
      ),
    );
  }
}
