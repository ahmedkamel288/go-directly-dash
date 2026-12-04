import 'package:flutter/material.dart';
import 'package:flutter_animate/flutter_animate.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:intl/intl.dart';

import 'package:go_directly_dash/core/theme/theme.dart';
import 'package:go_directly_dash/core/localization/app_localizations.dart';
import 'package:go_directly_dash/features/institutes/data/models/institute_model.dart';
import 'package:go_directly_dash/features/institutes/data/repositories/institutes_repository.dart';
import 'package:go_directly_dash/features/countries/data/models/country_model.dart';
import 'package:go_directly_dash/features/countries/data/repositories/countries_repository.dart';
import 'package:go_directly_dash/features/enrollment/data/repositories/enrollment_repository.dart';
import 'package:go_directly_dash/features/enrollment/data/models/enrollment_model.dart';
import 'package:go_directly_dash/features/enrollment/presentation/widgets/enrollment_details_dialog.dart';
import 'package:go_directly_dash/features/enrollment/presentation/widgets/invoice_preview_dialog.dart';

class DashboardOverviewScreen extends ConsumerWidget {
  const DashboardOverviewScreen({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final isAr = context.isArabic;
    final institutesAsync = ref.watch(institutesStreamProvider);
    final institutes = institutesAsync.value ?? [];
    final institutesCount = institutes.length.toString();

    final countries = ref.watch(countriesStreamProvider).value ?? [];

    final enrollmentsAsync = ref.watch(enrollmentsStreamProvider);
    final enrollments = enrollmentsAsync.value ?? [];

    final totalStudentsCount = enrollments.fold<int>(0, (sum, e) => sum + e.students.length);
    final pendingCount = enrollments.where((e) => e.status == 'pending').length;
    final approvedCount = enrollments.where((e) => e.status == 'approved').length;
    final totalRevenue = enrollments
        .where((e) => e.status == 'approved' && e.totalEstimatedPrice != null)
        .fold<double>(0.0, (sum, e) => sum + (e.totalEstimatedPrice ?? 0.0));

    final nowStr = DateFormat('d MMMM yyyy').format(DateTime.now());

    return Scaffold(
      backgroundColor: Colors.transparent, // Let shell background show through
      body: SingleChildScrollView(
        padding: EdgeInsets.all(AppDimens.s8),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            // Header Section
            Wrap(
              alignment: WrapAlignment.spaceBetween,
              crossAxisAlignment: WrapCrossAlignment.center,
              spacing: AppDimens.s4,
              runSpacing: AppDimens.s4,
              children: [
                Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      isAr ? 'مرحباً بعودتك، أيها المدير 👋' : 'Welcome back, Admin 👋',
                      style: AppTextStyles.h1.copyWith(color: AppColors.navyDeep),
                    ).animate().fade().slideX(begin: -0.1),
                    SizedBox(height: AppDimens.s1),
                    Text(
                      isAr
                          ? 'إليك ملخص حي ومباشر لما يحدث عبر منصتك اليوم.'
                          : 'Here is what\'s happening live across your platform today.',
                      style: AppTextStyles.bodyLg.copyWith(color: AppColors.grey600),
                    ).animate().fade(delay: 100.ms).slideX(begin: -0.1),
                  ],
                ),
                Container(
                  padding: EdgeInsets.symmetric(horizontal: AppDimens.s4, vertical: AppDimens.s2),
                  decoration: BoxDecoration(
                    color: AppColors.white,
                    borderRadius: BorderRadius.circular(AppDimens.radiusLg),
                    boxShadow: [
                      BoxShadow(
                        color: AppColors.navy.withAlpha(10),
                        blurRadius: 10,
                        offset: const Offset(0, 4),
                      )
                    ],
                  ),
                  child: Row(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      const Icon(Icons.calendar_month_rounded, color: AppColors.coral),
                      SizedBox(width: AppDimens.s2),
                      Text(
                        nowStr,
                        style: AppTextStyles.labelMd.copyWith(color: AppColors.navy),
                      ),
                    ],
                  ),
                ).animate().fade(delay: 200.ms).slideY(begin: -0.2),
              ],
            ),
            SizedBox(height: AppDimens.s8),

            // Live KPI Cards
            Builder(
              builder: (context) {
                final width = MediaQuery.of(context).size.width;
                final crossAxisCount = width > 1200
                    ? 4
                    : width > 800
                        ? 2
                        : 1;
                return GridView.count(
                  shrinkWrap: true,
                  physics: const NeverScrollableScrollPhysics(),
                  crossAxisCount: crossAxisCount,
                  crossAxisSpacing: AppDimens.s6,
                  mainAxisSpacing: AppDimens.s6,
                  childAspectRatio: width < 600 ? 2.5 : 2.2,
                  children: [
                    _buildPremiumKpiCard(
                      title: isAr ? 'إجمالي الطلاب المسجلين' : 'Total Students',
                      value: totalStudentsCount.toString(),
                      trend: 'Live',
                      isPositive: true,
                      icon: Icons.school_rounded,
                      primaryColor: AppColors.coral,
                      secondaryColor: const Color(0xFFFF8F77),
                      delay: 0,
                    ),
                    _buildPremiumKpiCard(
                      title: isAr ? 'إجمالي المعاهد' : 'Total Institutes',
                      value: institutesCount,
                      trend: 'Active',
                      isPositive: true,
                      icon: Icons.account_balance_rounded,
                      primaryColor: AppColors.navy,
                      secondaryColor: AppColors.lavender,
                      delay: 100,
                    ),
                    _buildPremiumKpiCard(
                      title: isAr ? 'الطلبات المعلقة' : 'Pending Requests',
                      value: pendingCount.toString(),
                      trend: pendingCount > 0 ? '$pendingCount new' : 'All clear',
                      isPositive: pendingCount == 0,
                      icon: Icons.pending_actions_rounded,
                      primaryColor: const Color(0xFFEAB308), // Amber
                      secondaryColor: const Color(0xFFFDE047),
                      delay: 200,
                    ),
                    _buildPremiumKpiCard(
                      title: isAr ? 'الطلبات المقبولة' : 'Approved Requests',
                      value: approvedCount > 0 ? approvedCount.toString() : (totalRevenue > 0 ? '\$${totalRevenue.toStringAsFixed(0)}' : '0'),
                      trend: '${enrollments.length} total',
                      isPositive: true,
                      icon: Icons.verified_rounded,
                      primaryColor: const Color(0xFF22C55E), // Green
                      secondaryColor: const Color(0xFF86EFAC),
                      delay: 300,
                    ),
                  ],
                );
              },
            ),

            SizedBox(height: AppDimens.s10),

            // Recent Requests Header
            Row(
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              children: [
                Text(
                  isAr ? 'أحدث طلبات التسجيل' : 'Recent Enrollment Requests',
                  style: AppTextStyles.h2.copyWith(color: AppColors.navyDeep),
                ),
                TextButton.icon(
                  onPressed: () => context.go('/users'),
                  icon: const Icon(Icons.arrow_forward_rounded, size: 16),
                  label: Text(isAr ? 'عرض كل الطلبات' : 'View All Requests'),
                ),
              ],
            ).animate().fade(delay: 400.ms).slideX(),
            SizedBox(height: AppDimens.s4),

            // Real-time Requests List
            if (enrollmentsAsync.isLoading) ...[
              const Center(
                child: Padding(
                  padding: EdgeInsets.all(40),
                  child: CircularProgressIndicator(),
                ),
              ),
            ] else if (enrollments.isEmpty) ...[
              Container(
                width: double.infinity,
                padding: EdgeInsets.all(AppDimens.s8),
                decoration: BoxDecoration(
                  color: AppColors.white,
                  borderRadius: BorderRadius.circular(AppDimens.radius2xl),
                  border: Border.all(color: AppColors.grey200),
                ),
                child: Column(
                  children: [
                    Icon(Icons.inbox_rounded, size: 54.r, color: AppColors.grey400),
                    SizedBox(height: AppDimens.s3),
                    Text(
                      isAr ? 'لا توجد طلبات تسجيل حتى الآن' : 'No enrollment requests submitted yet',
                      style: AppTextStyles.labelLg.copyWith(color: AppColors.grey600),
                    ),
                    SizedBox(height: AppDimens.s1),
                    Text(
                      isAr
                          ? 'عندما يسجل أي طالب في تطبيق الهاتف، ستظهر طلباته هنا فورياً.'
                          : 'When a student enrolls via the mobile app, their request will appear here instantly.',
                      style: AppTextStyles.bodySm.copyWith(color: AppColors.grey500),
                      textAlign: TextAlign.center,
                    ),
                  ],
                ),
              ).animate().fade(),
            ] else ...[
              Column(
                children: [
                  for (int index = 0; index < enrollments.take(5).length; index++) ...[
                    if (index > 0) SizedBox(height: AppDimens.s3),
                    _buildRequestRowItem(enrollments[index], institutes, countries, context, isAr)
                        .animate()
                        .fade(delay: Duration(milliseconds: 300 + (index * 80)))
                        .slideY(begin: 0.08),
                  ],
                ],
              ),
            ],
          ],
        ),
      ),
    );
  }

  Widget _buildPremiumKpiCard({
    required String title,
    required String value,
    required String trend,
    required bool isPositive,
    required IconData icon,
    required Color primaryColor,
    required Color secondaryColor,
    required int delay,
  }) {
    return Container(
      decoration: BoxDecoration(
        color: AppColors.white,
        borderRadius: BorderRadius.circular(AppDimens.radius2xl),
        boxShadow: [
          BoxShadow(
            color: primaryColor.withAlpha(15),
            blurRadius: 20,
            offset: const Offset(0, 10),
          )
        ],
      ),
      child: Stack(
        children: [
          // Background Gradient Mesh Effect
          Positioned(
            right: -30,
            top: -30,
            child: Container(
              width: 120.r,
              height: 120.r,
              decoration: BoxDecoration(
                shape: BoxShape.circle,
                gradient: RadialGradient(
                  colors: [secondaryColor.withAlpha(80), Colors.transparent],
                  stops: const [0.2, 1.0],
                ),
              ),
            ),
          ),
          Padding(
            padding: EdgeInsets.all(AppDimens.s5),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              mainAxisAlignment: MainAxisAlignment.center,
              children: [
                Row(
                  mainAxisAlignment: MainAxisAlignment.spaceBetween,
                  children: [
                    Container(
                      padding: EdgeInsets.all(AppDimens.s2),
                      decoration: BoxDecoration(
                        color: primaryColor.withAlpha(20),
                        borderRadius: BorderRadius.circular(AppDimens.radiusMd),
                      ),
                      child: Icon(icon, color: primaryColor, size: AppDimens.iconMd),
                    ),
                    Container(
                      padding: EdgeInsets.symmetric(horizontal: AppDimens.s2, vertical: AppDimens.s1),
                      decoration: BoxDecoration(
                        color: (isPositive ? const Color(0xFF22C55E) : const Color(0xFFEF4444)).withAlpha(20),
                        borderRadius: BorderRadius.circular(AppDimens.radiusFull),
                      ),
                      child: Row(
                        children: [
                          Icon(
                            isPositive ? Icons.check_rounded : Icons.info_outline_rounded,
                            size: AppDimens.icon2xs,
                            color: isPositive ? const Color(0xFF22C55E) : const Color(0xFFEF4444),
                          ),
                          SizedBox(width: AppDimens.s1),
                          Text(
                            trend,
                            style: AppTextStyles.labelSm.copyWith(
                              color: isPositive ? const Color(0xFF22C55E) : const Color(0xFFEF4444),
                              fontWeight: FontWeight.bold,
                            ),
                          ),
                        ],
                      ),
                    ),
                  ],
                ),
                const Spacer(),
                Text(
                  value,
                  style: AppTextStyles.display3xl.copyWith(color: AppColors.navyDeep, fontWeight: FontWeight.w800),
                ),
                Text(
                  title,
                  style: AppTextStyles.bodyMd.copyWith(color: AppColors.grey600),
                ),
              ],
            ),
          ),
        ],
      ),
    ).animate().fade(delay: Duration(milliseconds: delay)).slideY(begin: 0.1);
  }

  Widget _buildRequestRowItem(
    EnrollmentModel item,
    List<InstituteModel> institutes,
    List<CountryModel> countries,
    BuildContext context,
    bool isAr,
  ) {
    final primaryName = item.students.isNotEmpty ? item.students.first.name : 'Unknown';
    final extraCount = item.students.length > 1 ? item.students.length - 1 : 0;
    final dateStr = DateFormat('yyyy/MM/dd').format(item.createdAt);

    final inst = institutes.where((i) => i.id == item.instituteId).firstOrNull;
    final country = countries.where((c) => c.id == (inst?.countryId ?? item.countryId)).firstOrNull;

    final instName = inst != null ? (isAr ? inst.nameAr : inst.nameEn) : (isAr ? item.instituteNameAr : item.instituteNameEn);
    final instLogo = inst?.logoUrl.isNotEmpty == true ? inst!.logoUrl : (inst?.imageUrls.isNotEmpty == true ? inst!.imageUrls.first : item.instituteLogo);

    String locationText = '';
    if (country != null) {
      final cName = isAr ? country.nameAr : country.nameEn;
      final cityName = inst != null ? (isAr ? inst.cityAr : inst.cityEn) : '';
      locationText = '${country.flag} $cName${cityName.isNotEmpty ? " • $cityName" : ""}';
    } else if (item.countryName.isNotEmpty && !item.countryName.contains(RegExp(r'^[a-zA-Z0-9]{15,}$'))) {
      locationText = item.countryName;
    } else {
      locationText = isAr ? 'الوجهة المعتمدة' : 'Accredited Destination';
    }

    final isMobile = MediaQuery.of(context).size.width < 750;

    return Container(
      padding: EdgeInsets.all(AppDimens.s4),
      decoration: BoxDecoration(
        color: AppColors.white,
        borderRadius: BorderRadius.circular(AppDimens.radiusXl),
        border: Border.all(color: AppColors.grey200, width: 1.r),
        boxShadow: [
          BoxShadow(
            color: AppColors.navy.withAlpha(5),
            blurRadius: 10,
            offset: const Offset(0, 4),
          )
        ],
      ),
      child: isMobile
          ? Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Row(
                  children: [
                    _buildAvatarOrLogo(instLogo),
                    SizedBox(width: AppDimens.s3),
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Row(
                            children: [
                              Text(
                                primaryName,
                                style: AppTextStyles.labelLg.copyWith(color: AppColors.navyDeep, fontWeight: FontWeight.w700),
                              ),
                              if (extraCount > 0) ...[
                                SizedBox(width: AppDimens.s1),
                                Container(
                                  padding: const EdgeInsets.symmetric(horizontal: 5, vertical: 1),
                                  decoration: BoxDecoration(
                                    color: AppColors.coral.withAlpha(20),
                                    borderRadius: BorderRadius.circular(8),
                                  ),
                                  child: Text('+$extraCount', style: AppTextStyles.caption.copyWith(color: AppColors.coral, fontWeight: FontWeight.bold)),
                                ),
                              ],
                            ],
                          ),
                          SizedBox(height: AppDimens.s0_5),
                          Text(
                            instName,
                            style: AppTextStyles.bodySm.copyWith(color: AppColors.grey600, fontWeight: FontWeight.w600),
                            overflow: TextOverflow.ellipsis,
                          ),
                        ],
                      ),
                    ),
                  ],
                ),
                SizedBox(height: AppDimens.s3),
                Row(
                  mainAxisAlignment: MainAxisAlignment.spaceBetween,
                  children: [
                    Text(
                      '#${item.referenceNumber}',
                      style: AppTextStyles.caption.copyWith(fontWeight: FontWeight.bold, color: AppColors.navy),
                    ),
                    _buildStatusBadge(item.status, isAr),
                    Row(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        IconButton(
                          onPressed: () {
                            showInvoicePreviewDialog(
                              context,
                              enrollment: item,
                              institute: inst,
                              country: country,
                            );
                          },
                          icon: const Icon(Icons.receipt_long_rounded, color: AppColors.coral, size: 20),
                          tooltip: isAr ? 'الفاتورة' : 'Invoice',
                        ),
                        ElevatedButton.icon(
                          onPressed: () => showEnrollmentDetailsDialog(context, item),
                          style: ElevatedButton.styleFrom(
                            backgroundColor: AppColors.navy,
                            foregroundColor: Colors.white,
                            padding: EdgeInsets.symmetric(horizontal: AppDimens.s3, vertical: AppDimens.s1),
                            minimumSize: Size(0, 32.r),
                            elevation: 0,
                          ),
                          icon: const Icon(Icons.remove_red_eye_rounded, size: 14),
                          label: Text(isAr ? 'عرض' : 'View'),
                        ),
                      ],
                    ),
                  ],
                ),
              ],
            )
          : Row(
              children: [
                _buildAvatarOrLogo(instLogo),
                SizedBox(width: AppDimens.s4),
                // Student & Institute Info
                Expanded(
                  flex: 2,
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Row(
                        children: [
                          Text(
                            primaryName,
                            style: AppTextStyles.labelLg.copyWith(color: AppColors.navyDeep, fontWeight: FontWeight.w700),
                          ),
                          if (extraCount > 0) ...[
                            SizedBox(width: AppDimens.s1),
                            Container(
                              padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 2),
                              decoration: BoxDecoration(
                                color: AppColors.coral.withAlpha(20),
                                borderRadius: BorderRadius.circular(8),
                              ),
                              child: Text(
                                '+$extraCount',
                                style: AppTextStyles.caption.copyWith(color: AppColors.coral, fontWeight: FontWeight.bold),
                              ),
                            ),
                          ],
                        ],
                      ),
                      SizedBox(height: AppDimens.s0_5),
                      Row(
                        children: [
                          Icon(Icons.school_rounded, size: AppDimens.icon2xs, color: AppColors.coral),
                          SizedBox(width: AppDimens.s1),
                          Expanded(
                            child: Text(
                              '$instName • $locationText',
                              style: AppTextStyles.bodySm.copyWith(color: AppColors.grey600),
                              overflow: TextOverflow.ellipsis,
                            ),
                          ),
                        ],
                      ),
                    ],
                  ),
                ),
                // Reference ID
                Expanded(
                  flex: 1,
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(isAr ? 'الرقم المرجعي' : 'Reference ID', style: AppTextStyles.labelSm.copyWith(color: AppColors.grey400)),
                      Text('#${item.referenceNumber}', style: AppTextStyles.bodyMd.copyWith(color: AppColors.navyDeep, fontWeight: FontWeight.w600)),
                    ],
                  ),
                ),
                // Date
                Expanded(
                  flex: 1,
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(isAr ? 'التاريخ' : 'Date', style: AppTextStyles.labelSm.copyWith(color: AppColors.grey400)),
                      Text(dateStr, style: AppTextStyles.bodyMd.copyWith(color: AppColors.grey600)),
                    ],
                  ),
                ),
                // Status Badge
                _buildStatusBadge(item.status, isAr),
                SizedBox(width: AppDimens.s3),
                // Invoice Action Button
                IconButton(
                  onPressed: () {
                    showInvoicePreviewDialog(
                      context,
                      enrollment: item,
                      institute: inst,
                      country: country,
                    );
                  },
                  icon: const Icon(Icons.receipt_long_rounded, color: AppColors.coral),
                  tooltip: isAr ? 'استعراض الفاتورة' : 'View Invoice',
                ),
                // Details Action Button
                IconButton(
                  onPressed: () => showEnrollmentDetailsDialog(context, item),
                  icon: const Icon(Icons.remove_red_eye_rounded, color: AppColors.navy),
                  tooltip: isAr ? 'عرض التفاصيل' : 'View Details',
                ),
              ],
            ),
    );
  }

  Widget _buildAvatarOrLogo(String? logoUrl) {
    return Container(
      width: AppDimens.avatarSm,
      height: AppDimens.avatarSm,
      decoration: BoxDecoration(
        color: AppColors.offWhite,
        shape: BoxShape.circle,
        border: Border.all(color: AppColors.lavender.withAlpha(80), width: 1.r),
      ),
      child: ClipOval(
        child: (logoUrl != null && logoUrl.isNotEmpty)
            ? Image.network(
                logoUrl,
                width: AppDimens.avatarSm,
                height: AppDimens.avatarSm,
                fit: BoxFit.cover,
                errorBuilder: (_, __, ___) => const Center(
                  child: Icon(Icons.school_rounded, color: AppColors.coral, size: 18),
                ),
              )
            : const Center(
                child: Icon(Icons.school_rounded, color: AppColors.coral, size: 18),
              ),
      ),
    );
  }

  Widget _buildStatusBadge(String status, bool isAr) {
    Color color;
    String label;

    switch (status) {
      case 'approved':
        color = const Color(0xFF16A34A);
        label = isAr ? 'مقبول' : 'Approved';
        break;
      case 'rejected':
        color = AppColors.error;
        label = isAr ? 'مرفوض' : 'Rejected';
        break;
      case 'reviewing':
        color = const Color(0xFF2563EB);
        label = isAr ? 'قيد المراجعة' : 'Reviewing';
        break;
      case 'pending':
      default:
        color = const Color(0xFFD97706);
        label = isAr ? 'قيد الانتظار' : 'Pending';
        break;
    }

    return Container(
      padding: EdgeInsets.symmetric(horizontal: AppDimens.s3, vertical: AppDimens.s1),
      decoration: BoxDecoration(
        color: color.withAlpha(20),
        borderRadius: BorderRadius.circular(AppDimens.radiusFull),
        border: Border.all(color: color.withAlpha(60)),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          Container(
            width: 6.r,
            height: 6.r,
            decoration: BoxDecoration(shape: BoxShape.circle, color: color),
          ),
          SizedBox(width: AppDimens.s1_5),
          Text(
            label,
            style: AppTextStyles.labelSm.copyWith(color: color, fontWeight: FontWeight.bold),
          ),
        ],
      ),
    );
  }
}
