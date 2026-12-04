import 'dart:ui';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:flutter_animate/flutter_animate.dart';
import 'package:go_directly_dash/core/theme/theme.dart';
import 'package:go_directly_dash/core/localization/app_localizations.dart';
import 'package:go_directly_dash/core/providers/auth_provider.dart';
import 'package:go_directly_dash/features/admins/data/models/admin_user_model.dart';
import 'package:go_directly_dash/features/admins/data/repositories/admins_repository.dart';

class AdminShellScreen extends ConsumerWidget {
  final Widget child;

  const AdminShellScreen({super.key, required this.child});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    // Real-time security watchdog: Kick out immediately if account is deleted or suspended
    ref.listen<AsyncValue<AdminUserModel?>>(currentAdminModelProvider, (prev, next) {
      next.whenData((admin) {
        if (admin == null || admin.isDeleted || !admin.isActive) {
          ref.read(authControllerProvider.notifier).logout();
        }
      });
    });

    return LayoutBuilder(
      builder: (context, constraints) {
        final isDesktop = constraints.maxWidth > 800;

        if (isDesktop) {
          return Scaffold(
            backgroundColor: AppColors.offWhite,
            body: Stack(
              children: [
                Positioned(
                  top: -150,
                  left: -150,
                  child: _buildOrb(AppColors.coral.withAlpha(50), 400),
                ),
                Positioned(
                  bottom: -150,
                  right: -150,
                  child: _buildOrb(AppColors.lavender.withAlpha(50), 500),
                ),
                Positioned.fill(
                  child: Row(
                    crossAxisAlignment: CrossAxisAlignment.stretch,
                    children: [
                      _buildSidebar(context, ref, isDesktop: true),
                      Expanded(
                        child: ClipRRect(
                          borderRadius: BorderRadius.only(
                            topLeft: Radius.circular(context.isArabic ? 0 : AppDimens.radius2xl),
                            topRight: Radius.circular(context.isArabic ? AppDimens.radius2xl : 0),
                            bottomLeft: Radius.circular(context.isArabic ? 0 : AppDimens.radius2xl),
                            bottomRight: Radius.circular(context.isArabic ? AppDimens.radius2xl : 0),
                          ),
                          child: child,
                        ),
                      ),
                    ],
                  ),
                ),
              ],
            ),
          );
        } else {
          return Scaffold(
            backgroundColor: AppColors.offWhite,
            appBar: AppBar(
              backgroundColor: AppColors.navy.withAlpha(200),
              flexibleSpace: ClipRect(
                child: BackdropFilter(
                  filter: ImageFilter.blur(sigmaX: 10, sigmaY: 10),
                  child: Container(color: Colors.transparent),
                ),
              ),
              iconTheme: const IconThemeData(color: AppColors.white),
              title: Text(context.isArabic ? 'جو دايركتلي' : 'Go Directly', style: const TextStyle(color: AppColors.white)),
            ),
            drawer: Drawer(
              backgroundColor: Colors.transparent,
              child: _buildSidebar(context, ref, isDesktop: false),
            ),
            body: Stack(
              children: [
                Positioned(
                  top: 0,
                  right: -100,
                  child: _buildOrb(AppColors.coral.withAlpha(40), 300),
                ),
                Positioned.fill(child: child),
              ],
            ),
          );
        }
      },
    );
  }

  Widget _buildOrb(Color color, double size) {
    return Container(
      width: size,
      height: size,
      decoration: BoxDecoration(
        shape: BoxShape.circle,
        color: color,
      ),
    ).animate(onPlay: (controller) => controller.repeat(reverse: true))
     .scale(duration: 8.seconds, begin: const Offset(0.9, 0.9), end: const Offset(1.1, 1.1));
  }

  Widget _buildSidebar(BuildContext context, WidgetRef ref, {required bool isDesktop}) {
    final currentRoute = GoRouterState.of(context).uri.toString();

    final sidebarContent = Container(
      width: AppDimens.sidebarWidth,
      decoration: BoxDecoration(
        color: AppColors.navy.withAlpha(220),
        border: Border(
          right: BorderSide(
            color: context.isArabic ? Colors.transparent : AppColors.white.withAlpha(30),
            width: 1.r,
          ),
          left: BorderSide(
            color: context.isArabic ? AppColors.white.withAlpha(30) : Colors.transparent,
            width: 1.r,
          ),
        ),
      ),
      child: Column(
        children: [
          SizedBox(height: AppDimens.s10),
          Row(
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              Container(
                padding: EdgeInsets.all(AppDimens.s3),
                decoration: BoxDecoration(
                  color: AppColors.coral.withAlpha(40),
                  borderRadius: BorderRadius.circular(AppDimens.radiusLg),
                  border: Border.all(color: AppColors.coral.withAlpha(100)),
                ),
                child: Icon(Icons.rocket_launch, color: AppColors.coral, size: AppDimens.iconLg),
              ),
              SizedBox(width: AppDimens.s3),
              Text(
                context.isArabic ? 'جو دايركتلي' : 'Go Directly',
                style: AppTextStyles.h2.copyWith(color: AppColors.white),
              ),
            ],
          ).animate().fade().slideY(begin: -0.2, end: 0),
          
          SizedBox(height: AppDimens.s8),
          
          Expanded(
            child: ListView(
              padding: EdgeInsets.symmetric(horizontal: AppDimens.s4),
              children: [
                _NavItem(
                  icon: Icons.dashboard_rounded,
                  title: context.isArabic ? 'لوحة القيادة' : 'Dashboard',
                  isActive: currentRoute.startsWith('/dashboard') || currentRoute == '/admin',
                  onTap: () {
                    context.go('/');
                    if (!isDesktop) Navigator.pop(context);
                  },
                ),
                _NavItem(
                  icon: Icons.school_rounded,
                  title: context.isArabic ? 'المعاهد' : 'Institutes',
                  isActive: currentRoute.startsWith('/institutes'),
                  onTap: () {
                    context.go('/institutes');
                    if (!isDesktop) Navigator.pop(context);
                  },
                ),
                _NavItem(
                  icon: Icons.public_rounded,
                  title: context.isArabic ? 'الدول' : 'Countries',
                  isActive: currentRoute.startsWith('/countries'),
                  onTap: () {
                    context.go('/countries');
                    if (!isDesktop) Navigator.pop(context);
                  },
                ),
                _NavItem(
                  icon: Icons.home_repair_service_rounded,
                  title: context.isArabic ? 'الخدمات' : 'Services',
                  isActive: currentRoute.startsWith('/services'),
                  onTap: () {
                    context.go('/services');
                    if (!isDesktop) Navigator.pop(context);
                  },
                ),
                /*
                _NavItem(
                  icon: Icons.apartment_rounded,
                  title: context.isArabic ? 'السكن' : 'Housing',
                  isActive: currentRoute.startsWith('/housing'),
                  onTap: () {
                    context.go('/housing');
                    if (!isDesktop) Navigator.pop(context);
                  },
                ),
                */
                _NavItem(
                  icon: Icons.people_alt_rounded,
                  title: context.isArabic ? 'الطلاب والطلبات' : 'Students & Requests',
                  isActive: currentRoute.startsWith('/users'),
                  onTap: () {
                    context.go('/users');
                    if (!isDesktop) Navigator.pop(context);
                  },
                ),
                _NavItem(
                  icon: Icons.admin_panel_settings_rounded,
                  title: context.isArabic ? 'حسابات الأدمن' : 'Admin Accounts',
                  isActive: currentRoute.startsWith('/admins'),
                  onTap: () {
                    context.go('/admins');
                    if (!isDesktop) Navigator.pop(context);
                  },
                ),
              ],
            ),
          ),
          
          Padding(
            padding: EdgeInsets.symmetric(horizontal: AppDimens.s4, vertical: AppDimens.s6),
            child: Column(
              children: [
                const Divider(color: Colors.white12),
                SizedBox(height: AppDimens.s2),
                _NavItem(
                  icon: Icons.integration_instructions_rounded,
                  title: context.isArabic ? 'كيف يعمل التطبيق' : 'How it works',
                  isActive: currentRoute.startsWith('/how-it-works'),
                  onTap: () {
                    context.go('/how-it-works');
                    if (!isDesktop) Navigator.pop(context);
                  },
                ),
                _NavItem(
                  icon: Icons.business_rounded,
                  title: context.isArabic ? 'معلومات الشركة' : 'Company Info',
                  isActive: currentRoute.startsWith('/company-info'),
                  onTap: () {
                    context.go('/company-info');
                    if (!isDesktop) Navigator.pop(context);
                  },
                ),
                _NavItem(
                  icon: Icons.settings_rounded,
                  title: context.isArabic ? 'الإعدادات' : 'Settings',
                  isActive: currentRoute.startsWith('/settings'),
                  onTap: () {
                    context.go('/settings');
                    if (!isDesktop) Navigator.pop(context);
                  },
                ),
                _NavItem(
                  icon: Icons.logout_rounded,
                  title: context.isArabic ? 'تسجيل الخروج' : 'Logout',
                  isActive: false,
                  onTap: () {
                    ref.read(authControllerProvider.notifier).logout();
                  },
                  isDanger: true,
                ),
              ],
            ),
          ),
        ],
      ),
    );

    return ClipRRect(
      child: BackdropFilter(
        filter: ImageFilter.blur(sigmaX: 30, sigmaY: 30),
        child: sidebarContent,
      ),
    );
  }
}

class _NavItem extends StatefulWidget {
  final IconData icon;
  final String title;
  final bool isActive;
  final VoidCallback onTap;
  final bool isDanger;

  const _NavItem({
    required this.icon,
    required this.title,
    required this.isActive,
    required this.onTap,
    this.isDanger = false,
  });

  @override
  State<_NavItem> createState() => _NavItemState();
}

class _NavItemState extends State<_NavItem> {
  bool _isHovered = false;

  @override
  Widget build(BuildContext context) {
    final Color activeColor = widget.isDanger ? AppColors.error : AppColors.coral;
    final Color baseIconColor = widget.isActive ? activeColor : AppColors.white.withAlpha(180);
    final Color baseTextColor = widget.isActive ? AppColors.white : AppColors.white.withAlpha(180);

    return MouseRegion(
      onEnter: (_) => setState(() => _isHovered = true),
      onExit: (_) => setState(() => _isHovered = false),
      cursor: SystemMouseCursors.click,
      child: GestureDetector(
        onTap: widget.onTap,
        child: AnimatedContainer(
          duration: 200.ms,
          margin: EdgeInsets.only(bottom: AppDimens.s2),
          padding: EdgeInsets.symmetric(horizontal: AppDimens.s4, vertical: AppDimens.s3),
          decoration: BoxDecoration(
            borderRadius: BorderRadius.circular(AppDimens.radiusLg),
            color: widget.isActive
                ? activeColor.withAlpha(40)
                : (_isHovered ? AppColors.white.withAlpha(10) : Colors.transparent),
            border: Border.all(
              color: widget.isActive
                  ? activeColor.withAlpha(100)
                  : (_isHovered ? AppColors.white.withAlpha(20) : Colors.transparent),
            ),
            boxShadow: widget.isActive
                ? [
                    BoxShadow(
                      color: activeColor.withAlpha(30),
                      blurRadius: 10,
                      offset: const Offset(0, 4),
                    )
                  ]
                : [],
          ),
          child: Row(
            children: [
              AnimatedContainer(
                duration: 200.ms,
                padding: EdgeInsets.all(AppDimens.s1),
                decoration: BoxDecoration(
                  color: widget.isActive ? activeColor : Colors.transparent,
                  borderRadius: BorderRadius.circular(AppDimens.radiusSm),
                ),
                child: Icon(
                  widget.icon,
                  color: widget.isActive ? AppColors.white : (_isHovered ? AppColors.white : baseIconColor),
                  size: 22,
                ),
              ),
              SizedBox(width: AppDimens.s3),
              Expanded(
                child: Text(
                  widget.title,
                  style: AppTextStyles.labelLg.copyWith(
                    color: _isHovered ? AppColors.white : baseTextColor,
                    fontWeight: widget.isActive ? FontWeight.w700 : FontWeight.w500,
                  ),
                  overflow: TextOverflow.ellipsis,
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
