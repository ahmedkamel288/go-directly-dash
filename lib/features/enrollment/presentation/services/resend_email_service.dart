import 'dart:convert';
import 'package:flutter/foundation.dart';
import 'package:http/http.dart' as http;
import 'package:intl/intl.dart';

import 'package:go_directly_dash/features/enrollment/data/models/enrollment_model.dart';
import 'package:go_directly_dash/features/institutes/data/models/institute_model.dart';
import 'package:go_directly_dash/features/countries/data/models/country_model.dart';
import 'package:go_directly_dash/features/settings/data/models/company_info_model.dart';
import 'invoice_pdf_service.dart';

/// Result object returned by [ResendEmailService]
class ResendDispatchResult {
  final bool isSuccess;
  final String? messageId;
  final String? errorMessage;
  final bool isDomainNotVerified;

  const ResendDispatchResult({
    required this.isSuccess,
    this.messageId,
    this.errorMessage,
    this.isDomainNotVerified = false,
  });
}

/// Ultra-professional transactional email service powered by Resend API
/// Sends official student placement dossiers & attaches generated PDF invoices directly.
class ResendEmailService {
  static const String defaultEndpoint = 'https://api.resend.com/emails';

  static String _resolveEndpoint(CompanyInfoModel info) {
    final ep = info.resendEndpoint.trim();
    return ep.isNotEmpty ? ep : defaultEndpoint;
  }

  /// Sends the official enrollment dispatch email with the attached PDF invoice
  static Future<ResendDispatchResult> sendApprovalEmail({
    required EnrollmentModel enrollment,
    InstituteModel? institute,
    CountryModel? country,
    required CompanyInfoModel companyInfo,
    required String targetInstituteEmail,
    bool ccStudent = true,
    String? paymentMethodSummary,
    Uint8List? preGeneratedPdfBytes,
  }) async {
    final apiKey = companyInfo.resendApiKey.trim();
    if (apiKey.isEmpty) {
      return const ResendDispatchResult(
        isSuccess: false,
        errorMessage: 'Resend API Key is missing. Please configure it in Company Info settings.',
      );
    }

    // 1. Generate Invoice PDF if not passed
    Uint8List pdfBytes;
    if (preGeneratedPdfBytes != null && preGeneratedPdfBytes.isNotEmpty) {
      pdfBytes = preGeneratedPdfBytes;
    } else {
      try {
        pdfBytes = await InvoicePdfService.generateInstituteCopyBytes(
          enrollment: enrollment,
          institute: institute,
          country: country,
          invoiceData: null,
          isArabic: false,
        );
      } catch (e) {
        debugPrint('[ResendEmailService] Failed to generate PDF bytes: $e');
        return ResendDispatchResult(
          isSuccess: false,
          errorMessage: 'Failed to generate PDF Invoice: $e',
        );
      }
    }

    // 2. Prepare sender & recipients
    final senderName = companyInfo.resendSenderName.isNotEmpty
        ? companyInfo.resendSenderName
        : 'Go Directly Admissions';

    final senderEmail = companyInfo.resendSenderEmail.isNotEmpty
        ? companyInfo.resendSenderEmail
        : 'admissions@godirectly.app';

    final fromHeader = '$senderName <$senderEmail>';

    final toRecipients = [targetInstituteEmail.trim()];
    final ccRecipients = <String>[];
    if (ccStudent && enrollment.contactEmail.trim().isNotEmpty) {
      ccRecipients.add(enrollment.contactEmail.trim());
    }

    final replyTo = companyInfo.admissionsEmail.isNotEmpty
        ? companyInfo.admissionsEmail
        : (companyInfo.email.isNotEmpty ? companyInfo.email : senderEmail);

    // 3. Build Subject & Content
    final student = enrollment.students.isNotEmpty ? enrollment.students.first : null;
    final instName = institute?.nameEn.isNotEmpty == true
        ? institute!.nameEn
        : (enrollment.instituteNameEn.isNotEmpty ? enrollment.instituteNameEn : enrollment.instituteNameAr);

    final subject = '[GO DIRECTLY] Official Placement & Invoice Dossier: ${student?.name ?? "Student"} (Ref: #GD-${enrollment.referenceNumber}) - $instName';

    final htmlBody = _buildHtmlEmail(
      enrollment: enrollment,
      institute: institute,
      companyInfo: companyInfo,
      instName: instName,
      paymentMethodSummary: paymentMethodSummary,
    );

    final textBody = _buildTextEmail(
      enrollment: enrollment,
      institute: institute,
      companyInfo: companyInfo,
      instName: instName,
      paymentMethodSummary: paymentMethodSummary,
    );

    final filename = 'Invoice_Institute_${enrollment.referenceNumber}.pdf';
    final base64Pdf = base64Encode(pdfBytes);

    // 4. Construct Resend payload
    final payload = <String, dynamic>{
      'from': fromHeader,
      'to': toRecipients,
      if (ccRecipients.isNotEmpty) 'cc': ccRecipients,
      'reply_to': replyTo,
      'subject': subject,
      'html': htmlBody,
      'text': textBody,
      'attachments': [
        {
          'filename': filename,
          'content': base64Pdf,
        }
      ],
    };

    // 5. Execute HTTP Request
    try {
      final endpoint = _resolveEndpoint(companyInfo);
      final response = await http.post(
        Uri.parse(endpoint),
        headers: {
          'Authorization': 'Bearer $apiKey',
          'Content-Type': 'application/json',
        },
        body: jsonEncode(payload),
      );

      final statusCode = response.statusCode;
      final responseBody = response.body;
      debugPrint('[ResendEmailService] Response status: $statusCode, body: $responseBody');

      if (statusCode == 200 || statusCode == 201) {
        final data = jsonDecode(responseBody) as Map<String, dynamic>;
        final messageId = data['id'] as String?;
        return ResendDispatchResult(
          isSuccess: true,
          messageId: messageId,
        );
      } else {
        String errMsg = 'HTTP $statusCode';
        bool isDomainNotVerified = false;

        try {
          final errJson = jsonDecode(responseBody) as Map<String, dynamic>;
          final msg = errJson['message'] as String? ?? '';
          errMsg = msg.isNotEmpty ? msg : (errJson['name'] as String? ?? 'Error');

          if (errMsg.toLowerCase().contains('domain') &&
              (errMsg.toLowerCase().contains('not verified') ||
               errMsg.toLowerCase().contains('verify your domain') ||
               statusCode == 403)) {
            isDomainNotVerified = true;
          }
        } catch (_) {
          errMsg = responseBody.isNotEmpty ? responseBody : 'Unknown error (HTTP $statusCode)';
        }

        return ResendDispatchResult(
          isSuccess: false,
          errorMessage: errMsg,
          isDomainNotVerified: isDomainNotVerified,
        );
      }
    } catch (e) {
      debugPrint('[ResendEmailService] Network exception: $e');
      final errStr = e.toString();
      final isCorsWeb = kIsWeb && (errStr.contains('Failed to fetch') || errStr.contains('ClientException') || errStr.contains('XMLHttpRequest'));
      final readableMsg = isCorsWeb
          ? 'قيود أمان المتصفح (CORS): يحظر متصفح الويب الاتصال المباشر بـ Resend لحماية مفاتيح API.\n\nللتشغيل في كروم للتجربة، استخدم:\nflutter run -d chrome --web-browser-flag "--disable-web-security"\n\nأو شغّله كتطبيق ويندوز ديسكتوب:\nflutter run -d windows'
          : 'Network exception: $e';
      return ResendDispatchResult(
        isSuccess: false,
        errorMessage: readableMsg,
      );
    }
  }

  /// Sends a simple test email to verify that the Resend API Key is valid
  static Future<ResendDispatchResult> sendTestEmail({
    required CompanyInfoModel companyInfo,
    required String testRecipientEmail,
  }) async {
    final apiKey = companyInfo.resendApiKey.trim();
    if (apiKey.isEmpty) {
      return const ResendDispatchResult(
        isSuccess: false,
        errorMessage: 'API Key is empty',
      );
    }

    final senderName = companyInfo.resendSenderName.isNotEmpty
        ? companyInfo.resendSenderName
        : 'Go Directly Admissions';

    final senderEmail = companyInfo.resendSenderEmail.isNotEmpty
        ? companyInfo.resendSenderEmail
        : 'admissions@godirectly.app';

    final fromHeader = '$senderName <$senderEmail>';

    final payload = {
      'from': fromHeader,
      'to': [testRecipientEmail.trim()],
      'subject': 'Go Directly - Resend API Test Connection',
      'html': '''
        <div style="font-family: Arial, sans-serif; padding: 20px; color: #0F172A;">
          <h2 style="color: #FF5B37;">Test Connection Successful!</h2>
          <p>Your Go Directly Dashboard is now successfully connected to Resend API.</p>
          <p><strong>Configured Sender:</strong> $fromHeader</p>
          <p><strong>Timestamp:</strong> ${DateTime.now().toIso8601String()}</p>
        </div>
      ''',
      'text': 'Test Connection Successful! Your Go Directly Dashboard is connected to Resend.',
    };

    try {
      final endpoint = _resolveEndpoint(companyInfo);
      final response = await http.post(
        Uri.parse(endpoint),
        headers: {
          'Authorization': 'Bearer $apiKey',
          'Content-Type': 'application/json',
        },
        body: jsonEncode(payload),
      );

      if (response.statusCode == 200 || response.statusCode == 201) {
        final data = jsonDecode(response.body) as Map<String, dynamic>;
        return ResendDispatchResult(isSuccess: true, messageId: data['id'] as String?);
      } else {
        final errJson = jsonDecode(response.body) as Map<String, dynamic>;
        final msg = errJson['message'] as String? ?? 'Error ${response.statusCode}';
        final isDomain = msg.toLowerCase().contains('domain');
        return ResendDispatchResult(
          isSuccess: false,
          errorMessage: msg,
          isDomainNotVerified: isDomain,
        );
      }
    } catch (e) {
      final errStr = e.toString();
      final isCorsWeb = kIsWeb && (errStr.contains('Failed to fetch') || errStr.contains('ClientException') || errStr.contains('XMLHttpRequest'));
      final readableMsg = isCorsWeb
          ? 'قيود أمان المتصفح (CORS): متصفح Chrome يحظر الاتصال المباشر بـ Resend API من المتصفح بدون وسيط.\n\nللتجربة في كروم، شغل الأمر:\nflutter run -d chrome --web-browser-flag "--disable-web-security"\n\nأو شغل كتطبيق ويندوز ديسكتوب:\nflutter run -d windows'
          : '$e';
      return ResendDispatchResult(isSuccess: false, errorMessage: readableMsg);
    }
  }

  // ─── HTML Email Builder (Executive Luxury Layout) ──────────────────────────
  static String _buildHtmlEmail({
    required EnrollmentModel enrollment,
    InstituteModel? institute,
    required CompanyInfoModel companyInfo,
    required String instName,
    String? paymentMethodSummary,
  }) {
    final student = enrollment.students.isNotEmpty ? enrollment.students.first : null;
    final dateStr = DateFormat('dd/MM/yyyy').format(enrollment.createdAt);
    final cName = companyInfo.companyName.isNotEmpty ? companyInfo.companyName : 'Go Directly Sdn. Bhd.';
    final cAddress = companyInfo.address.isNotEmpty ? companyInfo.address : 'Kuala Lumpur, Malaysia';
    final cEmail = companyInfo.admissionsEmail.isNotEmpty
        ? companyInfo.admissionsEmail
        : (companyInfo.email.isNotEmpty ? companyInfo.email : 'admissions@godirectly.com');
    final cPhone = companyInfo.phone.isNotEmpty ? companyInfo.phone : '+60 11-2345 6789';
    final cWebsite = companyInfo.website.isNotEmpty ? companyInfo.website : 'www.godirectly.com';

    final totalFormatted = enrollment.totalEstimatedPrice != null
        ? '${enrollment.totalEstimatedPrice!.toStringAsFixed(2)} ${enrollment.currency}'
        : 'As Invoiced';

    final studentName = student?.name ?? 'N/A';
    final passport = student?.passportNumber.isNotEmpty == true ? student!.passportNumber : 'Attached in Dossier';
    final nationality = student?.nationality ?? 'N/A';
    final course = student?.courseType ?? 'Standard Placement';
    final duration = student?.months ?? 'N/A';
    final intake = student?.startDate ?? 'Immediate / Nearest Intake';
    final housing = enrollment.housingTitle ?? (enrollment.housingId ?? 'Self-arranged / Campus');
    final studentEmail = enrollment.contactEmail.isNotEmpty ? enrollment.contactEmail : 'N/A';
    final studentPhone = enrollment.fullPhoneNumber.isNotEmpty ? enrollment.fullPhoneNumber : 'N/A';

    return '''
<!DOCTYPE html>
<html lang="en">
<head>
  <meta charset="UTF-8">
  <meta name="viewport" content="width=device-width, initial-scale=1.0">
  <title>Official Student Placement Transmittal</title>
</head>
<body style="margin: 0; padding: 0; background-color: #F8FAFC; font-family: -apple-system, BlinkMacSystemFont, 'Segoe UI', Roboto, Helvetica, Arial, sans-serif; color: #1E293B;">

  <table width="100%" cellpadding="0" cellspacing="0" style="background-color: #F8FAFC; padding: 40px 20px;">
    <tr>
      <td align="center">
        <!-- Main Container -->
        <table width="640" cellpadding="0" cellspacing="0" style="max-width: 640px; background-color: #FFFFFF; border-radius: 16px; overflow: hidden; box-shadow: 0 10px 25px rgba(0, 0, 0, 0.05); border: 1px solid #E2E8F0;">
          
          <!-- Top Accent Bar -->
          <tr>
            <td height="6" style="background: linear-gradient(90deg, #1B2A4A 0%, #FF5B37 100%);"></td>
          </tr>

          <!-- Header Section -->
          <tr>
            <td style="padding: 32px 36px; background-color: #0F172A; color: #FFFFFF;">
              <table width="100%" cellpadding="0" cellspacing="0">
                <tr>
                  <td>
                    <div style="font-size: 24px; font-weight: 800; letter-spacing: -0.5px;">
                      <span style="color: #FFFFFF;">GO</span> <span style="color: #FF5B37;">DIRECTLY</span>
                    </div>
                    <div style="font-size: 11px; text-transform: uppercase; letter-spacing: 1.5px; color: #94A3B8; margin-top: 4px;">
                      International Student Placement Agency
                    </div>
                  </td>
                  <td align="right">
                    <span style="background-color: rgba(255, 91, 55, 0.15); border: 1px solid #FF5B37; color: #FF5B37; font-size: 12px; font-weight: 700; padding: 6px 12px; border-radius: 20px; display: inline-block;">
                      OFFICIAL TRANSMITTAL
                    </span>
                  </td>
                </tr>
              </table>

              <div style="margin-top: 24px; padding-top: 20px; border-top: 1px solid rgba(255, 255, 255, 0.1);">
                <div style="font-size: 13px; color: #94A3B8;">Dossier Reference:</div>
                <div style="font-size: 18px; font-weight: 700; color: #F1F5F9; font-family: monospace;">#GD-${enrollment.referenceNumber}</div>
                <div style="font-size: 12px; color: #64748B; margin-top: 2px;">Date of Issuance: $dateStr</div>
              </div>
            </td>
          </tr>

          <!-- Body Content -->
          <tr>
            <td style="padding: 36px 36px 24px 36px;">
              <p style="font-size: 15px; line-height: 1.6; margin: 0 0 16px 0; color: #334155;">
                Dear Admissions Directorate at <strong style="color: #0F172A;">$instName</strong>,
              </p>
              <p style="font-size: 15px; line-height: 1.6; margin: 0 0 24px 0; color: #334155;">
                Greetings from <strong>$cName</strong>. We are pleased to submit the official placement dossier and student registration for your esteemed institution.
              </p>

              <!-- Attachment Callout Banner -->
              <div style="background-color: #EFF6FF; border-left: 4px solid #2563EB; padding: 14px 18px; border-radius: 6px; margin-bottom: 28px;">
                <table width="100%" cellpadding="0" cellspacing="0">
                  <tr>
                    <td width="28" valign="top" style="font-size: 18px;">📄</td>
                    <td style="font-size: 13px; color: #1E40AF; line-height: 1.5;">
                      <strong>Official Invoicing Attached:</strong> The official registration invoice (<em>INSTITUTE COPY</em>) has been generated and attached to this email as a PDF (<strong>Invoice_Institute_${enrollment.referenceNumber}.pdf</strong>).
                    </td>
                  </tr>
                </table>
              </div>

              <!-- Student Profile Card -->
              <div style="background-color: #F8FAFC; border: 1px solid #E2E8F0; border-radius: 12px; padding: 20px; margin-bottom: 24px;">
                <div style="font-size: 13px; font-weight: 700; text-transform: uppercase; letter-spacing: 0.5px; color: #0F172A; margin-bottom: 14px; border-bottom: 2px solid #E2E8F0; padding-bottom: 8px;">
                  📋 Student & Placement Dossier Summary
                </div>

                <table width="100%" cellpadding="6" cellspacing="0" style="font-size: 13px; color: #334155;">
                  <tr>
                    <td width="38%" style="color: #64748B; font-weight: 600;">Student Full Name:</td>
                    <td style="color: #0F172A; font-weight: 700;">$studentName</td>
                  </tr>
                  <tr style="background-color: #F1F5F9;">
                    <td style="color: #64748B; font-weight: 600;">Passport / ID:</td>
                    <td style="font-family: monospace; font-weight: 600; color: #0F172A;">$passport</td>
                  </tr>
                  <tr>
                    <td style="color: #64748B; font-weight: 600;">Nationality:</td>
                    <td>$nationality</td>
                  </tr>
                  <tr style="background-color: #F1F5F9;">
                    <td style="color: #64748B; font-weight: 600;">Selected Program:</td>
                    <td style="font-weight: 600; color: #0F172A;">$course</td>
                  </tr>
                  <tr>
                    <td style="color: #64748B; font-weight: 600;">Duration:</td>
                    <td>$duration</td>
                  </tr>
                  <tr style="background-color: #F1F5F9;">
                    <td style="color: #64748B; font-weight: 600;">Proposed Intake Date:</td>
                    <td style="color: #2563EB; font-weight: 700;">$intake</td>
                  </tr>
                  <tr>
                    <td style="color: #64748B; font-weight: 600;">Accommodation:</td>
                    <td>$housing</td>
                  </tr>
                  <tr style="background-color: #F1F5F9;">
                    <td style="color: #64748B; font-weight: 600;">Student Contact:</td>
                    <td>$studentEmail | $studentPhone</td>
                  </tr>
                </table>
              </div>

              <!-- Financial & Settlement Route -->
              <div style="background-color: #FFFBEB; border: 1px solid #FDE68A; border-radius: 12px; padding: 20px; margin-bottom: 24px;">
                <div style="font-size: 13px; font-weight: 700; text-transform: uppercase; letter-spacing: 0.5px; color: #92400E; margin-bottom: 12px;">
                  💳 Settlement & Payment Breakdown
                </div>
                <div style="font-size: 16px; font-weight: 800; color: #0F172A; margin-bottom: 8px;">
                  Total Payable: <span style="color: #16A34A;">$totalFormatted</span>
                </div>
                <div style="font-size: 13px; color: #78350F; line-height: 1.5;">
                  ${paymentMethodSummary ?? 'Settlement according to validated Institute Copy invoice.'}
                </div>
              </div>

              <!-- Action Requested -->
              <div style="background-color: #FFFFFF; border: 1px solid #E2E8F0; border-radius: 12px; padding: 20px; margin-bottom: 28px;">
                <div style="font-size: 13px; font-weight: 700; color: #0F172A; margin-bottom: 8px;">
                  🎯 Next Steps & Action Requested:
                </div>
                <ol style="margin: 0; padding-left: 20px; font-size: 13px; color: #475569; line-height: 1.6;">
                  <li>Kindly acknowledge receipt of this official placement transmittal.</li>
                  <li>Issue the official Letter of Acceptance (LOA) for the applicant.</li>
                  <li>Provide student visa processing requirements and invoice payment confirmation.</li>
                </ol>
              </div>

              <!-- Closing -->
              <p style="font-size: 14px; line-height: 1.5; color: #475569; margin: 0;">
                For institutional inquiries or clarifications, reply directly to this email or reach our placement directorate below.
              </p>
            </td>
          </tr>

          <!-- Footer Section -->
          <tr>
            <td style="background-color: #F1F5F9; border-top: 1px solid #E2E8F0; padding: 28px 36px; color: #64748B; font-size: 12px; line-height: 1.6;">
              <table width="100%" cellpadding="0" cellspacing="0">
                <tr>
                  <td>
                    <strong style="color: #0F172A; font-size: 13px;">Admissions & Placement Directorate</strong><br>
                    <strong>$cName</strong><br>
                    $cAddress<br>
                    Email: <a href="mailto:$cEmail" style="color: #2563EB; text-decoration: none;">$cEmail</a> | Web: <a href="https://$cWebsite" style="color: #2563EB; text-decoration: none;">$cWebsite</a><br>
                    Phone / WhatsApp: $cPhone
                  </td>
                </tr>
              </table>

              <div style="margin-top: 20px; padding-top: 16px; border-top: 1px solid #CBD5E1; font-size: 11px; color: #94A3B8; text-align: center;">
                Confidentiality Notice: This transmittal and any attachments are intended solely for the institute or individual named above and may contain confidential information. If you received this in error, please notify the sender and delete it immediately.
              </div>
            </td>
          </tr>

        </table>
      </td>
    </tr>
  </table>

</body>
</html>
'''.trim();
  }

  // ─── Plain Text Fallback ──────────────────────────────────────────────────
  static String _buildTextEmail({
    required EnrollmentModel enrollment,
    InstituteModel? institute,
    required CompanyInfoModel companyInfo,
    required String instName,
    String? paymentMethodSummary,
  }) {
    final student = enrollment.students.isNotEmpty ? enrollment.students.first : null;
    final dateStr = DateFormat('dd/MM/yyyy').format(enrollment.createdAt);
    final cName = companyInfo.companyName.isNotEmpty ? companyInfo.companyName : 'Go Directly Sdn. Bhd.';
    final cAddress = companyInfo.address.isNotEmpty ? companyInfo.address : 'Kuala Lumpur, Malaysia';
    final cEmail = companyInfo.admissionsEmail.isNotEmpty
        ? companyInfo.admissionsEmail
        : (companyInfo.email.isNotEmpty ? companyInfo.email : 'admissions@godirectly.com');
    final cWebsite = companyInfo.website.isNotEmpty ? companyInfo.website : 'www.godirectly.com';
    final cPhone = companyInfo.phone.isNotEmpty ? companyInfo.phone : '+60 11-2345 6789';

    return '''
==================================================
GO DIRECTLY - OFFICIAL STUDENT PLACEMENT TRANSMITTAL
==================================================
Dossier Reference: #GD-${enrollment.referenceNumber}
Issuance Date: $dateStr

Dear Admissions Directorate at $instName,

Greetings from $cName.

We are pleased to officially submit the student placement and direct registration dossier for your esteemed institution.

==================================================
STUDENT & PLACEMENT DOSSIER SUMMARY:
==================================================
• Student Full Name: ${student?.name ?? "N/A"}
• Passport / ID: ${student?.passportNumber ?? "Attached in documents"}
• Nationality: ${student?.nationality ?? "N/A"}
• Selected Program: ${student?.courseType ?? "N/A"}
• Duration: ${student?.months ?? "N/A"}
• Proposed Intake Date: ${student?.startDate ?? "N/A"}
• Accommodation: ${enrollment.housingTitle ?? (enrollment.housingId ?? "Self-arranged")}
• Student Contact: ${enrollment.contactEmail} | ${enrollment.fullPhoneNumber}

==================================================
SETTLEMENT & INVOICING ROUTE:
==================================================
The official registration invoice (INSTITUTE COPY) has been generated and attached as a PDF (Invoice_Institute_${enrollment.referenceNumber}.pdf).
Total Estimated Payable: ${enrollment.totalEstimatedPrice?.toStringAsFixed(2) ?? "--"} ${enrollment.currency}
${paymentMethodSummary ?? ""}

==================================================
ACTION REQUESTED:
==================================================
1. Confirm receipt of this placement transmittal.
2. Issue the official Letter of Acceptance (LOA).
3. Provide student visa placement guidelines.

For inquiries, reply directly to this email.

Best regards,
Admissions & Placement Directorate
$cName
$cAddress
Email: $cEmail
Phone: $cPhone
Web: $cWebsite
'''.trim();
  }
}
