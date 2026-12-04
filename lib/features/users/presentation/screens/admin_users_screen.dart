import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_animate/flutter_animate.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:intl/intl.dart';
import 'package:url_launcher/url_launcher.dart';

import 'package:go_directly_dash/core/theme/theme.dart';
import 'package:go_directly_dash/core/localization/app_localizations.dart';
import 'package:go_directly_dash/features/enrollment/data/models/enrollment_model.dart';
import 'package:go_directly_dash/features/enrollment/data/repositories/enrollment_repository.dart';
import 'package:go_directly_dash/features/institutes/data/models/institute_model.dart';
import 'package:go_directly_dash/features/institutes/data/repositories/institutes_repository.dart';
import 'package:go_directly_dash/features/countries/data/models/country_model.dart';
import 'package:go_directly_dash/features/countries/data/repositories/countries_repository.dart';
import 'package:go_directly_dash/features/enrollment/presentation/widgets/enrollment_details_dialog.dart';
import 'package:go_directly_dash/features/enrollment/presentation/widgets/invoice_preview_dialog.dart';

class AdminUsersScreen extends ConsumerStatefulWidget {
  const AdminUsersScreen({super.key});

  @override
  ConsumerState<AdminUsersScreen> createState() => _AdminUsersScreenState();
}

class _AdminUsersScreenState extends ConsumerState<AdminUsersScreen> {
  String _selectedStatusFilter = 'all'; // 'all', 'pending', 'approved', 'rejected'
  String _requestSearchQuery = '';
  String _studentSearchQuery = '';

  Future<void> _launchWhatsApp(String phone) async {
    final cleanPhone = phone.replaceAll(RegExp(r'[^0-9]'), '');
    if (cleanPhone.isEmpty) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text(context.isArabic ? 'رقم الهاتف غير متوفر أو غير صحيح' : 'Invalid or missing phone number'),
            backgroundColor: AppColors.coral,
          ),
        );
      }
      return;
    }

    final waAppUri = Uri.parse('whatsapp://send?phone=$cleanPhone');
    final waWebUri = Uri.parse('https://wa.me/$cleanPhone');

    try {
      if (await canLaunchUrl(waAppUri)) {
        final launched = await launchUrl(waAppUri, mode: LaunchMode.externalApplication);
        if (launched) return;
      }
      if (await canLaunchUrl(waWebUri)) {
        final launched = await launchUrl(waWebUri, mode: LaunchMode.externalApplication);
        if (launched) return;
      }
      final launchedInBrowser = await launchUrl(waWebUri, mode: LaunchMode.platformDefault);
      if (launchedInBrowser) return;

      throw Exception('Could not launch WhatsApp');
    } catch (_) {
      await Clipboard.setData(ClipboardData(text: phone));
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text(
              context.isArabic
                  ? 'تم نسخ الرقم ($phone) للحافظة لعدم توفر واتساب على هذا الجهاز'
                  : 'Phone ($phone) copied to clipboard (WhatsApp not found)',
            ),
            backgroundColor: AppColors.navy,
            behavior: SnackBarBehavior.floating,
          ),
        );
      }
    }
  }



  String _resolveLocation(
    EnrollmentModel item,
    List<InstituteModel> institutes,
    List<CountryModel> countries,
    bool isAr,
  ) {
    final inst = institutes.where((i) => i.id == item.instituteId).firstOrNull;
    final countryId = inst?.countryId ?? item.countryId;
    final country = countries.where((c) => c.id == countryId).firstOrNull;

    if (country != null) {
      final cName = isAr ? country.nameAr : country.nameEn;
      final cityName = inst != null ? (isAr ? inst.cityAr : inst.cityEn) : '';
      return '${country.flag} $cName${cityName.isNotEmpty ? " • $cityName" : ""}';
    }

    if (item.countryName.isNotEmpty && !item.countryName.contains(RegExp(r'^[a-zA-Z0-9]{15,}$'))) {
      return item.countryName;
    }

    return isAr ? 'الوجهة المعتمدة' : 'Accredited Destination';
  }

  @override
  Widget build(BuildContext context) {
    final isAr = context.isArabic;
    final enrollmentsAsync = ref.watch(enrollmentsStreamProvider);
    final allEnrollments = enrollmentsAsync.value ?? [];

    final institutes = ref.watch(institutesStreamProvider).value ?? [];
    final countries = ref.watch(countriesStreamProvider).value ?? [];

    // Filter enrollments for Tab 1
    final filteredEnrollments = allEnrollments.where((e) {
      final matchesStatus = _selectedStatusFilter == 'all' || e.status == _selectedStatusFilter;
      final q = _requestSearchQuery.trim().toLowerCase();
      final matchesSearch = q.isEmpty ||
          e.referenceNumber.toLowerCase().contains(q) ||
          e.instituteNameAr.toLowerCase().contains(q) ||
          e.instituteNameEn.toLowerCase().contains(q) ||
          e.contactWhatsapp.contains(q) ||
          e.contactEmail.toLowerCase().contains(q) ||
          e.students.any((s) => s.name.toLowerCase().contains(q) || s.passportNumber.toLowerCase().contains(q));
      return matchesStatus && matchesSearch;
    }).toList();

    // Extract all students for Tab 2
    final List<Map<String, dynamic>> allStudentsWithParent = [];
    for (final enrollment in allEnrollments) {
      for (final student in enrollment.students) {
        allStudentsWithParent.add({
          'student': student,
          'enrollment': enrollment,
        });
      }
    }

    final filteredStudents = allStudentsWithParent.where((item) {
      final s = item['student'] as StudentEntryModel;
      final e = item['enrollment'] as EnrollmentModel;
      final q = _studentSearchQuery.trim().toLowerCase();
      if (q.isEmpty) return true;
      return s.name.toLowerCase().contains(q) ||
          s.passportNumber.toLowerCase().contains(q) ||
          s.nationality.toLowerCase().contains(q) ||
          s.courseType.toLowerCase().contains(q) ||
          e.referenceNumber.toLowerCase().contains(q);
    }).toList();

    final pendingCount = allEnrollments.where((e) => e.status == 'pending').length;

    return Scaffold(
      backgroundColor: Colors.transparent,
      body: DefaultTabController(
        length: 2,
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            // Title Header
            Padding(
              padding: EdgeInsets.all(AppDimens.s8),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    isAr ? 'إدارة الطلبات والطلاب' : 'Requests & Students Management',
                    style: AppTextStyles.h1.copyWith(color: AppColors.navyDeep),
                  ).animate().fade().slideX(begin: -0.1),
                  SizedBox(height: AppDimens.s1),
                  Text(
                    isAr
                        ? 'متابعة طلبات التسجيل المباشرة من التطبيق وإصدار الفواتير الرسمية والتواصل مع الطلاب.'
                        : 'Review live student enrollments, issue official invoices, and contact students directly.',
                    style: AppTextStyles.bodyLg.copyWith(color: AppColors.grey600),
                  ).animate().fade(delay: 100.ms).slideX(begin: -0.1),
                ],
              ),
            ),

            // Tab Bar
            Padding(
              padding: EdgeInsets.symmetric(horizontal: AppDimens.s8),
              child: Container(
                padding: EdgeInsets.all(AppDimens.s1),
                decoration: BoxDecoration(
                  color: AppColors.white.withAlpha(200),
                  borderRadius: BorderRadius.circular(AppDimens.radius2xl),
                  border: Border.all(color: AppColors.white, width: 2.r),
                ),
                child: TabBar(
                  isScrollable: true,
                  tabAlignment: TabAlignment.start,
                  indicatorSize: TabBarIndicatorSize.tab,
                  dividerColor: Colors.transparent,
                  indicator: BoxDecoration(
                    color: AppColors.coral,
                    borderRadius: BorderRadius.circular(AppDimens.radiusXl),
                    boxShadow: [
                      BoxShadow(
                        color: AppColors.coral.withAlpha(50),
                        blurRadius: 10,
                        offset: const Offset(0, 4),
                      )
                    ],
                  ),
                  labelColor: AppColors.white,
                  unselectedLabelColor: AppColors.grey600,
                  labelStyle: AppTextStyles.labelLg.copyWith(fontWeight: FontWeight.bold),
                  tabs: [
                    Tab(
                      child: Row(
                        children: [
                          Text(isAr ? 'طلبات التسجيل' : 'Enrollment Requests'),
                          SizedBox(width: AppDimens.s2),
                          Container(
                            padding: const EdgeInsets.symmetric(horizontal: 7, vertical: 2),
                            decoration: BoxDecoration(
                              color: AppColors.white.withAlpha(50),
                              borderRadius: BorderRadius.circular(10),
                            ),
                            child: Text(
                              '${allEnrollments.length}',
                              style: const TextStyle(fontSize: 12, fontWeight: FontWeight.bold),
                            ),
                          ),
                          if (pendingCount > 0) ...[
                            SizedBox(width: AppDimens.s1_5),
                            Container(
                              padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 2),
                              decoration: BoxDecoration(
                                color: const Color(0xFFEAB308),
                                borderRadius: BorderRadius.circular(10),
                              ),
                              child: Text(
                                '$pendingCount',
                                style: const TextStyle(fontSize: 11, color: Colors.black, fontWeight: FontWeight.bold),
                              ),
                            ),
                          ],
                        ],
                      ),
                    ),
                    Tab(
                      child: Row(
                        children: [
                          Text(isAr ? 'قاعدة بيانات الطلاب' : 'Enrolled Students'),
                          SizedBox(width: AppDimens.s2),
                          Container(
                            padding: const EdgeInsets.symmetric(horizontal: 7, vertical: 2),
                            decoration: BoxDecoration(
                              color: AppColors.white.withAlpha(50),
                              borderRadius: BorderRadius.circular(10),
                            ),
                            child: Text(
                              '${allStudentsWithParent.length}',
                              style: const TextStyle(fontSize: 12, fontWeight: FontWeight.bold),
                            ),
                          ),
                        ],
                      ),
                    ),
                  ],
                ),
              ).animate().fade(delay: 200.ms).slideY(begin: 0.1),
            ),

            SizedBox(height: AppDimens.s6),

            // Tab Views
            Expanded(
              child: TabBarView(
                children: [
                  _buildRequestsTab(enrollmentsAsync, filteredEnrollments, allEnrollments, institutes, countries, isAr),
                  _buildStudentsTab(enrollmentsAsync, filteredStudents, allStudentsWithParent.length, institutes, countries, isAr),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }

  // ─── TAB 1: Requests ─────────────────────────────────────────────────────────

  Widget _buildRequestsTab(
    AsyncValue<List<EnrollmentModel>> asyncVal,
    List<EnrollmentModel> items,
    List<EnrollmentModel> allItems,
    List<InstituteModel> institutes,
    List<CountryModel> countries,
    bool isAr,
  ) {
    if (asyncVal.isLoading) {
      return const Center(child: CircularProgressIndicator());
    }

    final pendingCount = allItems.where((e) => e.status == 'pending').length;
    final approvedCount = allItems.where((e) => e.status == 'approved').length;
    final rejectedCount = allItems.where((e) => e.status == 'rejected').length;

    return Column(
      children: [
        // Controls Row: Search Bar & Filter Chips
        Padding(
          padding: EdgeInsets.symmetric(horizontal: AppDimens.s8),
          child: Wrap(
            spacing: AppDimens.s3,
            runSpacing: AppDimens.s3,
            alignment: WrapAlignment.spaceBetween,
            crossAxisAlignment: WrapCrossAlignment.center,
            children: [
              // Search Input
              SizedBox(
                width: 320.r,
                child: TextField(
                  onChanged: (val) => setState(() => _requestSearchQuery = val),
                  decoration: InputDecoration(
                    hintText: isAr ? 'بحث بالاسم، رقم الطلب، الجوال...' : 'Search by name, reference, phone...',
                    hintStyle: AppTextStyles.bodySm.copyWith(color: AppColors.grey500),
                    prefixIcon: const Icon(Icons.search_rounded, color: AppColors.grey600, size: 20),
                    filled: true,
                    fillColor: AppColors.white,
                    contentPadding: EdgeInsets.symmetric(horizontal: AppDimens.s4, vertical: AppDimens.s3),
                    border: OutlineInputBorder(
                      borderRadius: BorderRadius.circular(AppDimens.radiusLg),
                      borderSide: BorderSide(color: AppColors.grey200),
                    ),
                    enabledBorder: OutlineInputBorder(
                      borderRadius: BorderRadius.circular(AppDimens.radiusLg),
                      borderSide: BorderSide(color: AppColors.grey200),
                    ),
                  ),
                ),
              ),

              // Status Filter Chips
              Wrap(
                spacing: AppDimens.s2,
                children: [
                  _filterChip('all', isAr ? 'الكل (${allItems.length})' : 'All (${allItems.length})'),
                  _filterChip('pending', isAr ? 'معلقة ($pendingCount)' : 'Pending ($pendingCount)', color: const Color(0xFFD97706)),
                  _filterChip('approved', isAr ? 'مقبولة ($approvedCount)' : 'Approved ($approvedCount)', color: const Color(0xFF16A34A)),
                  _filterChip('rejected', isAr ? 'مرفوضة ($rejectedCount)' : 'Rejected ($rejectedCount)', color: AppColors.error),
                ],
              ),
            ],
          ),
        ),

        SizedBox(height: AppDimens.s4),

        // List View
        Expanded(
          child: items.isEmpty
              ? _buildEmptyState(
                  isAr ? 'لا توجد طلبات تطابق الفلتر' : 'No enrollment requests match this filter',
                  isAr ? 'جرب البحث بكلمات أخرى أو اختر فلتر آخر.' : 'Try adjusting your search query or status filter.',
                )
              : ListView.separated(
                  padding: EdgeInsets.symmetric(horizontal: AppDimens.s8, vertical: AppDimens.s4),
                  itemCount: items.length,
                  separatorBuilder: (context, index) => SizedBox(height: AppDimens.s4),
                  itemBuilder: (context, index) {
                    return _buildRequestRowItem(items[index], institutes, countries, isAr)
                        .animate()
                        .fade(delay: Duration(milliseconds: 150 + (index * 40)))
                        .slideY(begin: 0.05);
                  },
                ),
        ),
      ],
    );
  }

  Widget _filterChip(String key, String label, {Color? color}) {
    final isSelected = _selectedStatusFilter == key;
    return ChoiceChip(
      selected: isSelected,
      label: Text(label),
      onSelected: (_) => setState(() => _selectedStatusFilter = key),
      selectedColor: color ?? AppColors.navy,
      backgroundColor: AppColors.white,
      labelStyle: TextStyle(
        color: isSelected ? Colors.white : (color ?? AppColors.navyDeep),
        fontWeight: isSelected ? FontWeight.bold : FontWeight.w500,
        fontSize: 13,
      ),
      side: BorderSide(
        color: isSelected ? Colors.transparent : AppColors.grey200,
      ),
      padding: EdgeInsets.symmetric(horizontal: AppDimens.s3, vertical: AppDimens.s1),
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(AppDimens.radiusFull)),
    );
  }

  Widget _buildRequestRowItem(
    EnrollmentModel item,
    List<InstituteModel> institutes,
    List<CountryModel> countries,
    bool isAr,
  ) {
    final primaryName = item.students.isNotEmpty ? item.students.first.name : 'Unknown';
    final extraCount = item.students.length > 1 ? item.students.length - 1 : 0;
    final dateStr = DateFormat('yyyy/MM/dd').format(item.createdAt);

    final inst = institutes.where((i) => i.id == item.instituteId).firstOrNull;
    final country = countries.where((c) => c.id == (inst?.countryId ?? item.countryId)).firstOrNull;
    final locationText = _resolveLocation(item, institutes, countries, isAr);
    final instName = inst != null ? (isAr ? inst.nameAr : inst.nameEn) : (isAr ? item.instituteNameAr : item.instituteNameEn);
    final instLogo = inst?.logoUrl.isNotEmpty == true ? inst!.logoUrl : (inst?.imageUrls.isNotEmpty == true ? inst!.imageUrls.first : item.instituteLogo);

    final isMobile = MediaQuery.of(context).size.width < 750;

    return Container(
      padding: EdgeInsets.all(AppDimens.s4),
      decoration: BoxDecoration(
        color: AppColors.white,
        borderRadius: BorderRadius.circular(AppDimens.radiusXl),
        boxShadow: [
          BoxShadow(
            color: AppColors.navy.withAlpha(10),
            blurRadius: 15,
            offset: const Offset(0, 5),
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
                              Text(primaryName, style: AppTextStyles.h4.copyWith(color: AppColors.navyDeep)),
                              if (extraCount > 0) ...[
                                SizedBox(width: AppDimens.s1),
                                Container(
                                  padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 2),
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
                            '#${item.referenceNumber} • $dateStr',
                            style: AppTextStyles.bodySm.copyWith(color: AppColors.grey500),
                          ),
                        ],
                      ),
                    ),
                    _buildStatusBadge(item.status, isAr),
                  ],
                ),
                SizedBox(height: AppDimens.s3),
                Row(
                  children: [
                    Icon(Icons.school, size: AppDimens.iconXs, color: AppColors.coral),
                    SizedBox(width: AppDimens.s1),
                    Expanded(
                      child: Text(
                        instName,
                        style: AppTextStyles.labelMd.copyWith(fontWeight: FontWeight.bold),
                        overflow: TextOverflow.ellipsis,
                      ),
                    ),
                  ],
                ),
                SizedBox(height: AppDimens.s0_5),
                Text(locationText, style: AppTextStyles.bodySm.copyWith(color: AppColors.grey600)),
                SizedBox(height: AppDimens.s3),
                Row(
                  mainAxisAlignment: MainAxisAlignment.end,
                  children: _buildActionButtons(item, inst, country, context, isAr),
                ),
              ],
            )
          : Row(
              children: [
                _buildAvatarOrLogo(instLogo),
                SizedBox(width: AppDimens.s4),
                // Student & Reference
                Expanded(
                  flex: 2,
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Row(
                        children: [
                          Text(primaryName, style: AppTextStyles.h4.copyWith(color: AppColors.navyDeep)),
                          if (extraCount > 0) ...[
                            SizedBox(width: AppDimens.s1),
                            Container(
                              padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 2),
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
                        '#${item.referenceNumber} • $dateStr',
                        style: AppTextStyles.bodySm.copyWith(color: AppColors.grey500),
                      ),
                    ],
                  ),
                ),
                // Institute & Location
                Expanded(
                  flex: 2,
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Row(
                        children: [
                          Icon(Icons.school, size: AppDimens.iconXs, color: AppColors.coral),
                          SizedBox(width: AppDimens.s1),
                          Expanded(
                            child: Text(
                              instName,
                              style: AppTextStyles.labelMd.copyWith(fontWeight: FontWeight.bold),
                              overflow: TextOverflow.ellipsis,
                            ),
                          ),
                        ],
                      ),
                      SizedBox(height: AppDimens.s0_5),
                      Text(
                        locationText,
                        style: AppTextStyles.bodySm.copyWith(color: AppColors.navyDeep, fontWeight: FontWeight.w600),
                      ),
                    ],
                  ),
                ),
                // Status Badge
                _buildStatusBadge(item.status, isAr),
                SizedBox(width: AppDimens.s4),
                // Action Buttons
                Row(
                  mainAxisSize: MainAxisSize.min,
                  children: _buildActionButtons(item, inst, country, context, isAr),
                ),
              ],
            ),
    );
  }

  Widget _buildAvatarOrLogo(String? logoUrl) {
    return Container(
      width: AppDimens.avatarMd,
      height: AppDimens.avatarMd,
      decoration: BoxDecoration(
        color: AppColors.offWhite,
        shape: BoxShape.circle,
        border: Border.all(color: AppColors.lavender.withAlpha(80), width: 1.5.r),
      ),
      child: ClipOval(
        child: (logoUrl != null && logoUrl.isNotEmpty)
            ? Image.network(
                logoUrl,
                width: AppDimens.avatarMd,
                height: AppDimens.avatarMd,
                fit: BoxFit.cover,
                errorBuilder: (_, __, ___) => const Center(
                  child: Icon(Icons.school_rounded, color: AppColors.coral, size: 22),
                ),
              )
            : const Center(
                child: Icon(Icons.school_rounded, color: AppColors.coral, size: 22),
              ),
      ),
    );
  }

  List<Widget> _buildActionButtons(
    EnrollmentModel item,
    InstituteModel? institute,
    CountryModel? country,
    BuildContext context,
    bool isAr,
  ) {
    return [
      // WhatsApp Quick Button
      IconButton(
        onPressed: () => _launchWhatsApp(item.fullPhoneNumber),
        icon: const Icon(Icons.chat_bubble_rounded, color: Color(0xFF25D366)),
        tooltip: isAr ? 'مراسلة عبر واتساب' : 'Chat on WhatsApp',
      ),
      // Invoice Preview Button
      IconButton(
        onPressed: () {
          showInvoicePreviewDialog(
            context,
            enrollment: item,
            institute: institute,
            country: country,
          );
        },
        icon: const Icon(Icons.receipt_long_rounded, color: AppColors.coral),
        tooltip: isAr ? 'معاينة الفواتير والمستندات' : 'View Invoices & Letters',
      ),
      // View & Review Details Modal (Must review application details first to approve or reject)
      IconButton(
        onPressed: () => showEnrollmentDetailsDialog(context, item),
        icon: const Icon(Icons.visibility_rounded, color: AppColors.navy),
        tooltip: isAr ? 'مراجعة وتفاصيل الطلب' : 'Review & View Details',
      ),
    ];
  }

  // ─── TAB 2: Students Database ────────────────────────────────────────────────

  Widget _buildStudentsTab(
    AsyncValue<List<EnrollmentModel>> asyncVal,
    List<Map<String, dynamic>> items,
    int totalCount,
    List<InstituteModel> institutes,
    List<CountryModel> countries,
    bool isAr,
  ) {
    if (asyncVal.isLoading) {
      return const Center(child: CircularProgressIndicator());
    }

    return Column(
      children: [
        // Search Input
        Padding(
          padding: EdgeInsets.symmetric(horizontal: AppDimens.s8),
          child: Row(
            children: [
              SizedBox(
                width: 360.r,
                child: TextField(
                  onChanged: (val) => setState(() => _studentSearchQuery = val),
                  decoration: InputDecoration(
                    hintText: isAr ? 'بحث باسم الطالب، رقم الجواز...' : 'Search student name, passport...',
                    hintStyle: AppTextStyles.bodySm.copyWith(color: AppColors.grey500),
                    prefixIcon: const Icon(Icons.search_rounded, color: AppColors.grey600, size: 20),
                    filled: true,
                    fillColor: AppColors.white,
                    contentPadding: EdgeInsets.symmetric(horizontal: AppDimens.s4, vertical: AppDimens.s3),
                    border: OutlineInputBorder(
                      borderRadius: BorderRadius.circular(AppDimens.radiusLg),
                      borderSide: BorderSide(color: AppColors.grey200),
                    ),
                    enabledBorder: OutlineInputBorder(
                      borderRadius: BorderRadius.circular(AppDimens.radiusLg),
                      borderSide: BorderSide(color: AppColors.grey200),
                    ),
                  ),
                ),
              ),
              const Spacer(),
              Text(
                '${isAr ? "إجمالي الطلاب: " : "Total Students: "} $totalCount',
                style: AppTextStyles.labelMd.copyWith(color: AppColors.grey600),
              ),
            ],
          ),
        ),

        SizedBox(height: AppDimens.s4),

        // List
        Expanded(
          child: items.isEmpty
              ? _buildEmptyState(
                  isAr ? 'لا يوجد طلاب يطابقون البحث' : 'No students found',
                  isAr ? 'لم يتم العثور على طالب يطابق معايير البحث.' : 'No student record matches your search keywords.',
                )
              : ListView.separated(
                  padding: EdgeInsets.symmetric(horizontal: AppDimens.s8, vertical: AppDimens.s4),
                  itemCount: items.length,
                  separatorBuilder: (context, index) => SizedBox(height: AppDimens.s4),
                  itemBuilder: (context, index) {
                    final student = items[index]['student'] as StudentEntryModel;
                    final enrollment = items[index]['enrollment'] as EnrollmentModel;
                    return _buildStudentRowItem(student, enrollment, institutes, countries, isAr)
                        .animate()
                        .fade(delay: Duration(milliseconds: 150 + (index * 30)))
                        .slideY(begin: 0.05);
                  },
                ),
        ),
      ],
    );
  }

  Widget _buildStudentRowItem(
    StudentEntryModel student,
    EnrollmentModel enrollment,
    List<InstituteModel> institutes,
    List<CountryModel> countries,
    bool isAr,
  ) {
    final inst = institutes.where((i) => i.id == enrollment.instituteId).firstOrNull;
    final country = countries.where((c) => c.id == (inst?.countryId ?? enrollment.countryId)).firstOrNull;
    final instName = inst != null ? (isAr ? inst.nameAr : inst.nameEn) : (isAr ? enrollment.instituteNameAr : enrollment.instituteNameEn);

    final isMobile = MediaQuery.of(context).size.width < 750;

    return Container(
      padding: EdgeInsets.all(AppDimens.s4),
      decoration: BoxDecoration(
        color: AppColors.white,
        borderRadius: BorderRadius.circular(AppDimens.radiusXl),
        boxShadow: [
          BoxShadow(
            color: AppColors.navy.withAlpha(5),
            blurRadius: 10,
            offset: const Offset(0, 5),
          )
        ],
      ),
      child: isMobile
          ? Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Row(
                  children: [
                    CircleAvatar(
                      radius: 20.r,
                      backgroundColor: AppColors.coral.withAlpha(20),
                      child: const Icon(Icons.school, color: AppColors.coral),
                    ),
                    SizedBox(width: AppDimens.s3),
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(student.name, style: AppTextStyles.labelLg.copyWith(color: AppColors.navyDeep, fontWeight: FontWeight.bold)),
                          if (student.passportNumber.isNotEmpty)
                            Text(
                              '${isAr ? "جواز: " : "Passport: "}${student.passportNumber}',
                              style: AppTextStyles.caption.copyWith(color: AppColors.grey600),
                            ),
                        ],
                      ),
                    ),
                    _buildStatusBadge(enrollment.status, isAr),
                  ],
                ),
                SizedBox(height: AppDimens.s3),
                Wrap(
                  spacing: AppDimens.s3,
                  children: [
                    if (student.nationality.isNotEmpty)
                      Text('${isAr ? "الجنسية: " : "Nationality: "}${student.nationality}', style: AppTextStyles.bodySm),
                    if (student.courseType.isNotEmpty)
                      Text('${isAr ? "الدورة: " : "Course: "}${student.courseType}', style: AppTextStyles.bodySm),
                  ],
                ),
                SizedBox(height: AppDimens.s3),
                Row(
                  mainAxisAlignment: MainAxisAlignment.end,
                  children: [
                    IconButton(
                      onPressed: () => _launchWhatsApp(enrollment.fullPhoneNumber),
                      icon: const Icon(Icons.chat_bubble_rounded, color: Color(0xFF25D366)),
                    ),
                    IconButton(
                      onPressed: () {
                        showInvoicePreviewDialog(
                          context,
                          enrollment: enrollment,
                          institute: inst,
                          country: country,
                        );
                      },
                      icon: const Icon(Icons.receipt_long_rounded, color: AppColors.coral),
                      tooltip: isAr ? 'الفاتورة' : 'Invoice',
                    ),
                    ElevatedButton(
                      onPressed: () => showEnrollmentDetailsDialog(context, enrollment),
                      style: ElevatedButton.styleFrom(
                        backgroundColor: AppColors.navy,
                        foregroundColor: Colors.white,
                        minimumSize: Size(0, 34.r),
                        elevation: 0,
                      ),
                      child: Text(isAr ? 'عرض الطلب' : 'View Request'),
                    ),
                  ],
                ),
              ],
            )
          : Row(
              children: [
                CircleAvatar(
                  radius: 20.r,
                  backgroundColor: AppColors.coral.withAlpha(20),
                  child: const Icon(Icons.school, color: AppColors.coral),
                ),
                SizedBox(width: AppDimens.s4),
                // Student Info
                Expanded(
                  flex: 2,
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(student.name, style: AppTextStyles.labelLg.copyWith(color: AppColors.navyDeep, fontWeight: FontWeight.bold)),
                      if (student.passportNumber.isNotEmpty)
                        Text(
                          '${isAr ? "جواز: " : "Passport: "}${student.passportNumber}',
                          style: AppTextStyles.caption.copyWith(color: AppColors.grey600),
                        ),
                    ],
                  ),
                ),
                // Course & Institute
                Expanded(
                  flex: 2,
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        instName,
                        style: AppTextStyles.labelMd.copyWith(fontWeight: FontWeight.bold),
                        overflow: TextOverflow.ellipsis,
                      ),
                      Text(
                        '${student.courseType.isNotEmpty ? student.courseType : "--"} (${student.months.isNotEmpty ? student.months : "--"})',
                        style: AppTextStyles.bodySm.copyWith(color: AppColors.grey600),
                      ),
                    ],
                  ),
                ),
                // Nationality & Age
                Expanded(
                  flex: 1,
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        student.nationality.isNotEmpty ? student.nationality : '--',
                        style: AppTextStyles.bodyMd.copyWith(color: AppColors.navyDeep),
                      ),
                      if (student.age.isNotEmpty)
                        Text('${student.age} ${isAr ? "سنة" : "yo"}', style: AppTextStyles.caption.copyWith(color: AppColors.grey500)),
                    ],
                  ),
                ),
                // Status
                _buildStatusBadge(enrollment.status, isAr),
                SizedBox(width: AppDimens.s3),
                // Actions
                IconButton(
                  onPressed: () => _launchWhatsApp(enrollment.fullPhoneNumber),
                  icon: const Icon(Icons.chat_bubble_rounded, color: Color(0xFF25D366)),
                  tooltip: isAr ? 'واتساب' : 'WhatsApp',
                ),
                IconButton(
                  onPressed: () {
                    showInvoicePreviewDialog(
                      context,
                      enrollment: enrollment,
                      institute: inst,
                      country: country,
                    );
                  },
                  icon: const Icon(Icons.receipt_long_rounded, color: AppColors.coral),
                  tooltip: isAr ? 'الفاتورة والخطاب' : 'Invoice & Letter',
                ),
                ElevatedButton(
                  onPressed: () => showEnrollmentDetailsDialog(context, enrollment),
                  style: ElevatedButton.styleFrom(
                    backgroundColor: AppColors.navy,
                    foregroundColor: Colors.white,
                    elevation: 0,
                    minimumSize: Size(0, 36.r),
                    padding: EdgeInsets.symmetric(horizontal: AppDimens.s4, vertical: AppDimens.s2),
                    shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(AppDimens.radiusLg)),
                  ),
                  child: Text(isAr ? 'عرض الطلب' : 'View Request'),
                ),
              ],
            ),
    );
  }

  Widget _buildEmptyState(String title, String subtitle) {
    return Center(
      child: Padding(
        padding: EdgeInsets.all(AppDimens.s8),
        child: Column(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            Icon(Icons.search_off_rounded, size: 54.r, color: AppColors.grey400),
            SizedBox(height: AppDimens.s3),
            Text(title, style: AppTextStyles.labelLg.copyWith(color: AppColors.grey600)),
            SizedBox(height: AppDimens.s1),
            Text(subtitle, style: AppTextStyles.bodySm.copyWith(color: AppColors.grey500)),
          ],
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
