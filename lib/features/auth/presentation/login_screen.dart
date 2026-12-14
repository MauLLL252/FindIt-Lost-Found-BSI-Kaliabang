import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import '../../../app/theme/app_colors.dart';
import '../../../core/utils/validators.dart';
import '../../../core/widgets/app_button.dart';
import '../../../core/widgets/app_text_field.dart';
import '../../../core/widgets/findit_logo.dart';
import '../../../core/widgets/neo_grid_background.dart';
import 'auth_controller.dart';
import 'auth_providers.dart';

class LoginScreen extends ConsumerStatefulWidget {
  const LoginScreen({super.key});

  @override
  ConsumerState<LoginScreen> createState() => _LoginScreenState();
}

class _LoginScreenState extends ConsumerState<LoginScreen> {
  final _formKey = GlobalKey<FormState>();
  final _emailController = TextEditingController();
  final _passwordController = TextEditingController();
  bool _rememberDevice = true;

  @override
  void dispose() {
    _emailController.dispose();
    _passwordController.dispose();
    super.dispose();
  }

  Future<void> _handleLogin() async {
    if (!_formKey.currentState!.validate()) return;

    final success = await ref.read(authControllerProvider.notifier).signIn(
          email: _emailController.text,
          password: _passwordController.text,
        );

    if (!mounted) return;

    if (success) {
      final profile = await ref.read(currentUserProfileProvider.future);
      if (!mounted) return;
      if (profile?.isAdmin ?? false) {
        context.go('/admin');
      } else {
        context.go('/home');
      }
    } else {
      final errorState = ref.read(authControllerProvider);
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text(
            errorState.error?.toString() ??
                'Gagal masuk. Periksa kembali akun Anda.',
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
      body: NeoGridBackground(
        child: SafeArea(
          child: SingleChildScrollView(
            padding: const EdgeInsets.fromLTRB(22, 16, 22, 24),
            child: Form(
              key: _formKey,
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  // Top Bar (MASUK / KAMPUS KALIABANG + LIVE SYNC pill)
                  Row(
                    mainAxisAlignment: MainAxisAlignment.spaceBetween,
                    children: [
                      const Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(
                            'MASUK',
                            style: TextStyle(
                              fontSize: 19,
                              fontWeight: FontWeight.w900,
                              letterSpacing: 0.4,
                              color: AppColors.textPrimary,
                            ),
                          ),
                          Text(
                            'KAMPUS KALIABANG',
                            style: TextStyle(
                              fontSize: 11,
                              fontWeight: FontWeight.w700,
                              letterSpacing: 0.5,
                              color: AppColors.textSecondary,
                            ),
                          ),
                        ],
                      ),
                      Container(
                        padding: const EdgeInsets.symmetric(
                          horizontal: 12,
                          vertical: 7,
                        ),
                        decoration: AppColors.neoBox(
                          color: AppColors.surface,
                          radius: 999,
                          borderWidth: 2,
                          shadowOffset: const Offset(2.5, 2.5),
                        ),
                        child: Row(
                          mainAxisSize: MainAxisSize.min,
                          children: [
                            Container(
                              width: 9,
                              height: 9,
                              decoration: BoxDecoration(
                                color: AppColors.accentMint,
                                shape: BoxShape.circle,
                                border: Border.all(
                                  color: AppColors.neoBorder,
                                  width: 1.2,
                                ),
                              ),
                            ),
                            const SizedBox(width: 6),
                            const Text(
                              'LIVE SYNC',
                              style: TextStyle(
                                fontSize: 11,
                                fontWeight: FontWeight.w900,
                                color: AppColors.textPrimary,
                                letterSpacing: 0.3,
                              ),
                            ),
                            const SizedBox(width: 5),
                            const Icon(
                              Icons.sync_rounded,
                              size: 15,
                              color: AppColors.primary,
                            ),
                          ],
                        ),
                      ),
                    ],
                  ),
                  const SizedBox(height: 22),

                  // Hero Logo with Neo-Brutalist decorative accents
                  SizedBox(
                    height: 118,
                    child: Stack(
                      alignment: Alignment.center,
                      children: [
                        Positioned(
                          left: 20,
                          top: 8,
                          child: Transform.rotate(
                            angle: -0.18,
                            child: Container(
                              width: 24,
                              height: 24,
                              decoration: AppColors.neoBox(
                                color: AppColors.accentYellow,
                                radius: 6,
                                borderWidth: 2,
                                shadowOffset: const Offset(2, 2),
                              ),
                            ),
                          ),
                        ),
                        Positioned(
                          right: 22,
                          top: 34,
                          child: Container(
                            width: 26,
                            height: 26,
                            decoration: BoxDecoration(
                              color: AppColors.accentSky,
                              shape: BoxShape.circle,
                              border: Border.all(
                                color: AppColors.neoBorder,
                                width: 2,
                              ),
                              boxShadow: const [
                                BoxShadow(
                                  color: AppColors.neoBorder,
                                  offset: Offset(2, 2),
                                  blurRadius: 0,
                                ),
                              ],
                            ),
                            child: const Icon(
                              Icons.bolt_rounded,
                              size: 15,
                              color: AppColors.neoBorder,
                            ),
                          ),
                        ),
                        const FindItLogo(
                          size: 90,
                          showVersionBadge: true,
                        ),
                      ],
                    ),
                  ),
                  const SizedBox(height: 14),

                  // Title & Subtitle
                  const Text(
                    'Selamat Datang Kembali!',
                    textAlign: TextAlign.center,
                    style: TextStyle(
                      fontSize: 25,
                      fontWeight: FontWeight.w900,
                      letterSpacing: -0.4,
                      color: AppColors.textPrimary,
                    ),
                  ),
                  const SizedBox(height: 6),
                  RichText(
                    textAlign: TextAlign.center,
                    text: const TextSpan(
                      style: TextStyle(
                        fontFamily: 'Inter',
                        fontSize: 13.5,
                        color: AppColors.textSecondary,
                        height: 1.4,
                      ),
                      children: [
                        TextSpan(text: 'Portal '),
                        TextSpan(
                          text: 'Lost & Found',
                          style: TextStyle(
                            color: AppColors.primary,
                            fontWeight: FontWeight.w800,
                          ),
                        ),
                        TextSpan(text: ' resmi Civitas UBSI\nKampus Kaliabang'),
                      ],
                    ),
                  ),
                  const SizedBox(height: 14),

                  // Role Info Pills (MAHASISWA / DOSEN-STAF / SATPAM)
                  const Wrap(
                    alignment: WrapAlignment.center,
                    spacing: 8,
                    runSpacing: 8,
                    children: [
                      _RoleBadgeChip(
                        icon: Icons.school_rounded,
                        label: 'MAHASISWA',
                      ),
                      _RoleBadgeChip(
                        icon: Icons.badge_rounded,
                        label: 'DOSEN / STAF',
                      ),
                      _RoleBadgeChip(
                        icon: Icons.shield_rounded,
                        label: 'SATPAM',
                      ),
                    ],
                  ),
                  const SizedBox(height: 24),

                  // Email Input
                  AppTextField(
                    controller: _emailController,
                    label: 'Email Kampus / NIM',
                    trailingLabel: 'Wajib BSI',
                    hint: 'contoh@bsi.ac.id',
                    keyboardType: TextInputType.emailAddress,
                    prefixIcon: const Icon(
                      Icons.mail_outline_rounded,
                      size: 20,
                      color: AppColors.textPrimary,
                    ),
                    validator: FormValidators.email,
                  ),
                  const SizedBox(height: 18),

                  // Password Input
                  AppTextField(
                    controller: _passwordController,
                    label: 'Kata Sandi',
                    trailingLabel: 'Lupa Kata Sandi?',
                    onTrailingTap: () => context.push('/forgot-password'),
                    hint: 'Masukkan kata sandi',
                    isPassword: true,
                    prefixIcon: const Icon(
                      Icons.lock_outline_rounded,
                      size: 20,
                      color: AppColors.textPrimary,
                    ),
                    validator: FormValidators.password,
                  ),
                  const SizedBox(height: 14),

                  // Remember Device Checkbox
                  GestureDetector(
                    onTap: () =>
                        setState(() => _rememberDevice = !_rememberDevice),
                    child: Row(
                      children: [
                        Container(
                          width: 22,
                          height: 22,
                          decoration: BoxDecoration(
                            color: _rememberDevice
                                ? AppColors.primary
                                : AppColors.surface,
                            borderRadius: BorderRadius.circular(6),
                            border: Border.all(
                              color: AppColors.neoBorder,
                              width: 2,
                            ),
                            boxShadow: const [
                              BoxShadow(
                                color: AppColors.neoBorder,
                                offset: Offset(1.5, 1.5),
                                blurRadius: 0,
                              ),
                            ],
                          ),
                          child: _rememberDevice
                              ? const Icon(
                                  Icons.check_rounded,
                                  size: 16,
                                  color: Colors.white,
                                )
                              : null,
                        ),
                        const SizedBox(width: 10),
                        const Expanded(
                          child: Text(
                            'Ingat perangkat ini selama 30 hari di kampus',
                            style: TextStyle(
                              fontSize: 12.5,
                              fontWeight: FontWeight.w500,
                              color: AppColors.textPrimary,
                            ),
                          ),
                        ),
                      ],
                    ),
                  ),
                  const SizedBox(height: 22),

                  // Primary CTA
                  AppButton(
                    label: 'MASUK SEKARANG',
                    icon: const Icon(
                      Icons.arrow_forward_rounded,
                      size: 19,
                      color: Colors.white,
                    ),
                    isLoading: isLoading,
                    onPressed: _handleLogin,
                  ),
                  const SizedBox(height: 22),

                  // Register Link
                  Row(
                    mainAxisAlignment: MainAxisAlignment.center,
                    children: [
                      const Text(
                        'Belum punya akun civitas? ',
                        style: TextStyle(
                          fontSize: 13.5,
                          fontWeight: FontWeight.w500,
                          color: AppColors.textSecondary,
                        ),
                      ),
                      GestureDetector(
                        onTap: () => context.push('/register'),
                        child: const Text(
                          'DAFTAR SEKARANG',
                          style: TextStyle(
                            fontSize: 13.5,
                            fontWeight: FontWeight.w900,
                            color: AppColors.primary,
                            decoration: TextDecoration.underline,
                            decorationColor: AppColors.primary,
                          ),
                        ),
                      ),
                    ],
                  ),
                  const SizedBox(height: 26),

                  // Footer SSL Badge
                  const Row(
                    mainAxisAlignment: MainAxisAlignment.center,
                    children: [
                      Icon(
                        Icons.verified_user_outlined,
                        size: 14,
                        color: AppColors.textTertiary,
                      ),
                      SizedBox(width: 6),
                      Flexible(
                        child: Text(
                          'ENKRIPSI SSL RESMI UBSI KALIABANG BEKASI UTARA',
                          textAlign: TextAlign.center,
                          style: TextStyle(
                            fontSize: 10,
                            fontWeight: FontWeight.w700,
                            letterSpacing: 0.4,
                            color: AppColors.textTertiary,
                          ),
                        ),
                      ),
                    ],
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

class _RoleBadgeChip extends StatelessWidget {
  final IconData icon;
  final String label;

  const _RoleBadgeChip({
    required this.icon,
    required this.label,
  });

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 5),
      decoration: AppColors.neoBox(
        color: AppColors.surface,
        radius: 8,
        borderWidth: 1.8,
        shadowOffset: const Offset(2, 2),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          Icon(icon, size: 13, color: AppColors.primary),
          const SizedBox(width: 5),
          Text(
            label,
            style: const TextStyle(
              fontSize: 10.5,
              fontWeight: FontWeight.w800,
              color: AppColors.textPrimary,
              letterSpacing: 0.3,
            ),
          ),
        ],
      ),
    );
  }
}
