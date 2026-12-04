import 'package:flutter/material.dart';
import 'package:flutter_animate/flutter_animate.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:intl/intl.dart' hide TextDirection;

import 'package:go_directly_dash/core/theme/theme.dart';
import 'package:go_directly_dash/core/localization/app_localizations.dart';
import '../../data/models/admin_user_model.dart';
import '../../data/repositories/admins_repository.dart';

class AdminAccountsScreen extends ConsumerStatefulWidget {
  const AdminAccountsScreen({super.key});

  @override
  ConsumerState<AdminAccountsScreen> createState() => _AdminAccountsScreenState();
}

class _AdminAccountsScreenState extends ConsumerState<AdminAccountsScreen> {
  String _searchQuery = '';
  String _roleFilter = 'all'; // 'all' | 'super_admin' | 'admin' | 'active' | 'inactive'

  void _showAddAdminDialog(BuildContext context, AdminUserModel? currentAdmin) {
    final isAr = context.isArabic;
    final nameCtrl = TextEditingController();
    final emailCtrl = TextEditingController();
    final passwordCtrl = TextEditingController();
    String selectedRole = 'admin'; // default to regular admin
    bool obscurePassword = true;
    bool isSubmitting = false;
    final formKey = GlobalKey<FormState>();

    showDialog(
      context: context,
      barrierDismissible: false,
      builder: (dialogCtx) => StatefulBuilder(
        builder: (ctx, setDialogState) {
          final canCreateSuper = currentAdmin?.isSuperAdmin == true;
          return AlertDialog(
            shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(AppDimens.radius2xl)),
            title: Row(
              children: [
                Container(
                  padding: EdgeInsets.all(AppDimens.s2_5),
                  decoration: BoxDecoration(
                    color: AppColors.coral.withAlpha(25),
                    borderRadius: BorderRadius.circular(AppDimens.radiusLg),
                  ),
                  child: const Icon(Icons.person_add_alt_1_rounded, color: AppColors.coral),
                ),
                SizedBox(width: AppDimens.s3),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      Text(
                        isAr ? 'إضافة مسؤول جديد' : 'Create Admin Account',
                        style: AppTextStyles.h4.copyWith(color: AppColors.navyDeep),
                      ),
                      Text(
                        isAr ? 'إنشاء حساب أدمن أو سوبر أدمن للنظام' : 'Provision a new Admin or Super Admin',
                        style: AppTextStyles.bodySm.copyWith(color: AppColors.grey600),
                      ),
                    ],
                  ),
                ),
              ],
            ),
            content: ConstrainedBox(
              constraints: BoxConstraints(
                maxWidth: context.responsiveDialogWidth(maxWidth: 520),
                maxHeight: MediaQuery.of(context).size.height * 0.8,
              ),
              child: SingleChildScrollView(
                child: Form(
                  key: formKey,
                  child: Column(
                    mainAxisSize: MainAxisSize.min,
                    crossAxisAlignment: CrossAxisAlignment.stretch,
                    children: [
                      SizedBox(height: AppDimens.s2),

                      // Name Field
                      TextFormField(
                        controller: nameCtrl,
                        decoration: InputDecoration(
                          labelText: isAr ? 'الاسم الكامل *' : 'Full Name *',
                          hintText: isAr ? 'مثال: أحمد عبد الله' : 'e.g. John Doe',
                          prefixIcon: const Icon(Icons.badge_outlined, color: AppColors.navy),
                          border: OutlineInputBorder(borderRadius: BorderRadius.circular(AppDimens.radiusLg)),
                          isDense: true,
                        ),
                        validator: (v) {
                          if (v == null || v.trim().isEmpty) {
                            return isAr ? 'يرجى إدخال اسم المسؤول' : 'Name is required';
                          }
                          return null;
                        },
                      ),
                      SizedBox(height: AppDimens.s4),

                      // Email Field
                      TextFormField(
                        controller: emailCtrl,
                        keyboardType: TextInputType.emailAddress,
                        textDirection: TextDirection.ltr,
                        decoration: InputDecoration(
                          labelText: isAr ? 'البريد الإلكتروني *' : 'Email Address *',
                          hintText: 'admin@godirectly.com',
                          prefixIcon: const Icon(Icons.email_outlined, color: AppColors.navy),
                          border: OutlineInputBorder(borderRadius: BorderRadius.circular(AppDimens.radiusLg)),
                          isDense: true,
                        ),
                        validator: (v) {
                          if (v == null || v.trim().isEmpty) {
                            return isAr ? 'يرجى إدخال البريد الإلكتروني' : 'Email is required';
                          }
                          if (!v.contains('@') || !v.contains('.')) {
                            return isAr ? 'صيغة البريد الإلكتروني غير صحيحة' : 'Invalid email format';
                          }
                          return null;
                        },
                      ),
                      SizedBox(height: AppDimens.s4),

                      // Password Field
                      TextFormField(
                        controller: passwordCtrl,
                        obscureText: obscurePassword,
                        textDirection: TextDirection.ltr,
                        decoration: InputDecoration(
                          labelText: isAr ? 'كلمة المرور *' : 'Password *',
                          hintText: isAr ? '6 خانات على الأقل' : 'At least 6 characters',
                          prefixIcon: const Icon(Icons.lock_outline_rounded, color: AppColors.navy),
                          suffixIcon: IconButton(
                            icon: Icon(
                              obscurePassword ? Icons.visibility_off_outlined : Icons.visibility_outlined,
                              color: AppColors.grey500,
                              size: 20,
                            ),
                            onPressed: () => setDialogState(() => obscurePassword = !obscurePassword),
                          ),
                          border: OutlineInputBorder(borderRadius: BorderRadius.circular(AppDimens.radiusLg)),
                          isDense: true,
                        ),
                        validator: (v) {
                          if (v == null || v.trim().isEmpty) {
                            return isAr ? 'يرجى إدخال كلمة المرور' : 'Password is required';
                          }
                          if (v.trim().length < 6) {
                            return isAr ? 'يجب أن لا تقل كلمة المرور عن 6 أحرف' : 'Minimum 6 characters required';
                          }
                          return null;
                        },
                      ),
                      SizedBox(height: AppDimens.s5),

                      // Role Selector Header
                      Text(
                        isAr ? 'نوع وصلاحية الحساب:' : 'Account Privilege Level:',
                        style: AppTextStyles.labelLg.copyWith(color: AppColors.navyDeep, fontWeight: FontWeight.bold),
                      ),
                      SizedBox(height: AppDimens.s2),

                      // Super Admin Option Card (Only Super Admins can create another Super Admin)
                      InkWell(
                        onTap: canCreateSuper ? () => setDialogState(() => selectedRole = 'super_admin') : null,
                        borderRadius: BorderRadius.circular(AppDimens.radiusLg),
                        child: Opacity(
                          opacity: canCreateSuper ? 1.0 : 0.55,
                          child: Container(
                            padding: EdgeInsets.all(AppDimens.s3),
                            decoration: BoxDecoration(
                              color: selectedRole == 'super_admin' ? const Color(0xFFFFFBEB) : AppColors.offWhite,
                              borderRadius: BorderRadius.circular(AppDimens.radiusLg),
                              border: Border.all(
                                color: selectedRole == 'super_admin' ? const Color(0xFFD97706) : AppColors.grey300,
                                width: selectedRole == 'super_admin' ? 1.8 : 1,
                              ),
                            ),
                            child: Row(
                              children: [
                                Radio<String>(
                                  value: 'super_admin',
                                  groupValue: selectedRole,
                                  activeColor: const Color(0xFFD97706),
                                  onChanged: canCreateSuper ? (v) => setDialogState(() => selectedRole = v!) : null,
                                ),
                                Container(
                                  padding: const EdgeInsets.all(6),
                                  decoration: BoxDecoration(
                                    color: const Color(0xFFF59E0B).withAlpha(30),
                                    shape: BoxShape.circle,
                                  ),
                                  child: const Icon(Icons.workspace_premium_rounded, color: Color(0xFFD97706), size: 20),
                                ),
                                SizedBox(width: AppDimens.s3),
                                Expanded(
                                  child: Column(
                                    crossAxisAlignment: CrossAxisAlignment.start,
                                    children: [
                                      Row(
                                        children: [
                                          Text(
                                            isAr ? 'سوبر أدمن (Super Admin)' : 'Super Admin',
                                            style: AppTextStyles.labelMd.copyWith(
                                              color: const Color(0xFFB45309),
                                              fontWeight: FontWeight.bold,
                                            ),
                                          ),
                                          SizedBox(width: AppDimens.s1_5),
                                          Container(
                                            padding: const EdgeInsets.symmetric(horizontal: 5, vertical: 1.5),
                                            decoration: BoxDecoration(
                                              color: canCreateSuper
                                                  ? const Color(0xFFD97706).withAlpha(20)
                                                  : Colors.grey.withAlpha(40),
                                              borderRadius: BorderRadius.circular(4),
                                            ),
                                            child: Text(
                                              canCreateSuper
                                                  ? (isAr ? 'محمي بالكامل' : 'Protected')
                                                  : (isAr ? 'مقتصر على السوبر أدمن' : 'Super Admin Only'),
                                              style: TextStyle(
                                                color: canCreateSuper ? const Color(0xFFB45309) : Colors.grey.shade700,
                                                fontSize: 9.5,
                                                fontWeight: FontWeight.bold,
                                              ),
                                            ),
                                          ),
                                        ],
                                      ),
                                      SizedBox(height: 2.r),
                                      Text(
                                        canCreateSuper
                                            ? (isAr
                                                ? 'صلاحيات كاملة لإدارة النظام، ولا يمكن للأدمن العادي حذف حسابه أو تعطيله نهائياً.'
                                                : 'Highest privilege. Regular Admins cannot delete or deactivate Super Admins.')
                                            : (isAr
                                                ? '⚠️ لا يملك الأدمن العادي صلاحية إنشاء حسابات سوبر أدمن.'
                                                : '⚠️ Regular Admins cannot provision Super Admin accounts.'),
                                        style: AppTextStyles.bodySm.copyWith(color: AppColors.grey600, fontSize: 11.5),
                                      ),
                                    ],
                                  ),
                                ),
                              ],
                            ),
                          ),
                        ),
                      ),

                      SizedBox(height: AppDimens.s2_5),

                      // Regular Admin Option Card
                      InkWell(
                        onTap: () => setDialogState(() => selectedRole = 'admin'),
                        borderRadius: BorderRadius.circular(AppDimens.radiusLg),
                        child: Container(
                          padding: EdgeInsets.all(AppDimens.s3),
                          decoration: BoxDecoration(
                            color: selectedRole == 'admin' ? const Color(0xFFEFF6FF) : AppColors.offWhite,
                            borderRadius: BorderRadius.circular(AppDimens.radiusLg),
                            border: Border.all(
                              color: selectedRole == 'admin' ? const Color(0xFF2563EB) : AppColors.grey300,
                              width: selectedRole == 'admin' ? 1.8 : 1,
                            ),
                          ),
                          child: Row(
                            children: [
                              Radio<String>(
                                value: 'admin',
                                groupValue: selectedRole,
                                activeColor: const Color(0xFF2563EB),
                                onChanged: (v) => setDialogState(() => selectedRole = v!),
                              ),
                              Container(
                                padding: const EdgeInsets.all(6),
                                decoration: BoxDecoration(
                                  color: const Color(0xFF2563EB).withAlpha(25),
                                  shape: BoxShape.circle,
                                ),
                                child: const Icon(Icons.security_rounded, color: Color(0xFF2563EB), size: 20),
                              ),
                              SizedBox(width: AppDimens.s3),
                              Expanded(
                                child: Column(
                                  crossAxisAlignment: CrossAxisAlignment.start,
                                  children: [
                                    Text(
                                      isAr ? 'أدمن عادي (Admin)' : 'Regular Admin',
                                      style: AppTextStyles.labelMd.copyWith(
                                        color: const Color(0xFF1D4ED8),
                                        fontWeight: FontWeight.bold,
                                      ),
                                    ),
                                    SizedBox(height: 2.r),
                                    Text(
                                      isAr
                                          ? 'صلاحيات إدارة المعاهد والطلبات، مع إمكانية حذفه بواسطة السوبر أدمن.'
                                          : 'Standard operations access. Can be removed by a Super Admin.',
                                      style: AppTextStyles.bodySm.copyWith(color: AppColors.grey600, fontSize: 11.5),
                                    ),
                                  ],
                                ),
                              ),
                            ],
                          ),
                        ),
                      ),
                    ],
                  ),
                ),
              ),
            ),
            actionsPadding: EdgeInsets.all(AppDimens.s4),
            actions: [
              TextButton(
                onPressed: isSubmitting ? null : () => Navigator.pop(dialogCtx),
                child: Text(isAr ? 'إلغاء' : 'Cancel', style: const TextStyle(color: AppColors.grey600)),
              ),
              ElevatedButton.icon(
                onPressed: isSubmitting
                    ? null
                    : () async {
                        if (!formKey.currentState!.validate()) return;
                        setDialogState(() => isSubmitting = true);

                        try {
                          final creator = currentAdmin?.email ?? 'Master Admin';
                          await ref.read(adminsRepositoryProvider).createAdminAccount(
                                name: nameCtrl.text.trim(),
                                email: emailCtrl.text.trim(),
                                password: passwordCtrl.text.trim(),
                                role: selectedRole,
                                creatorEmail: creator,
                                creatorIsSuperAdmin: currentAdmin?.isSuperAdmin == true,
                              );

                          if (ctx.mounted) {
                            Navigator.pop(dialogCtx);
                            ScaffoldMessenger.of(context).showSnackBar(
                              SnackBar(
                                content: Row(
                                  children: [
                                    const Icon(Icons.check_circle_rounded, color: Colors.white, size: 20),
                                    SizedBox(width: AppDimens.s2),
                                    Expanded(
                                      child: Text(
                                        isAr
                                            ? 'تم إنشاء حساب المسؤول بنجاح ويمكنه تسجيل الدخول فوراً'
                                            : 'Admin account created successfully and ready to sign in',
                                      ),
                                    ),
                                  ],
                                ),
                                backgroundColor: const Color(0xFF16A34A),
                                behavior: SnackBarBehavior.floating,
                              ),
                            );
                          }
                        } catch (e) {
                          setDialogState(() => isSubmitting = false);
                          if (ctx.mounted) {
                            ScaffoldMessenger.of(context).showSnackBar(
                              SnackBar(
                                content: Text(isAr ? 'فشل إنشاء الحساب: $e' : 'Failed to create admin: $e'),
                                backgroundColor: AppColors.error,
                                behavior: SnackBarBehavior.floating,
                              ),
                            );
                          }
                        }
                      },
                icon: isSubmitting
                    ? const SizedBox(width: 16, height: 16, child: CircularProgressIndicator(strokeWidth: 2, color: Colors.white))
                    : const Icon(Icons.person_add_rounded, size: 18),
                label: Text(
                  isAr ? 'إنشاء الحساب' : 'Create Account',
                  style: const TextStyle(fontWeight: FontWeight.bold),
                ),
                style: ElevatedButton.styleFrom(
                  backgroundColor: AppColors.coral,
                  foregroundColor: Colors.white,
                  padding: EdgeInsets.symmetric(horizontal: AppDimens.s5, vertical: AppDimens.s3),
                  shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(AppDimens.radiusLg)),
                ),
              ),
            ],
          );
        },
      ),
    );
  }

  void _confirmDeleteAdmin(
    BuildContext context, {
    required AdminUserModel targetAdmin,
    required AdminUserModel currentAdmin,
  }) {
    final isAr = context.isArabic;

    // Guard 1: Cannot delete yourself
    if (targetAdmin.id == currentAdmin.id) {
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text(isAr ? 'لا يمكنك حذف حسابك الحالي المسجل به الدخول' : 'Cannot delete your own account'),
          backgroundColor: AppColors.coral,
          behavior: SnackBarBehavior.floating,
        ),
      );
      return;
    }

    // Guard 2: Regular Admin CANNOT delete Super Admin
    if (targetAdmin.isSuperAdmin && !currentAdmin.isSuperAdmin) {
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text(
            isAr
                ? 'عفواً، لا يملك الأدمن العادي صلاحية حذف حساب سوبر أدمن'
                : 'Regular Admins do not have permission to delete a Super Admin',
          ),
          backgroundColor: AppColors.error,
          behavior: SnackBarBehavior.floating,
        ),
      );
      return;
    }

    showDialog(
      context: context,
      builder: (ctx) => AlertDialog(
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(AppDimens.radius2xl)),
        title: Row(
          children: [
            Container(
              padding: EdgeInsets.all(AppDimens.s2),
              decoration: BoxDecoration(color: AppColors.error.withAlpha(20), shape: BoxShape.circle),
              child: const Icon(Icons.delete_forever_rounded, color: AppColors.error),
            ),
            SizedBox(width: AppDimens.s3),
            Text(isAr ? 'حذف حساب الأدمن' : 'Delete Admin Account'),
          ],
        ),
        content: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(
              isAr
                  ? 'هل أنت متأكد من رغبتك في حذف حساب المسؤول التالي نهائياً؟'
                  : 'Are you sure you want to permanently delete this admin account?',
              style: AppTextStyles.bodyMd,
            ),
            SizedBox(height: AppDimens.s3),
            Container(
              padding: EdgeInsets.all(AppDimens.s3),
              decoration: BoxDecoration(
                color: AppColors.offWhite,
                borderRadius: BorderRadius.circular(AppDimens.radiusLg),
                border: Border.all(color: AppColors.grey200),
              ),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(targetAdmin.name, style: AppTextStyles.labelLg.copyWith(fontWeight: FontWeight.bold)),
                  Text(targetAdmin.email, style: AppTextStyles.bodySm.copyWith(color: AppColors.grey600)),
                  SizedBox(height: 4.r),
                  Row(
                    children: [
                      Icon(
                        targetAdmin.isSuperAdmin ? Icons.workspace_premium_rounded : Icons.security_rounded,
                        size: 14.r,
                        color: targetAdmin.isSuperAdmin ? const Color(0xFFD97706) : const Color(0xFF2563EB),
                      ),
                      SizedBox(width: 4.r),
                      Text(
                        targetAdmin.localizedRoleName(isAr),
                        style: TextStyle(
                          fontSize: 11.5,
                          fontWeight: FontWeight.bold,
                          color: targetAdmin.isSuperAdmin ? const Color(0xFFD97706) : const Color(0xFF2563EB),
                        ),
                      ),
                    ],
                  ),
                ],
              ),
            ),
            SizedBox(height: AppDimens.s3),
            Text(
              isAr
                  ? '⚠️ لن يتمكن هذا المسؤول من الوصول إلى لوحة التحكم بعد الحذف.'
                  : '⚠️ This user will no longer be able to log in to the admin portal.',
              style: AppTextStyles.bodySm.copyWith(color: AppColors.error, fontSize: 11.5),
            ),
          ],
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(ctx),
            child: Text(isAr ? 'إلغاء' : 'Cancel'),
          ),
          ElevatedButton(
            style: ElevatedButton.styleFrom(backgroundColor: AppColors.error, foregroundColor: Colors.white),
            onPressed: () async {
              Navigator.pop(ctx);
              try {
                await ref.read(adminsRepositoryProvider).deleteAdmin(
                      targetUid: targetAdmin.id,
                      currentAdminUid: currentAdmin.id,
                      currentIsSuperAdmin: currentAdmin.isSuperAdmin,
                    );
                if (context.mounted) {
                  ScaffoldMessenger.of(context).showSnackBar(
                    SnackBar(
                      content: Text(isAr ? 'تم حذف حساب الأدمن بنجاح' : 'Admin account deleted successfully'),
                      backgroundColor: const Color(0xFF16A34A),
                      behavior: SnackBarBehavior.floating,
                    ),
                  );
                }
              } catch (e) {
                if (context.mounted) {
                  ScaffoldMessenger.of(context).showSnackBar(
                    SnackBar(
                      content: Text('$e'.replaceAll('Exception:', '').trim()),
                      backgroundColor: AppColors.error,
                      behavior: SnackBarBehavior.floating,
                    ),
                  );
                }
              }
            },
            child: Text(isAr ? 'تأكيد الحذف' : 'Confirm Delete'),
          ),
        ],
      ),
    );
  }

  void _confirmResetPassword(BuildContext context, AdminUserModel admin, AdminUserModel? currentAdmin) {
    final isAr = context.isArabic;
    final currentIsSuper = currentAdmin?.isSuperAdmin == true;

    // Guard: Regular Admin cannot reset Super Admin password
    if (admin.isSuperAdmin && !currentIsSuper && admin.id != currentAdmin?.id) {
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text(
            isAr
                ? 'عفواً، لا يملك الأدمن العادي صلاحية طلب تعيين كلمة مرور سوبر أدمن'
                : 'Regular Admins cannot reset Super Admin password',
          ),
          backgroundColor: AppColors.error,
          behavior: SnackBarBehavior.floating,
        ),
      );
      return;
    }

    showDialog(
      context: context,
      builder: (ctx) => AlertDialog(
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(AppDimens.radius2xl)),
        title: Row(
          children: [
            const Icon(Icons.lock_reset_rounded, color: AppColors.navy),
            SizedBox(width: AppDimens.s2),
            Text(isAr ? 'إعادة تعيين كلمة المرور' : 'Reset Password'),
          ],
        ),
        content: Text(
          isAr
              ? 'هل ترغب في إرسال رابط إعادة تعيين كلمة المرور إلى البريد الإلكتروني:\n${admin.email}؟'
              : 'Send a password reset email to:\n${admin.email}?',
        ),
        actions: [
          TextButton(onPressed: () => Navigator.pop(ctx), child: Text(isAr ? 'إلغاء' : 'Cancel')),
          ElevatedButton(
            style: ElevatedButton.styleFrom(backgroundColor: AppColors.navy, foregroundColor: Colors.white),
            onPressed: () async {
              Navigator.pop(ctx);
              try {
                await ref.read(adminsRepositoryProvider).sendPasswordReset(
                      targetEmail: admin.email,
                      targetIsSuperAdmin: admin.isSuperAdmin,
                      currentIsSuperAdmin: currentIsSuper,
                    );
                if (context.mounted) {
                  ScaffoldMessenger.of(context).showSnackBar(
                    SnackBar(
                      content: Text(isAr ? 'تم إرسال رابط التعيين إلى بريد المشرف بنجاح' : 'Password reset link sent to email'),
                      backgroundColor: const Color(0xFF16A34A),
                      behavior: SnackBarBehavior.floating,
                    ),
                  );
                }
              } catch (e) {
                if (context.mounted) {
                  ScaffoldMessenger.of(context).showSnackBar(
                    SnackBar(content: Text('$e'.replaceAll('Exception:', '').trim()), backgroundColor: AppColors.error),
                  );
                }
              }
            },
            child: Text(isAr ? 'إرسال الرابط' : 'Send Link'),
          ),
        ],
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final isAr = context.isArabic;
    final adminsAsync = ref.watch(adminsStreamProvider);
    final currentAdminAsync = ref.watch(currentAdminModelProvider);
    final currentAdmin = currentAdminAsync.value;

    return Scaffold(
      backgroundColor: Colors.transparent,
      body: SingleChildScrollView(
        padding: EdgeInsets.all(AppDimens.s8),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            // ── Top Header ──────────────────────────────────────────────
            Wrap(
              alignment: WrapAlignment.spaceBetween,
              crossAxisAlignment: WrapCrossAlignment.center,
              spacing: AppDimens.s4,
              runSpacing: AppDimens.s4,
              children: [
                Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Row(
                      children: [
                        Container(
                          padding: EdgeInsets.all(AppDimens.s2_5),
                          decoration: BoxDecoration(
                            color: AppColors.coral.withAlpha(20),
                            borderRadius: BorderRadius.circular(AppDimens.radiusLg),
                          ),
                          child: const Icon(Icons.admin_panel_settings_rounded, color: AppColors.coral, size: 28),
                        ),
                        SizedBox(width: AppDimens.s3),
                        Text(
                          isAr ? 'إدارة حسابات الأدمن' : 'Admin Accounts Management',
                          style: AppTextStyles.h1.copyWith(color: AppColors.navyDeep),
                        ),
                      ],
                    ).animate().fade().slideX(begin: -0.1),
                    SizedBox(height: AppDimens.s1_5),
                    Text(
                      isAr
                          ? 'إدارة المشرفين، والتحكم في صلاحيات السوبر أدمن والأدمن العادي والحماية من الحذف.'
                          : 'Manage administrators, configure Super Admin / Admin roles, and enforce delete guardrails.',
                      style: AppTextStyles.bodyLg.copyWith(color: AppColors.grey600),
                    ).animate().fade(delay: 100.ms).slideX(begin: -0.1),
                  ],
                ),
                ElevatedButton.icon(
                  onPressed: () => _showAddAdminDialog(context, currentAdmin),
                  icon: const Icon(Icons.person_add_rounded, size: 20),
                  label: Text(
                    isAr ? 'إضافة مسؤول جديد' : 'New Admin Account',
                    style: const TextStyle(fontWeight: FontWeight.bold),
                  ),
                  style: ElevatedButton.styleFrom(
                    backgroundColor: AppColors.coral,
                    foregroundColor: Colors.white,
                    padding: EdgeInsets.symmetric(horizontal: AppDimens.s6, vertical: AppDimens.s4),
                    shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(AppDimens.radiusLg)),
                    elevation: 3,
                  ),
                ).animate().fade(delay: 200.ms).slideY(begin: -0.2),
              ],
            ),

            SizedBox(height: AppDimens.s6),

            // ── Current User Role Info Banner ───────────────────────────
            if (currentAdmin != null)
              Container(
                padding: EdgeInsets.symmetric(horizontal: AppDimens.s5, vertical: AppDimens.s3_5),
                decoration: BoxDecoration(
                  gradient: LinearGradient(
                    colors: currentAdmin.isSuperAdmin
                        ? [const Color(0xFFFFFBEB), const Color(0xFFFEF3C7)]
                        : [const Color(0xFFEFF6FF), const Color(0xFFDBEAFE)],
                  ),
                  borderRadius: BorderRadius.circular(AppDimens.radiusXl),
                  border: Border.all(
                    color: currentAdmin.isSuperAdmin ? const Color(0xFFFDE68A) : const Color(0xFFBFDBFE),
                  ),
                ),
                child: Row(
                  children: [
                    Icon(
                      currentAdmin.isSuperAdmin ? Icons.workspace_premium_rounded : Icons.shield_rounded,
                      color: currentAdmin.isSuperAdmin ? const Color(0xFFD97706) : const Color(0xFF2563EB),
                      size: 24,
                    ),
                    SizedBox(width: AppDimens.s3),
                    Expanded(
                      child: RichText(
                        text: TextSpan(
                          style: AppTextStyles.bodyMd.copyWith(color: AppColors.navyDeep),
                          children: [
                            TextSpan(
                              text: isAr ? 'أنت مسجل حالياً كـ: ' : 'You are currently signed in as: ',
                              style: const TextStyle(fontWeight: FontWeight.w500),
                            ),
                            TextSpan(
                              text: currentAdmin.localizedRoleName(isAr),
                              style: TextStyle(
                                fontWeight: FontWeight.bold,
                                color: currentAdmin.isSuperAdmin ? const Color(0xFFB45309) : const Color(0xFF1D4ED8),
                              ),
                            ),
                            TextSpan(
                              text: currentAdmin.isSuperAdmin
                                  ? (isAr
                                      ? ' — تملك صلاحيات إدارة وحذف الأدمن العادي، وحسابك محمي تماماً من الحذف.'
                                      : ' — Full access. You can delete regular admins, and your account is protected.')
                                  : (isAr
                                      ? ' — تملك صلاحيات إدارة النظام، ولا يمكنك حذف حسابات السوبر أدمن.'
                                      : ' — Standard management access. You cannot delete Super Admins.'),
                              style: TextStyle(color: AppColors.grey700, fontSize: 13),
                            ),
                          ],
                        ),
                      ),
                    ),
                  ],
                ),
              ).animate().fade().slideY(begin: 0.1),

            SizedBox(height: AppDimens.s6),

            // ── KPI Stats Cards ─────────────────────────────────────────
            adminsAsync.when(
              loading: () => const Center(child: Padding(padding: EdgeInsets.all(20), child: CircularProgressIndicator())),
              error: (e, _) => Center(child: Text('Error loading admins: $e')),
              data: (admins) {
                final total = admins.length;
                final superCount = admins.where((a) => a.isSuperAdmin).length;
                final adminCount = admins.where((a) => a.isAdmin).length;
                final activeCount = admins.where((a) => a.isActive).length;

                return Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    LayoutBuilder(
                      builder: (ctx, constraints) {
                        final isMobile = constraints.maxWidth < 650;
                        final isTablet = constraints.maxWidth < 1100;

                        return GridView(
                          shrinkWrap: true,
                          physics: const NeverScrollableScrollPhysics(),
                          gridDelegate: SliverGridDelegateWithFixedCrossAxisCount(
                            crossAxisCount: isMobile ? 1 : (isTablet ? 2 : 4),
                            crossAxisSpacing: AppDimens.s4,
                            mainAxisSpacing: AppDimens.s4,
                            mainAxisExtent: 96,
                          ),
                          children: [
                            _buildKpiCard(
                              title: isAr ? 'إجمالي المسؤولين' : 'Total Admins',
                              count: '$total',
                              icon: Icons.group_rounded,
                              color: AppColors.navy,
                            ),
                            _buildKpiCard(
                              title: isAr ? 'سوبر أدمن' : 'Super Admins',
                              count: '$superCount',
                              icon: Icons.workspace_premium_rounded,
                              color: const Color(0xFFD97706),
                              subtitle: isAr ? 'محمي من الحذف' : 'Protected',
                            ),
                            _buildKpiCard(
                              title: isAr ? 'أدمن عادي' : 'Regular Admins',
                              count: '$adminCount',
                              icon: Icons.security_rounded,
                              color: const Color(0xFF2563EB),
                            ),
                            _buildKpiCard(
                              title: isAr ? 'الحسابات النشطة' : 'Active Accounts',
                              count: '$activeCount',
                              icon: Icons.check_circle_outline_rounded,
                              color: const Color(0xFF16A34A),
                            ),
                          ],
                        );
                      },
                    ),

                    SizedBox(height: AppDimens.s6),

                    // ── Search & Filter Controls ───────────────────────
                    Container(
                      padding: EdgeInsets.all(AppDimens.s4),
                      decoration: BoxDecoration(
                        color: AppColors.white,
                        borderRadius: BorderRadius.circular(AppDimens.radius2xl),
                        boxShadow: [
                          BoxShadow(color: AppColors.navy.withAlpha(8), blurRadius: 15, offset: const Offset(0, 4)),
                        ],
                      ),
                      child: Row(
                        children: [
                          Expanded(
                            child: TextField(
                              onChanged: (v) => setState(() => _searchQuery = v),
                              decoration: InputDecoration(
                                hintText: isAr ? 'البحث بالاسم أو البريد الإلكتروني...' : 'Search by name or email...',
                                prefixIcon: const Icon(Icons.search_rounded, color: AppColors.grey500),
                                border: OutlineInputBorder(
                                  borderRadius: BorderRadius.circular(AppDimens.radiusLg),
                                  borderSide: BorderSide(color: AppColors.grey300),
                                ),
                                contentPadding: EdgeInsets.symmetric(horizontal: AppDimens.s4, vertical: AppDimens.s3),
                                isDense: true,
                              ),
                            ),
                          ),
                          SizedBox(width: AppDimens.s4),
                          DropdownButtonHideUnderline(
                            child: Container(
                              padding: EdgeInsets.symmetric(horizontal: AppDimens.s3, vertical: 2),
                              decoration: BoxDecoration(
                                border: Border.all(color: AppColors.grey300),
                                borderRadius: BorderRadius.circular(AppDimens.radiusLg),
                              ),
                              child: DropdownButton<String>(
                                value: _roleFilter,
                                icon: const Icon(Icons.filter_list_rounded, color: AppColors.navy),
                                items: [
                                  DropdownMenuItem(value: 'all', child: Text(isAr ? 'الكل' : 'All Roles')),
                                  DropdownMenuItem(value: 'super_admin', child: Text(isAr ? 'سوبر أدمن فقط' : 'Super Admin Only')),
                                  DropdownMenuItem(value: 'admin', child: Text(isAr ? 'أدمن عادي فقط' : 'Regular Admin Only')),
                                  DropdownMenuItem(value: 'active', child: Text(isAr ? 'النشط فقط' : 'Active Only')),
                                  DropdownMenuItem(value: 'inactive', child: Text(isAr ? 'المعطل فقط' : 'Inactive Only')),
                                ],
                                onChanged: (v) => setState(() => _roleFilter = v ?? 'all'),
                              ),
                            ),
                          ),
                        ],
                      ),
                    ),

                    SizedBox(height: AppDimens.s6),

                    // ── Admins Cards Grid ──────────────────────────────
                    _buildAdminsGrid(admins, currentAdmin, isAr),
                  ],
                );
              },
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildKpiCard({
    required String title,
    required String count,
    required IconData icon,
    required Color color,
    String? subtitle,
  }) {
    return Container(
      padding: EdgeInsets.all(AppDimens.s4),
      decoration: BoxDecoration(
        color: AppColors.white,
        borderRadius: BorderRadius.circular(AppDimens.radiusXl),
        boxShadow: [
          BoxShadow(color: AppColors.navy.withAlpha(6), blurRadius: 10, offset: const Offset(0, 3)),
        ],
      ),
      child: Row(
        children: [
          Container(
            padding: EdgeInsets.all(AppDimens.s3),
            decoration: BoxDecoration(
              color: color.withAlpha(20),
              borderRadius: BorderRadius.circular(AppDimens.radiusLg),
            ),
            child: Icon(icon, color: color, size: 24),
          ),
          SizedBox(width: AppDimens.s3_5),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              mainAxisAlignment: MainAxisAlignment.center,
              children: [
                Text(title, style: AppTextStyles.bodySm.copyWith(color: AppColors.grey600)),
                SizedBox(height: 2.r),
                Text(count, style: AppTextStyles.h2.copyWith(color: AppColors.navyDeep, fontSize: 22)),
                if (subtitle != null) ...[
                  SizedBox(height: 1.r),
                  Text(subtitle, style: TextStyle(color: color, fontSize: 10, fontWeight: FontWeight.bold)),
                ],
              ],
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildAdminsGrid(List<AdminUserModel> allAdmins, AdminUserModel? currentAdmin, bool isAr) {
    var filtered = allAdmins.where((a) {
      final q = _searchQuery.trim().toLowerCase();
      final matchesSearch = q.isEmpty || a.name.toLowerCase().contains(q) || a.email.toLowerCase().contains(q);

      bool matchesRole = true;
      if (_roleFilter == 'super_admin') matchesRole = a.isSuperAdmin;
      if (_roleFilter == 'admin') matchesRole = a.isAdmin;
      if (_roleFilter == 'active') matchesRole = a.isActive;
      if (_roleFilter == 'inactive') matchesRole = !a.isActive;

      return matchesSearch && matchesRole;
    }).toList();

    if (filtered.isEmpty) {
      return Container(
        padding: EdgeInsets.all(AppDimens.s10),
        alignment: Alignment.center,
        child: Column(
          children: [
            Icon(Icons.person_search_rounded, size: 48, color: AppColors.grey400),
            SizedBox(height: AppDimens.s3),
            Text(isAr ? 'لا توجد حسابات مطابقة لمعايير البحث' : 'No matching admin accounts found', style: AppTextStyles.bodyLg),
          ],
        ),
      );
    }

    return LayoutBuilder(
      builder: (ctx, constraints) {
        final crossAxisCount = constraints.maxWidth > 1100 ? 3 : (constraints.maxWidth > 700 ? 2 : 1);
        final cardHeight = constraints.maxWidth < 650 ? 320.0 : 305.0;

        return GridView.builder(
          shrinkWrap: true,
          physics: const NeverScrollableScrollPhysics(),
          itemCount: filtered.length,
          gridDelegate: SliverGridDelegateWithFixedCrossAxisCount(
            crossAxisCount: crossAxisCount,
            crossAxisSpacing: AppDimens.s4,
            mainAxisSpacing: AppDimens.s4,
            mainAxisExtent: cardHeight,
          ),
          itemBuilder: (ctx, idx) {
            final admin = filtered[idx];
            final currentIsSuper = currentAdmin?.isSuperAdmin == true;
            final isSelf = currentAdmin != null && admin.id == currentAdmin.id;
            // Permissions enforcement:
            final canDelete = !isSelf && (currentIsSuper || !admin.isSuperAdmin);
            final canToggleStatus = !isSelf && (currentIsSuper || !admin.isSuperAdmin);
            final canResetPassword = isSelf || currentIsSuper || !admin.isSuperAdmin;

            return _buildAdminCard(
              admin: admin,
              currentAdmin: currentAdmin,
              currentIsSuper: currentIsSuper,
              isSelf: isSelf,
              canDelete: canDelete,
              canToggleStatus: canToggleStatus,
              canResetPassword: canResetPassword,
              isAr: isAr,
            );
          },
        );
      },
    );
  }

  Widget _buildAdminCard({
    required AdminUserModel admin,
    required AdminUserModel? currentAdmin,
    required bool currentIsSuper,
    required bool isSelf,
    required bool canDelete,
    required bool canToggleStatus,
    required bool canResetPassword,
    required bool isAr,
  }) {
    final roleColor = admin.isSuperAdmin ? const Color(0xFFD97706) : const Color(0xFF2563EB);
    final roleBg = admin.isSuperAdmin ? const Color(0xFFFEF3C7) : const Color(0xFFEFF6FF);

    return Container(
      decoration: BoxDecoration(
        color: AppColors.white,
        borderRadius: BorderRadius.circular(AppDimens.radius2xl),
        border: Border.all(
          color: isSelf ? AppColors.coral.withAlpha(120) : AppColors.grey200,
          width: isSelf ? 1.5 : 1,
        ),
        boxShadow: [
          BoxShadow(
            color: AppColors.navy.withAlpha(isSelf ? 12 : 5),
            blurRadius: 15,
            offset: const Offset(0, 4),
          ),
        ],
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          // ── Card Header ──────────────────────────────────────────────
          Padding(
            padding: EdgeInsets.symmetric(horizontal: AppDimens.s4, vertical: AppDimens.s3),
            child: Row(
              children: [
                // Avatar Badge
                Container(
                  width: 42,
                  height: 42,
                  decoration: BoxDecoration(
                    color: roleBg,
                    borderRadius: BorderRadius.circular(AppDimens.radiusLg),
                    border: Border.all(color: roleColor.withAlpha(50)),
                  ),
                  child: Center(
                    child: Icon(
                      admin.isSuperAdmin ? Icons.workspace_premium_rounded : Icons.shield_rounded,
                      color: roleColor,
                      size: 22,
                    ),
                  ),
                ),
                SizedBox(width: AppDimens.s3),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      Row(
                        children: [
                          Flexible(
                            child: Text(
                              admin.name,
                              style: AppTextStyles.labelLg.copyWith(color: AppColors.navyDeep, fontWeight: FontWeight.bold),
                              overflow: TextOverflow.ellipsis,
                            ),
                          ),
                          if (isSelf) ...[
                            SizedBox(width: AppDimens.s1_5),
                            Container(
                              padding: const EdgeInsets.symmetric(horizontal: 5, vertical: 1.5),
                              decoration: BoxDecoration(
                                color: AppColors.coral.withAlpha(25),
                                borderRadius: BorderRadius.circular(4),
                              ),
                              child: Text(
                                isAr ? 'أنت' : 'You',
                                style: const TextStyle(color: AppColors.coral, fontSize: 10, fontWeight: FontWeight.bold),
                              ),
                            ),
                          ],
                        ],
                      ),
                      SizedBox(height: 2.r),
                      Text(
                        admin.email,
                        style: AppTextStyles.bodySm.copyWith(color: AppColors.grey600, fontSize: 12),
                        overflow: TextOverflow.ellipsis,
                      ),
                    ],
                  ),
                ),
              ],
            ),
          ),

          // Divider
          const Divider(height: 1, color: AppColors.grey200),

          // ── Card Middle Body (Expanded with balanced spacing to guarantee zero overflow) ──
          Expanded(
            child: Padding(
              padding: EdgeInsets.symmetric(horizontal: AppDimens.s4, vertical: AppDimens.s2_5),
              child: Column(
                mainAxisAlignment: MainAxisAlignment.spaceEvenly,
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  // Role & Status Badges Row
                  Row(
                    mainAxisAlignment: MainAxisAlignment.spaceBetween,
                    children: [
                      // Role Pill
                      Container(
                        padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 3),
                        decoration: BoxDecoration(
                          color: roleBg,
                          borderRadius: BorderRadius.circular(6),
                          border: Border.all(color: roleColor.withAlpha(80)),
                        ),
                        child: Row(
                          mainAxisSize: MainAxisSize.min,
                          children: [
                            Icon(
                              admin.isSuperAdmin ? Icons.workspace_premium_rounded : Icons.security_rounded,
                              size: 13,
                              color: roleColor,
                            ),
                            const SizedBox(width: 4),
                            Text(
                              admin.localizedRoleName(isAr),
                              style: TextStyle(color: roleColor, fontWeight: FontWeight.bold, fontSize: 11),
                            ),
                          ],
                        ),
                      ),

                      // Status Pill
                      Container(
                        padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 3),
                        decoration: BoxDecoration(
                          color: admin.isActive ? const Color(0xFFDCFCE7) : const Color(0xFFFEE2E2),
                          borderRadius: BorderRadius.circular(6),
                        ),
                        child: Text(
                          admin.isActive ? (isAr ? 'نشط' : 'Active') : (isAr ? 'معطل' : 'Suspended'),
                          style: TextStyle(
                            color: admin.isActive ? const Color(0xFF15803D) : const Color(0xFFB91C1C),
                            fontWeight: FontWeight.bold,
                            fontSize: 11,
                          ),
                        ),
                      ),
                    ],
                  ),

                  // Timestamps info
                  Column(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      Row(
                        mainAxisAlignment: MainAxisAlignment.spaceBetween,
                        children: [
                          Text(
                            isAr ? 'تاريخ الإنشاء:' : 'Created:',
                            style: AppTextStyles.bodySm.copyWith(color: AppColors.grey500, fontSize: 11),
                          ),
                          Text(
                            DateFormat('dd/MM/yyyy').format(admin.createdAt),
                            style: AppTextStyles.bodySm.copyWith(color: AppColors.grey700, fontSize: 11, fontWeight: FontWeight.w600),
                          ),
                        ],
                      ),
                      SizedBox(height: 3.r),
                      Row(
                        mainAxisAlignment: MainAxisAlignment.spaceBetween,
                        children: [
                          Text(
                            isAr ? 'آخر تسجيل دخول:' : 'Last Login:',
                            style: AppTextStyles.bodySm.copyWith(color: AppColors.grey500, fontSize: 11),
                          ),
                          Text(
                            admin.lastLoginAt != null ? DateFormat('dd/MM/yyyy HH:mm').format(admin.lastLoginAt!) : (isAr ? 'لم يدخل بعد' : 'Never'),
                            style: AppTextStyles.bodySm.copyWith(color: AppColors.grey700, fontSize: 11),
                          ),
                        ],
                      ),
                    ],
                  ),

                  // Protection notice for Super Admin viewed by Regular Admin
                  if (admin.isSuperAdmin && !currentIsSuper)
                    Container(
                      padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
                      decoration: BoxDecoration(
                        color: const Color(0xFFFFFBEB),
                        borderRadius: BorderRadius.circular(6),
                        border: Border.all(color: const Color(0xFFFDE68A)),
                      ),
                      child: Row(
                        children: [
                          const Icon(Icons.shield_rounded, color: Color(0xFFD97706), size: 13),
                          const SizedBox(width: 5),
                          Expanded(
                            child: Text(
                              isAr
                                  ? 'حساب سوبر أدمن محمي تماماً من التعطيل أو الحذف'
                                  : 'Super Admin is protected from modification',
                              style: const TextStyle(color: Color(0xFF92400E), fontSize: 10, fontWeight: FontWeight.bold),
                              maxLines: 1,
                              overflow: TextOverflow.ellipsis,
                            ),
                          ),
                        ],
                      ),
                    ),
                ],
              ),
            ),
          ),

          // ── Card Footer Actions ──────────────────────────────────────────
          Container(
            padding: EdgeInsets.symmetric(horizontal: AppDimens.s3, vertical: AppDimens.s1_5),
            decoration: BoxDecoration(
              color: AppColors.offWhite,
              borderRadius: BorderRadius.vertical(bottom: Radius.circular(AppDimens.radius2xl)),
              border: Border(top: BorderSide(color: AppColors.grey200)),
            ),
            child: Row(
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              children: [
                // Reset Password Button
                if (canResetPassword)
                  IconButton(
                    visualDensity: VisualDensity.compact,
                    tooltip: isAr ? 'إرسال رابط تعيين كلمة المرور' : 'Reset Password',
                    icon: const Icon(Icons.lock_reset_rounded, size: 20, color: AppColors.navy),
                    onPressed: () => _confirmResetPassword(context, admin, currentAdmin),
                  )
                else
                  Tooltip(
                    message: isAr
                        ? 'محمي: لا يملك الأدمن العادي صلاحية طلب تعيين كلمة مرور سوبر أدمن'
                        : 'Protected: Regular Admin cannot reset Super Admin password',
                    child: const Padding(
                      padding: EdgeInsets.all(8.0),
                      child: Icon(Icons.lock_outline_rounded, size: 18, color: AppColors.grey400),
                    ),
                  ),

                // Active / Inactive Toggle Switch
                Tooltip(
                  message: isSelf
                      ? (isAr ? 'لا يمكنك تعطيل حسابك الحالي' : 'Cannot deactivate own account')
                      : (!canToggleStatus
                          ? (isAr
                              ? 'محمي: لا يمكن للأدمن العادي تعطيل حساب سوبر أدمن نهائياً'
                              : 'Protected: Regular Admin cannot deactivate Super Admin')
                          : (isAr ? 'تفعيل أو تعطيل الحساب' : 'Toggle account status')),
                  child: Row(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      Text(
                        isAr ? 'التفعيل:' : 'Active:',
                        style: AppTextStyles.bodySm.copyWith(
                          fontSize: 11,
                          color: canToggleStatus ? AppColors.grey600 : AppColors.grey400,
                        ),
                      ),
                      SizedBox(width: 2.r),
                      Transform.scale(
                        scale: 0.82,
                        child: Switch(
                          materialTapTargetSize: MaterialTapTargetSize.shrinkWrap,
                          value: admin.isActive,
                          activeThumbColor: const Color(0xFF16A34A),
                          onChanged: canToggleStatus
                              ? (val) async {
                                  try {
                                    await ref.read(adminsRepositoryProvider).toggleAdminStatus(
                                          targetUid: admin.id,
                                          isActive: val,
                                          currentIsSuperAdmin: currentIsSuper,
                                        );
                                  } catch (e) {
                                    if (mounted) {
                                      ScaffoldMessenger.of(context).showSnackBar(
                                        SnackBar(
                                          content: Text('$e'.replaceAll('Exception:', '').trim()),
                                          backgroundColor: AppColors.error,
                                          behavior: SnackBarBehavior.floating,
                                        ),
                                      );
                                    }
                                  }
                                }
                              : null,
                        ),
                      ),
                      if (!canToggleStatus && !isSelf) ...[
                        const SizedBox(width: 2),
                        const Icon(Icons.lock_outline_rounded, size: 14, color: AppColors.grey400),
                      ],
                    ],
                  ),
                ),

                // Delete Button
                if (canDelete)
                  IconButton(
                    visualDensity: VisualDensity.compact,
                    tooltip: isAr ? 'حذف حساب الأدمن' : 'Delete Admin',
                    icon: const Icon(Icons.delete_outline_rounded, size: 20, color: AppColors.error),
                    onPressed: () => _confirmDeleteAdmin(
                      context,
                      targetAdmin: admin,
                      currentAdmin: currentAdmin!,
                    ),
                  )
                else
                  Tooltip(
                    message: isSelf
                        ? (isAr ? 'لا يمكنك حذف حسابك الحالي' : 'Cannot delete self')
                        : (isAr ? 'محمي: لا يمكن للأدمن العادي حذف سوبر أدمن' : 'Protected: Regular Admin cannot delete Super Admin'),
                    child: Padding(
                      padding: const EdgeInsets.all(8.0),
                      child: Icon(
                        isSelf ? Icons.block_rounded : Icons.shield_rounded,
                        size: 18,
                        color: AppColors.grey400,
                      ),
                    ),
                  ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}
