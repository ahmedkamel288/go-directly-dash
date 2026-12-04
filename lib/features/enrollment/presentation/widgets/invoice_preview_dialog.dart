import 'package:go_directly_dash/features/services/data/repositories/services_repository.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:intl/intl.dart' hide TextDirection;
import 'package:printing/printing.dart';
import 'package:url_launcher/url_launcher.dart';

import 'package:go_directly_dash/core/theme/theme.dart';
import 'package:go_directly_dash/core/localization/app_localizations.dart';
import 'package:go_directly_dash/features/enrollment/data/models/enrollment_model.dart';
import 'package:go_directly_dash/features/institutes/data/models/institute_model.dart';
import 'package:go_directly_dash/features/institutes/presentation/widgets/institute_contacts_dialog.dart';
import 'package:go_directly_dash/features/countries/data/models/country_model.dart';
import 'package:go_directly_dash/features/enrollment/data/models/invoice_data.dart';
import '../services/invoice_pdf_service.dart';
import 'invoice_fee_editor_dialog.dart';
import 'package:go_directly_dash/features/settings/data/repositories/company_info_repository.dart';

/// Shows the Official Invoice & Placement Dossier Preview Modal
void showInvoicePreviewDialog(
  BuildContext context, {
  required EnrollmentModel enrollment,
  InstituteModel? institute,
  CountryModel? country,
  String? paymentMethod,
}) {
  showDialog(
    context: context,
    barrierDismissible: true,
    builder: (ctx) => _InvoicePreviewDialog(
      enrollment: enrollment,
      institute: institute,
      country: country,
      paymentMethod: paymentMethod,
    ),
  );
}

class _InvoicePreviewDialog extends ConsumerStatefulWidget {
  final EnrollmentModel enrollment;
  final InstituteModel? institute;
  final CountryModel? country;
  final String? paymentMethod;

  const _InvoicePreviewDialog({
    required this.enrollment,
    this.institute,
    this.country,
    this.paymentMethod,
  });

  @override
  ConsumerState<_InvoicePreviewDialog> createState() => _InvoicePreviewDialogState();
}

class _InvoicePreviewDialogState extends ConsumerState<_InvoicePreviewDialog> with SingleTickerProviderStateMixin {
  late TabController _tabController;
  late InvoiceData _invoiceData;
  bool _isGeneratingPdf = false;

  @override
  void initState() {
    super.initState();
    _tabController = TabController(length: 2, vsync: this);
    final servicesList = ref.read(servicesStreamProvider).value;
    _invoiceData = InvoiceData.fromEnrollment(
      enrollment: widget.enrollment,
      institute: widget.institute,
      country: widget.country,
      paymentMethod: widget.paymentMethod,
      servicesList: servicesList,
    );
  }

  @override
  void dispose() {
    _tabController.dispose();
    super.dispose();
  }

  void _openFeeEditor() {
    showInvoiceFeeEditorDialog(
      context: context,
      invoiceData: _invoiceData,
      institute: widget.institute,
      onSave: (updated) {
        setState(() {
          _invoiceData = updated;
        });
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text(context.isArabic ? 'تم تحديث بنود الفاتورة والعمولة بنجاح' : 'Invoice fees & commission updated successfully'),
            backgroundColor: Colors.green.shade700,
          ),
        );
      },
    );
  }

  Future<void> _printOrDownloadPdf() async {
    setState(() => _isGeneratingPdf = true);
    try {
      if (_tabController.index == 0) {
        await InvoicePdfService.printStudentInvoice(
          enrollment: widget.enrollment,
          institute: widget.institute,
          country: widget.country,
          invoiceData: _invoiceData,
          isArabic: false,
        );
      } else {
        await InvoicePdfService.printInstituteLetter(
          enrollment: widget.enrollment,
          institute: widget.institute,
          country: widget.country,
          invoiceData: _invoiceData,
        );
      }
    } catch (e) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text(context.isArabic ? 'حدث خطأ أثناء الطباعة: $e' : 'Printing error: $e'),
            backgroundColor: AppColors.error,
          ),
        );
      }
    } finally {
      if (mounted) setState(() => _isGeneratingPdf = false);
    }
  }

  Future<void> _shareInvoicePdfDocument({
    required bool isStudentCopy,
    String? targetContact,
  }) async {
    setState(() => _isGeneratingPdf = true);
    try {
      final enrollment = widget.enrollment;
      final filename = isStudentCopy
          ? 'Invoice_Student_${enrollment.referenceNumber}.pdf'
          : 'Invoice_Institute_${enrollment.referenceNumber}.pdf';

      final pdfBytes = isStudentCopy
          ? await InvoicePdfService.generateStudentInvoiceBytes(
              enrollment: enrollment,
              institute: widget.institute,
              country: widget.country,
              invoiceData: _invoiceData,
              isArabic: false,
            )
          : await InvoicePdfService.generateInstituteCopyBytes(
              enrollment: enrollment,
              institute: widget.institute,
              country: widget.country,
              invoiceData: _invoiceData,
              isArabic: false,
            );

      if (targetContact != null && targetContact.isNotEmpty) {
        await Clipboard.setData(ClipboardData(text: targetContact));
        final isEmail = targetContact.contains('@');
        if (!isEmail) {
          final cleanPhone = targetContact.replaceAll(RegExp(r'[^0-9]'), '');
          final msg = Uri.encodeComponent(
            isStudentCopy
                ? 'Hello, please find attached the official Go Directly student invoice for enrollment #GD-${enrollment.referenceNumber}.'
                : 'Dear Admissions, please find attached the official placement transmittal and invoice for enrollment #GD-${enrollment.referenceNumber}.',
          );
          final waUrl = Uri.parse('https://wa.me/$cleanPhone?text=$msg');
          try {
            if (await canLaunchUrl(waUrl)) {
              await launchUrl(waUrl, mode: LaunchMode.externalApplication);
            }
          } catch (_) {}
        }
        if (mounted) {
          ScaffoldMessenger.of(context).showSnackBar(
            SnackBar(
              content: Row(
                children: [
                  const Icon(Icons.download_done_rounded, color: Colors.white, size: 20),
                  const SizedBox(width: 8),
                  Expanded(
                    child: Text(
                      context.isArabic
                          ? 'تم تنزيل الفاتورة PDF وفتح الواتساب؛ يمكنك سحب الملف المُنزل وإسقاطه في المحادثة مباشرة.'
                          : 'Invoice PDF downloaded & WhatsApp opened; drag the file into chat.',
                    ),
                  ),
                ],
              ),
              backgroundColor: const Color(0xFF16A34A),
              behavior: SnackBarBehavior.floating,
              duration: const Duration(seconds: 5),
            ),
          );
        }
      }

      await Printing.sharePdf(
        bytes: pdfBytes,
        filename: filename,
        subject: isStudentCopy
            ? 'Go Directly Student Invoice #${enrollment.referenceNumber}'
            : 'Official Placement Dossier & Invoice GD-${enrollment.referenceNumber}',
      );
    } catch (e) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text(context.isArabic ? 'حدث خطأ أثناء تصدير المستند: $e' : 'Export error: $e'),
            backgroundColor: AppColors.error,
          ),
        );
      }
    } finally {
      if (mounted) setState(() => _isGeneratingPdf = false);
    }
  }

  void _showDispatchChannelMenu(BuildContext context) {
    final isAr = context.isArabic;
    final enrollment = widget.enrollment;
    final inst = widget.institute;
    final instContacts = inst?.contacts ?? [];

    showModalBottomSheet(
      context: context,
      isScrollControlled: true,
      backgroundColor: Colors.transparent,
      builder: (ctx) {
        return StatefulBuilder(
          builder: (ctx, setModalState) {
            final activeTab = _tabController.index; // 0 = Student, 1 = Institute
            final isStudentCopy = activeTab == 0;

            return Center(
              child: Container(
                width: 540,
                constraints: BoxConstraints(maxHeight: MediaQuery.of(context).size.height * 0.85),
                margin: const EdgeInsets.all(16),
                decoration: BoxDecoration(
                  color: AppColors.white,
                  borderRadius: BorderRadius.circular(AppDimens.radius2xl),
                  boxShadow: [
                    BoxShadow(
                      color: AppColors.navy.withAlpha(50),
                      blurRadius: 30,
                      offset: const Offset(0, 10),
                    ),
                  ],
                ),
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    // Header
                    Container(
                      padding: const EdgeInsets.symmetric(horizontal: 18, vertical: 14),
                      decoration: BoxDecoration(
                        color: AppColors.offWhite,
                        borderRadius: BorderRadius.vertical(top: Radius.circular(AppDimens.radius2xl)),
                        border: Border(bottom: BorderSide(color: AppColors.grey200)),
                      ),
                      child: Row(
                        children: [
                          Container(
                            padding: const EdgeInsets.all(8),
                            decoration: BoxDecoration(
                              color: const Color(0xFFDC2626).withAlpha(20),
                              borderRadius: BorderRadius.circular(AppDimens.radiusMd),
                            ),
                            child: const Icon(Icons.picture_as_pdf_rounded, color: Color(0xFFDC2626), size: 22),
                          ),
                          const SizedBox(width: 12),
                          Expanded(
                            child: Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                Text(
                                  isAr ? 'إرسال الفاتورة الرسمية (مستند PDF)' : 'Dispatch Invoice (PDF Document)',
                                  style: AppTextStyles.labelLg.copyWith(
                                    fontWeight: FontWeight.bold,
                                    color: AppColors.navyDeep,
                                  ),
                                ),
                                const SizedBox(height: 2),
                                Text(
                                  isAr
                                      ? 'مشاركة ملف الفاتورة كمستند PDF معتمد مباشرة'
                                      : 'Share official certified PDF document directly',
                                  style: AppTextStyles.caption.copyWith(color: AppColors.grey600),
                                ),
                              ],
                            ),
                          ),
                          IconButton(
                            onPressed: () => Navigator.pop(ctx),
                            icon: const Icon(Icons.close_rounded, size: 20),
                            padding: EdgeInsets.zero,
                            constraints: const BoxConstraints(),
                          ),
                        ],
                      ),
                    ),

                    // Version Selector Banner
                    Container(
                      margin: const EdgeInsets.fromLTRB(16, 12, 16, 0),
                      padding: const EdgeInsets.all(4),
                      decoration: BoxDecoration(
                        color: AppColors.grey100,
                        borderRadius: BorderRadius.circular(AppDimens.radiusLg),
                      ),
                      child: Row(
                        children: [
                          Expanded(
                            child: InkWell(
                              onTap: () {
                                _tabController.animateTo(0);
                                setModalState(() {});
                              },
                              borderRadius: BorderRadius.circular(AppDimens.radiusMd),
                              child: Container(
                                padding: const EdgeInsets.symmetric(vertical: 8),
                                decoration: BoxDecoration(
                                  color: isStudentCopy ? AppColors.white : Colors.transparent,
                                  borderRadius: BorderRadius.circular(AppDimens.radiusMd),
                                  boxShadow: isStudentCopy
                                      ? [BoxShadow(color: Colors.black.withAlpha(15), blurRadius: 4, offset: const Offset(0, 1))]
                                      : null,
                                ),
                                child: Row(
                                  mainAxisAlignment: MainAxisAlignment.center,
                                  children: [
                                    Icon(
                                      Icons.person_rounded,
                                      size: 16,
                                      color: isStudentCopy ? AppColors.coral : AppColors.grey600,
                                    ),
                                    const SizedBox(width: 6),
                                    Text(
                                      isAr ? 'نسخة الطالب (STUDENT)' : 'Student Copy',
                                      style: TextStyle(
                                        fontSize: 12,
                                        fontWeight: isStudentCopy ? FontWeight.bold : FontWeight.normal,
                                        color: isStudentCopy ? AppColors.coral : AppColors.grey600,
                                      ),
                                    ),
                                  ],
                                ),
                              ),
                            ),
                          ),
                          Expanded(
                            child: InkWell(
                              onTap: () {
                                _tabController.animateTo(1);
                                setModalState(() {});
                              },
                              borderRadius: BorderRadius.circular(AppDimens.radiusMd),
                              child: Container(
                                padding: const EdgeInsets.symmetric(vertical: 8),
                                decoration: BoxDecoration(
                                  color: !isStudentCopy ? AppColors.white : Colors.transparent,
                                  borderRadius: BorderRadius.circular(AppDimens.radiusMd),
                                  boxShadow: !isStudentCopy
                                      ? [BoxShadow(color: Colors.black.withAlpha(15), blurRadius: 4, offset: const Offset(0, 1))]
                                      : null,
                                ),
                                child: Row(
                                  mainAxisAlignment: MainAxisAlignment.center,
                                  children: [
                                    Icon(
                                      Icons.school_rounded,
                                      size: 16,
                                      color: !isStudentCopy ? AppColors.navy : AppColors.grey600,
                                    ),
                                    const SizedBox(width: 6),
                                    Text(
                                      isAr ? 'نسخة المعهد (INSTITUTE)' : 'Institute Copy',
                                      style: TextStyle(
                                        fontSize: 12,
                                        fontWeight: !isStudentCopy ? FontWeight.bold : FontWeight.normal,
                                        color: !isStudentCopy ? AppColors.navy : AppColors.grey600,
                                      ),
                                    ),
                                  ],
                                ),
                              ),
                            ),
                          ),
                        ],
                      ),
                    ),

                    // Scrollable List of Channels
                    Flexible(
                      child: SingleChildScrollView(
                        padding: const EdgeInsets.all(16),
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            // ── PDF Document Banner ──
                            Container(
                              padding: const EdgeInsets.all(12),
                              decoration: BoxDecoration(
                                color: const Color(0xFFEFF6FF),
                                borderRadius: BorderRadius.circular(AppDimens.radiusLg),
                                border: Border.all(color: const Color(0xFFBFDBFE)),
                              ),
                              child: Row(
                                children: [
                                  const Icon(Icons.picture_as_pdf_rounded, color: Color(0xFFDC2626), size: 26),
                                  const SizedBox(width: 10),
                                  Expanded(
                                    child: Column(
                                      crossAxisAlignment: CrossAxisAlignment.start,
                                      children: [
                                        Text(
                                          isStudentCopy
                                              ? (isAr ? 'مستند فاتورة الطالب الرسمية (PDF)' : 'Official Student Invoice PDF')
                                              : (isAr ? 'مستند فاتورة المعهد والعمولة (PDF)' : 'Official Institute Invoice PDF'),
                                          style: const TextStyle(fontWeight: FontWeight.bold, fontSize: 12.5, color: Color(0xFF1E3A8A)),
                                        ),
                                        const SizedBox(height: 2),
                                        Text(
                                          isAr
                                              ? 'يتم إرسال الفاتورة كمستند PDF رسمي فقط وليس كنص.'
                                              : 'Invoice is dispatched exclusively as an official PDF file.',
                                          style: const TextStyle(fontSize: 11, color: Color(0xFF3B82F6)),
                                        ),
                                      ],
                                    ),
                                  ),
                                ],
                              ),
                            ),
                            const SizedBox(height: 14),

                            // ── Section 1: Institute Channels ──
                            Row(
                              children: [
                                const Icon(Icons.domain_rounded, size: 18, color: AppColors.navy),
                                const SizedBox(width: 6),
                                Text(
                                  isAr ? 'وسائل التواصل الخاصة بالمعهد / الجامعة' : 'Institute Contact Channels',
                                  style: AppTextStyles.labelMd.copyWith(
                                    fontWeight: FontWeight.bold,
                                    color: AppColors.navyDeep,
                                  ),
                                ),
                              ],
                            ),
                            const SizedBox(height: 8),

                            if (instContacts.isNotEmpty) ...[
                              ...instContacts.map((c) {
                                final isWa = c.isWhatsApp;
                                final isMail = c.isEmail;
                                final icon = isWa ? Icons.chat_bubble_rounded : (isMail ? Icons.email_rounded : Icons.phone_rounded);
                                final color = isWa ? const Color(0xFF25D366) : (isMail ? const Color(0xFFE8573A) : const Color(0xFF2563EB));
                                final typeTitle = c.title.isNotEmpty
                                    ? c.title
                                    : (isWa ? (isAr ? 'واتساب المعهد' : 'Institute WhatsApp') : (isAr ? 'بريد المعهد' : 'Institute Email'));

                                return Container(
                                  margin: const EdgeInsets.only(bottom: 8),
                                  decoration: BoxDecoration(
                                    color: AppColors.offWhite,
                                    borderRadius: BorderRadius.circular(AppDimens.radiusLg),
                                    border: Border.all(color: c.isPrimary ? AppColors.coral : AppColors.grey200),
                                  ),
                                  child: Material(
                                    color: Colors.transparent,
                                    child: ListTile(
                                      dense: true,
                                      leading: Container(
                                        padding: const EdgeInsets.all(8),
                                        decoration: BoxDecoration(
                                          color: color.withAlpha(20),
                                          borderRadius: BorderRadius.circular(AppDimens.radiusMd),
                                        ),
                                        child: Icon(icon, color: color, size: 20),
                                      ),
                                      title: Row(
                                        children: [
                                          Flexible(
                                            child: Text(
                                              typeTitle,
                                              style: const TextStyle(fontWeight: FontWeight.bold, fontSize: 13),
                                              overflow: TextOverflow.ellipsis,
                                            ),
                                          ),
                                          if (c.isPrimary) ...[
                                            const SizedBox(width: 6),
                                            Container(
                                              padding: const EdgeInsets.symmetric(horizontal: 5, vertical: 1),
                                              decoration: BoxDecoration(
                                                color: AppColors.coral.withAlpha(25),
                                                borderRadius: BorderRadius.circular(4),
                                              ),
                                              child: Text(
                                                isAr ? 'رئيسي' : 'Primary',
                                                style: const TextStyle(color: AppColors.coral, fontSize: 9.5, fontWeight: FontWeight.bold),
                                              ),
                                            ),
                                          ],
                                        ],
                                      ),
                                      subtitle: Directionality(
                                        textDirection: TextDirection.ltr,
                                        child: Text(
                                          c.value,
                                          style: const TextStyle(fontFamily: 'monospace', fontSize: 11.5),
                                          overflow: TextOverflow.ellipsis,
                                        ),
                                      ),
                                      trailing: ElevatedButton.icon(
                                        onPressed: () {
                                          Navigator.pop(ctx);
                                          _shareInvoicePdfDocument(isStudentCopy: isStudentCopy, targetContact: c.value);
                                        },
                                        style: ElevatedButton.styleFrom(
                                          backgroundColor: color,
                                          foregroundColor: Colors.white,
                                          elevation: 0,
                                          padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 6),
                                          shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(6)),
                                        ),
                                        icon: const Icon(Icons.picture_as_pdf_rounded, size: 14),
                                        label: Text(
                                          isAr ? 'إرسال المستند' : 'Send PDF',
                                          style: const TextStyle(fontSize: 11, fontWeight: FontWeight.bold),
                                        ),
                                      ),
                                    ),
                                  ),
                                );
                              }),
                            ] else ...[
                              Container(
                                width: double.infinity,
                                padding: const EdgeInsets.all(12),
                                decoration: BoxDecoration(
                                  color: AppColors.offWhite,
                                  borderRadius: BorderRadius.circular(AppDimens.radiusLg),
                                  border: Border.all(color: AppColors.grey200),
                                ),
                                child: Column(
                                  children: [
                                    Text(
                                      isAr
                                          ? 'لم يتم تسجيل وسائل تواصل خاصة بهذا المعهد بعد.'
                                          : 'No contact channels registered for this institute yet.',
                                      style: AppTextStyles.bodySm.copyWith(color: AppColors.grey600),
                                    ),
                                    if (inst != null) ...[
                                      const SizedBox(height: 6),
                                      TextButton.icon(
                                        onPressed: () {
                                          Navigator.pop(ctx);
                                          showInstituteContactsDialog(context, inst);
                                        },
                                        icon: const Icon(Icons.add_rounded, size: 16),
                                        label: Text(
                                          isAr ? 'إضافة وسائل تواصل للمعهد الآن' : 'Add Institute Contacts Now',
                                          style: const TextStyle(fontSize: 12),
                                        ),
                                        style: TextButton.styleFrom(foregroundColor: AppColors.coral),
                                      ),
                                    ],
                                  ],
                                ),
                              ),
                            ],

                            const SizedBox(height: 16),

                            // ── Section 2: Student Channels ──
                            Row(
                              children: [
                                const Icon(Icons.person_pin_rounded, size: 18, color: AppColors.navy),
                                const SizedBox(width: 6),
                                Text(
                                  isAr ? 'بيانات تواصل الطالب (مقدم الطلب)' : 'Applicant Student Contacts',
                                  style: AppTextStyles.labelMd.copyWith(
                                    fontWeight: FontWeight.bold,
                                    color: AppColors.navyDeep,
                                  ),
                                ),
                              ],
                            ),
                            const SizedBox(height: 8),

                            // Student WhatsApp Tile
                            Container(
                              margin: const EdgeInsets.only(bottom: 8),
                              decoration: BoxDecoration(
                                color: AppColors.offWhite,
                                borderRadius: BorderRadius.circular(AppDimens.radiusLg),
                                border: Border.all(color: AppColors.grey200),
                              ),
                              child: Material(
                                color: Colors.transparent,
                                child: ListTile(
                                  dense: true,
                                  leading: Container(
                                    padding: const EdgeInsets.all(8),
                                    decoration: BoxDecoration(
                                      color: const Color(0xFF25D366).withAlpha(20),
                                      borderRadius: BorderRadius.circular(AppDimens.radiusMd),
                                    ),
                                    child: const Icon(Icons.chat_bubble_rounded, color: Color(0xFF25D366), size: 20),
                                  ),
                                  title: Text(
                                    isAr ? 'واتساب الطالب' : 'Student WhatsApp',
                                    style: const TextStyle(fontWeight: FontWeight.bold, fontSize: 13),
                                  ),
                                  subtitle: Directionality(
                                    textDirection: TextDirection.ltr,
                                    child: Text(
                                      enrollment.fullPhoneNumber,
                                      style: const TextStyle(fontFamily: 'monospace', fontSize: 11.5),
                                    ),
                                  ),
                                  trailing: ElevatedButton.icon(
                                    onPressed: () {
                                      Navigator.pop(ctx);
                                      _shareInvoicePdfDocument(isStudentCopy: isStudentCopy, targetContact: enrollment.fullPhoneNumber);
                                    },
                                    style: ElevatedButton.styleFrom(
                                      backgroundColor: const Color(0xFF25D366),
                                      foregroundColor: Colors.white,
                                      elevation: 0,
                                      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 6),
                                      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(6)),
                                    ),
                                    icon: const Icon(Icons.picture_as_pdf_rounded, size: 14),
                                    label: Text(
                                      isAr ? 'إرسال المستند' : 'Send PDF',
                                      style: const TextStyle(fontSize: 11, fontWeight: FontWeight.bold),
                                    ),
                                  ),
                                ),
                              ),
                            ),

                            // Student Email Tile
                            if (enrollment.contactEmail.isNotEmpty)
                              Container(
                                margin: const EdgeInsets.only(bottom: 8),
                                decoration: BoxDecoration(
                                  color: AppColors.offWhite,
                                  borderRadius: BorderRadius.circular(AppDimens.radiusLg),
                                  border: Border.all(color: AppColors.grey200),
                                ),
                                child: Material(
                                  color: Colors.transparent,
                                  child: ListTile(
                                    dense: true,
                                    leading: Container(
                                      padding: const EdgeInsets.all(8),
                                      decoration: BoxDecoration(
                                        color: const Color(0xFFE8573A).withAlpha(20),
                                        borderRadius: BorderRadius.circular(AppDimens.radiusMd),
                                      ),
                                      child: const Icon(Icons.email_rounded, color: Color(0xFFE8573A), size: 20),
                                    ),
                                    title: Text(
                                      isAr ? 'بريد الطالب' : 'Student Email',
                                      style: const TextStyle(fontWeight: FontWeight.bold, fontSize: 13),
                                    ),
                                    subtitle: Directionality(
                                      textDirection: TextDirection.ltr,
                                      child: Text(
                                        enrollment.contactEmail,
                                        style: const TextStyle(fontFamily: 'monospace', fontSize: 11.5),
                                      ),
                                    ),
                                    trailing: ElevatedButton.icon(
                                      onPressed: () {
                                        Navigator.pop(ctx);
                                        _shareInvoicePdfDocument(isStudentCopy: isStudentCopy, targetContact: enrollment.contactEmail);
                                      },
                                      style: ElevatedButton.styleFrom(
                                        backgroundColor: const Color(0xFFE8573A),
                                        foregroundColor: Colors.white,
                                        elevation: 0,
                                        padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 6),
                                        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(6)),
                                      ),
                                      icon: const Icon(Icons.picture_as_pdf_rounded, size: 14),
                                      label: Text(
                                        isAr ? 'إرسال المستند' : 'Send PDF',
                                        style: const TextStyle(fontSize: 11, fontWeight: FontWeight.bold),
                                      ),
                                    ),
                                  ),
                                ),
                              ),
                          ],
                        ),
                      ),
                    ),
                  ],
                ),
              ),
            );
          },
        );
      },
    );
  }

  @override
  Widget build(BuildContext context) {
    final isAr = context.isArabic;
    final screenWidth = MediaQuery.of(context).size.width;

    final companyInfo = ref.watch(companyInfoStreamProvider).valueOrNull;
    if (companyInfo != null) {
      if (companyInfo.email.isNotEmpty) _invoiceData.companyEmail = companyInfo.email;
      if (companyInfo.partnershipEmail.isNotEmpty) _invoiceData.companyPartnershipEmail = companyInfo.partnershipEmail;
      if (companyInfo.companyName.isNotEmpty) _invoiceData.companyName = companyInfo.companyName;
      if (companyInfo.address.isNotEmpty) _invoiceData.companyAddress = companyInfo.address;
      if (companyInfo.website.isNotEmpty) _invoiceData.companyWebsite = companyInfo.website;
      if (companyInfo.phone.isNotEmpty) _invoiceData.companyPhone = companyInfo.phone;
    }

    return Dialog(
      backgroundColor: Colors.transparent,
      insetPadding: const EdgeInsets.symmetric(horizontal: 10, vertical: 16),
      child: Center(
        child: Container(
          width: screenWidth > 820 ? 780 : double.infinity,
          constraints: BoxConstraints(maxHeight: MediaQuery.of(context).size.height * 0.95),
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
            children: [
              // ── Top Header Toolbar (Responsive & Dynamic Editor Button) ──
              Container(
                padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 10),
                decoration: BoxDecoration(
                  color: AppColors.offWhite,
                  borderRadius: BorderRadius.vertical(top: Radius.circular(AppDimens.radius2xl)),
                  border: Border(bottom: BorderSide(color: AppColors.grey200)),
                ),
                child: screenWidth < 520
                    ? Column(
                        mainAxisSize: MainAxisSize.min,
                        children: [
                          Row(
                            mainAxisAlignment: MainAxisAlignment.spaceBetween,
                            children: [
                              ElevatedButton.icon(
                                style: ElevatedButton.styleFrom(
                                  backgroundColor: AppColors.coral,
                                  foregroundColor: AppColors.white,
                                  padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 6),
                                  shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(8)),
                                  elevation: 0,
                                ),
                                icon: const Icon(Icons.tune_rounded, size: 15),
                                label: Text(
                                  isAr ? 'تعديل الرسوم والعمولة' : 'Edit Fees & Commission',
                                  style: const TextStyle(fontSize: 11.5, fontWeight: FontWeight.bold),
                                ),
                                onPressed: _openFeeEditor,
                              ),
                              IconButton(
                                onPressed: () => Navigator.of(context).pop(),
                                icon: const Icon(Icons.close_rounded, color: AppColors.grey600),
                                padding: EdgeInsets.zero,
                                constraints: const BoxConstraints(),
                              ),
                            ],
                          ),
                          const SizedBox(height: 8),
                          Container(
                            width: double.infinity,
                            padding: const EdgeInsets.all(3),
                            decoration: BoxDecoration(
                              color: AppColors.grey100,
                              borderRadius: BorderRadius.circular(AppDimens.radiusLg),
                            ),
                            child: TabBar(
                              controller: _tabController,
                              indicatorSize: TabBarIndicatorSize.tab,
                              dividerColor: Colors.transparent,
                              indicator: BoxDecoration(
                                color: AppColors.navy,
                                borderRadius: BorderRadius.circular(AppDimens.radiusMd),
                              ),
                              labelColor: Colors.white,
                              unselectedLabelColor: AppColors.navyDeep,
                              labelStyle: const TextStyle(fontSize: 11.5, fontWeight: FontWeight.bold),
                              tabs: const [
                                Tab(text: 'STUDENT COPY'),
                                Tab(text: 'INSTITUTE COPY'),
                              ],
                            ),
                          ),
                        ],
                      )
                    : Row(
                        children: [
                          Expanded(
                            flex: 5,
                            child: Container(
                              padding: const EdgeInsets.all(3),
                              decoration: BoxDecoration(
                                color: AppColors.grey100,
                                borderRadius: BorderRadius.circular(AppDimens.radiusLg),
                              ),
                              child: TabBar(
                                controller: _tabController,
                                indicatorSize: TabBarIndicatorSize.tab,
                                dividerColor: Colors.transparent,
                                indicator: BoxDecoration(
                                  color: AppColors.navy,
                                  borderRadius: BorderRadius.circular(AppDimens.radiusMd),
                                ),
                                labelColor: Colors.white,
                                unselectedLabelColor: AppColors.navyDeep,
                                labelStyle: const TextStyle(fontSize: 12, fontWeight: FontWeight.bold),
                                tabs: const [
                                  Tab(text: 'STUDENT COPY'),
                                  Tab(text: 'INSTITUTE COPY'),
                                ],
                              ),
                            ),
                          ),
                          const SizedBox(width: 8),
                          ElevatedButton.icon(
                            style: ElevatedButton.styleFrom(
                              backgroundColor: AppColors.coral,
                              foregroundColor: AppColors.white,
                              padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
                              shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(8)),
                              elevation: 0,
                            ),
                            icon: const Icon(Icons.tune_rounded, size: 16),
                            label: Text(
                              isAr ? 'تعديل بنود الفاتورة والعمولة' : 'Edit Fees & Commission',
                              style: const TextStyle(fontSize: 11.5, fontWeight: FontWeight.bold),
                            ),
                            onPressed: _openFeeEditor,
                          ),
                          const SizedBox(width: 6),
                          IconButton(
                            onPressed: () => Navigator.of(context).pop(),
                            icon: const Icon(Icons.close_rounded, color: AppColors.grey600),
                            padding: EdgeInsets.zero,
                            constraints: const BoxConstraints(),
                          ),
                        ],
                      ),
              ),

              // ── Document Paper Canvas (Matching Exact Sample PDF) ────
              Expanded(
                child: Container(
                  color: const Color(0xFFF1F5F9),
                  child: SingleChildScrollView(
                    padding: EdgeInsets.all(screenWidth < 450 ? 8 : 16),
                    child: Center(
                      child: Container(
                        width: double.infinity,
                        constraints: const BoxConstraints(maxWidth: 720),
                        padding: EdgeInsets.all(screenWidth < 450 ? 12 : 20),
                        decoration: BoxDecoration(
                          color: Colors.white,
                          borderRadius: BorderRadius.circular(12),
                          border: Border.all(color: const Color(0xFFE2E8F0)),
                          boxShadow: [
                            BoxShadow(
                              color: Colors.black.withAlpha(15),
                              blurRadius: 15,
                              offset: const Offset(0, 6),
                            ),
                          ],
                        ),
                        child: AnimatedBuilder(
                          animation: _tabController,
                          builder: (context, _) {
                            final isInstituteCopy = _tabController.index == 1;
                            return _buildInvoiceExactPaper(isInstituteCopy);
                          },
                        ),
                      ),
                    ),
                  ),
                ),
              ),

              // ── Action Footer (Responsive Wrap) ─────────────────────
              Container(
                padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 10),
                decoration: BoxDecoration(
                  color: AppColors.white,
                  borderRadius: BorderRadius.vertical(bottom: Radius.circular(AppDimens.radius2xl)),
                  border: Border(top: BorderSide(color: AppColors.grey200)),
                ),
                child: Wrap(
                  alignment: WrapAlignment.spaceBetween,
                  crossAxisAlignment: WrapCrossAlignment.center,
                  spacing: 8,
                  runSpacing: 8,
                  children: [
                    // Send Invoice button opens dispatch channels menu
                    ElevatedButton.icon(
                      onPressed: () => _showDispatchChannelMenu(context),
                      style: ElevatedButton.styleFrom(
                        backgroundColor: const Color(0xFF16A34A),
                        foregroundColor: Colors.white,
                        elevation: 0,
                        padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 10),
                        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(8)),
                      ),
                      icon: const Icon(Icons.send_rounded, size: 16),
                      label: Text(
                        isAr ? 'إرسال الفاتورة' : 'Send Invoice',
                        style: const TextStyle(fontWeight: FontWeight.bold, fontSize: 12),
                      ),
                    ),

                    // Print / PDF Button
                    ElevatedButton.icon(
                      onPressed: _isGeneratingPdf ? null : _printOrDownloadPdf,
                      style: ElevatedButton.styleFrom(
                        backgroundColor: AppColors.navy,
                        foregroundColor: Colors.white,
                        padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 10),
                        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(8)),
                        elevation: 0,
                      ),
                      icon: _isGeneratingPdf
                          ? const SizedBox(width: 14, height: 14, child: CircularProgressIndicator(strokeWidth: 2, color: Colors.white))
                          : const Icon(Icons.print_rounded, size: 16),
                      label: Text(
                        isAr ? 'طباعة / تصدير PDF' : 'Print / Export PDF',
                        style: const TextStyle(fontWeight: FontWeight.bold, fontSize: 12),
                      ),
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

  // ─── Exact Replica of Sample PDFs (Responsive Flutter UI) ─────────────────

  Widget _buildInvoiceExactPaper(bool isInstituteCopy) {
    final data = _invoiceData;
    final country = widget.country;
    final countryName = country != null
        ? country.nameEn
        : (widget.enrollment.countryName.isNotEmpty ? widget.enrollment.countryName : 'Philippines');

    final isPhil = countryName.toLowerCase().contains('philip');
    final invoiceDateFormatted = DateFormat('dd-MM-yyyy').format(data.invoiceDate);

    return Directionality(
      textDirection: TextDirection.ltr,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          // ─── 1. Header ─────────────────────────────────────────────
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              // Logo & Title
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Row(
                      children: const [
                        Text('GO ', style: TextStyle(fontSize: 22, fontWeight: FontWeight.w900, color: Color(0xFF1B2A4A), letterSpacing: 0.5)),
                        Text('directly', style: TextStyle(fontSize: 22, fontWeight: FontWeight.bold, color: Color(0xFFE8573A))),
                      ],
                    ),
                    const SizedBox(height: 2),
                    const Text('Payment Invoice', style: TextStyle(fontSize: 18, fontWeight: FontWeight.bold, color: Color(0xFF0F172A))),
                    const SizedBox(height: 2),
                    Text(
                      isInstituteCopy
                          ? 'Please keep an electronic or paper copy of this invoice for your records.'
                          : 'Please keep an electronic or paper copy of this invoice for your records.',
                      style: const TextStyle(fontSize: 10, color: Color(0xFF64748B)),
                    ),
                  ],
                ),
              ),
              const SizedBox(width: 8),
              // Copy Badge & Destination Tag
              Column(
                crossAxisAlignment: CrossAxisAlignment.end,
                children: [
                  Container(
                    padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
                    decoration: BoxDecoration(
                      color: isInstituteCopy ? const Color(0xFF1B2A4A) : const Color(0xFFE8573A),
                      borderRadius: BorderRadius.circular(4),
                    ),
                    child: Text(
                      isInstituteCopy ? 'INSTITUTE COPY' : 'STUDENT COPY',
                      style: const TextStyle(color: Colors.white, fontSize: 11, fontWeight: FontWeight.bold, letterSpacing: 0.5),
                    ),
                  ),
                  const SizedBox(height: 4),
                  Text(
                    isInstituteCopy
                        ? 'SAMPLE - ${countryName.toUpperCase()} INSTITUTE'
                        : '${countryName.toUpperCase()} INSTITUTE',
                    style: const TextStyle(fontSize: 9, fontWeight: FontWeight.bold, color: Color(0xFF64748B)),
                  ),
                ],
              ),
            ],
          ),

          const SizedBox(height: 12),

          // ─── 2. Metadata Box 2-Column Grid ────────────────────────
          Container(
            decoration: BoxDecoration(
              color: const Color(0xFFF8FAFC),
              borderRadius: BorderRadius.circular(6),
              border: Border.all(color: const Color(0xFFCBD5E1), width: 0.8),
            ),
            child: Column(
              children: [
                Padding(
                  padding: const EdgeInsets.all(10),
                  child: LayoutBuilder(
                    builder: (context, constraints) {
                      final isNarrow = constraints.maxWidth < 460;
                      if (isNarrow) {
                        return Column(
                          children: [
                            _buildMetaRowUi('Invoice No :', data.invoiceNo),
                            _buildMetaRowUi('Invoice Date :', invoiceDateFormatted),
                            _buildMetaRowUi('Billed To :', isInstituteCopy ? data.instituteName : data.studentName),
                            _buildMetaRowUi('Student Name :', data.studentName),
                            _buildMetaRowUi('Student ID :', data.studentId),
                            _buildMetaRowUi('Country of Residence :', data.countryOfResidence),
                            _buildMetaRowUi('Location :', data.location),
                            _buildMetaRowUi('Course :', data.courseName),
                            _buildMetaRowUi('Duration :', data.duration),
                            _buildMetaRowUi('Accommodation :', data.accommodation),
                            _buildMetaRowUi('Promotion :', data.promotion),
                            _buildMetaRowUi('Start Date :', data.startDate),
                            if (isInstituteCopy) _buildMetaRowUi('End Date :', data.endDate),
                            _buildMetaRowUi('Passport ID :', data.passportNumber),
                          ],
                        );
                      }
                      return Row(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Expanded(
                            child: Column(
                              children: [
                                _buildMetaRowUi('Invoice No :', data.invoiceNo),
                                if (isInstituteCopy) ...[
                                  _buildMetaRowUi('Invoice Date :', invoiceDateFormatted),
                                  _buildMetaRowUi('Billed To :', data.instituteName),
                                  _buildMetaRowUi('Student Name :', data.studentName),
                                  _buildMetaRowUi('Student ID :', data.studentId),
                                  _buildMetaRowUi('Country of Residence :', data.countryOfResidence),
                                  _buildMetaRowUi('Location :', data.location),
                                  _buildMetaRowUi('Course :', data.courseName),
                                ] else ...[
                                  _buildMetaRowUi('Billed To :', data.studentName),
                                  _buildMetaRowUi('Country of Residence :', data.countryOfResidence),
                                  _buildMetaRowUi('Location :', data.location),
                                  _buildMetaRowUi('Promotion :', data.promotion),
                                  _buildMetaRowUi('End Date :', data.endDate),
                                ],
                              ],
                            ),
                          ),
                          const SizedBox(width: 14),
                          Expanded(
                            child: Column(
                              children: [
                                if (isInstituteCopy) ...[
                                  _buildMetaRowUi('Duration :', data.duration),
                                  _buildMetaRowUi('Accommodation :', data.accommodation),
                                  _buildMetaRowUi('Promotion :', data.promotion),
                                  _buildMetaRowUi('Start Date :', data.startDate),
                                  _buildMetaRowUi('End Date :', data.endDate),
                                ] else ...[
                                  _buildMetaRowUi('Invoice Date :', invoiceDateFormatted),
                                  _buildMetaRowUi('Student ID :', data.studentId),
                                  _buildMetaRowUi('Passport ID :', data.passportNumber),
                                  _buildMetaRowUi('Institute :', data.instituteName),
                                  _buildMetaRowUi('Course :', data.courseName),
                                  _buildMetaRowUi('Duration :', data.duration),
                                  _buildMetaRowUi('Accommodation :', data.accommodation),
                                  _buildMetaRowUi('Start Date :', data.startDate),
                                ],
                              ],
                            ),
                          ),
                        ],
                      );
                    },
                  ),
                ),
                Container(
                  width: double.infinity,
                  padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 5),
                  decoration: const BoxDecoration(
                    color: Color(0xFFF1F5F9),
                    border: Border(top: BorderSide(color: Color(0xFFCBD5E1), width: 0.6)),
                  ),
                  child: Text(
                    isInstituteCopy
                        ? 'Commission is calculated according to the agency agreement between Go Directly and the institute.'
                        : 'Important: The Special Study Permit and visa extension are processed by the institute after arrival.',
                    style: TextStyle(
                      fontSize: 9.5,
                      color: const Color(0xFF475569),
                      fontStyle: FontStyle.italic,
                      fontWeight: isInstituteCopy ? FontWeight.bold : FontWeight.normal,
                    ),
                  ),
                ),
              ],
            ),
          ),

          const SizedBox(height: 12),

          // ─── 3. Table 1: Course & Service Fees ───────────────────
          Container(
            decoration: BoxDecoration(
              borderRadius: BorderRadius.circular(6),
              border: Border.all(color: const Color(0xFFCBD5E1), width: 0.8),
            ),
            child: Column(
              children: [
                _buildTableHeaderRow(['Course & Service Fees', 'Paid To / When', 'Amount']),
                ...data.feeItems.map((item) => _buildTableRowExact(
                      item.name,
                      item.paidTo,
                      '${data.currency} ${item.amount.toStringAsFixed(2)}',
                    )),
                _buildTableRowExact(
                  'Subtotal',
                  '',
                  '${data.currency} ${data.subtotal.toStringAsFixed(2)}',
                  isBold: true,
                ),
                ...data.discountItems.map((item) => _buildTableRowExact(
                      item.name,
                      item.paidTo,
                      '- ${data.currency} ${item.amount.toStringAsFixed(2)}',
                      isDiscount: true,
                    )),
                _buildBannerRow(
                  isInstituteCopy
                      ? 'TOTAL PAYABLE BY STUDENT (same as student copy)'
                      : 'TOTAL PAYABLE NOW',
                  '${data.currency} ${data.totalPayableByStudent.toStringAsFixed(2)}',
                ),
              ],
            ),
          ),

          const SizedBox(height: 12),

          // ─── 4. Table 2: Commission Table (INSTITUTE COPY ONLY) ────
          if (isInstituteCopy) ...[
            Container(
              decoration: BoxDecoration(
                borderRadius: BorderRadius.circular(6),
                border: Border.all(color: const Color(0xFFCBD5E1), width: 0.8),
              ),
              child: Column(
                children: [
                  _buildTableHeaderRow(['Commission Due to Go Directly (in addition to the student\'s total)', 'Paid By', 'Amount']),
                  _buildTableRowExact(
                    data.commissionDescription,
                    data.commissionPaidBy,
                    '${data.currency} ${data.commissionAmount.toStringAsFixed(2)}',
                  ),
                  _buildBannerRowCustom(
                    'TOTAL COMMISSION DUE TO GO DIRECTLY',
                    '${data.currency} ${data.commissionAmount.toStringAsFixed(2)}',
                    const Color(0xFF991B1B), // Crimson red banner
                  ),
                ],
              ),
            ),
            const SizedBox(height: 12),
          ],

          // ─── 5. Table 3: Local Fees (paid on arrival) ────────────
          if (data.localFeeItems.isNotEmpty) ...[
            Container(
              decoration: BoxDecoration(
                borderRadius: BorderRadius.circular(6),
                border: Border.all(color: const Color(0xFFCBD5E1), width: 0.8),
              ),
              child: Column(
                children: [
                  if (isPhil) ...[
                    _buildTable4HeaderRow(['Local Fees (paid in PHP on arrival)', 'Paid To / When', 'Approx. USD', 'Amount (PHP)']),
                    ...data.localFeeItems.map((item) => _buildTable4RowExact(
                          item.name,
                          item.paidTo,
                          item.approxUsd > 0 ? 'USD ${item.approxUsd.toStringAsFixed(2)}' : '-',
                          'PHP ${item.localAmount.toStringAsFixed(2)}',
                        )),
                    _buildTable4RowExact(
                      'Total Local Fees',
                      '',
                      'USD ${data.totalLocalFeesUsd.toStringAsFixed(2)}',
                      'PHP ${data.totalLocalFees.toStringAsFixed(2)}',
                      isBold: true,
                    ),
                    _buildBannerRow(
                      'ESTIMATED GRAND TOTAL (Payable now + approx. local fees)',
                      'USD ${data.estimatedGrandTotal.toStringAsFixed(2)}',
                    ),
                  ] else ...[
                    _buildTableHeaderRow(['Paid on Arrival (${data.localCurrencyCode})', 'Paid To / When', 'Amount']),
                    ...data.localFeeItems.map((item) => _buildTableRowExact(
                          item.name,
                          item.paidTo,
                          '${data.localCurrencyCode} ${item.localAmount.toStringAsFixed(2)}',
                        )),
                    _buildBannerRow(
                      'Total Paid on Arrival',
                      '${data.localCurrencyCode} ${data.totalLocalFees.toStringAsFixed(2)}',
                    ),
                  ],
                ],
              ),
            ),
            if (isPhil)
              Padding(
                padding: const EdgeInsets.only(top: 3, left: 2),
                child: Text(
                  'Exchange rate used for estimate: 1 ${data.currency} = ${data.exchangeRate.toStringAsFixed(2)} ${data.localCurrencyCode} (approximate live rate, for guidance only). Local fees are paid in ${data.localCurrencyCode} at the institute and may change.',
                  style: const TextStyle(fontSize: 9, color: Color(0xFF64748B)),
                ),
              ),
            const SizedBox(height: 12),
          ],

          // ─── 6. Payment Methods & Seal / Stamp ───────────────────
          LayoutBuilder(
            builder: (context, constraints) {
              final isNarrow = constraints.maxWidth < 520;
              final paymentCard = Container(
                padding: const EdgeInsets.all(10),
                decoration: BoxDecoration(
                  color: const Color(0xFFF8FAFC),
                  borderRadius: BorderRadius.circular(6),
                  border: Border.all(color: const Color(0xFFCBD5E1), width: 0.8),
                ),
                child: isInstituteCopy
                    ? Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          const Text('Commission Payment :', style: TextStyle(fontSize: 10.5, fontWeight: FontWeight.bold, color: Color(0xFF1B2A4A))),
                          const SizedBox(height: 3),
                          Text(
                            'Please transfer the total commission above to Go Directly\'s account below within ${data.commissionDueDays} days of the student\'s start date.',
                            style: const TextStyle(fontSize: 9.5, color: Color(0xFF0F172A)),
                          ),
                          const SizedBox(height: 4),
                          Text('Bank Name : ${data.commissionBankName}', style: const TextStyle(fontSize: 9, color: Color(0xFF334155))),
                          Text('Beneficiary Name : ${data.commissionBeneficiary}', style: const TextStyle(fontSize: 9, fontWeight: FontWeight.bold, color: Color(0xFF0F172A))),
                          Text('Account Number : ${data.commissionAccountNo}', style: const TextStyle(fontSize: 9, color: Color(0xFF334155))),
                          Text('Swift Code : ${data.commissionSwift} • Branch : ${data.commissionBranch}', style: const TextStyle(fontSize: 9, color: Color(0xFF334155))),
                        ],
                      )
                    : Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          const Text('Payment Methods :', style: TextStyle(fontSize: 10.5, fontWeight: FontWeight.bold, color: Color(0xFF1B2A4A))),
                          const SizedBox(height: 3),
                          if (data.paymentMethod == 'institute_bank' && data.instituteBankDetails != null && data.instituteBankDetails!.bankName.isNotEmpty) ...[
                            Text('Direct Institute Bank Transfer (${data.instituteBankDetails!.bankName}):', style: const TextStyle(fontSize: 9.5, fontWeight: FontWeight.bold, color: Color(0xFF0F172A))),
                            const SizedBox(height: 3),
                            Text('Bank Name : ${data.instituteBankDetails!.bankName}', style: const TextStyle(fontSize: 9, color: Color(0xFF334155))),
                            if (data.instituteBankDetails!.beneficiaryName.isNotEmpty)
                              Text('Beneficiary Name : ${data.instituteBankDetails!.beneficiaryName}', style: const TextStyle(fontSize: 9, fontWeight: FontWeight.bold, color: Color(0xFF0F172A))),
                            if (data.instituteBankDetails!.accountNumber.isNotEmpty)
                              Text('Account Number : ${data.instituteBankDetails!.accountNumber}', style: const TextStyle(fontSize: 9, color: Color(0xFF334155))),
                            if (data.instituteBankDetails!.iban.isNotEmpty)
                              Text('IBAN : ${data.instituteBankDetails!.iban}', style: const TextStyle(fontSize: 9, color: Color(0xFF334155))),
                            if (data.instituteBankDetails!.swiftCode.isNotEmpty)
                              Text('Swift Code : ${data.instituteBankDetails!.swiftCode}', style: const TextStyle(fontSize: 9, color: Color(0xFF334155))),
                            if (data.instituteBankDetails!.branch.isNotEmpty)
                              Text('Branch : ${data.instituteBankDetails!.branch}', style: const TextStyle(fontSize: 9, color: Color(0xFF334155))),
                            if (data.instituteBankDetails!.onlinePaymentLink.isNotEmpty)
                              Text('Online Payment : ${data.instituteBankDetails!.onlinePaymentLink}', style: const TextStyle(fontSize: 9, color: Color(0xFF0284C7))),
                            if (data.instituteBankDetails!.otherPaymentMethods.isNotEmpty)
                              Text('Other Payment Channels : ${data.instituteBankDetails!.otherPaymentMethods}', style: const TextStyle(fontSize: 9, color: Color(0xFF334155))),
                            if (data.instituteBankDetails!.notes.isNotEmpty)
                              Padding(
                                padding: const EdgeInsets.only(top: 2),
                                child: Text(
                                  'Payment Notes : ${data.instituteBankDetails!.notes}',
                                  style: const TextStyle(fontSize: 9, fontWeight: FontWeight.bold, color: Color(0xFFB45309)),
                                ),
                              ),
                          ] else if (data.paymentMethod.startsWith('method:') && data.instituteBankDetails != null) ...[
                            Text('Official Payment Method: ${data.paymentMethod.substring(7)}', style: const TextStyle(fontSize: 9.5, fontWeight: FontWeight.bold, color: Color(0xFF0F172A))),
                            const SizedBox(height: 3),
                            if ((data.instituteBankDetails!.additionalPaymentMethods[data.paymentMethod.substring(7)] ?? '').isNotEmpty)
                              Text('Payment Details / Account : ${data.instituteBankDetails!.additionalPaymentMethods[data.paymentMethod.substring(7)]!}', style: const TextStyle(fontSize: 9.5, color: Color(0xFF0284C7), fontWeight: FontWeight.bold)),
                            if (data.instituteBankDetails!.beneficiaryName.isNotEmpty)
                              Text('Beneficiary Name : ${data.instituteBankDetails!.beneficiaryName}', style: const TextStyle(fontSize: 9, color: Color(0xFF334155))),
                            if (data.instituteBankDetails!.notes.isNotEmpty)
                              Padding(
                                padding: const EdgeInsets.only(top: 2),
                                child: Text(
                                  'Payment Notes : ${data.instituteBankDetails!.notes}',
                                  style: const TextStyle(fontSize: 9, fontWeight: FontWeight.bold, color: Color(0xFFB45309)),
                                ),
                              ),
                            if (data.instituteBankDetails!.bankName.isNotEmpty)
                              Padding(
                                padding: const EdgeInsets.only(top: 2),
                                child: Text('Alternative Institute Bank: ${data.instituteBankDetails!.bankName}', style: const TextStyle(fontSize: 8.5, color: Color(0xFF64748B))),
                              ),
                          ] else if (data.paymentMethod == 'online_link' && data.instituteBankDetails != null && data.instituteBankDetails!.onlinePaymentLink.isNotEmpty) ...[
                            const Text('Direct Online Payment Gateway:', style: TextStyle(fontSize: 9.5, fontWeight: FontWeight.bold, color: Color(0xFF0F172A))),
                            const SizedBox(height: 3),
                            Text('Payment Link: ${data.instituteBankDetails!.onlinePaymentLink}', style: const TextStyle(fontSize: 9.5, color: Color(0xFF0284C7), fontWeight: FontWeight.bold)),
                            if (data.instituteBankDetails!.otherPaymentMethods.isNotEmpty)
                              Text('Other Payment Channels : ${data.instituteBankDetails!.otherPaymentMethods}', style: const TextStyle(fontSize: 9, color: Color(0xFF334155))),
                            if (data.instituteBankDetails!.notes.isNotEmpty)
                              Padding(
                                padding: const EdgeInsets.only(top: 2),
                                child: Text(
                                  'Payment Notes : ${data.instituteBankDetails!.notes}',
                                  style: const TextStyle(fontSize: 9, fontWeight: FontWeight.bold, color: Color(0xFFB45309)),
                                ),
                              ),
                          ] else ...[
                            const Text('1. Online payment (Visa / Mastercard): www.godirectly.com/pay', style: TextStyle(fontSize: 9.5, color: Color(0xFF0F172A))),
                            const Text('2. Bank transfer to the account below:', style: TextStyle(fontSize: 9.5, color: Color(0xFF0F172A))),
                            const SizedBox(height: 3),
                            Text('Bank Name : ${data.commissionBankName}', style: const TextStyle(fontSize: 9, color: Color(0xFF334155))),
                            Text('Beneficiary Name : ${data.commissionBeneficiary}', style: const TextStyle(fontSize: 9, fontWeight: FontWeight.bold, color: Color(0xFF0F172A))),
                            Text('Account Number : ${data.commissionAccountNo}', style: const TextStyle(fontSize: 9, color: Color(0xFF334155))),
                            Text('Swift Code : ${data.commissionSwift} • Branch : ${data.commissionBranch}', style: const TextStyle(fontSize: 9, color: Color(0xFF334155))),
                            if (data.instituteBankDetails != null && data.instituteBankDetails!.notes.isNotEmpty)
                              Padding(
                                padding: const EdgeInsets.only(top: 2),
                                child: Text('Notes : ${data.instituteBankDetails!.notes}', style: const TextStyle(fontSize: 9, color: Color(0xFFB45309))),
                              ),
                          ],
                        ],
                      ),
              );

              final stampCard = Column(
                children: [
                  Container(
                    width: 78,
                    height: 78,
                    decoration: BoxDecoration(
                      shape: BoxShape.circle,
                      border: Border.all(color: const Color(0xFF1B2A4A), width: 2),
                    ),
                    child: Container(
                      margin: const EdgeInsets.all(3),
                      decoration: BoxDecoration(
                        shape: BoxShape.circle,
                        border: Border.all(color: const Color(0xFF1B2A4A), width: 1),
                      ),
                      child: const Center(
                        child: Column(
                          mainAxisAlignment: MainAxisAlignment.center,
                          children: [
                            Text('GO DIRECTLY', style: TextStyle(fontSize: 8, fontWeight: FontWeight.bold, color: Color(0xFF1B2A4A))),
                            Text('★ APPROVED ★', style: TextStyle(fontSize: 7, fontWeight: FontWeight.bold, color: Color(0xFFE8573A))),
                            Text('OFFICIAL SEAL', style: TextStyle(fontSize: 6.5, color: Color(0xFF1B2A4A))),
                          ],
                        ),
                      ),
                    ),
                  ),
                  const SizedBox(height: 3),
                  const Text('Authorized Stamp & Signature', style: TextStyle(fontSize: 9, fontWeight: FontWeight.bold, color: Color(0xFF64748B))),
                  Container(width: 100, height: 1, color: const Color(0xFFCBD5E1), margin: const EdgeInsets.symmetric(vertical: 2)),
                ],
              );

              if (isNarrow) {
                return Column(
                  children: [
                    paymentCard,
                    const SizedBox(height: 10),
                    stampCard,
                  ],
                );
              }

              return Row(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Expanded(flex: 6, child: paymentCard),
                  const SizedBox(width: 12),
                  Expanded(flex: 4, child: stampCard),
                ],
              );
            },
          ),

          const SizedBox(height: 10),

          // ─── 7. Notes ─────────────────────────────────────────────
          Container(
            padding: const EdgeInsets.all(8),
            decoration: BoxDecoration(
              color: const Color(0xFFF1F5F9),
              borderRadius: BorderRadius.circular(6),
              border: Border.all(color: const Color(0xFFCBD5E1), width: 0.6),
            ),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                const Text('Notes :', style: TextStyle(fontSize: 10, fontWeight: FontWeight.bold, color: Color(0xFF1B2A4A))),
                const SizedBox(height: 3),
                if (isInstituteCopy)
                  ...data.instituteNotes.map((n) => Padding(
                        padding: const EdgeInsets.symmetric(vertical: 1),
                        child: Text('• $n', style: const TextStyle(fontSize: 9, color: Color(0xFF334155))),
                      ))
                else ...[
                  ...data.studentNotes.map((n) => Padding(
                        padding: const EdgeInsets.symmetric(vertical: 1),
                        child: Text('• $n', style: const TextStyle(fontSize: 9, color: Color(0xFF334155))),
                      )),
                  if (data.instituteBankDetails != null && data.instituteBankDetails!.notes.isNotEmpty)
                    Padding(
                      padding: const EdgeInsets.symmetric(vertical: 1.5),
                      child: Text(
                        '• Bank Wire / Transfer Instruction: ${data.instituteBankDetails!.notes}',
                        style: const TextStyle(fontSize: 9, fontWeight: FontWeight.bold, color: Color(0xFF9A3412)),
                      ),
                    ),
                  if (data.instituteBankDetails != null && data.instituteBankDetails!.otherPaymentMethods.isNotEmpty)
                    Padding(
                      padding: const EdgeInsets.symmetric(vertical: 1),
                      child: Text(
                        '• Alternative Payment Methods Available: ${data.instituteBankDetails!.otherPaymentMethods}',
                        style: const TextStyle(fontSize: 9, color: Color(0xFF334155)),
                      ),
                    ),
                ],
              ],
            ),
          ),

          const SizedBox(height: 10),

          // ─── 8. Footer ────────────────────────────────────────────
          Container(
            padding: const EdgeInsets.only(top: 6),
            decoration: const BoxDecoration(
              border: Border(top: BorderSide(color: Color(0xFFCBD5E1), width: 0.8)),
            ),
            child: Wrap(
              alignment: WrapAlignment.spaceBetween,
              crossAxisAlignment: WrapCrossAlignment.center,
              spacing: 8,
              runSpacing: 4,
              children: [
                Text('${_invoiceData.companyName} • ${_invoiceData.companyAddress}', style: const TextStyle(fontSize: 8.5, fontWeight: FontWeight.bold, color: Color(0xFF0F172A))),
                Text(
                  isInstituteCopy ? '${_invoiceData.companyPartnershipEmail} • ${_invoiceData.companyWebsite}' : '${_invoiceData.companyEmail} • ${_invoiceData.companyWebsite}',
                  style: const TextStyle(fontSize: 8.5, color: Color(0xFF64748B)),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }

  // ─── Helper Row Builders ──────────────────────────────────────────────────

  Widget _buildMetaRowUi(String label, String value) {
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 2),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          SizedBox(
            width: 115,
            child: Text(
              label,
              style: const TextStyle(fontSize: 9.5, color: Color(0xFF64748B), fontWeight: FontWeight.bold),
            ),
          ),
          Expanded(
            child: Text(
              value,
              style: const TextStyle(fontSize: 10, color: Color(0xFF0F172A), fontWeight: FontWeight.bold),
              overflow: TextOverflow.ellipsis,
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildTableHeaderRow(List<String> titles) {
    return Container(
      color: const Color(0xFFF1F5F9),
      padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 6),
      child: Row(
        children: [
          Expanded(flex: 5, child: Text(titles[0], style: const TextStyle(fontSize: 10, fontWeight: FontWeight.bold, color: Color(0xFF1E1B4B)))),
          Expanded(flex: 3, child: Text(titles[1], style: const TextStyle(fontSize: 10, fontWeight: FontWeight.bold, color: Color(0xFF1E1B4B)))),
          Expanded(flex: 2, child: Text(titles[2], textAlign: TextAlign.right, style: const TextStyle(fontSize: 10, fontWeight: FontWeight.bold, color: Color(0xFF1E1B4B)))),
        ],
      ),
    );
  }

  Widget _buildTableRowExact(String item, String paidTo, String amount, {bool isBold = false, bool isDiscount = false}) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4.5),
      decoration: const BoxDecoration(
        border: Border(top: BorderSide(color: Color(0xFFE2E8F0), width: 0.5)),
      ),
      child: Row(
        children: [
          Expanded(
            flex: 5,
            child: Text(
              item,
              style: TextStyle(
                fontSize: 9.5,
                fontWeight: isBold ? FontWeight.bold : FontWeight.normal,
                color: isDiscount ? const Color(0xFFE8573A) : const Color(0xFF0F172A),
              ),
              overflow: TextOverflow.ellipsis,
            ),
          ),
          Expanded(
            flex: 3,
            child: Text(paidTo, style: const TextStyle(fontSize: 9, color: Color(0xFF64748B)), overflow: TextOverflow.ellipsis),
          ),
          Expanded(
            flex: 2,
            child: Text(
              amount,
              textAlign: TextAlign.right,
              style: TextStyle(
                fontSize: 9.5,
                fontWeight: isBold ? FontWeight.bold : FontWeight.normal,
                color: isDiscount ? const Color(0xFFE8573A) : const Color(0xFF0F172A),
              ),
              overflow: TextOverflow.ellipsis,
              maxLines: 1,
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildTable4HeaderRow(List<String> titles) {
    return Container(
      color: const Color(0xFFF1F5F9),
      padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 6),
      child: Row(
        children: [
          Expanded(flex: 5, child: Text(titles[0], style: const TextStyle(fontSize: 10, fontWeight: FontWeight.bold, color: Color(0xFF1E1B4B)), overflow: TextOverflow.ellipsis, maxLines: 1)),
          Expanded(flex: 3, child: Text(titles[1], style: const TextStyle(fontSize: 10, fontWeight: FontWeight.bold, color: Color(0xFF1E1B4B)), overflow: TextOverflow.ellipsis, maxLines: 1)),
          Expanded(flex: 2, child: Text(titles[2], textAlign: TextAlign.right, style: const TextStyle(fontSize: 10, fontWeight: FontWeight.bold, color: Color(0xFF1E1B4B)), overflow: TextOverflow.ellipsis, maxLines: 1)),
          Expanded(flex: 2, child: Text(titles[3], textAlign: TextAlign.right, style: const TextStyle(fontSize: 10, fontWeight: FontWeight.bold, color: Color(0xFF1E1B4B)), overflow: TextOverflow.ellipsis, maxLines: 1)),
        ],
      ),
    );
  }

  Widget _buildTable4RowExact(String item, String paidTo, String approxUsd, String amount, {bool isBold = false}) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4.5),
      decoration: const BoxDecoration(
        border: Border(top: BorderSide(color: Color(0xFFE2E8F0), width: 0.5)),
      ),
      child: Row(
        children: [
          Expanded(
            flex: 5,
            child: Text(
              item,
              style: TextStyle(fontSize: 9.5, fontWeight: isBold ? FontWeight.bold : FontWeight.normal, color: const Color(0xFF0F172A)),
              overflow: TextOverflow.ellipsis,
              maxLines: 1,
            ),
          ),
          Expanded(
            flex: 3,
            child: Text(paidTo, style: const TextStyle(fontSize: 9, color: Color(0xFF64748B)), overflow: TextOverflow.ellipsis, maxLines: 1),
          ),
          Expanded(
            flex: 2,
            child: Text(approxUsd, textAlign: TextAlign.right, style: const TextStyle(fontSize: 9, color: Color(0xFF64748B)), overflow: TextOverflow.ellipsis, maxLines: 1),
          ),
          Expanded(
            flex: 2,
            child: Text(
              amount,
              textAlign: TextAlign.right,
              style: TextStyle(fontSize: 9.5, fontWeight: isBold ? FontWeight.bold : FontWeight.normal, color: const Color(0xFF0F172A)),
              overflow: TextOverflow.ellipsis,
              maxLines: 1,
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildBannerRow(String title, String amount) {
    return _buildBannerRowCustom(title, amount, const Color(0xFF1E1B4B));
  }

  Widget _buildBannerRowCustom(String title, String amount, Color color) {
    return Container(
      color: color,
      padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 6),
      child: Row(
        mainAxisAlignment: MainAxisAlignment.spaceBetween,
        children: [
          Expanded(
            child: Text(
              title,
              style: const TextStyle(fontSize: 9.5, fontWeight: FontWeight.bold, color: Colors.white),
              overflow: TextOverflow.ellipsis,
            ),
          ),
          const SizedBox(width: 6),
          Flexible(
            child: Text(
              amount,
              style: const TextStyle(fontSize: 10.5, fontWeight: FontWeight.bold, color: Colors.white),
              textAlign: TextAlign.right,
              overflow: TextOverflow.ellipsis,
              maxLines: 1,
            ),
          ),
        ],
      ),
    );
  }
}
