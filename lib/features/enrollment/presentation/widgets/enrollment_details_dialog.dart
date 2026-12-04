import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:intl/intl.dart' hide TextDirection;
import 'package:url_launcher/url_launcher.dart';

import 'package:go_directly_dash/core/theme/theme.dart';
import 'package:go_directly_dash/core/localization/app_localizations.dart';
import 'package:go_directly_dash/features/enrollment/data/models/enrollment_model.dart';
import 'package:go_directly_dash/features/enrollment/data/repositories/enrollment_repository.dart';
import 'package:go_directly_dash/features/institutes/data/models/institute_model.dart';
import 'package:go_directly_dash/features/institutes/data/repositories/institutes_repository.dart';
import 'package:go_directly_dash/features/countries/data/models/country_model.dart';
import 'package:go_directly_dash/features/countries/data/repositories/countries_repository.dart';
import 'package:go_directly_dash/features/institutes/presentation/widgets/institute_contacts_dialog.dart';
import 'invoice_preview_dialog.dart';
import 'approval_dispatch_dialog.dart';

/// Shows an elite, responsive modal dialog with full enrollment details and admin actions
void showEnrollmentDetailsDialog(BuildContext context, EnrollmentModel enrollment) {
  showDialog(
    context: context,
    barrierDismissible: true,
    builder: (ctx) => _EnrollmentDetailsDialog(enrollment: enrollment),
  );
}

class _EnrollmentDetailsDialog extends ConsumerStatefulWidget {
  final EnrollmentModel enrollment;

  const _EnrollmentDetailsDialog({required this.enrollment});

  @override
  ConsumerState<_EnrollmentDetailsDialog> createState() => _EnrollmentDetailsDialogState();
}

class _EnrollmentDetailsDialogState extends ConsumerState<_EnrollmentDetailsDialog> {
  late String _currentStatus;
  bool _isUpdating = false;

  @override
  void initState() {
    super.initState();
    _currentStatus = widget.enrollment.status;
  }

  Future<void> _updateStatus(String newStatus, {InstituteModel? institute, CountryModel? country}) async {
    setState(() => _isUpdating = true);
    try {
      await ref.read(enrollmentsRepositoryProvider).updateStatus(widget.enrollment.id, newStatus);
      if (mounted) {
        setState(() {
          _currentStatus = newStatus;
          _isUpdating = false;
        });

        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Row(
              children: [
                Icon(
                  newStatus == 'approved' ? Icons.check_circle_rounded : Icons.info_outline_rounded,
                  color: Colors.white,
                  size: 20,
                ),
                SizedBox(width: AppDimens.s2),
                Expanded(
                  child: Text(
                    context.isArabic
                        ? 'تم تحديث حالة الطلب إلى: ${_statusLabel(newStatus, true)}'
                        : 'Status updated to: ${_statusLabel(newStatus, false)}',
                  ),
                ),
              ],
            ),
            backgroundColor: newStatus == 'approved'
                ? const Color(0xFF16A34A)
                : (newStatus == 'rejected' ? AppColors.error : AppColors.navy),
            behavior: SnackBarBehavior.floating,
          ),
        );

        // If approved, offer to view or print the official invoice immediately!
        if (newStatus == 'approved') {
          _showApprovalCelebration(context, institute: institute, country: country);
        }
      }
    } catch (e) {
      if (mounted) {
        setState(() => _isUpdating = false);
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text(context.isArabic ? 'فشل التحديث: $e' : 'Failed to update status: $e'),
            backgroundColor: AppColors.error,
            behavior: SnackBarBehavior.floating,
          ),
        );
      }
    }
  }

  void _showApprovalCelebration(BuildContext context, {InstituteModel? institute, CountryModel? country}) {
    final isAr = context.isArabic;
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        content: Text(
          isAr
              ? 'تم القبول بنجاح! يمكنك الآن استعراض وطباعة فاتورة الطالب وخطاب الجامعة.'
              : 'Approved! You can now preview and print the student invoice & acceptance letter.',
        ),
        duration: const Duration(seconds: 5),
        behavior: SnackBarBehavior.floating,
        action: SnackBarAction(
          label: isAr ? 'استعراض الفاتورة' : 'View Invoice',
          textColor: Colors.yellow,
          onPressed: () {
            showInvoicePreviewDialog(
              context,
              enrollment: widget.enrollment.copyWith(status: 'approved'),
              institute: institute,
              country: country,
            );
          },
        ),
      ),
    );
  }

  Future<void> _launchWhatsApp(String phone) async {
    final cleanPhone = phone.replaceAll(RegExp(r'[^0-9]'), '');
    final nativeUri = Uri.parse('whatsapp://send?phone=$cleanPhone');
    final webUri = Uri.parse('https://wa.me/$cleanPhone');

    bool launched = false;
    try {
      launched = await launchUrl(nativeUri, mode: LaunchMode.externalApplication);
    } catch (_) {}
    if (!launched) {
      try {
        launched = await launchUrl(webUri, mode: LaunchMode.platformDefault);
      } catch (_) {}
    }
    if (!launched && mounted) {
      await Clipboard.setData(ClipboardData(text: phone));
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text(
            context.isArabic
                ? 'تعذر فتح تطبيق واتساب مباشرة (قد لا يكون مثبتاً على الجهاز). تم نسخ الرقم للحافظة: $phone'
                : 'WhatsApp app unavailable. Number copied: $phone',
          ),
          backgroundColor: AppColors.navy,
          behavior: SnackBarBehavior.floating,
        ),
      );
    }
  }

  Future<void> _launchEmail(String email) async {
    final url = Uri.parse('mailto:$email');
    bool launched = false;
    try {
      launched = await launchUrl(url);
    } catch (_) {}
    if (!launched && mounted) {
      await Clipboard.setData(ClipboardData(text: email));
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text(
            context.isArabic
                ? 'تعذر فتح تطبيق البريد. تم نسخ الإيميل للحافظة: $email'
                : 'Email app unavailable. Email copied: $email',
          ),
          backgroundColor: AppColors.navy,
          behavior: SnackBarBehavior.floating,
        ),
      );
    }
  }

  String _statusLabel(String status, bool isAr) {
    switch (status) {
      case 'approved':
        return isAr ? 'مقبول' : 'Approved';
      case 'rejected':
        return isAr ? 'مرفوض' : 'Rejected';
      case 'reviewing':
        return isAr ? 'قيد المراجعة' : 'In Review';
      case 'completed':
        return isAr ? 'مكتمل' : 'Completed';
      case 'pending':
      default:
        return isAr ? 'قيد الانتظار' : 'Pending';
    }
  }

  Color _statusColor(String status) {
    switch (status) {
      case 'approved':
      case 'completed':
        return const Color(0xFF16A34A);
      case 'rejected':
        return AppColors.error;
      case 'reviewing':
        return const Color(0xFF2563EB);
      case 'pending':
      default:
        return const Color(0xFFD97706);
    }
  }

  @override
  Widget build(BuildContext context) {
    final isAr = context.isArabic;
    final enrollment = widget.enrollment;
    final dateStr = DateFormat('yyyy/MM/dd – hh:mm a').format(enrollment.createdAt);

    // Watch live institutes & countries to resolve real names & images
    final institutes = ref.watch(institutesStreamProvider).value ?? [];
    final matchedInstitute = institutes.where((i) => i.id == enrollment.instituteId).firstOrNull;

    final countries = ref.watch(countriesStreamProvider).value ?? [];
    final countryId = matchedInstitute?.countryId ?? enrollment.countryId;
    final matchedCountry = countries.where((c) => c.id == countryId).firstOrNull;

    // Resolve Institute Name & Image
    final instituteName = matchedInstitute != null
        ? (isAr ? matchedInstitute.nameAr : matchedInstitute.nameEn)
        : (isAr ? enrollment.instituteNameAr : enrollment.instituteNameEn);

    final String? instituteImage = matchedInstitute?.logoUrl.isNotEmpty == true
        ? matchedInstitute!.logoUrl
        : (matchedInstitute?.imageUrls.isNotEmpty == true
            ? matchedInstitute!.imageUrls.first
            : (enrollment.instituteLogo?.isNotEmpty == true ? enrollment.instituteLogo : null));

    // Resolve Country & City (Eliminating any raw UIDs)
    String locationText = '';
    if (matchedCountry != null) {
      final countryName = isAr ? matchedCountry.nameAr : matchedCountry.nameEn;
      final cityName = matchedInstitute != null ? (isAr ? matchedInstitute.cityAr : matchedInstitute.cityEn) : '';
      locationText = '${matchedCountry.flag} $countryName${cityName.isNotEmpty ? " • $cityName" : ""}';
    } else if (enrollment.countryName.isNotEmpty && !enrollment.countryName.contains(RegExp(r'^[a-zA-Z0-9]{15,}$'))) {
      locationText = enrollment.countryName;
    } else {
      locationText = isAr ? 'الوجهة الدراسية المعتمدة' : 'Accredited Study Destination';
    }

    return Dialog(
      backgroundColor: Colors.transparent,
      insetPadding: EdgeInsets.symmetric(horizontal: AppDimens.s4, vertical: AppDimens.s6),
      child: Center(
        child: Container(
          width: 740.r,
          constraints: BoxConstraints(maxHeight: MediaQuery.of(context).size.height * 0.94),
          decoration: BoxDecoration(
            color: AppColors.white,
            borderRadius: BorderRadius.circular(AppDimens.radius2xl),
            boxShadow: [
              BoxShadow(
                color: AppColors.navy.withAlpha(50),
                blurRadius: 35,
                offset: const Offset(0, 15),
              ),
            ],
          ),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              // ── Header ─────────────────────────────────────────────
              Container(
                padding: EdgeInsets.symmetric(horizontal: AppDimens.s6, vertical: AppDimens.s4),
                decoration: BoxDecoration(
                  color: AppColors.offWhite,
                  borderRadius: BorderRadius.vertical(top: Radius.circular(AppDimens.radius2xl)),
                  border: Border(bottom: BorderSide(color: AppColors.grey200)),
                ),
                child: Row(
                  children: [
                    // Reference Code with Copy button
                    Container(
                      padding: EdgeInsets.symmetric(horizontal: AppDimens.s3, vertical: AppDimens.s1_5),
                      decoration: BoxDecoration(
                        color: AppColors.navy.withAlpha(15),
                        borderRadius: BorderRadius.circular(AppDimens.radiusMd),
                      ),
                      child: Row(
                        mainAxisSize: MainAxisSize.min,
                        children: [
                          Text(
                            enrollment.referenceNumber,
                            style: AppTextStyles.labelMd.copyWith(
                              color: AppColors.navyDeep,
                              fontWeight: FontWeight.bold,
                              letterSpacing: 1.1,
                            ),
                          ),
                          SizedBox(width: AppDimens.s1_5),
                          InkWell(
                            onTap: () {
                              Clipboard.setData(ClipboardData(text: enrollment.referenceNumber));
                              ScaffoldMessenger.of(context).showSnackBar(
                                SnackBar(
                                  content: Text(isAr ? 'تم نسخ الرقم المرجعي' : 'Reference copied'),
                                  duration: const Duration(seconds: 1),
                                  behavior: SnackBarBehavior.floating,
                                ),
                              );
                            },
                            child: Icon(Icons.copy_rounded, size: 15.r, color: AppColors.grey600),
                          ),
                        ],
                      ),
                    ),
                    SizedBox(width: AppDimens.s3),
                    // Status Badge
                    Container(
                      padding: EdgeInsets.symmetric(horizontal: AppDimens.s3, vertical: AppDimens.s1),
                      decoration: BoxDecoration(
                        color: _statusColor(_currentStatus).withAlpha(20),
                        borderRadius: BorderRadius.circular(AppDimens.radiusFull),
                        border: Border.all(color: _statusColor(_currentStatus).withAlpha(80)),
                      ),
                      child: Row(
                        mainAxisSize: MainAxisSize.min,
                        children: [
                          Container(
                            width: 7.r,
                            height: 7.r,
                            decoration: BoxDecoration(
                              shape: BoxShape.circle,
                              color: _statusColor(_currentStatus),
                            ),
                          ),
                          SizedBox(width: AppDimens.s1_5),
                          Text(
                            _statusLabel(_currentStatus, isAr),
                            style: AppTextStyles.labelSm.copyWith(
                              color: _statusColor(_currentStatus),
                              fontWeight: FontWeight.bold,
                            ),
                          ),
                        ],
                      ),
                    ),
                    const Spacer(),
                    // Close button
                    IconButton(
                      onPressed: () => Navigator.of(context).pop(),
                      icon: const Icon(Icons.close_rounded, color: AppColors.grey600),
                      tooltip: isAr ? 'إغلاق' : 'Close',
                    ),
                  ],
                ),
              ),

              // ── Scrollable Body ────────────────────────────────────
              Flexible(
                child: SingleChildScrollView(
                  padding: EdgeInsets.all(AppDimens.s6),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      // Creation Date Bar
                      Row(
                        children: [
                          Icon(Icons.calendar_today_rounded, size: 14.r, color: AppColors.grey500),
                          SizedBox(width: AppDimens.s1_5),
                          Text(
                            '${isAr ? "تاريخ تقديم الطلب: " : "Submitted: "}$dateStr',
                            style: AppTextStyles.bodySm.copyWith(color: AppColors.grey600),
                          ),
                        ],
                      ),
                      SizedBox(height: AppDimens.s4),

                      // 1. Luxury Institute & Destination Card (With real image/logo)
                      _buildInstituteHeroCard(
                        instituteName: instituteName,
                        locationText: locationText,
                        imageUrl: instituteImage,
                        rating: matchedInstitute?.rating ?? 4.8,
                        isAr: isAr,
                      ),
                      SizedBox(height: AppDimens.s4),

                      // 2. Official Documents & Invoices Banner Button
                      Container(
                        padding: EdgeInsets.all(AppDimens.s4),
                        decoration: BoxDecoration(
                          gradient: const LinearGradient(
                            colors: [Color(0xFF1B2A4A), Color(0xFF243B6B)],
                            begin: Alignment.topLeft,
                            end: Alignment.bottomRight,
                          ),
                          borderRadius: BorderRadius.circular(AppDimens.radiusXl),
                          boxShadow: [
                            BoxShadow(
                              color: AppColors.navy.withAlpha(30),
                              blurRadius: 15,
                              offset: const Offset(0, 6),
                            ),
                          ],
                        ),
                        child: Row(
                          children: [
                            Container(
                              padding: EdgeInsets.all(AppDimens.s3),
                              decoration: BoxDecoration(
                                color: Colors.white.withAlpha(25),
                                borderRadius: BorderRadius.circular(AppDimens.radiusLg),
                              ),
                              child: const Icon(Icons.receipt_long_rounded, color: Colors.white, size: 26),
                            ),
                            SizedBox(width: AppDimens.s3),
                            Expanded(
                              child: Column(
                                crossAxisAlignment: CrossAxisAlignment.start,
                                children: [
                                  Text(
                                    isAr ? 'الفواتير والمستندات الرسمية' : 'Official Invoices & Letters',
                                    style: AppTextStyles.labelLg.copyWith(
                                      color: Colors.white,
                                      fontWeight: FontWeight.bold,
                                    ),
                                  ),
                                  SizedBox(height: AppDimens.s0_5),
                                  Text(
                                    isAr
                                        ? 'توليد فاتورة الطالب وخطاب تسجيل الجامعة بصيغة PDF وطباعتها فورياً.'
                                        : 'Preview, print, or email student invoice & university placement notice.',
                                    style: AppTextStyles.caption.copyWith(color: AppColors.lavender),
                                  ),
                                ],
                              ),
                            ),
                            SizedBox(width: AppDimens.s2),
                            ElevatedButton.icon(
                              onPressed: () {
                                showInvoicePreviewDialog(
                                  context,
                                  enrollment: enrollment.copyWith(status: _currentStatus),
                                  institute: matchedInstitute,
                                  country: matchedCountry,
                                );
                              },
                              style: ElevatedButton.styleFrom(
                                backgroundColor: AppColors.coral,
                                foregroundColor: Colors.white,
                                elevation: 0,
                                padding: EdgeInsets.symmetric(horizontal: AppDimens.s4, vertical: AppDimens.s2_5),
                                shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(AppDimens.radiusMd)),
                              ),
                              icon: const Icon(Icons.remove_red_eye_rounded, size: 16),
                              label: Text(
                                isAr ? 'استعراض' : 'Preview',
                                style: const TextStyle(fontWeight: FontWeight.bold),
                              ),
                            ),
                          ],
                        ),
                      ),
                      SizedBox(height: AppDimens.s4),

                      // 3. Student Contacts Section (مقدم الطلب)
                      _buildSectionCard(
                        title: isAr ? 'بيانات تواصل الطالب (مقدم الطلب)' : 'Applicant (Student) Contacts',
                        icon: Icons.person_pin_circle_rounded,
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Container(
                              padding: EdgeInsets.symmetric(horizontal: AppDimens.s3, vertical: AppDimens.s2),
                              decoration: BoxDecoration(
                                color: const Color(0xFFF1F5F9),
                                borderRadius: BorderRadius.circular(AppDimens.radiusMd),
                              ),
                              child: Row(
                                children: [
                                  const Icon(Icons.info_outline_rounded, size: 16, color: Color(0xFF475569)),
                                  SizedBox(width: AppDimens.s2),
                                  Expanded(
                                    child: Text(
                                      isAr
                                          ? 'بيانات الاتصال المباشرة بالطالب لمتابعة إجراءات التقديم والتأشيرة وإرسال نسخة الطالب من الفاتورة.'
                                          : 'Direct contact info for following up on admission, visa, and sending the student copy.',
                                      style: AppTextStyles.caption.copyWith(color: const Color(0xFF475569)),
                                    ),
                                  ),
                                ],
                              ),
                            ),
                            SizedBox(height: AppDimens.s3),
                            Wrap(
                              spacing: AppDimens.s3,
                              runSpacing: AppDimens.s3,
                              crossAxisAlignment: WrapCrossAlignment.center,
                              children: [
                                // WhatsApp
                                ElevatedButton.icon(
                                  onPressed: () => _launchWhatsApp(enrollment.fullPhoneNumber),
                                  style: ElevatedButton.styleFrom(
                                    backgroundColor: const Color(0xFF25D366),
                                    foregroundColor: Colors.white,
                                    elevation: 0,
                                    padding: EdgeInsets.symmetric(horizontal: AppDimens.s4, vertical: AppDimens.s2_5),
                                    shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(AppDimens.radiusMd)),
                                  ),
                                  icon: const Icon(Icons.chat_bubble_rounded, size: 18),
                                  label: Text(
                                    enrollment.fullPhoneNumber,
                                    style: const TextStyle(fontWeight: FontWeight.bold, letterSpacing: 0.5),
                                  ),
                                ),
                                // Email
                                if (enrollment.contactEmail.isNotEmpty)
                                  OutlinedButton.icon(
                                    onPressed: () => _launchEmail(enrollment.contactEmail),
                                    style: OutlinedButton.styleFrom(
                                      side: BorderSide(color: AppColors.grey200),
                                      foregroundColor: AppColors.navyDeep,
                                      padding: EdgeInsets.symmetric(horizontal: AppDimens.s4, vertical: AppDimens.s2_5),
                                      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(AppDimens.radiusMd)),
                                    ),
                                    icon: const Icon(Icons.email_outlined, size: 18),
                                    label: Text(enrollment.contactEmail),
                                  ),
                              ],
                            ),
                          ],
                        ),
                      ),
                      SizedBox(height: AppDimens.s4),

                      // 4. Institute Official Contacts Section (بيانات تواصل المعهد)
                      _buildSectionCard(
                        title: isAr ? 'بيانات التواصل الرسمية للمعهد / الجامعة' : 'Institute Official Contacts',
                        icon: Icons.school_rounded,
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            if (matchedInstitute != null && matchedInstitute.contacts.isNotEmpty) ...[
                              Container(
                                padding: EdgeInsets.symmetric(horizontal: AppDimens.s3, vertical: AppDimens.s2),
                                margin: EdgeInsets.only(bottom: AppDimens.s3),
                                decoration: BoxDecoration(
                                  color: const Color(0xFFEFF6FF),
                                  borderRadius: BorderRadius.circular(AppDimens.radiusMd),
                                  border: Border.all(color: const Color(0xFFBFDBFE)),
                                ),
                                child: Row(
                                  children: [
                                    const Icon(Icons.verified_outlined, size: 16, color: Color(0xFF2563EB)),
                                    SizedBox(width: AppDimens.s2),
                                    Expanded(
                                      child: Text(
                                        isAr
                                            ? 'القنوات المسجلة رسمياً لإدارة المعهد، وتُستخدم لإرسال ملفات القبول وفاتورة الجامعة (INSTITUTE COPY).'
                                            : 'Official channels registered for the institute, used to dispatch LOA requests and invoices.',
                                        style: AppTextStyles.caption.copyWith(color: const Color(0xFF1E40AF)),
                                      ),
                                    ),
                                  ],
                                ),
                              ),
                              ...matchedInstitute.contacts.map((contact) {
                                final isWa = contact.isWhatsApp;
                                final isMail = contact.isEmail;
                                final color = isWa ? const Color(0xFF25D366) : (isMail ? const Color(0xFFE8573A) : const Color(0xFF2563EB));
                                final icon = isWa ? Icons.chat_bubble_rounded : (isMail ? Icons.email_rounded : Icons.phone_rounded);
                                final typeLabel = isWa ? (isAr ? 'واتساب' : 'WhatsApp') : (isMail ? (isAr ? 'إيميل' : 'Email') : (isAr ? 'هاتف' : 'Phone'));

                                return Container(
                                  margin: EdgeInsets.only(bottom: AppDimens.s2),
                                  padding: EdgeInsets.symmetric(horizontal: AppDimens.s3, vertical: AppDimens.s2_5),
                                  decoration: BoxDecoration(
                                    color: AppColors.offWhite,
                                    borderRadius: BorderRadius.circular(AppDimens.radiusLg),
                                    border: Border.all(color: contact.isPrimary ? AppColors.coral : AppColors.grey200),
                                  ),
                                  child: Row(
                                    children: [
                                      Container(
                                        padding: EdgeInsets.all(AppDimens.s2),
                                        decoration: BoxDecoration(
                                          color: color.withAlpha(20),
                                          borderRadius: BorderRadius.circular(AppDimens.radiusMd),
                                        ),
                                        child: Icon(icon, color: color, size: 18.r),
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
                                                    contact.title.isNotEmpty ? contact.title : typeLabel,
                                                    style: AppTextStyles.labelMd.copyWith(
                                                      fontWeight: FontWeight.bold,
                                                      color: AppColors.navyDeep,
                                                    ),
                                                    overflow: TextOverflow.ellipsis,
                                                    maxLines: 1,
                                                  ),
                                                ),
                                                if (contact.isPrimary) ...[
                                                  SizedBox(width: AppDimens.s1_5),
                                                  Container(
                                                    padding: EdgeInsets.symmetric(horizontal: AppDimens.s1_5, vertical: 1.r),
                                                    decoration: BoxDecoration(
                                                      color: AppColors.coral.withAlpha(25),
                                                      borderRadius: BorderRadius.circular(AppDimens.radiusSm),
                                                    ),
                                                    child: Text(
                                                      isAr ? 'رئيسي' : 'Primary',
                                                      style: AppTextStyles.labelSm.copyWith(
                                                        color: AppColors.coral,
                                                        fontWeight: FontWeight.bold,
                                                        fontSize: 10,
                                                      ),
                                                    ),
                                                  ),
                                                ],
                                              ],
                                            ),
                                            SizedBox(height: 2.r),
                                            Directionality(
                                              textDirection: TextDirection.ltr,
                                              child: Text(
                                                contact.value,
                                                style: AppTextStyles.bodySm.copyWith(
                                                  color: AppColors.grey700,
                                                  fontFamily: 'monospace',
                                                ),
                                                overflow: TextOverflow.ellipsis,
                                              ),
                                            ),
                                          ],
                                        ),
                                      ),
                                      SizedBox(width: AppDimens.s2),
                                      ElevatedButton.icon(
                                        onPressed: () {
                                          if (isWa) {
                                            _launchWhatsApp(contact.value);
                                          } else if (isMail) {
                                            _launchEmail(contact.value);
                                          }
                                        },
                                        style: ElevatedButton.styleFrom(
                                          backgroundColor: color,
                                          foregroundColor: Colors.white,
                                          elevation: 0,
                                          padding: EdgeInsets.symmetric(horizontal: AppDimens.s3, vertical: AppDimens.s1_5),
                                          shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(AppDimens.radiusSm)),
                                        ),
                                        icon: Icon(icon, size: 14),
                                        label: Text(
                                          isAr ? 'مراسلة' : 'Contact',
                                          style: const TextStyle(fontSize: 11, fontWeight: FontWeight.bold),
                                        ),
                                      ),
                                    ],
                                  ),
                                );
                              }),
                              SizedBox(height: AppDimens.s2),
                            ] else ...[
                              Container(
                                width: double.infinity,
                                padding: EdgeInsets.all(AppDimens.s3_5),
                                decoration: BoxDecoration(
                                  color: AppColors.offWhite,
                                  borderRadius: BorderRadius.circular(AppDimens.radiusLg),
                                  border: Border.all(color: AppColors.grey200),
                                ),
                                child: Text(
                                  isAr
                                      ? 'لم يتم تسجيل وسائل تواصل خاصة بهذا المعهد بعد.'
                                      : 'No official contacts registered for this institute yet.',
                                  style: AppTextStyles.bodySm.copyWith(color: AppColors.grey600),
                                ),
                              ),
                              SizedBox(height: AppDimens.s2),
                            ],
                            if (matchedInstitute != null)
                              Align(
                                alignment: isAr ? Alignment.centerLeft : Alignment.centerRight,
                                child: TextButton.icon(
                                  onPressed: () => showInstituteContactsDialog(context, matchedInstitute),
                                  icon: const Icon(Icons.settings_phone_rounded, size: 16),
                                  label: Text(
                                    isAr ? 'إدارة بيانات تواصل المعهد' : 'Manage Institute Contacts',
                                    style: const TextStyle(fontSize: 12),
                                  ),
                                  style: TextButton.styleFrom(foregroundColor: AppColors.coral),
                                ),
                              ),
                          ],
                        ),
                      ),
                      SizedBox(height: AppDimens.s4),

                      // 5. Students Dossier
                      _buildSectionCard(
                        title: '${isAr ? "بيانات الطلاب المسجلين" : "Registered Students"} (${enrollment.students.length})',
                        icon: Icons.groups_rounded,
                        child: Column(
                          children: enrollment.students.asMap().entries.map((entry) {
                            final idx = entry.key;
                            final student = entry.value;
                            return Container(
                              margin: EdgeInsets.only(bottom: idx < enrollment.students.length - 1 ? AppDimens.s3 : 0),
                              padding: EdgeInsets.all(AppDimens.s3_5),
                              decoration: BoxDecoration(
                                color: AppColors.offWhite,
                                borderRadius: BorderRadius.circular(AppDimens.radiusLg),
                                border: Border.all(color: AppColors.grey200),
                              ),
                              child: Column(
                                crossAxisAlignment: CrossAxisAlignment.start,
                                children: [
                                  Row(
                                    children: [
                                      CircleAvatar(
                                        radius: 14.r,
                                        backgroundColor: AppColors.navy,
                                        child: Text(
                                          '${idx + 1}',
                                          style: AppTextStyles.labelSm.copyWith(
                                            color: Colors.white,
                                            fontWeight: FontWeight.bold,
                                          ),
                                        ),
                                      ),
                                      SizedBox(width: AppDimens.s2_5),
                                      Expanded(
                                        child: Text(
                                          student.name,
                                          style: AppTextStyles.labelLg.copyWith(
                                            fontWeight: FontWeight.bold,
                                            color: AppColors.navyDeep,
                                          ),
                                        ),
                                      ),
                                      if (student.passportNumber.isNotEmpty)
                                        Container(
                                          padding: EdgeInsets.symmetric(horizontal: AppDimens.s2_5, vertical: AppDimens.s1),
                                          decoration: BoxDecoration(
                                            color: AppColors.white,
                                            borderRadius: BorderRadius.circular(AppDimens.radiusSm),
                                            border: Border.all(color: AppColors.grey200),
                                          ),
                                          child: Row(
                                            mainAxisSize: MainAxisSize.min,
                                            children: [
                                              const Icon(Icons.badge_outlined, size: 14, color: AppColors.navy),
                                              SizedBox(width: AppDimens.s1),
                                              Text(
                                                student.passportNumber,
                                                style: AppTextStyles.caption.copyWith(fontWeight: FontWeight.bold, color: AppColors.navyDeep),
                                              ),
                                            ],
                                          ),
                                        ),
                                    ],
                                  ),
                                  SizedBox(height: AppDimens.s2_5),
                                  Wrap(
                                    spacing: AppDimens.s2,
                                    runSpacing: AppDimens.s2,
                                    children: [
                                      _studentTag(isAr ? 'العمر' : 'Age', student.age.isNotEmpty ? student.age : '--'),
                                      _studentTag(isAr ? 'الجنسية' : 'Nationality', student.nationality.isNotEmpty ? student.nationality : '--'),
                                      _studentTag(isAr ? 'الدورة' : 'Course', student.courseType.isNotEmpty ? student.courseType : '--', isHighlight: true),
                                      _studentTag(isAr ? 'المدة' : 'Duration', student.months.isNotEmpty ? student.months : '--'),
                                      if (student.startDate.isNotEmpty)
                                        _studentTag(isAr ? 'تاريخ البدء' : 'Start Date', student.startDate),
                                    ],
                                  ),
                                ],
                              ),
                            );
                          }).toList(),
                        ),
                      ),
                      SizedBox(height: AppDimens.s4),

                      // 5. Housing & Services
                      _buildSectionCard(
                        title: isAr ? 'السكن والخدمات' : 'Housing & Add-on Services',
                        icon: Icons.hotel_rounded,
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Row(
                              children: [
                                Icon(Icons.home_work_outlined, size: 18.r, color: AppColors.coral),
                                SizedBox(width: AppDimens.s2),
                                Text(
                                  isAr ? 'خيار السكن: ' : 'Housing: ',
                                  style: AppTextStyles.labelMd.copyWith(fontWeight: FontWeight.bold),
                                ),
                                Expanded(
                                  child: Text(
                                    enrollment.housingTitle != null && enrollment.housingTitle!.isNotEmpty
                                        ? enrollment.housingTitle!
                                        : (isAr ? 'بدون سكن (يرتب ذاتياً)' : 'No Housing Requested'),
                                    style: AppTextStyles.bodyMd.copyWith(
                                      color: enrollment.housingTitle != null ? AppColors.navyDeep : AppColors.grey500,
                                    ),
                                  ),
                                ),
                              ],
                            ),
                            SizedBox(height: AppDimens.s3),
                            Text(
                              isAr ? 'الخدمات المختارة:' : 'Selected Services:',
                              style: AppTextStyles.labelSm.copyWith(color: AppColors.grey600),
                            ),
                            SizedBox(height: AppDimens.s1_5),
                            if (enrollment.services.isEmpty)
                              Text(
                                isAr ? 'لا توجد خدمات إضافية' : 'No extra services requested',
                                style: AppTextStyles.bodySm.copyWith(color: AppColors.grey500, fontStyle: FontStyle.italic),
                              )
                            else
                              Wrap(
                                spacing: AppDimens.s2,
                                runSpacing: AppDimens.s2,
                                children: enrollment.services.map((svc) {
                                  return Chip(
                                    avatar: const Icon(Icons.check_circle_rounded, color: AppColors.coral, size: 16),
                                    label: Text(svc, style: AppTextStyles.labelSm),
                                    backgroundColor: AppColors.offWhite,
                                    side: BorderSide(color: AppColors.grey200),
                                    padding: EdgeInsets.zero,
                                  );
                                }).toList(),
                              ),
                          ],
                        ),
                      ),
                      SizedBox(height: AppDimens.s4),

                      // 6. Financial Summary Box
                      if (enrollment.totalEstimatedPrice != null && enrollment.totalEstimatedPrice! > 0)
                        Container(
                          padding: EdgeInsets.all(AppDimens.s4),
                          decoration: BoxDecoration(
                            gradient: const LinearGradient(
                              colors: [Color(0xFF1B2A4A), Color(0xFF2C3E6B)],
                              begin: Alignment.topLeft,
                              end: Alignment.bottomRight,
                            ),
                            borderRadius: BorderRadius.circular(AppDimens.radiusLg),
                          ),
                          child: Row(
                            mainAxisAlignment: MainAxisAlignment.spaceBetween,
                            children: [
                              Column(
                                crossAxisAlignment: CrossAxisAlignment.start,
                                children: [
                                  Text(
                                    isAr ? 'الإجمالي التقديري للدراسة' : 'Estimated Total Tuition',
                                    style: AppTextStyles.labelMd.copyWith(color: AppColors.lavender),
                                  ),
                                  SizedBox(height: AppDimens.s0_5),
                                  Text(
                                    '${enrollment.totalEstimatedPrice!.toStringAsFixed(0)} ${enrollment.currency}',
                                    style: AppTextStyles.h2.copyWith(color: AppColors.white, fontWeight: FontWeight.bold),
                                  ),
                                ],
                              ),
                              Icon(Icons.payments_rounded, color: AppColors.coral, size: 36.r),
                            ],
                          ),
                        ),
                    ],
                  ),
                ),
              ),

              // ── Admin Action Footer ────────────────────────────────
              Container(
                padding: EdgeInsets.all(AppDimens.s5),
                decoration: BoxDecoration(
                  color: AppColors.offWhite,
                  borderRadius: BorderRadius.vertical(bottom: Radius.circular(AppDimens.radius2xl)),
                  border: Border(top: BorderSide(color: AppColors.grey200)),
                ),
                child: Wrap(
                  alignment: WrapAlignment.spaceBetween,
                  crossAxisAlignment: WrapCrossAlignment.center,
                  spacing: AppDimens.s3,
                  runSpacing: AppDimens.s3,
                  children: [
                    // Invoices button
                    OutlinedButton.icon(
                      onPressed: () {
                        showInvoicePreviewDialog(
                          context,
                          enrollment: enrollment.copyWith(status: _currentStatus),
                          institute: matchedInstitute,
                          country: matchedCountry,
                        );
                      },
                      style: OutlinedButton.styleFrom(
                        side: const BorderSide(color: AppColors.navy),
                        foregroundColor: AppColors.navy,
                        padding: EdgeInsets.symmetric(horizontal: AppDimens.s4, vertical: AppDimens.s3),
                        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(AppDimens.radiusLg)),
                      ),
                      icon: const Icon(Icons.receipt_rounded, size: 18),
                      label: Text(isAr ? 'معاينة الفاتورة' : 'View Invoices'),
                    ),

                    if (_isUpdating)
                      const Padding(
                        padding: EdgeInsets.symmetric(horizontal: 16),
                        child: SizedBox(
                          width: 20,
                          height: 20,
                          child: CircularProgressIndicator(strokeWidth: 2),
                        ),
                      )
                    else
                      Wrap(
                        spacing: AppDimens.s2,
                        children: [
                          // Reject Button
                          if (_currentStatus != 'rejected')
                            OutlinedButton.icon(
                              onPressed: () => _updateStatus('rejected', institute: matchedInstitute, country: matchedCountry),
                              style: OutlinedButton.styleFrom(
                                side: const BorderSide(color: AppColors.error),
                                foregroundColor: AppColors.error,
                                padding: EdgeInsets.symmetric(horizontal: AppDimens.s4, vertical: AppDimens.s3),
                                shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(AppDimens.radiusLg)),
                              ),
                              icon: const Icon(Icons.cancel_outlined, size: 18),
                              label: Text(isAr ? 'رفض الطلب' : 'Reject'),
                            ),

                          // Approve Button
                          if (_currentStatus != 'approved')
                            ElevatedButton.icon(
                              onPressed: () {
                                showApprovalDispatchDialog(
                                  context,
                                  enrollment: enrollment,
                                  institute: matchedInstitute,
                                  country: matchedCountry,
                                  onApproved: () {
                                    setState(() {
                                      _currentStatus = 'approved';
                                    });
                                  },
                                );
                              },
                              style: ElevatedButton.styleFrom(
                                backgroundColor: const Color(0xFF16A34A),
                                foregroundColor: Colors.white,
                                padding: EdgeInsets.symmetric(horizontal: AppDimens.s5, vertical: AppDimens.s3),
                                shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(AppDimens.radiusLg)),
                              ),
                              icon: const Icon(Icons.check_circle_rounded, size: 18),
                              label: Text(
                                isAr ? 'قبول الطلب' : 'Approve Request',
                                style: const TextStyle(fontWeight: FontWeight.bold),
                              ),
                            ),
                        ],
                      ),
                  ],
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }

  /// Builds a high-end, responsive hero card showing the real institute image/logo and location
  Widget _buildInstituteHeroCard({
    required String instituteName,
    required String locationText,
    required String? imageUrl,
    required double rating,
    required bool isAr,
  }) {
    return Container(
      width: double.infinity,
      padding: EdgeInsets.all(AppDimens.s4),
      decoration: BoxDecoration(
        color: AppColors.white,
        borderRadius: BorderRadius.circular(AppDimens.radiusXl),
        border: Border.all(color: AppColors.grey200),
        boxShadow: [
          BoxShadow(
            color: AppColors.navy.withAlpha(5),
            blurRadius: 10,
            offset: const Offset(0, 4),
          ),
        ],
      ),
      child: Row(
        children: [
          // Logo / Image
          Container(
            width: 58.r,
            height: 58.r,
            decoration: BoxDecoration(
              color: AppColors.offWhite,
              borderRadius: BorderRadius.circular(AppDimens.radiusLg),
              border: Border.all(color: AppColors.grey200),
            ),
            child: ClipRRect(
              borderRadius: BorderRadius.circular(AppDimens.radiusLg - 1),
              child: (imageUrl != null && imageUrl.isNotEmpty)
                  ? Image.network(
                      imageUrl,
                      width: 58.r,
                      height: 58.r,
                      fit: BoxFit.cover,
                      errorBuilder: (context, error, stackTrace) => Center(
                        child: Icon(Icons.school_rounded, color: AppColors.coral, size: 30.r),
                      ),
                      loadingBuilder: (context, child, progress) {
                        if (progress == null) return child;
                        return const Center(child: SizedBox(width: 20, height: 20, child: CircularProgressIndicator(strokeWidth: 2)));
                      },
                    )
                  : Center(
                      child: Icon(Icons.school_rounded, color: AppColors.coral, size: 30.r),
                    ),
            ),
          ),
          SizedBox(width: AppDimens.s4),
          // Details
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  instituteName,
                  style: AppTextStyles.h4.copyWith(
                    fontWeight: FontWeight.bold,
                    color: AppColors.navyDeep,
                  ),
                  maxLines: 2,
                  overflow: TextOverflow.ellipsis,
                ),
                SizedBox(height: AppDimens.s1),
                Row(
                  children: [
                    const Icon(Icons.location_on_rounded, size: 15, color: AppColors.coral),
                    SizedBox(width: AppDimens.s1),
                    Expanded(
                      child: Text(
                        locationText,
                        style: AppTextStyles.bodySm.copyWith(
                          color: AppColors.navyDeep,
                          fontWeight: FontWeight.w600,
                        ),
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                      ),
                    ),
                  ],
                ),
              ],
            ),
          ),
          // Rating Badge
          Container(
            padding: EdgeInsets.symmetric(horizontal: AppDimens.s2_5, vertical: AppDimens.s1),
            decoration: BoxDecoration(
              color: const Color(0xFFFEF3C7),
              borderRadius: BorderRadius.circular(AppDimens.radiusMd),
              border: Border.all(color: const Color(0xFFF59E0B).withAlpha(80)),
            ),
            child: Row(
              mainAxisSize: MainAxisSize.min,
              children: [
                const Icon(Icons.star_rounded, size: 15, color: Color(0xFFF59E0B)),
                SizedBox(width: AppDimens.s1),
                Text(
                  rating.toStringAsFixed(1),
                  style: const TextStyle(
                    fontSize: 12,
                    fontWeight: FontWeight.bold,
                    color: Color(0xFFB45309),
                  ),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildSectionCard({required String title, required IconData icon, required Widget child}) {
    return Container(
      width: double.infinity,
      padding: EdgeInsets.all(AppDimens.s4),
      decoration: BoxDecoration(
        color: AppColors.white,
        borderRadius: BorderRadius.circular(AppDimens.radiusXl),
        border: Border.all(color: AppColors.grey200),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Icon(icon, size: 18.r, color: AppColors.navy),
              SizedBox(width: AppDimens.s2),
              Text(
                title,
                style: AppTextStyles.labelMd.copyWith(
                  fontWeight: FontWeight.bold,
                  color: AppColors.navyDeep,
                ),
              ),
            ],
          ),
          SizedBox(height: AppDimens.s3),
          child,
        ],
      ),
    );
  }

  Widget _studentTag(String label, String value, {bool isHighlight = false}) {
    return Container(
      padding: EdgeInsets.symmetric(horizontal: AppDimens.s2_5, vertical: AppDimens.s1),
      decoration: BoxDecoration(
        color: isHighlight ? AppColors.coral.withAlpha(15) : AppColors.white,
        borderRadius: BorderRadius.circular(AppDimens.radiusSm),
        border: Border.all(color: isHighlight ? AppColors.coral.withAlpha(60) : AppColors.grey200),
      ),
      child: Text.rich(
        TextSpan(
          text: '$label: ',
          style: AppTextStyles.caption.copyWith(
            color: isHighlight ? AppColors.coral : AppColors.grey500,
            fontWeight: FontWeight.w500,
          ),
          children: [
            TextSpan(
              text: value,
              style: AppTextStyles.caption.copyWith(
                color: isHighlight ? AppColors.coral : AppColors.navyDeep,
                fontWeight: FontWeight.bold,
              ),
            ),
          ],
        ),
      ),
    );
  }
}
