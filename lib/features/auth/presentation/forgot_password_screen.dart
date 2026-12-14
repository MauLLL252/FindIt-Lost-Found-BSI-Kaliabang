import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import '../../../app/theme/app_colors.dart';
import '../../../core/utils/validators.dart';
import '../../../core/widgets/app_button.dart';
import '../../../core/widgets/app_text_field.dart';
import '../../../core/widgets/neo_grid_background.dart';
import 'auth_controller.dart';

class ForgotPasswordScreen extends ConsumerStatefulWidget {
  const ForgotPasswordScreen({super.key});

  @override
  ConsumerState<ForgotPasswordScreen> createState() =>
      _ForgotPasswordScreenState();
}

class _ForgotPasswordScreenState extends ConsumerState<ForgotPasswordScreen> {
  final _formKey = GlobalKey<FormState>();
  final _emailController = TextEditingController();
  bool _isSent = false;

  @override
  void dispose() {
    _emailController.dispose();
    super.dispose();
  }

  Future<void> _handleReset() async {
    if (!_formKey.currentState!.validate()) return;

    final success = await ref
        .read(authControllerProvider.notifier)
        .resetPassword(_emailController.text);

    if (!mounted) return;

    if (success) {
      setState(() {
        _isSent = true;
      });
    } else {
      final errorState = ref.read(authControllerProvider);
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text(
            errorState.error?.toString() ??
                'Gagal mengirim instruksi reset kata sandi.',
          ),
          backgroundColor: AppColors.error,
        ),
      );
    }
  }

  @override
  Widget build(BuildContext context) {
    final authState = ref.watch(authControllerProvider);
    final isLoading = authState.isLoading;

    return Scaffold(
      backgroundColor: AppColors.background,
      appBar: AppBar(
        title: const Text('RESET KATA SANDI'),
      ),
      body: NeoGridBackground(
        child: SafeArea(
          child: Padding(
            padding: const EdgeInsets.all(22),
            child: _isSent
                ? Center(
                    child: Container(
                      padding: const EdgeInsets.all(24),
                      decoration: AppColors.neoBox(
                        color: AppColors.surface,
                        radius: 20,
                        shadowOffset: const Offset(4, 4),
                      ),
                      child: Column(
                        mainAxisSize: MainAxisSize.min,
                        children: [
                          Container(
                            width: 64,
                            height: 64,
                            decoration: AppColors.neoBox(
                              color: AppColors.successContainer,
                              radius: 999,
                              shadowOffset: const Offset(2.5, 2.5),
                            ),
                            child: const Icon(
                              Icons.mark_email_read_outlined,
                              color: AppColors.success,
                              size: 32,
                            ),
                          ),
                          const SizedBox(height: 18),
                          const Text(
                            'Email Terkirim!',
                            style: TextStyle(
                              fontSize: 20,
                              fontWeight: FontWeight.w900,
                              color: AppColors.textPrimary,
                            ),
                          ),
                          const SizedBox(height: 8),
                          Text(
                            'Tautan instruksi pemulihan kata sandi telah dikirim ke ${_emailController.text}. Silakan periksa kotak masuk atau folder spam Anda.',
                            textAlign: TextAlign.center,
                            style: const TextStyle(
                              fontSize: 13.5,
                              color: AppColors.textSecondary,
                              height: 1.45,
                            ),
                          ),
                          const SizedBox(height: 24),
                          AppButton(
                            label: 'KEMBALI KE MASUK',
                            onPressed: () => context.go('/login'),
                          ),
                        ],
                      ),
                    ),
                  )
                : Form(
                    key: _formKey,
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        const Text(
                          'Lupa Kata Sandi?',
                          style: TextStyle(
                            fontSize: 24,
                            fontWeight: FontWeight.w900,
                            color: AppColors.textPrimary,
                          ),
                        ),
                        const SizedBox(height: 8),
                        const Text(
                          'Masukkan alamat email yang terdaftar untuk menerima instruksi penggantian kata sandi.',
                          style: TextStyle(
                            fontSize: 13.5,
                            color: AppColors.textSecondary,
                            height: 1.4,
                          ),
                        ),
                        const SizedBox(height: 26),
                        AppTextField(
                          controller: _emailController,
                          label: 'Email Terdaftar',
                          hint: 'nama@bsi.ac.id',
                          keyboardType: TextInputType.emailAddress,
                          prefixIcon: const Icon(
                            Icons.email_outlined,
                            size: 20,
                            color: AppColors.textPrimary,
                          ),
                          validator: FormValidators.email,
                        ),
                        const SizedBox(height: 26),
                        AppButton(
                          label: 'KIRIM INSTRUKSI RESET',
                          isLoading: isLoading,
                          onPressed: _handleReset,
                        ),
                      ],
                    ),
                  ),
          ),
        ),
      ),
    );
  }
}
