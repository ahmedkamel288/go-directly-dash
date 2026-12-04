import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:intl/intl.dart' hide TextDirection;
import 'package:printing/printing.dart';
import 'package:url_launcher/url_launcher.dart';

import 'package:go_directly_dash/core/theme/theme.dart';
import 'package:go_directly_dash/core/localization/app_localizations.dart';
import 'package:go_directly_dash/features/enrollment/data/models/enrollment_model.dart';
import 'package:go_directly_dash/features/enrollment/data/repositories/enrollment_repository.dart';
import 'package:go_directly_dash/features/institutes/data/models/institute_model.dart';
import 'package:go_directly_dash/features/countries/data/models/country_model.dart';
import '../services/invoice_pdf_service.dart';
import '../services/resend_email_service.dart';
import 'invoice_preview_dialog.dart';
import 'package:go_directly_dash/features/settings/data/models/company_info_model.dart';
import 'package:go_directly_dash/features/settings/data/repositories/company_info_repository.dart';

/// Shows the smart Approval & Communication Dispatch Dialog
void showApprovalDispatchDialog(
  BuildContext context, {
  required EnrollmentModel enrollment,
  InstituteModel? institute,
  CountryModel? country,
  required VoidCallback onApproved,
}) {
  showDialog(
    context: context,
    barrierDismissible: true,
    builder: (ctx) => _ApprovalDispatchDialog(
      enrollment: enrollment,
      institute: institute,
      country: country,
      onApproved: onApproved,
    ),
  );
}

class _ApprovalDispatchDialog extends ConsumerStatefulWidget {
  final EnrollmentModel enrollment;
  final InstituteModel? institute;
  final CountryModel? country;
  final VoidCallback onApproved;

  const _ApprovalDispatchDialog({
    required this.enrollment,
    this.institute,
    this.country,
    required this.onApproved,
  });

  @override
  ConsumerState<_ApprovalDispatchDialog> createState() => _ApprovalDispatchDialogState();
}

class _ApprovalDispatchDialogState extends ConsumerState<_ApprovalDispatchDialog> {
  // 'whatsapp' | 'email' | 'direct'
  String _selectedChannel = 'whatsapp';

  // 'institute_bank' | 'online_link'
  String _selectedPaymentMethod = 'institute_bank';
  
  // Selected contact or custom
  String? _selectedContactId;
  final _customPhoneController = TextEditingController();
  final _customEmailController = TextEditingController();
  bool _useCustomPhone = false;
  bool _useCustomEmail = false;
  bool _ccStudentEmail = true;

  bool _isProcessing = false;

  @override
  void initState() {
    super.initState();
    final inst = widget.institute;
    if (inst != null && inst.bankDetails != null) {
      final bank = inst.bankDetails!;
      if (bank.bankName.isNotEmpty) {
        _selectedPaymentMethod = 'institute_bank';
      } else if (bank.onlinePaymentLink.isNotEmpty) {
        _selectedPaymentMethod = 'online_link';
      } else if (bank.additionalPaymentMethods.isNotEmpty) {
        _selectedPaymentMethod = 'method:${bank.additionalPaymentMethods.keys.first}';
      } else {
        _selectedPaymentMethod = 'institute_bank';
      }
      if (inst.phoneContacts.isNotEmpty) {
        _selectedContactId = inst.primaryPhone?.id ?? inst.phoneContacts.first.id;
      } else if (inst.emailContacts.isNotEmpty) {
        _selectedChannel = 'email';
        _selectedContactId = inst.primaryEmail?.id ?? inst.emailContacts.first.id;
      } else {
        _useCustomPhone = true;
      }
    } else {
      _selectedPaymentMethod = 'institute_bank';
      _useCustomPhone = true;
      _useCustomEmail = true;
    }
  }

  @override
  void dispose() {
    _customPhoneController.dispose();
    _customEmailController.dispose();
    super.dispose();
  }

  String _getResolvedPhone() {
    if (_useCustomPhone) return _customPhoneController.text.trim();
    final inst = widget.institute;
    if (inst != null && _selectedContactId != null) {
      final c = inst.phoneContacts.where((element) => element.id == _selectedContactId).firstOrNull;
      if (c != null) return c.value;
    }
    return _customPhoneController.text.trim();
  }

  String _getResolvedEmail() {
    if (_useCustomEmail) return _customEmailController.text.trim();
    final inst = widget.institute;
    if (inst != null && _selectedContactId != null) {
      final c = inst.emailContacts.where((element) => element.id == _selectedContactId).firstOrNull;
      if (c != null) return c.value;
    }
    return _customEmailController.text.trim();
  }

  String _getPaymentMethodSummaryEn() {
    final inst = widget.institute;
    final bank = inst?.bankDetails;

    if (_selectedPaymentMethod.startsWith('method:') && bank != null) {
      final methodName = _selectedPaymentMethod.substring('method:'.length);
      final methodDetails = bank.additionalPaymentMethods[methodName] ?? '';
      final buffer = StringBuffer();
      buffer.writeln('OFFICIAL SETTLEMENT CHANNEL: $methodName');
      if (methodDetails.isNotEmpty) buffer.writeln('• Channel Details / Account: $methodDetails');
      if (bank.beneficiaryName.isNotEmpty) buffer.writeln('• Beneficiary: ${bank.beneficiaryName}');
      if (bank.notes.isNotEmpty) buffer.writeln('• Payment Notes: ${bank.notes}');
      return buffer.toString().trim();
    } else if (_selectedPaymentMethod == 'online_link' && bank != null && bank.onlinePaymentLink.isNotEmpty) {
      final buffer = StringBuffer();
      buffer.writeln('OFFICIAL ONLINE PAYMENT GATEWAY:');
      buffer.writeln('• Direct Payment Link: ${bank.onlinePaymentLink}');
      if (bank.otherPaymentMethods.isNotEmpty) buffer.writeln('• Other Channels: ${bank.otherPaymentMethods}');
      if (bank.notes.isNotEmpty) buffer.writeln('• Payment Notes: ${bank.notes}');
      return buffer.toString().trim();
    } else if (bank != null && bank.bankName.isNotEmpty) {
      final buffer = StringBuffer();
      buffer.writeln('OFFICIAL INSTITUTE BANK SETTLEMENT:');
      buffer.writeln('• Bank Name: ${bank.bankName}');
      if (bank.beneficiaryName.isNotEmpty) buffer.writeln('• Beneficiary: ${bank.beneficiaryName}');
      if (bank.accountNumber.isNotEmpty) buffer.writeln('• Account No: ${bank.accountNumber}');
      if (bank.iban.isNotEmpty) buffer.writeln('• IBAN: ${bank.iban}');
      if (bank.swiftCode.isNotEmpty) buffer.writeln('• SWIFT / BIC: ${bank.swiftCode}');
      if (bank.branch.isNotEmpty) buffer.writeln('• Branch: ${bank.branch}');
      if (bank.onlinePaymentLink.isNotEmpty) buffer.writeln('• Online Link: ${bank.onlinePaymentLink}');
      if (bank.notes.isNotEmpty) buffer.writeln('• Payment Notes & Terms: ${bank.notes}');
      return buffer.toString().trim();
    } else if (bank != null && bank.onlinePaymentLink.isNotEmpty) {
      return 'OFFICIAL ONLINE PAYMENT GATEWAY:\n${bank.onlinePaymentLink}';
    } else {
      return 'No official settlement details recorded for this institute yet.';
    }
  }

  String _generateWhatsAppMessage() {
    final companyInfo = ref.read(companyInfoStreamProvider).valueOrNull;
    final cName = companyInfo?.companyName.isNotEmpty == true ? companyInfo!.companyName : 'Go Directly Sdn. Bhd.';
    final cAddress = companyInfo?.address.isNotEmpty == true ? companyInfo!.address : 'Kuala Lumpur, Malaysia';
    final cEmail = companyInfo?.admissionsEmail.isNotEmpty == true 
        ? companyInfo!.admissionsEmail 
        : (companyInfo?.email.isNotEmpty == true ? companyInfo!.email : 'admissions@godirectly.com');
    final cWebsite = companyInfo?.website.isNotEmpty == true ? companyInfo!.website : 'www.godirectly.com';

    final enrollment = widget.enrollment;
    final student = enrollment.students.isNotEmpty ? enrollment.students.first : null;
    final instName = widget.institute?.nameEn.isNotEmpty == true
        ? widget.institute!.nameEn
        : (enrollment.instituteNameEn.isNotEmpty ? enrollment.instituteNameEn : enrollment.instituteNameAr);
    final paymentInfo = _getPaymentMethodSummaryEn();
    final dateStr = DateFormat('dd/MM/yyyy').format(enrollment.createdAt);

    return '''
🏛️ *OFFICIAL STUDENT PLACEMENT TRANSMITTAL* 🏛️
*$cName — International Education Agency*
Agency Dossier Ref: #GD-${enrollment.referenceNumber} | Date: $dateStr

Dear Admissions Directorate at *$instName*,

We are pleased to submit the official placement dossier and student enrollment for your esteemed institution:

📋 *STUDENT & PROGRAM SUMMARY:*
• Student Full Name: ${student?.name ?? "N/A"}
• Passport / ID: ${student != null && student.passportNumber.isNotEmpty ? student.passportNumber : "Attached in Dossier"}
• Nationality: ${student?.nationality ?? "N/A"}
• Selected Program: ${student?.courseType ?? "N/A"}
• Duration: ${student?.months ?? "N/A"}
• Proposed Intake: ${student?.startDate ?? "N/A"}
• Accommodation: ${enrollment.housingTitle ?? (enrollment.housingId ?? "Self-arranged")}

💳 *OFFICIAL SETTLEMENT ROUTE:*
$paymentInfo
• Estimated Total Payable: ${enrollment.totalEstimatedPrice?.toStringAsFixed(2) ?? "--"} ${enrollment.currency}

📄 *OFFICIAL DOCUMENTATION:*
The official registration invoice (*INSTITUTE COPY & STUDENT COPY*) has been issued and attached.

🎯 *ACTION REQUESTED:*
Kindly confirm receipt of this placement transmittal and proceed with issuing the official Letter of Acceptance (LOA) and student visa processing guidelines.

Admissions Directorate — $cName
$cAddress
Email: $cEmail
Web: $cWebsite
'''.trim();
  }

  String _generateEmailSubject() {
    final enrollment = widget.enrollment;
    final student = enrollment.students.isNotEmpty ? enrollment.students.first : null;
    final instName = widget.institute?.nameEn.isNotEmpty == true
        ? widget.institute!.nameEn
        : (enrollment.instituteNameEn.isNotEmpty ? enrollment.instituteNameEn : enrollment.instituteNameAr);
    return '[GO DIRECTLY] Official Placement & Invoice Dossier: ${student?.name ?? ""} (Ref: #GD-${enrollment.referenceNumber}) - $instName';
  }

  String _generateEmailBody() {
    final companyInfo = ref.read(companyInfoStreamProvider).valueOrNull;
    final cName = companyInfo?.companyName.isNotEmpty == true ? companyInfo!.companyName : 'Go Directly Sdn. Bhd.';
    final cAddress = companyInfo?.address.isNotEmpty == true ? companyInfo!.address : 'Kuala Lumpur, Malaysia';
    final cEmail = companyInfo?.admissionsEmail.isNotEmpty == true 
        ? companyInfo!.admissionsEmail 
        : (companyInfo?.email.isNotEmpty == true ? companyInfo!.email : 'admissions@godirectly.com');
    final cWebsite = companyInfo?.website.isNotEmpty == true ? companyInfo!.website : 'www.godirectly.com';

    final enrollment = widget.enrollment;
    final student = enrollment.students.isNotEmpty ? enrollment.students.first : null;
    final instName = widget.institute?.nameEn.isNotEmpty == true
        ? widget.institute!.nameEn
        : (enrollment.instituteNameEn.isNotEmpty ? enrollment.instituteNameEn : enrollment.instituteNameAr);
    final dateStr = DateFormat('dd/MM/yyyy').format(enrollment.createdAt);

    return '''
Dear Admissions Directorate at $instName,

Greetings from $cName, $cAddress.

We are pleased to officially submit the student placement and direct registration dossier for your esteemed institution.

==================================================
OFFICIAL STUDENT PLACEMENT DETAILS:
==================================================
• Agency Dossier Ref: GD-${enrollment.referenceNumber}
• Submission Date: $dateStr
• Student Full Name: ${student?.name ?? "N/A"}
• Passport / ID: ${student?.passportNumber ?? "Attached in documents"}
• Nationality: ${student?.nationality ?? "N/A"}
• Selected Course / Level: ${student?.courseType ?? "N/A"}
• Duration: ${student?.months ?? "N/A"}
• Proposed Intake Date: ${student?.startDate ?? "N/A"}
• Housing / Accommodation: ${enrollment.housingTitle ?? (enrollment.housingId ?? "Self-arranged")}
• Student Direct Email: ${enrollment.contactEmail}
• Student Phone / WhatsApp: ${enrollment.fullPhoneNumber}

==================================================
OFFICIAL INVOICING & SETTLEMENT ROUTE:
==================================================
The official registration invoice (INSTITUTE COPY & STUDENT COPY) has been validated by Go Directly.
Total Estimated Payable: ${enrollment.totalEstimatedPrice?.toStringAsFixed(2) ?? "--"} ${enrollment.currency}

${_getPaymentMethodSummaryEn()}

==================================================
ACTION REQUESTED:
==================================================
Kindly acknowledge receipt of this dossier and proceed with issuing the official Letter of Acceptance (LOA) and student visa placement guidelines.

For institutional inquiries, reply directly to this dispatch or contact our placement coordinators.

Best regards,

Go Directly Admissions & Placement Team
$cName
$cAddress
Email: $cEmail
Website: $cWebsite
'''.trim();
  }

  Future<void> _processApprovalAndDispatch() async {
    setState(() => _isProcessing = true);

    try {
      // 1. Update Firestore status to 'approved'
      await ref.read(enrollmentsRepositoryProvider).updateStatus(widget.enrollment.id, 'approved');
      widget.onApproved();

      // 2. Dispatch according to selected channel
      if (_selectedChannel == 'whatsapp') {
        final phone = _getResolvedPhone();

        // 1) Automatically generate and download the official PDF file directly to user's computer
        try {
          final filename = 'Invoice_Institute_${widget.enrollment.referenceNumber}.pdf';
          final pdfBytes = await InvoicePdfService.generateInstituteCopyBytes(
            enrollment: widget.enrollment,
            institute: widget.institute,
            country: widget.country,
            invoiceData: null,
            isArabic: false,
          );
          await Printing.sharePdf(bytes: pdfBytes, filename: filename);
        } catch (_) {}

        // 2) Open WhatsApp chat with the target phone
        if (phone.isNotEmpty) {
          final cleanPhone = phone.replaceAll(RegExp(r'[^0-9]'), '');
          final msg = Uri.encodeComponent(_generateWhatsAppMessage());
          final waUrl = Uri.parse('https://wa.me/$cleanPhone?text=$msg');
          if (await canLaunchUrl(waUrl)) {
            await launchUrl(waUrl, mode: LaunchMode.externalApplication);
          }
        }
      } else if (_selectedChannel == 'email') {
        final email = _getResolvedEmail();
        if (email.isNotEmpty) {
          final companyInfo = ref.read(companyInfoStreamProvider).valueOrNull ?? const CompanyInfoModel();

          // Dispatch officially via Resend API
          final result = await ResendEmailService.sendApprovalEmail(
            enrollment: widget.enrollment,
            institute: widget.institute,
            country: widget.country,
            companyInfo: companyInfo,
            targetInstituteEmail: email,
            ccStudent: _ccStudentEmail,
            paymentMethodSummary: _getPaymentMethodSummaryEn(),
          );

          if (!mounted) return;

          if (result.isSuccess) {
            ScaffoldMessenger.of(context).showSnackBar(
              SnackBar(
                content: Row(
                  children: [
                    const Icon(Icons.mark_email_read_rounded, color: Colors.white, size: 22),
                    const SizedBox(width: 10),
                    Expanded(
                      child: Text(
                        context.isArabic
                            ? 'تم إرسال الإيميل الرسمي مع الفاتورة المرفقة PDF إلى المعهد ($email) والنسخة للطالب بنجاح عبر Resend!'
                            : 'Official placement email with attached PDF invoice sent to $email successfully via Resend!',
                      ),
                    ),
                  ],
                ),
                backgroundColor: const Color(0xFF16A34A),
                behavior: SnackBarBehavior.floating,
                duration: const Duration(seconds: 6),
              ),
            );
          } else {
            final isDomainError = result.isDomainNotVerified;
            final shouldOpenMailto = await showDialog<bool>(
              context: context,
              builder: (ctx) => AlertDialog(
                title: Row(
                  children: [
                    Icon(
                      isDomainError ? Icons.domain_verification_rounded : Icons.warning_rounded,
                      color: isDomainError ? Colors.blue : Colors.amber,
                      size: 26,
                    ),
                    const SizedBox(width: 8),
                    Text(context.isArabic ? (isDomainError ? 'توثيق الدومين مطلوب' : 'تنبيه إرسال الإيميل') : 'Email Dispatch Notice'),
                  ],
                ),
                content: Column(
                  mainAxisSize: MainAxisSize.min,
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      isDomainError
                          ? (context.isArabic
                              ? 'الدومين الخاص بشركتك (${companyInfo.resendSenderEmail.split('@').last}) يحتاج إلى استكمال خطوة التوثيق (DNS Verification) في لوحة resend.com لكي يسمح بإرسال الإيميلات منه رسمياً.\n\nهل تود فتح تطبيق البريد المحلي كخيار بديل مؤقت حتى توثق الدومين؟'
                              : 'Your domain (${companyInfo.resendSenderEmail.split('@').last}) needs DNS verification in resend.com before sending from it.\n\nWould you like to open your local email client as a temporary fallback?')
                          : (context.isArabic
                              ? 'تعذر الإرسال التلقائي عبر Resend:\n${result.errorMessage}\n\nهل تود فتح تطبيق البريد المحلي كخيار بديل مؤقت؟'
                              : 'Failed to dispatch via Resend: ${result.errorMessage}\n\nWould you like to open your local email client as a fallback?'),
                      style: AppTextStyles.bodyMd.copyWith(height: 1.5),
                    ),
                  ],
                ),
                actions: [
                  TextButton(
                    onPressed: () => Navigator.pop(ctx, false),
                    child: Text(context.isArabic ? 'إلغاء' : 'Cancel'),
                  ),
                  ElevatedButton.icon(
                    onPressed: () => Navigator.pop(ctx, true),
                    style: ElevatedButton.styleFrom(backgroundColor: AppColors.coral),
                    icon: const Icon(Icons.open_in_new_rounded, size: 18),
                    label: Text(context.isArabic ? 'فتح تطبيق البريد (بديل مؤقت)' : 'Open Local Mail App'),
                  ),
                ],
              ),
            );

            if (shouldOpenMailto == true) {
              final subject = Uri.encodeComponent(_generateEmailSubject());
              final body = Uri.encodeComponent(_generateEmailBody());
              final ccParam = (_ccStudentEmail && widget.enrollment.contactEmail.isNotEmpty)
                  ? '&cc=${Uri.encodeComponent(widget.enrollment.contactEmail)}'
                  : '';
              final mailUrl = Uri.parse('mailto:$email?subject=$subject$ccParam&body=$body');
              if (await canLaunchUrl(mailUrl)) {
                await launchUrl(mailUrl);
              }
            }
          }
        }
      }

      if (mounted) {
        setState(() => _isProcessing = false);
        Navigator.pop(context); // Close dispatch dialog

        // Show Invoice Preview Dialog immediately
        showInvoicePreviewDialog(
          context,
          enrollment: widget.enrollment.copyWith(status: 'approved'),
          institute: widget.institute,
          country: widget.country,
          paymentMethod: _selectedPaymentMethod,
        );

        if (_selectedChannel == 'whatsapp') {
          ScaffoldMessenger.of(context).showSnackBar(
            SnackBar(
              content: Row(
                children: [
                  const Icon(Icons.download_done_rounded, color: Colors.white, size: 20),
                  const SizedBox(width: 8),
                  Expanded(
                    child: Text(
                      context.isArabic
                          ? 'تم تنزيل ملف الفاتورة PDF وفتح الواتساب؛ يمكنك سحب الملف المُنزل وإسقاطه في المحادثة مباشرة.'
                          : 'Invoice PDF downloaded & WhatsApp opened; drag the file into chat directly.',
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
    } catch (e) {
      if (mounted) {
        setState(() => _isProcessing = false);
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text(context.isArabic ? 'حدث خطأ: $e' : 'Error: $e'),
            backgroundColor: AppColors.error,
          ),
        );
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    final isAr = context.isArabic;
    final inst = widget.institute;
    final instName = inst != null ? (isAr ? inst.nameAr : inst.nameEn) : (isAr ? widget.enrollment.instituteNameAr : widget.enrollment.instituteNameEn);
    final student = widget.enrollment.students.isNotEmpty ? widget.enrollment.students.first : null;

    final phoneContacts = inst?.phoneContacts ?? [];
    final emailContacts = inst?.emailContacts ?? [];

    return Dialog(
      backgroundColor: Colors.transparent,
      insetPadding: EdgeInsets.symmetric(horizontal: AppDimens.s4, vertical: AppDimens.s6),
      child: Center(
        child: Container(
          width: 720.r,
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
                  gradient: const LinearGradient(
                    colors: [Color(0xFF0F172A), Color(0xFF1E293B)],
                    begin: Alignment.topLeft,
                    end: Alignment.bottomRight,
                  ),
                  borderRadius: BorderRadius.vertical(top: Radius.circular(AppDimens.radius2xl)),
                ),
                child: Row(
                  children: [
                    Container(
                      padding: EdgeInsets.all(AppDimens.s3),
                      decoration: BoxDecoration(
                        color: const Color(0xFF16A34A).withAlpha(50),
                        borderRadius: BorderRadius.circular(AppDimens.radiusLg),
                        border: Border.all(color: const Color(0xFF16A34A), width: 1.5),
                      ),
                      child: const Icon(Icons.check_circle_rounded, color: Color(0xFF4ADE80), size: 24),
                    ),
                    SizedBox(width: AppDimens.s4),
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(
                            isAr ? 'اعتماد الطلب وتحديد قناة إشعار المعهد' : 'Approve & Select Institute Dispatch Channel',
                            style: AppTextStyles.h4.copyWith(color: Colors.white),
                          ),
                          SizedBox(height: 2.r),
                          Text(
                            '${student?.name ?? ""} • $instName (Ref: #${widget.enrollment.referenceNumber})',
                            style: AppTextStyles.bodySm.copyWith(color: AppColors.lavender),
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                          ),
                        ],
                      ),
                    ),
                    IconButton(
                      onPressed: () => Navigator.pop(context),
                      icon: const Icon(Icons.close_rounded, color: Colors.white70),
                    ),
                  ],
                ),
              ),

              // ── Body ───────────────────────────────────────────────
              Flexible(
                child: SingleChildScrollView(
                  padding: EdgeInsets.all(AppDimens.s6),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.stretch,
                    children: [
                      // 1. Payment Method Section
                      _buildPaymentMethodSection(isAr),

                      SizedBox(height: AppDimens.s5),

                      const Divider(height: 1),

                      SizedBox(height: AppDimens.s5),

                      // 2. Channel Selection Instructions info
                      Text(
                        isAr
                            ? 'اختر وسيلة التواصل المعتمدة لإرسال ملف القبول والفاتورة إلى المعهد:'
                            : 'Choose the communication channel to notify the institute with the official invoice:',
                        style: AppTextStyles.labelLg.copyWith(color: AppColors.navyDeep, fontWeight: FontWeight.bold),
                      ),

                      SizedBox(height: AppDimens.s4),

                      // Channel Selection Tabs / Radio Buttons (WhatsApp & Email only)
                      Row(
                        children: [
                          Expanded(
                            child: _buildChannelOptionTile(
                              id: 'whatsapp',
                              icon: Icons.chat_bubble_rounded,
                              iconColor: const Color(0xFF25D366),
                              title: isAr ? 'عبر واتساب المعهد' : 'WhatsApp',
                              subtitle: isAr ? 'إرسال مباشر برقم المعهد' : 'Direct to Institute Phone',
                            ),
                          ),
                          SizedBox(width: AppDimens.s4),
                          Expanded(
                            child: _buildChannelOptionTile(
                              id: 'email',
                              icon: Icons.email_rounded,
                              iconColor: const Color(0xFFE8573A),
                              title: isAr ? 'عبر البريد الإلكتروني' : 'Official Email',
                              subtitle: isAr ? 'إرسال الفاتورة الرسمية' : 'Institute & Student CC',
                            ),
                          ),
                        ],
                      ),

                      SizedBox(height: AppDimens.s5),

                      // Channel Details based on selection
                      if (_selectedChannel == 'whatsapp') ...[
                        _buildWhatsAppSection(phoneContacts, isAr),
                      ] else ...[
                        _buildEmailSection(emailContacts, isAr),
                      ],
                    ],
                  ),
                ),
              ),

              // ── Action Footer ──────────────────────────────────────
              Container(
                padding: EdgeInsets.all(AppDimens.s5),
                decoration: BoxDecoration(
                  color: AppColors.offWhite,
                  borderRadius: BorderRadius.vertical(bottom: Radius.circular(AppDimens.radius2xl)),
                  border: Border(top: BorderSide(color: AppColors.grey200)),
                ),
                child: Row(
                  mainAxisAlignment: MainAxisAlignment.spaceBetween,
                  children: [
                    TextButton(
                      onPressed: () => Navigator.pop(context),
                      child: Text(isAr ? 'إلغاء' : 'Cancel', style: const TextStyle(color: AppColors.grey600)),
                    ),
                    ElevatedButton.icon(
                      onPressed: _isProcessing ? null : _processApprovalAndDispatch,
                      icon: _isProcessing
                          ? const SizedBox(width: 18, height: 18, child: CircularProgressIndicator(strokeWidth: 2, color: Colors.white))
                          : Icon(
                              _selectedChannel == 'whatsapp' ? Icons.chat_bubble_rounded : Icons.send_rounded,
                              size: 18,
                            ),
                      label: Text(
                        _isProcessing
                            ? (isAr ? 'جاري المعالجة...' : 'Processing...')
                            : (_selectedChannel == 'whatsapp'
                                ? (isAr ? 'قبول وإرسال عبر واتساب' : 'Approve & Launch WhatsApp')
                                : (isAr ? 'قبول وإرسال الفاتورة عبر البريد' : 'Approve & Send Email')),
                        style: const TextStyle(fontWeight: FontWeight.bold),
                      ),
                      style: ElevatedButton.styleFrom(
                        backgroundColor: _selectedChannel == 'whatsapp'
                            ? const Color(0xFF16A34A)
                            : AppColors.coral,
                        foregroundColor: Colors.white,
                        padding: EdgeInsets.symmetric(horizontal: AppDimens.s6, vertical: AppDimens.s4),
                        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(AppDimens.radiusLg)),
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

  Widget _buildChannelOptionTile({
    required String id,
    required IconData icon,
    required Color iconColor,
    required String title,
    required String subtitle,
  }) {
    final isSelected = _selectedChannel == id;
    return InkWell(
      onTap: () {
        setState(() {
          _selectedChannel = id;
          if (id == 'whatsapp' && widget.institute != null && widget.institute!.phoneContacts.isNotEmpty) {
            _selectedContactId = widget.institute!.primaryPhone?.id ?? widget.institute!.phoneContacts.first.id;
            _useCustomPhone = false;
          } else if (id == 'email' && widget.institute != null && widget.institute!.emailContacts.isNotEmpty) {
            _selectedContactId = widget.institute!.primaryEmail?.id ?? widget.institute!.emailContacts.first.id;
            _useCustomEmail = false;
          }
        });
      },
      borderRadius: BorderRadius.circular(AppDimens.radiusXl),
      child: AnimatedContainer(
        duration: const Duration(milliseconds: 200),
        padding: EdgeInsets.all(AppDimens.s4),
        decoration: BoxDecoration(
          color: isSelected ? iconColor.withAlpha(15) : AppColors.white,
          borderRadius: BorderRadius.circular(AppDimens.radiusXl),
          border: Border.all(
            color: isSelected ? iconColor : AppColors.grey300,
            width: isSelected ? 2 : 1,
          ),
          boxShadow: isSelected
              ? [BoxShadow(color: iconColor.withAlpha(25), blurRadius: 10, offset: const Offset(0, 3))]
              : [],
        ),
        child: Column(
          children: [
            Icon(icon, color: iconColor, size: 28.r),
            SizedBox(height: AppDimens.s2),
            Text(
              title,
              style: AppTextStyles.labelMd.copyWith(
                color: isSelected ? AppColors.navyDeep : AppColors.grey700,
                fontWeight: isSelected ? FontWeight.bold : FontWeight.w500,
              ),
              textAlign: TextAlign.center,
            ),
            SizedBox(height: 2.r),
            Text(
              subtitle,
              style: AppTextStyles.bodySm.copyWith(color: AppColors.grey500, fontSize: 11.sp),
              textAlign: TextAlign.center,
            ),
          ],
        ),
      ),
    );
  }

  IconData _iconForAdditionalMethod(String key) {
    final lower = key.toLowerCase();
    if (lower.contains('paypal')) return Icons.account_balance_wallet_rounded;
    if (lower.contains('flywire')) return Icons.send_to_mobile_rounded;
    if (lower.contains('western')) return Icons.public_rounded;
    if (lower.contains('stripe')) return Icons.credit_card_rounded;
    if (lower.contains('card')) return Icons.payment_rounded;
    if (lower.contains('cash')) return Icons.payments_rounded;
    if (lower.contains('portal')) return Icons.language_rounded;
    if (lower.contains('wire') || lower.contains('transfer')) return Icons.account_balance_rounded;
    return Icons.payment_rounded;
  }

  Color _colorForAdditionalMethod(String key) {
    final lower = key.toLowerCase();
    if (lower.contains('paypal')) return const Color(0xFF0070BA);
    if (lower.contains('flywire')) return const Color(0xFF059669);
    if (lower.contains('western')) return const Color(0xFFD97706);
    if (lower.contains('stripe')) return const Color(0xFF6366F1);
    if (lower.contains('card')) return const Color(0xFF8B5CF6);
    if (lower.contains('cash')) return const Color(0xFF10B981);
    return const Color(0xFF475569);
  }

  Widget _buildPaymentMethodSection(bool isAr) {
    final bank = widget.institute?.bankDetails;
    final hasInstBank = bank != null && bank.bankName.isNotEmpty;
    final hasOnlineLink = bank != null && bank.onlinePaymentLink.isNotEmpty;

    final List<Widget> tiles = [];

    // 1. Direct Institute Bank
    tiles.add(
      _buildPaymentMethodTile(
        id: 'institute_bank',
        icon: Icons.account_balance_rounded,
        iconColor: const Color(0xFF0284C7),
        title: isAr ? 'حساب المعهد المباشر' : 'Institute Bank',
        subtitle: hasInstBank ? bank.bankName : (isAr ? 'لم تسجل بيانات' : 'No details saved'),
        isSelected: _selectedPaymentMethod == 'institute_bank',
        badgeText: hasInstBank ? (isAr ? 'متوفر' : 'Saved') : null,
      ),
    );

    // 2. Direct Online Payment Link
    tiles.add(
      _buildPaymentMethodTile(
        id: 'online_link',
        icon: Icons.credit_card_rounded,
        iconColor: AppColors.coral,
        title: isAr ? 'رابط الدفع الإلكتروني' : 'Online Gateway',
        subtitle: hasOnlineLink ? bank.onlinePaymentLink : (isAr ? 'لم يُسجل رابط دفع' : 'No link saved'),
        isSelected: _selectedPaymentMethod == 'online_link',
        badgeText: hasOnlineLink ? (isAr ? 'متوفر' : 'Saved') : null,
      ),
    );

    // 3. Additional payment methods from institute (e.g. PayPal, Flywire, Western Union)
    if (bank != null && bank.additionalPaymentMethods.isNotEmpty) {
      bank.additionalPaymentMethods.forEach((methodName, methodVal) {
        final id = 'method:$methodName';
        tiles.add(
          _buildPaymentMethodTile(
            id: id,
            icon: _iconForAdditionalMethod(methodName),
            iconColor: _colorForAdditionalMethod(methodName),
            title: methodName,
            subtitle: methodVal.isNotEmpty ? methodVal : (isAr ? 'متوفر لدى المعهد' : 'Available'),
            isSelected: _selectedPaymentMethod == id,
            badgeText: isAr ? 'متوفر' : 'Saved',
          ),
        );
      });
    }

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Row(
          children: [
            const Icon(Icons.account_balance_rounded, size: 18, color: AppColors.navy),
            SizedBox(width: AppDimens.s2),
            Text(
              isAr ? 'بيانات الحساب البنكي وطريقة السداد في الفاتورة والرسالة:' : 'Bank & Payment Settlement on Invoice & Message:',
              style: AppTextStyles.labelMd.copyWith(fontWeight: FontWeight.bold, color: AppColors.navyDeep),
            ),
          ],
        ),
        SizedBox(height: AppDimens.s3),
        LayoutBuilder(
          builder: (context, constraints) {
            final colWidth = (constraints.maxWidth - AppDimens.s3) / 2;
            return Wrap(
              spacing: AppDimens.s3,
              runSpacing: AppDimens.s3,
              children: tiles.map((tile) {
                return SizedBox(
                  width: colWidth,
                  child: tile,
                );
              }).toList(),
            );
          },
        ),
      ],
    );
  }

  Widget _buildPaymentMethodTile({
    required String id,
    required IconData icon,
    required Color iconColor,
    required String title,
    required String subtitle,
    required bool isSelected,
    String? badgeText,
  }) {
    return InkWell(
      onTap: () => setState(() => _selectedPaymentMethod = id),
      borderRadius: BorderRadius.circular(AppDimens.radiusLg),
      child: AnimatedContainer(
        duration: const Duration(milliseconds: 180),
        padding: EdgeInsets.all(AppDimens.s3),
        decoration: BoxDecoration(
          color: isSelected ? iconColor.withAlpha(12) : AppColors.offWhite,
          borderRadius: BorderRadius.circular(AppDimens.radiusLg),
          border: Border.all(
            color: isSelected ? iconColor : AppColors.grey300,
            width: isSelected ? 1.8 : 1,
          ),
        ),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              children: [
                Icon(icon, size: 18, color: iconColor),
                const Spacer(),
                if (badgeText != null)
                  Container(
                    padding: const EdgeInsets.symmetric(horizontal: 5, vertical: 1.5),
                    decoration: BoxDecoration(
                      color: iconColor.withAlpha(20),
                      borderRadius: BorderRadius.circular(4),
                    ),
                    child: Text(
                      badgeText,
                      style: TextStyle(fontSize: 9.5, fontWeight: FontWeight.bold, color: iconColor),
                    ),
                  ),
                const SizedBox(width: 4),
                Container(
                  width: 16,
                  height: 16,
                  decoration: BoxDecoration(
                    shape: BoxShape.circle,
                    border: Border.all(color: isSelected ? iconColor : AppColors.grey400, width: 2),
                    color: isSelected ? iconColor : Colors.transparent,
                  ),
                  child: isSelected
                      ? const Center(child: Icon(Icons.check, size: 10, color: Colors.white))
                      : null,
                ),
              ],
            ),
            SizedBox(height: AppDimens.s2),
            Text(
              title,
              style: AppTextStyles.labelSm.copyWith(
                fontWeight: isSelected ? FontWeight.bold : FontWeight.w600,
                color: isSelected ? AppColors.navyDeep : AppColors.grey800,
              ),
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
            ),
            const SizedBox(height: 2),
            Directionality(
              textDirection: (id == 'online_link' && subtitle.contains('.')) ? TextDirection.ltr : Directionality.of(context),
              child: Text(
                subtitle,
                style: AppTextStyles.bodySm.copyWith(
                  color: isSelected ? iconColor : AppColors.grey600,
                  fontSize: 10.5,
                  fontWeight: isSelected ? FontWeight.w600 : FontWeight.normal,
                ),
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildWhatsAppSection(List<InstituteContact> contacts, bool isAr) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(
          isAr ? 'اختر رقم واتساب المعهد المستهدف:' : 'Select Target Institute WhatsApp:',
          style: AppTextStyles.labelMd.copyWith(fontWeight: FontWeight.bold, color: AppColors.navyDeep),
        ),
        SizedBox(height: AppDimens.s3),

        if (contacts.isNotEmpty) ...[
          ...contacts.map((c) {
            final isChosen = !_useCustomPhone && _selectedContactId == c.id;
            return Container(
              margin: EdgeInsets.only(bottom: AppDimens.s2),
              decoration: BoxDecoration(
                color: isChosen ? const Color(0xFFF0FDF4) : AppColors.offWhite,
                borderRadius: BorderRadius.circular(AppDimens.radiusLg),
                border: Border.all(color: isChosen ? const Color(0xFF22C55E) : AppColors.grey300),
              ),
              child: InkWell(
                onTap: () {
                  setState(() {
                    _selectedContactId = c.id;
                    _useCustomPhone = false;
                  });
                },
                borderRadius: BorderRadius.circular(AppDimens.radiusLg),
                child: Padding(
                  padding: EdgeInsets.symmetric(horizontal: AppDimens.s4, vertical: AppDimens.s3),
                  child: Row(
                    children: [
                      Container(
                        width: 20,
                        height: 20,
                        decoration: BoxDecoration(
                          shape: BoxShape.circle,
                          border: Border.all(color: isChosen ? const Color(0xFF16A34A) : AppColors.grey400, width: 2),
                          color: isChosen ? const Color(0xFF16A34A) : Colors.transparent,
                        ),
                        child: isChosen ? const Center(child: Icon(Icons.check, size: 12, color: Colors.white)) : null,
                      ),
                      SizedBox(width: AppDimens.s3),
                      Expanded(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Row(
                              children: [
                                Text(c.title.isNotEmpty ? c.title : (isAr ? 'رقم تواصل المعهد' : 'Institute Contact'), style: AppTextStyles.labelMd),
                                if (c.isPrimary) ...[
                                  SizedBox(width: AppDimens.s2),
                                  Container(
                                    padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 2),
                                    decoration: BoxDecoration(
                                      color: const Color(0xFF16A34A).withAlpha(20),
                                      borderRadius: BorderRadius.circular(4),
                                    ),
                                    child: Text(isAr ? 'رئيسي' : 'Primary', style: const TextStyle(color: Color(0xFF16A34A), fontSize: 10, fontWeight: FontWeight.bold)),
                                  ),
                                ],
                              ],
                            ),
                            Directionality(
                              textDirection: TextDirection.ltr,
                              child: Text(c.value, style: AppTextStyles.bodySm.copyWith(fontFamily: 'monospace')),
                            ),
                          ],
                        ),
                      ),
                    ],
                  ),
                ),
              ),
            );
          }),
        ],

        // Option to use custom phone
        Container(
          margin: EdgeInsets.only(bottom: AppDimens.s3),
          decoration: BoxDecoration(
            color: _useCustomPhone ? const Color(0xFFF0FDF4) : AppColors.offWhite,
            borderRadius: BorderRadius.circular(AppDimens.radiusLg),
            border: Border.all(color: _useCustomPhone ? const Color(0xFF22C55E) : AppColors.grey300),
          ),
          child: Column(
            children: [
              InkWell(
                onTap: () => setState(() => _useCustomPhone = true),
                borderRadius: BorderRadius.circular(AppDimens.radiusLg),
                child: Padding(
                  padding: EdgeInsets.symmetric(horizontal: AppDimens.s4, vertical: AppDimens.s3),
                  child: Row(
                    children: [
                      Container(
                        width: 20,
                        height: 20,
                        decoration: BoxDecoration(
                          shape: BoxShape.circle,
                          border: Border.all(color: _useCustomPhone ? const Color(0xFF16A34A) : AppColors.grey400, width: 2),
                          color: _useCustomPhone ? const Color(0xFF16A34A) : Colors.transparent,
                        ),
                        child: _useCustomPhone ? const Center(child: Icon(Icons.check, size: 12, color: Colors.white)) : null,
                      ),
                      SizedBox(width: AppDimens.s3),
                      Text(isAr ? 'إدخال رقم هاتف / واتساب آخر يدوياً' : 'Enter custom WhatsApp number', style: AppTextStyles.labelMd),
                    ],
                  ),
                ),
              ),
              if (_useCustomPhone)
                Padding(
                  padding: EdgeInsets.only(left: AppDimens.s6, right: AppDimens.s6, bottom: AppDimens.s4),
                  child: Directionality(
                    textDirection: TextDirection.ltr,
                    child: TextField(
                      controller: _customPhoneController,
                      keyboardType: TextInputType.phone,
                      textAlign: TextAlign.left,
                      decoration: InputDecoration(
                        hintText: '+60 12 345 6789',
                        prefixIcon: const Icon(Icons.phone_android_rounded, color: Color(0xFF16A34A)),
                        border: OutlineInputBorder(borderRadius: BorderRadius.circular(AppDimens.radiusLg)),
                        filled: true,
                        fillColor: Colors.white,
                        contentPadding: EdgeInsets.symmetric(horizontal: AppDimens.s4, vertical: AppDimens.s3),
                      ),
                    ),
                  ),
                ),
            ],
          ),
        ),

        // Message preview container
        Container(
          padding: EdgeInsets.all(AppDimens.s4),
          decoration: BoxDecoration(
            color: const Color(0xFFF8FAFC),
            borderRadius: BorderRadius.circular(AppDimens.radiusLg),
            border: Border.all(color: AppColors.grey300),
          ),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Row(
                children: [
                  const Icon(Icons.preview_rounded, size: 16, color: AppColors.navy),
                  SizedBox(width: AppDimens.s2),
                  Text(
                    isAr ? 'معاينة نص الرسالة التي ستُرسل للمعهد:' : 'WhatsApp Message Preview:',
                    style: AppTextStyles.labelSm.copyWith(fontWeight: FontWeight.bold, color: AppColors.navy),
                  ),
                ],
              ),
              SizedBox(height: AppDimens.s2),
              Container(
                constraints: BoxConstraints(maxHeight: 140.r),
                child: SingleChildScrollView(
                  child: Directionality(
                    textDirection: TextDirection.ltr,
                    child: Text(
                      _generateWhatsAppMessage(),
                      style: AppTextStyles.bodySm.copyWith(color: AppColors.grey800, fontSize: 11.5.sp),
                    ),
                  ),
                ),
              ),
            ],
          ),
        ),
      ],
    );
  }

  Widget _buildEmailSection(List<InstituteContact> contacts, bool isAr) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        // Resend Dispatch Info Badge
        Consumer(
          builder: (ctx, ref, _) {
            final companyInfo = ref.watch(companyInfoStreamProvider).valueOrNull ?? const CompanyInfoModel();
            return Container(
              margin: EdgeInsets.only(bottom: AppDimens.s4),
              padding: EdgeInsets.all(AppDimens.s3_5),
              decoration: BoxDecoration(
                color: const Color(0xFFF0FDF4),
                borderRadius: BorderRadius.circular(AppDimens.radiusMd),
                border: Border.all(color: const Color(0xFFBBF7D0)),
              ),
              child: Row(
                children: [
                  const Icon(Icons.verified_rounded, color: Color(0xFF16A34A), size: 22),
                  SizedBox(width: AppDimens.s3),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          isAr ? 'إرسال رسمي فوري عبر خادم Resend' : 'Official Instant Dispatch via Resend Server',
                          style: AppTextStyles.labelSm.copyWith(fontWeight: FontWeight.bold, color: const Color(0xFF166534)),
                        ),
                        const SizedBox(height: 2),
                        Text(
                          isAr
                              ? 'المرسل: ${companyInfo.resendSenderName} <${companyInfo.resendSenderEmail}>\nمرفق الفاتورة PDF تلقائياً باسم (Invoice_Institute_${widget.enrollment.referenceNumber}.pdf)'
                              : 'From: ${companyInfo.resendSenderName} <${companyInfo.resendSenderEmail}>\nPDF Invoice attached as (Invoice_Institute_${widget.enrollment.referenceNumber}.pdf)',
                          style: AppTextStyles.bodySm.copyWith(fontSize: 11.sp, color: const Color(0xFF15803D)),
                        ),
                      ],
                    ),
                  ),
                ],
              ),
            );
          },
        ),

        Text(
          isAr ? 'اختر بريد المعهد المعتمد لإرسال الفاتورة والملف:' : 'Select Target Institute Email:',
          style: AppTextStyles.labelMd.copyWith(fontWeight: FontWeight.bold, color: AppColors.navyDeep),
        ),
        SizedBox(height: AppDimens.s3),

        if (contacts.isNotEmpty) ...[
          ...contacts.map((c) {
            final isChosen = !_useCustomEmail && _selectedContactId == c.id;
            return Container(
              margin: EdgeInsets.only(bottom: AppDimens.s2),
              decoration: BoxDecoration(
                color: isChosen ? const Color(0xFFFFF7ED) : AppColors.offWhite,
                borderRadius: BorderRadius.circular(AppDimens.radiusLg),
                border: Border.all(color: isChosen ? AppColors.coral : AppColors.grey300),
              ),
              child: InkWell(
                onTap: () {
                  setState(() {
                    _selectedContactId = c.id;
                    _useCustomEmail = false;
                  });
                },
                borderRadius: BorderRadius.circular(AppDimens.radiusLg),
                child: Padding(
                  padding: EdgeInsets.symmetric(horizontal: AppDimens.s4, vertical: AppDimens.s3),
                  child: Row(
                    children: [
                      Container(
                        width: 20,
                        height: 20,
                        decoration: BoxDecoration(
                          shape: BoxShape.circle,
                          border: Border.all(color: isChosen ? AppColors.coral : AppColors.grey400, width: 2),
                          color: isChosen ? AppColors.coral : Colors.transparent,
                        ),
                        child: isChosen ? const Center(child: Icon(Icons.check, size: 12, color: Colors.white)) : null,
                      ),
                      SizedBox(width: AppDimens.s3),
                      Expanded(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Row(
                              children: [
                                Text(c.title.isNotEmpty ? c.title : (isAr ? 'إيميل إدارة القبول' : 'Admissions Email'), style: AppTextStyles.labelMd),
                                if (c.isPrimary) ...[
                                  SizedBox(width: AppDimens.s2),
                                  Container(
                                    padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 2),
                                    decoration: BoxDecoration(
                                      color: AppColors.coral.withAlpha(20),
                                      borderRadius: BorderRadius.circular(4),
                                    ),
                                    child: Text(isAr ? 'رئيسي' : 'Primary', style: const TextStyle(color: AppColors.coral, fontSize: 10, fontWeight: FontWeight.bold)),
                                  ),
                                ],
                              ],
                            ),
                            Directionality(
                              textDirection: TextDirection.ltr,
                              child: Text(c.value, style: AppTextStyles.bodySm.copyWith(fontFamily: 'monospace')),
                            ),
                          ],
                        ),
                      ),
                    ],
                  ),
                ),
              ),
            );
          }),
        ],

        // Custom email option
        Container(
          margin: EdgeInsets.only(bottom: AppDimens.s3),
          decoration: BoxDecoration(
            color: _useCustomEmail ? const Color(0xFFFFF7ED) : AppColors.offWhite,
            borderRadius: BorderRadius.circular(AppDimens.radiusLg),
            border: Border.all(color: _useCustomEmail ? AppColors.coral : AppColors.grey300),
          ),
          child: Column(
            children: [
              InkWell(
                onTap: () => setState(() => _useCustomEmail = true),
                borderRadius: BorderRadius.circular(AppDimens.radiusLg),
                child: Padding(
                  padding: EdgeInsets.symmetric(horizontal: AppDimens.s4, vertical: AppDimens.s3),
                  child: Row(
                    children: [
                      Container(
                        width: 20,
                        height: 20,
                        decoration: BoxDecoration(
                          shape: BoxShape.circle,
                          border: Border.all(color: _useCustomEmail ? AppColors.coral : AppColors.grey400, width: 2),
                          color: _useCustomEmail ? AppColors.coral : Colors.transparent,
                        ),
                        child: _useCustomEmail ? const Center(child: Icon(Icons.check, size: 12, color: Colors.white)) : null,
                      ),
                      SizedBox(width: AppDimens.s3),
                      Text(isAr ? 'إدخال بريد إلكتروني آخر يدوياً' : 'Enter custom email', style: AppTextStyles.labelMd),
                    ],
                  ),
                ),
              ),
              if (_useCustomEmail)
                Padding(
                  padding: EdgeInsets.only(left: AppDimens.s6, right: AppDimens.s6, bottom: AppDimens.s4),
                  child: Directionality(
                    textDirection: TextDirection.ltr,
                    child: TextField(
                      controller: _customEmailController,
                      keyboardType: TextInputType.emailAddress,
                      textAlign: TextAlign.left,
                      decoration: InputDecoration(
                        hintText: 'admissions@institute.edu',
                        prefixIcon: const Icon(Icons.email_outlined, color: AppColors.coral),
                        border: OutlineInputBorder(borderRadius: BorderRadius.circular(AppDimens.radiusLg)),
                        filled: true,
                        fillColor: Colors.white,
                        contentPadding: EdgeInsets.symmetric(horizontal: AppDimens.s4, vertical: AppDimens.s3),
                      ),
                    ),
                  ),
                ),
            ],
          ),
        ),

        // CC Student checkbox
        CheckboxListTile(
          contentPadding: EdgeInsets.zero,
          value: _ccStudentEmail,
          onChanged: (val) => setState(() => _ccStudentEmail = val ?? true),
          activeColor: AppColors.navy,
          title: Text(
            isAr
                ? 'إرسال نسخة (CC) تلقائياً إلى بريد الطالب (${widget.enrollment.contactEmail})'
                : 'CC Student Email (${widget.enrollment.contactEmail})',
            style: AppTextStyles.bodySm.copyWith(fontWeight: FontWeight.bold),
          ),
          subtitle: Text(
            isAr ? 'يتلقى الطالب نسخة الفاتورة وإشعار القبول الرسمي' : 'Student will receive invoice and placement confirmation',
            style: AppTextStyles.bodySm.copyWith(color: AppColors.grey600),
          ),
          controlAffinity: ListTileControlAffinity.leading,
        ),

        SizedBox(height: AppDimens.s3),

        // Email Subject Preview
        Container(
          padding: EdgeInsets.all(AppDimens.s3),
          decoration: BoxDecoration(
            color: const Color(0xFFF8FAFC),
            borderRadius: BorderRadius.circular(AppDimens.radiusLg),
            border: Border.all(color: AppColors.grey300),
          ),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                isAr ? 'عنوان الرسالة (Subject):' : 'Email Subject:',
                style: AppTextStyles.labelSm.copyWith(fontWeight: FontWeight.bold, color: AppColors.navy),
              ),
              SizedBox(height: 2.r),
              Text(
                _generateEmailSubject(),
                style: AppTextStyles.bodySm.copyWith(color: AppColors.grey800, fontFamily: 'monospace', fontSize: 11.sp),
              ),
            ],
          ),
        ),
      ],
    );
  }
}
