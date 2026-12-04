import 'dart:ui';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:flutter_animate/flutter_animate.dart';
import 'package:go_directly_dash/core/theme/theme.dart';
import 'package:go_directly_dash/core/localization/app_localizations.dart';
import 'package:go_directly_dash/shared/widgets/shared_widgets.dart';
import 'package:go_directly_dash/core/providers/auth_provider.dart';

class AdminLoginScreen extends ConsumerStatefulWidget {
  const AdminLoginScreen({super.key});

  @override
  ConsumerState<AdminLoginScreen> createState() => _AdminLoginScreenState();
}

class _AdminLoginScreenState extends ConsumerState<AdminLoginScreen> {
  final _emailController = TextEditingController();
  final _passwordController = TextEditingController();
  final _formKey = GlobalKey<FormState>();

  @override
  void dispose() {
    _emailController.dispose();
    _passwordController.dispose();
    super.dispose();
  }

  void _login(bool isAr) {
    final email = _emailController.text.trim();
    final password = _passwordController.text.trim();

    if (email.isEmpty) {
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text(isAr ? 'يرجى إدخال البريد الإلكتروني' : 'Please enter your email'),
          backgroundColor: AppColors.coral,
          behavior: SnackBarBehavior.floating,
        ),
      );
      return;
    }

    final emailRegex = RegExp(r'^[^@\s]+@[^@\s]+\.[^@\s]+$');
    if (!emailRegex.hasMatch(email)) {
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text(isAr ? 'صيغة البريد الإلكتروني غير صحيحة' : 'Invalid email format'),
          backgroundColor: AppColors.coral,
          behavior: SnackBarBehavior.floating,
        ),
      );
      return;
    }

    if (password.isEmpty) {
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text(isAr ? 'يرجى إدخال كلمة المرور' : 'Please enter your password'),
          backgroundColor: AppColors.coral,
          behavior: SnackBarBehavior.floating,
        ),
      );
      return;
    }

    ref.read(authControllerProvider.notifier).login(email, password);
  }

  @override
  Widget build(BuildContext context) {
    final isAr = context.isArabic;
    final authState = ref.watch(authControllerProvider);

    ref.listen(authControllerProvider, (prev, next) {
      next.whenOrNull(
        error: (err, _) {
          ScaffoldMessenger.of(context).showSnackBar(
            SnackBar(
              content: Text(getAuthErrorMessage(err, isAr)),
              backgroundColor: AppColors.coral,
              behavior: SnackBarBehavior.floating,
            ),
          );
        },
        data: (user) {
          if (user != null && mounted) {
            ScaffoldMessenger.of(context).showSnackBar(
              SnackBar(
                content: Text(isAr ? 'تم تسجيل الدخول بنجاح' : 'Logged in successfully'),
                backgroundColor: Colors.green.shade700,
                behavior: SnackBarBehavior.floating,
              ),
            );
            context.go('/');
          }
        },
      );
    });

    return Scaffold(
      body: Stack(
        children: [
          // Dark navy gradient background
          Container(
            decoration: BoxDecoration(
              gradient: LinearGradient(
                colors: [AppColors.navy.withValues(alpha: 0.95), AppColors.navy],
                begin: Alignment.topLeft,
                end: Alignment.bottomRight,
              ),
            ),
          ),
          // Glowing blurred orbs
          Positioned(
            top: -100.h,
            left: -100.w,
            child: Container(
              width: 300.r,
              height: 300.r,
              decoration: BoxDecoration(
                shape: BoxShape.circle,
                color: AppColors.coral.withAlpha(90),
              ),
            ),
          ).animate(onPlay: (controller) => controller.repeat(reverse: true))
           .scale(duration: 4.seconds, begin: const Offset(1, 1), end: const Offset(1.2, 1.2)),
          Positioned(
            bottom: -50.h,
            right: -50.w,
            child: Container(
              width: 250.r,
              height: 250.r,
              decoration: BoxDecoration(
                shape: BoxShape.circle,
                color: AppColors.lavender.withAlpha(65),
              ),
            ),
          ).animate(onPlay: (controller) => controller.repeat(reverse: true))
           .scale(duration: 5.seconds, begin: const Offset(1.2, 1.2), end: const Offset(1, 1)),
          // Blur effect
          BackdropFilter(
            filter: ImageFilter.blur(sigmaX: 50, sigmaY: 50),
            child: Container(color: Colors.transparent),
          ),
          // Login Form
          Center(
            child: SingleChildScrollView(
              padding: EdgeInsets.all(AppDimens.s6),
              child: ConstrainedBox(
                constraints: BoxConstraints(maxWidth: context.responsiveFormWidth(maxWidth: 440)),
                child: GlassCard(
                  child: Padding(
                    padding: EdgeInsets.all(AppDimens.s8),
                    child: Form(
                      key: _formKey,
                      child: Column(
                        mainAxisSize: MainAxisSize.min,
                        children: [
                          Icon(Icons.admin_panel_settings_rounded, size: AppDimens.icon2xl, color: AppColors.coral),
                          SizedBox(height: AppDimens.s3),
                          Text(
                            isAr ? 'لوحة تحكم المسؤول' : 'Admin Portal',
                            style: AppTextStyles.h2.copyWith(color: AppColors.white),
                          ),
                          SizedBox(height: AppDimens.s1),
                          Text(
                            isAr ? 'تسجيل الدخول للمتابعة وإدارة النظام' : 'Sign in to manage institutes and students',
                            style: AppTextStyles.bodySm.copyWith(color: AppColors.white.withAlpha(200)),
                            textAlign: TextAlign.center,
                          ),
                          SizedBox(height: AppDimens.s6),
                          _buildTextField(
                            controller: _emailController,
                            hintText: isAr ? 'البريد الإلكتروني' : 'Email Address',
                            icon: Icons.email_outlined,
                            keyboardType: TextInputType.emailAddress,
                            isAr: isAr,
                          ),
                          SizedBox(height: AppDimens.s4),
                          _buildTextField(
                            controller: _passwordController,
                            hintText: isAr ? 'كلمة المرور' : 'Password',
                            icon: Icons.lock_outline,
                            obscureText: true,
                            isAr: isAr,
                          ),
                          SizedBox(height: AppDimens.s6),
                          AppPrimaryButton(
                            label: isAr ? 'تسجيل الدخول' : 'Sign In',
                            isLoading: authState.isLoading,
                            onPressed: () => _login(isAr),
                          ),
                          SizedBox(height: AppDimens.s4),
                          Row(
                            mainAxisAlignment: MainAxisAlignment.center,
                            children: [
                              Icon(Icons.shield_outlined, size: 14.r, color: AppColors.white.withAlpha(150)),
                              SizedBox(width: 6.r),
                              Text(
                                isAr ? 'بوابة دخول المشرفين المعتمدين فقط' : 'Authorized Personnel Access Only',
                                style: AppTextStyles.labelSm.copyWith(color: AppColors.white.withAlpha(150)),
                              ),
                            ],
                          ),
                        ],
                      ),
                    ),
                  ),
                ).animate().fade(duration: 500.ms).slideY(begin: 0.1, end: 0),
              ),
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildTextField({
    required TextEditingController controller,
    required String hintText,
    required IconData icon,
    bool obscureText = false,
    TextInputType keyboardType = TextInputType.text,
    required bool isAr,
  }) {
    return TextFormField(
      controller: controller,
      obscureText: obscureText,
      keyboardType: keyboardType,
      style: const TextStyle(color: AppColors.white),
      textDirection: isAr && !obscureText && keyboardType != TextInputType.emailAddress ? TextDirection.rtl : TextDirection.ltr,
      decoration: InputDecoration(
        filled: true,
        fillColor: AppColors.white.withAlpha(20),
        hintText: hintText,
        hintStyle: TextStyle(color: AppColors.white.withValues(alpha: 0.65)),
        prefixIcon: Icon(icon, color: AppColors.white),
        contentPadding: EdgeInsets.symmetric(horizontal: AppDimens.s4, vertical: AppDimens.s3),
        enabledBorder: OutlineInputBorder(
          borderSide: BorderSide(color: AppColors.white.withValues(alpha: 0.6)),
          borderRadius: BorderRadius.circular(AppDimens.radiusMd),
        ),
        focusedBorder: OutlineInputBorder(
          borderSide: BorderSide(color: AppColors.coral, width: 1.5.r),
          borderRadius: BorderRadius.circular(AppDimens.radiusMd),
        ),
      ),
    );
  }
}
