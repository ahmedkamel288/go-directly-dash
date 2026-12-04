import 'dart:typed_data';
import 'package:flutter/services.dart';
import 'package:intl/intl.dart';
import 'package:pdf/pdf.dart';
import 'package:pdf/widgets.dart' as pw;
import 'package:printing/printing.dart';

import 'package:go_directly_dash/features/enrollment/data/models/enrollment_model.dart';
import 'package:go_directly_dash/features/institutes/data/models/institute_model.dart';
import 'package:go_directly_dash/features/countries/data/models/country_model.dart';
import 'package:go_directly_dash/features/enrollment/data/models/invoice_data.dart';

/// Elite PDF generator for official student invoices and institute placement letters
/// Exactly replicating the official Go Directly standard invoice layout (STUDENT COPY & INSTITUTE COPY)
class InvoicePdfService {
  /// Generates the Official Invoice PDF bytes matching the standard template
  static Future<Uint8List> generateInvoicePdfBytes({
    required EnrollmentModel enrollment,
    InstituteModel? institute,
    CountryModel? country,
    required bool isInstituteCopy,
    InvoiceData? invoiceData,
    bool isArabic = false,
  }) async {
    final pdf = pw.Document();

    // Fonts supporting Arabic and Latin characters
    pw.Font fontRegular;
    pw.Font fontBold;
    try {
      fontRegular = await PdfGoogleFonts.cairoRegular();
      fontBold = await PdfGoogleFonts.cairoBold();
    } catch (_) {
      fontRegular = pw.Font.helvetica();
      fontBold = pw.Font.helveticaBold();
    }

    // Color tokens matching the uploaded PDF
    final primaryNavy = PdfColor.fromHex('#1B2A4A');
    final accentCoral = PdfColor.fromHex('#E8573A');
    final crimsonCommission = PdfColor.fromHex('#991B1B'); // Dark red for commission banner
    final lightGreyBg = PdfColor.fromHex('#F8FAFC');
    final borderGrey = PdfColor.fromHex('#CBD5E1');
    final headerGreyBg = PdfColor.fromHex('#F1F5F9');
    final textDark = PdfColor.fromHex('#0F172A');
    final textMuted = PdfColor.fromHex('#475569');

    final data = invoiceData ??
        InvoiceData.fromEnrollment(
          enrollment: enrollment,
          institute: institute,
          country: country,
        );

    final countryName = country != null && country.nameEn.isNotEmpty
        ? country.nameEn
        : (data.location.isNotEmpty && data.location.contains(',')
            ? data.location.split(',').last.trim()
            : (enrollment.countryName.isNotEmpty ? InvoiceData.toEnglishTerm(enrollment.countryName) : 'International'));

    final isPhil = countryName.toLowerCase().contains('philip');
    final invoiceDateFormatted = DateFormat('dd-MM-yyyy').format(data.invoiceDate);

    pdf.addPage(
      pw.Page(
        pageFormat: PdfPageFormat.a4,
        margin: const pw.EdgeInsets.symmetric(horizontal: 24, vertical: 20),
        theme: pw.ThemeData.withFont(base: fontRegular, bold: fontBold),
        build: (context) {
          return pw.Column(
            crossAxisAlignment: pw.CrossAxisAlignment.stretch,
            children: [
              // ─── 1. Header Bar ─────────────────────────────────────────
              pw.Row(
                mainAxisAlignment: pw.MainAxisAlignment.spaceBetween,
                crossAxisAlignment: pw.CrossAxisAlignment.start,
                children: [
                  // Brand Logo & Title
                  pw.Column(
                    crossAxisAlignment: pw.CrossAxisAlignment.start,
                    children: [
                      pw.Row(
                        crossAxisAlignment: pw.CrossAxisAlignment.center,
                        children: [
                          pw.Text(
                            'GO ',
                            style: pw.TextStyle(
                              fontSize: 20,
                              fontWeight: pw.FontWeight.bold,
                              color: primaryNavy,
                            ),
                          ),
                          pw.Text(
                            'directly',
                            style: pw.TextStyle(
                              fontSize: 20,
                              fontWeight: pw.FontWeight.bold,
                              color: accentCoral,
                            ),
                          ),
                        ],
                      ),
                      pw.SizedBox(height: 1),
                      pw.Text(
                        'Payment Invoice',
                        style: pw.TextStyle(
                          fontSize: 15,
                          fontWeight: pw.FontWeight.bold,
                          color: textDark,
                        ),
                      ),
                      pw.SizedBox(height: 1),
                      pw.Text(
                        'Please keep an electronic or paper copy of this invoice for your records.',
                        style: pw.TextStyle(fontSize: 7, color: textMuted),
                      ),
                    ],
                  ),

                  // Copy Badge & Destination Tag
                  pw.Column(
                    crossAxisAlignment: pw.CrossAxisAlignment.end,
                    children: [
                      pw.Container(
                        padding: const pw.EdgeInsets.symmetric(horizontal: 10, vertical: 3.5),
                        decoration: pw.BoxDecoration(
                          color: isInstituteCopy ? primaryNavy : accentCoral,
                          borderRadius: const pw.BorderRadius.all(pw.Radius.circular(4)),
                        ),
                        child: pw.Text(
                          isInstituteCopy ? 'INSTITUTE COPY' : 'STUDENT COPY',
                          style: pw.TextStyle(
                            color: PdfColors.white,
                            fontSize: 9.5,
                            fontWeight: pw.FontWeight.bold,
                          ),
                        ),
                      ),
                      pw.SizedBox(height: 3),
                      pw.Text(
                        isInstituteCopy
                            ? 'SAMPLE - ${countryName.toUpperCase()} INSTITUTE'
                            : '${countryName.toUpperCase()} INSTITUTE',
                        style: pw.TextStyle(
                          fontSize: 7.5,
                          fontWeight: pw.FontWeight.bold,
                          color: textMuted,
                        ),
                      ),
                    ],
                  ),
                ],
              ),

              pw.SizedBox(height: 6),

              // ─── 2. Metadata 2-Column Grid ────────────────────────────
              pw.Container(
                decoration: pw.BoxDecoration(
                  color: lightGreyBg,
                  borderRadius: const pw.BorderRadius.all(pw.Radius.circular(5)),
                  border: pw.Border.all(color: borderGrey, width: 0.7),
                ),
                child: pw.Column(
                  children: [
                    pw.Padding(
                      padding: const pw.EdgeInsets.symmetric(horizontal: 8, vertical: 5),
                      child: pw.Row(
                        crossAxisAlignment: pw.CrossAxisAlignment.start,
                        children: [
                          // Left Column
                          pw.Expanded(
                            child: pw.Column(
                              children: [
                                _metaItem('Invoice No :', data.invoiceNo),
                                if (isInstituteCopy) ...[
                                  _metaItem('Invoice Date :', invoiceDateFormatted),
                                  _metaItem('Billed To :', data.instituteName),
                                  _metaItem('Student Name :', data.studentName),
                                  _metaItem('Student ID :', data.studentId),
                                  _metaItem('Country of Residence :', data.countryOfResidence),
                                  _metaItem('Location :', data.location),
                                  _metaItem('Course :', data.courseName),
                                ] else ...[
                                  _metaItem('Billed To :', data.studentName),
                                  _metaItem('Country of Residence :', data.countryOfResidence),
                                  _metaItem('Location :', data.location),
                                  _metaItem('Promotion :', data.promotion),
                                  _metaItem('End Date :', data.endDate),
                                ],
                              ],
                            ),
                          ),
                          pw.SizedBox(width: 12),
                          // Right Column
                          pw.Expanded(
                            child: pw.Column(
                              children: [
                                if (isInstituteCopy) ...[
                                  _metaItem('Duration :', data.duration),
                                  _metaItem('Accommodation :', data.accommodation),
                                  _metaItem('Promotion :', data.promotion),
                                  _metaItem('Start Date :', data.startDate),
                                  _metaItem('End Date :', data.endDate),
                                ] else ...[
                                  _metaItem('Invoice Date :', invoiceDateFormatted),
                                  _metaItem('Student ID :', data.studentId),
                                  _metaItem('Passport ID :', data.passportNumber),
                                  _metaItem('Institute :', data.instituteName),
                                  _metaItem('Course :', data.courseName),
                                  _metaItem('Duration :', data.duration),
                                  _metaItem('Accommodation :', data.accommodation),
                                  _metaItem('Start Date :', data.startDate),
                                ],
                              ],
                            ),
                          ),
                        ],
                      ),
                    ),
                    pw.Container(
                      width: double.infinity,
                      padding: const pw.EdgeInsets.symmetric(horizontal: 8, vertical: 3.5),
                      decoration: pw.BoxDecoration(
                        color: headerGreyBg,
                        border: pw.Border(top: pw.BorderSide(color: borderGrey, width: 0.6)),
                      ),
                      child: pw.Text(
                        isInstituteCopy
                            ? 'Commission is calculated according to the agency agreement between Go Directly and the institute.'
                            : 'Important: The Special Study Permit and visa extension are processed by the institute after arrival.',
                        style: pw.TextStyle(
                          fontSize: 7.0,
                          color: textMuted,
                          fontWeight: isInstituteCopy ? pw.FontWeight.bold : pw.FontWeight.normal,
                        ),
                      ),
                    ),
                  ],
                ),
              ),

              pw.SizedBox(height: 6),

              // ─── 3. Table 1: Course & Service Fees ───────────────────
              pw.Container(
                decoration: pw.BoxDecoration(
                  borderRadius: const pw.BorderRadius.all(pw.Radius.circular(5)),
                  border: pw.Border.all(color: borderGrey, width: 0.7),
                ),
                child: pw.Column(
                  children: [
                    // Header
                    _tableHeader(['Course & Service Fees', 'Paid To / When', 'Amount']),
                    // Rows
                    ...data.feeItems.map((item) => _tableRow(
                          item.name,
                          item.paidTo,
                          '${data.currency} ${item.amount.toStringAsFixed(2)}',
                        )),
                    _tableRow(
                      'Subtotal',
                      '',
                      '${data.currency} ${data.subtotal.toStringAsFixed(2)}',
                      isBold: true,
                    ),
                    // Discounts
                    ...data.discountItems.map((item) => _tableRow(
                          item.name,
                          item.paidTo,
                          '- ${data.currency} ${item.amount.toStringAsFixed(2)}',
                          textColor: accentCoral,
                        )),
                    // Total Banner
                    _totalBanner(
                      isInstituteCopy
                          ? 'TOTAL PAYABLE BY STUDENT (same as student copy)'
                          : 'TOTAL PAYABLE NOW',
                      isInstituteCopy
                          ? '${data.currency} ${data.totalPayableByStudent.toStringAsFixed(2)}'
                          : (data.studentSelectedCurrency != null &&
                                  data.studentSelectedCurrency!.isNotEmpty &&
                                  data.studentSelectedCurrency != data.currency &&
                                  data.studentSelectedAmount != null &&
                                  data.studentSelectedAmount! > 0)
                              ? '${data.currency} ${data.totalPayableByStudent.toStringAsFixed(2)}  (≈ ${data.studentSelectedCurrency} ${data.studentSelectedAmount!.toStringAsFixed(2)})'
                              : '${data.currency} ${data.totalPayableByStudent.toStringAsFixed(2)}',
                      primaryNavy,
                    ),
                  ],
                ),
              ),

              pw.SizedBox(height: 5),

              // ─── 4. Table 2: Commission (INSTITUTE COPY ONLY) ───────────
              if (isInstituteCopy) ...[
                pw.Container(
                  decoration: pw.BoxDecoration(
                    borderRadius: const pw.BorderRadius.all(pw.Radius.circular(5)),
                    border: pw.Border.all(color: borderGrey, width: 0.7),
                  ),
                  child: pw.Column(
                    children: [
                      _tableHeader(['Commission Due to Go Directly (in addition to the student\'s total)', 'Paid By', 'Amount']),
                      _tableRow(
                        data.commissionDescription,
                        data.commissionPaidBy,
                        '${data.currency} ${data.commissionAmount.toStringAsFixed(2)}',
                      ),
                      _totalBanner(
                        'TOTAL COMMISSION DUE TO GO DIRECTLY',
                        '${data.currency} ${data.commissionAmount.toStringAsFixed(2)}',
                        crimsonCommission,
                      ),
                    ],
                  ),
                ),
                pw.SizedBox(height: 5),
              ],

              // ─── 5. Table 3: Local Fees (paid on arrival) ────────────
              if (data.localFeeItems.isNotEmpty) ...[
                pw.Container(
                  decoration: pw.BoxDecoration(
                    borderRadius: const pw.BorderRadius.all(pw.Radius.circular(5)),
                    border: pw.Border.all(color: borderGrey, width: 0.7),
                  ),
                  child: pw.Column(
                    children: [
                      if (isPhil) ...[
                        _table4Header(['Local Fees (paid in PHP on arrival)', 'Paid To / When', 'Approx. USD', 'Amount (PHP)']),
                        ...data.localFeeItems.map((item) => _table4Row(
                              item.name,
                              item.paidTo,
                              item.approxUsd > 0 ? 'USD ${item.approxUsd.toStringAsFixed(2)}' : '-',
                              'PHP ${item.localAmount.toStringAsFixed(2)}',
                            )),
                        _table4Row(
                          'Total Local Fees',
                          '',
                          'USD ${data.totalLocalFeesUsd.toStringAsFixed(2)}',
                          'PHP ${data.totalLocalFees.toStringAsFixed(2)}',
                          isBold: true,
                        ),
                        _totalBanner(
                          'ESTIMATED GRAND TOTAL (Payable now + approx. local fees)',
                          'USD ${data.estimatedGrandTotal.toStringAsFixed(2)}',
                          primaryNavy,
                        ),
                      ] else ...[
                        _tableHeader(['Paid on Arrival (${data.localCurrencyCode})', 'Paid To / When', 'Amount']),
                        ...data.localFeeItems.map((item) => _tableRow(
                              item.name,
                              item.paidTo,
                              '${data.localCurrencyCode} ${item.localAmount.toStringAsFixed(2)}',
                            )),
                        _totalBanner(
                          'Total Paid on Arrival',
                          '${data.localCurrencyCode} ${data.totalLocalFees.toStringAsFixed(2)}',
                          primaryNavy,
                        ),
                      ],
                    ],
                  ),
                ),
                if (isPhil)
                  pw.Padding(
                    padding: const pw.EdgeInsets.only(top: 1.5, left: 2),
                    child: pw.Text(
                      'Exchange rate used for estimate: 1 ${data.currency} = ${data.exchangeRate.toStringAsFixed(2)} ${data.localCurrencyCode} (approximate live rate, for guidance only). Local fees are paid in ${data.localCurrencyCode} at the institute and may change.',
                      style: pw.TextStyle(fontSize: 6.2, color: textMuted),
                    ),
                  ),
                pw.SizedBox(height: 5),
              ],

              // ─── 6. Payment Details & Stamp / Seal ───────────────────
              pw.Row(
                crossAxisAlignment: pw.CrossAxisAlignment.start,
                children: [
                  // Left: Payment instructions
                  pw.Expanded(
                    flex: 6,
                    child: pw.Container(
                      padding: const pw.EdgeInsets.all(6),
                      decoration: pw.BoxDecoration(
                        color: lightGreyBg,
                        borderRadius: const pw.BorderRadius.all(pw.Radius.circular(5)),
                        border: pw.Border.all(color: borderGrey, width: 0.7),
                      ),
                      child: isInstituteCopy
                          ? pw.Column(
                              crossAxisAlignment: pw.CrossAxisAlignment.start,
                              children: [
                                pw.Text(
                                  'Commission Payment :',
                                  style: pw.TextStyle(fontSize: 7.5, fontWeight: pw.FontWeight.bold, color: primaryNavy),
                                ),
                                pw.SizedBox(height: 1.5),
                                pw.Text(
                                  'Please transfer the total commission above to Go Directly\'s account below within ${data.commissionDueDays} days of the student\'s start date.',
                                  style: pw.TextStyle(fontSize: 6.8, color: textDark),
                                ),
                                pw.SizedBox(height: 2),
                                _bankRow('Bank Name', data.commissionBankName),
                                _bankRow('Beneficiary Name', data.commissionBeneficiary),
                                _bankRow('Account Number', data.commissionAccountNo),
                                _bankRow('Swift Code', data.commissionSwift),
                                _bankRow('Branch', data.commissionBranch),
                              ],
                            )
                          : pw.Column(
                              crossAxisAlignment: pw.CrossAxisAlignment.start,
                              children: [
                                pw.Text('Payment Methods :', style: pw.TextStyle(fontSize: 7.5, fontWeight: pw.FontWeight.bold, color: primaryNavy)),
                                pw.SizedBox(height: 1.5),
                                if (data.paymentMethod == 'institute_bank' && data.instituteBankDetails != null && data.instituteBankDetails!.bankName.isNotEmpty) ...[
                                  pw.Text('Direct Institute Bank Transfer (${data.instituteBankDetails!.bankName}):', style: pw.TextStyle(fontSize: 6.8, fontWeight: pw.FontWeight.bold, color: textDark)),
                                  pw.SizedBox(height: 2),
                                  _bankRow('Bank Name', data.instituteBankDetails!.bankName),
                                  if (data.instituteBankDetails!.beneficiaryName.isNotEmpty)
                                    _bankRow('Beneficiary', data.instituteBankDetails!.beneficiaryName),
                                  if (data.instituteBankDetails!.accountNumber.isNotEmpty)
                                    _bankRow('Account Number', data.instituteBankDetails!.accountNumber),
                                  if (data.instituteBankDetails!.iban.isNotEmpty)
                                    _bankRow('IBAN', data.instituteBankDetails!.iban),
                                  if (data.instituteBankDetails!.swiftCode.isNotEmpty)
                                    _bankRow('Swift Code', data.instituteBankDetails!.swiftCode),
                                  if (data.instituteBankDetails!.branch.isNotEmpty)
                                    _bankRow('Branch', data.instituteBankDetails!.branch),
                                  if (data.instituteBankDetails!.onlinePaymentLink.isNotEmpty)
                                    _bankRow('Payment Link', data.instituteBankDetails!.onlinePaymentLink),
                                  if (data.instituteBankDetails!.otherPaymentMethods.isNotEmpty)
                                    _bankRow('Other Channels', data.instituteBankDetails!.otherPaymentMethods),
                                  if (data.instituteBankDetails!.notes.isNotEmpty)
                                    _bankRow('Payment Notes', data.instituteBankDetails!.notes),
                                ] else if (data.paymentMethod.startsWith('method:') && data.instituteBankDetails != null) ...[
                                  pw.Text('Official Payment Method (${data.paymentMethod.substring(7)}):', style: pw.TextStyle(fontSize: 6.8, fontWeight: pw.FontWeight.bold, color: textDark)),
                                  pw.SizedBox(height: 2),
                                  if ((data.instituteBankDetails!.additionalPaymentMethods[data.paymentMethod.substring(7)] ?? '').isNotEmpty)
                                    _bankRow('Payment Details', data.instituteBankDetails!.additionalPaymentMethods[data.paymentMethod.substring(7)]!),
                                  if (data.instituteBankDetails!.beneficiaryName.isNotEmpty)
                                    _bankRow('Beneficiary', data.instituteBankDetails!.beneficiaryName),
                                  if (data.instituteBankDetails!.notes.isNotEmpty)
                                    _bankRow('Payment Notes', data.instituteBankDetails!.notes),
                                  if (data.instituteBankDetails!.bankName.isNotEmpty)
                                    _bankRow('Alt Bank', data.instituteBankDetails!.bankName),
                                ] else if (data.paymentMethod == 'online_link' && data.instituteBankDetails != null && data.instituteBankDetails!.onlinePaymentLink.isNotEmpty) ...[
                                  pw.Text('Direct Online Payment Gateway:', style: pw.TextStyle(fontSize: 6.8, fontWeight: pw.FontWeight.bold, color: textDark)),
                                  pw.SizedBox(height: 2),
                                  _bankRow('Payment Link', data.instituteBankDetails!.onlinePaymentLink),
                                  if (data.instituteBankDetails!.otherPaymentMethods.isNotEmpty)
                                    _bankRow('Other Channels', data.instituteBankDetails!.otherPaymentMethods),
                                  if (data.instituteBankDetails!.notes.isNotEmpty)
                                    _bankRow('Payment Notes', data.instituteBankDetails!.notes),
                                ] else ...[
                                  pw.Text('1. Online payment (Visa / Mastercard): www.godirectly.com/pay', style: pw.TextStyle(fontSize: 6.8, color: textDark)),
                                  pw.Text('2. Bank transfer to the account below:', style: pw.TextStyle(fontSize: 6.8, color: textDark)),
                                  pw.SizedBox(height: 2),
                                  _bankRow('Bank Name', data.commissionBankName),
                                  _bankRow('Beneficiary Name', data.commissionBeneficiary),
                                  _bankRow('Account Number', data.commissionAccountNo),
                                  _bankRow('Swift Code', data.commissionSwift),
                                  _bankRow('Branch', data.commissionBranch),
                                ],
                              ],
                            ),
                    ),
                  ),

                  pw.SizedBox(width: 10),

                  // Right: Stamp & Signature
                  pw.Expanded(
                    flex: 4,
                    child: pw.Column(
                      children: [
                        // Stamp Circle
                        pw.Container(
                          width: 65,
                          height: 65,
                          decoration: pw.BoxDecoration(
                            shape: pw.BoxShape.circle,
                            border: pw.Border.all(color: primaryNavy, width: 1.5),
                          ),
                          child: pw.Container(
                            margin: const pw.EdgeInsets.all(2.5),
                            decoration: pw.BoxDecoration(
                              shape: pw.BoxShape.circle,
                              border: pw.Border.all(color: primaryNavy, width: 0.8),
                            ),
                            child: pw.Center(
                              child: pw.Column(
                                mainAxisAlignment: pw.MainAxisAlignment.center,
                                children: [
                                  pw.Text(
                                    'GO DIRECTLY',
                                    style: pw.TextStyle(fontSize: 6.5, fontWeight: pw.FontWeight.bold, color: primaryNavy),
                                  ),
                                  pw.Text(
                                    '* APPROVED *',
                                    style: pw.TextStyle(fontSize: 5.5, fontWeight: pw.FontWeight.bold, color: accentCoral),
                                  ),
                                  pw.Text(
                                    'OFFICIAL SEAL',
                                    style: pw.TextStyle(fontSize: 5.2, color: primaryNavy),
                                  ),
                                ],
                              ),
                            ),
                          ),
                        ),
                        pw.SizedBox(height: 2),
                        pw.Text(
                          'Authorized Stamp & Signature',
                          style: pw.TextStyle(fontSize: 6.5, fontWeight: pw.FontWeight.bold, color: textMuted),
                        ),
                        pw.Container(
                          width: 80,
                          height: 0.8,
                          color: borderGrey,
                          margin: const pw.EdgeInsets.symmetric(vertical: 1.5),
                        ),
                      ],
                    ),
                  ),
                ],
              ),

              pw.SizedBox(height: 4),

              // ─── 7. Notes & Disclaimers ──────────────────────────────
              if (!isInstituteCopy) ...[
                pw.Container(
                  margin: const pw.EdgeInsets.only(bottom: 3),
                  padding: const pw.EdgeInsets.symmetric(horizontal: 6, vertical: 3),
                  decoration: pw.BoxDecoration(
                    color: PdfColor.fromHex('#FFFBEB'),
                    border: pw.Border.all(color: PdfColor.fromHex('#F59E0B'), width: 0.6),
                    borderRadius: const pw.BorderRadius.all(pw.Radius.circular(3)),
                  ),
                  child: pw.Row(
                    crossAxisAlignment: pw.CrossAxisAlignment.start,
                    children: [
                      pw.Text(
                        'Notice: ',
                        style: pw.TextStyle(fontSize: 6.5, fontWeight: pw.FontWeight.bold, color: PdfColor.fromHex('#B45309')),
                      ),
                      pw.Expanded(
                        child: pw.Text(
                          'The final amount payable or transferred may slightly vary due to foreign exchange rate fluctuations, credit card processing fees (Visa / Mastercard), or intermediary / international banking commissions.',
                          style: pw.TextStyle(fontSize: 6.2, color: PdfColor.fromHex('#92400E')),
                        ),
                      ),
                    ],
                  ),
                ),
              ],
              pw.Container(
                padding: const pw.EdgeInsets.all(5),
                decoration: pw.BoxDecoration(
                  color: headerGreyBg,
                  borderRadius: const pw.BorderRadius.all(pw.Radius.circular(4)),
                  border: pw.Border.all(color: borderGrey, width: 0.6),
                ),
                child: pw.Column(
                  crossAxisAlignment: pw.CrossAxisAlignment.start,
                  children: [
                    pw.Text('Notes :', style: pw.TextStyle(fontSize: 7, fontWeight: pw.FontWeight.bold, color: primaryNavy)),
                    pw.SizedBox(height: 1.5),
                    if (isInstituteCopy)
                      ...data.instituteNotes.map((n) => _bulletNote(n))
                    else ...[
                      ...data.studentNotes.map((n) => _bulletNote(n)),
                      if (data.instituteBankDetails != null && data.instituteBankDetails!.notes.isNotEmpty)
                        _bulletNote('Payment & Wire Transfer Terms: ${data.instituteBankDetails!.notes}'),
                      if (data.instituteBankDetails != null && data.instituteBankDetails!.otherPaymentMethods.isNotEmpty)
                        _bulletNote('Alternative Payment Methods: ${data.instituteBankDetails!.otherPaymentMethods}'),
                    ],
                  ],
                ),
              ),

              pw.Spacer(),

              // ─── 8. Footer ────────────────────────────────────────────
              pw.Container(
                padding: const pw.EdgeInsets.only(top: 3),
                decoration: pw.BoxDecoration(
                  border: pw.Border(top: pw.BorderSide(color: borderGrey, width: 0.7)),
                ),
                child: pw.Row(
                  mainAxisAlignment: pw.MainAxisAlignment.spaceBetween,
                  children: [
                    pw.Text(
                      '${data.companyName} • ${data.companyAddress}',
                      style: pw.TextStyle(fontSize: 6.5, fontWeight: pw.FontWeight.bold, color: textDark),
                    ),
                    pw.Text(
                      isInstituteCopy
                          ? 'Email: ${data.companyPartnershipEmail} • Website: ${data.companyWebsite}'
                          : 'Email: ${data.companyEmail} • Website: ${data.companyWebsite}',
                      style: pw.TextStyle(fontSize: 6.5, color: textMuted),
                    ),
                  ],
                ),
              ),
            ],
          );
        },
      ),
    );

    return pdf.save();
  }

  static pw.Widget _metaItem(String label, String value) {
    return pw.Padding(
      padding: const pw.EdgeInsets.symmetric(vertical: 1.2),
      child: pw.Row(
        crossAxisAlignment: pw.CrossAxisAlignment.start,
        children: [
          pw.SizedBox(
            width: 85,
            child: pw.Text(
              label,
              style: pw.TextStyle(fontSize: 6.8, color: PdfColor.fromHex('#475569'), fontWeight: pw.FontWeight.bold),
            ),
          ),
          pw.Expanded(
            child: pw.Text(
              value,
              style: pw.TextStyle(fontSize: 6.8, color: PdfColor.fromHex('#0F172A'), fontWeight: pw.FontWeight.bold),
              maxLines: 1,
            ),
          ),
        ],
      ),
    );
  }

  static pw.Widget _tableHeader(List<String> titles) {
    return pw.Container(
      color: PdfColor.fromHex('#F1F5F9'),
      padding: const pw.EdgeInsets.symmetric(horizontal: 7, vertical: 3.5),
      child: pw.Row(
        children: [
          pw.Expanded(
            flex: 5,
            child: pw.Text(titles[0], style: pw.TextStyle(fontSize: 7.2, fontWeight: pw.FontWeight.bold, color: PdfColor.fromHex('#1E1B4B'))),
          ),
          pw.Expanded(
            flex: 3,
            child: pw.Text(titles[1], style: pw.TextStyle(fontSize: 7.2, fontWeight: pw.FontWeight.bold, color: PdfColor.fromHex('#1E1B4B'))),
          ),
          pw.Expanded(
            flex: 2,
            child: pw.Text(titles[2], textAlign: pw.TextAlign.right, style: pw.TextStyle(fontSize: 7.2, fontWeight: pw.FontWeight.bold, color: PdfColor.fromHex('#1E1B4B'))),
          ),
        ],
      ),
    );
  }

  static pw.Widget _tableRow(String item, String paidTo, String amount, {bool isBold = false, PdfColor? textColor}) {
    return pw.Container(
      padding: const pw.EdgeInsets.symmetric(horizontal: 7, vertical: 2.8),
      decoration: pw.BoxDecoration(
        border: pw.Border(top: pw.BorderSide(color: PdfColor.fromHex('#E2E8F0'), width: 0.5)),
      ),
      child: pw.Row(
        children: [
          pw.Expanded(
            flex: 5,
            child: pw.Text(
              item,
              style: pw.TextStyle(
                fontSize: 6.8,
                fontWeight: isBold ? pw.FontWeight.bold : pw.FontWeight.normal,
                color: textColor ?? PdfColor.fromHex('#0F172A'),
              ),
            ),
          ),
          pw.Expanded(
            flex: 3,
            child: pw.Text(
              paidTo,
              style: pw.TextStyle(fontSize: 6.5, color: PdfColor.fromHex('#64748B')),
            ),
          ),
          pw.Expanded(
            flex: 2,
            child: pw.Text(
              amount,
              textAlign: pw.TextAlign.right,
              style: pw.TextStyle(
                fontSize: 6.8,
                fontWeight: isBold ? pw.FontWeight.bold : pw.FontWeight.normal,
                color: textColor ?? PdfColor.fromHex('#0F172A'),
              ),
            ),
          ),
        ],
      ),
    );
  }

  static pw.Widget _table4Header(List<String> titles) {
    return pw.Container(
      color: PdfColor.fromHex('#F1F5F9'),
      padding: const pw.EdgeInsets.symmetric(horizontal: 7, vertical: 3.5),
      child: pw.Row(
        children: [
          pw.Expanded(
            flex: 5,
            child: pw.Text(titles[0], style: pw.TextStyle(fontSize: 7.2, fontWeight: pw.FontWeight.bold, color: PdfColor.fromHex('#1E1B4B'))),
          ),
          pw.Expanded(
            flex: 3,
            child: pw.Text(titles[1], style: pw.TextStyle(fontSize: 7.2, fontWeight: pw.FontWeight.bold, color: PdfColor.fromHex('#1E1B4B'))),
          ),
          pw.Expanded(
            flex: 2,
            child: pw.Text(titles[2], textAlign: pw.TextAlign.right, style: pw.TextStyle(fontSize: 7.2, fontWeight: pw.FontWeight.bold, color: PdfColor.fromHex('#1E1B4B'))),
          ),
          pw.Expanded(
            flex: 2,
            child: pw.Text(titles[3], textAlign: pw.TextAlign.right, style: pw.TextStyle(fontSize: 7.2, fontWeight: pw.FontWeight.bold, color: PdfColor.fromHex('#1E1B4B'))),
          ),
        ],
      ),
    );
  }

  static pw.Widget _table4Row(String item, String paidTo, String approxUsd, String amount, {bool isBold = false}) {
    return pw.Container(
      padding: const pw.EdgeInsets.symmetric(horizontal: 7, vertical: 2.8),
      decoration: pw.BoxDecoration(
        border: pw.Border(top: pw.BorderSide(color: PdfColor.fromHex('#E2E8F0'), width: 0.5)),
      ),
      child: pw.Row(
        children: [
          pw.Expanded(
            flex: 5,
            child: pw.Text(
              item,
              style: pw.TextStyle(
                fontSize: 6.8,
                fontWeight: isBold ? pw.FontWeight.bold : pw.FontWeight.normal,
                color: PdfColor.fromHex('#0F172A'),
              ),
            ),
          ),
          pw.Expanded(
            flex: 3,
            child: pw.Text(
              paidTo,
              style: pw.TextStyle(fontSize: 6.5, color: PdfColor.fromHex('#64748B')),
            ),
          ),
          pw.Expanded(
            flex: 2,
            child: pw.Text(
              approxUsd,
              textAlign: pw.TextAlign.right,
              style: pw.TextStyle(fontSize: 6.5, color: PdfColor.fromHex('#64748B')),
            ),
          ),
          pw.Expanded(
            flex: 2,
            child: pw.Text(
              amount,
              textAlign: pw.TextAlign.right,
              style: pw.TextStyle(
                fontSize: 6.8,
                fontWeight: isBold ? pw.FontWeight.bold : pw.FontWeight.normal,
                color: PdfColor.fromHex('#0F172A'),
              ),
            ),
          ),
        ],
      ),
    );
  }

  static pw.Widget _totalBanner(String title, String amount, PdfColor color) {
    return pw.Container(
      color: color,
      padding: const pw.EdgeInsets.symmetric(horizontal: 7, vertical: 4),
      child: pw.Row(
        mainAxisAlignment: pw.MainAxisAlignment.spaceBetween,
        children: [
          pw.Text(
            title,
            style: pw.TextStyle(fontSize: 7.5, fontWeight: pw.FontWeight.bold, color: PdfColors.white),
          ),
          pw.Text(
            amount,
            style: pw.TextStyle(fontSize: 8, fontWeight: pw.FontWeight.bold, color: PdfColors.white),
          ),
        ],
      ),
    );
  }

  static pw.Widget _bankRow(String label, String value) {
    return pw.Padding(
      padding: const pw.EdgeInsets.symmetric(vertical: 0.6),
      child: pw.Row(
        children: [
          pw.SizedBox(
            width: 75,
            child: pw.Text('$label :', style: pw.TextStyle(fontSize: 6.5, color: PdfColor.fromHex('#64748B'))),
          ),
          pw.Text(value, style: pw.TextStyle(fontSize: 6.5, fontWeight: pw.FontWeight.bold, color: PdfColor.fromHex('#0F172A'))),
        ],
      ),
    );
  }

  static pw.Widget _bulletNote(String text) {
    return pw.Padding(
      padding: const pw.EdgeInsets.symmetric(vertical: 0.5),
      child: pw.Row(
        crossAxisAlignment: pw.CrossAxisAlignment.start,
        children: [
          pw.Text('• ', style: pw.TextStyle(fontSize: 6.5, fontWeight: pw.FontWeight.bold, color: PdfColor.fromHex('#1B2A4A'))),
          pw.Expanded(
            child: pw.Text(text, style: pw.TextStyle(fontSize: 6.5, color: PdfColor.fromHex('#334155'))),
          ),
        ],
      ),
    );
  }

  // ─── Direct Printing & Export Methods ─────────────────────────────────────

  /// Generates Student Copy bytes
  static Future<Uint8List> generateStudentInvoiceBytes({
    required EnrollmentModel enrollment,
    InstituteModel? institute,
    CountryModel? country,
    InvoiceData? invoiceData,
    bool isArabic = false,
  }) async {
    return generateInvoicePdfBytes(
      enrollment: enrollment,
      institute: institute,
      country: country,
      isInstituteCopy: false,
      invoiceData: invoiceData,
      isArabic: isArabic,
    );
  }

  /// Generates Institute Copy bytes
  static Future<Uint8List> generateInstituteCopyBytes({
    required EnrollmentModel enrollment,
    InstituteModel? institute,
    CountryModel? country,
    InvoiceData? invoiceData,
    bool isArabic = false,
  }) async {
    return generateInvoicePdfBytes(
      enrollment: enrollment,
      institute: institute,
      country: country,
      isInstituteCopy: true,
      invoiceData: invoiceData,
      isArabic: isArabic,
    );
  }

  /// Legacy helper for university notice
  static Future<Uint8List> generateInstituteNoticeBytes({
    required EnrollmentModel enrollment,
    InstituteModel? institute,
    CountryModel? country,
    InvoiceData? invoiceData,
    bool isArabic = false,
  }) async {
    return generateInstituteCopyBytes(
      enrollment: enrollment,
      institute: institute,
      country: country,
      invoiceData: invoiceData,
      isArabic: isArabic,
    );
  }

  /// Triggers browser print / PDF download for student invoice
  static Future<void> printStudentInvoice({
    required EnrollmentModel enrollment,
    InstituteModel? institute,
    CountryModel? country,
    InvoiceData? invoiceData,
    bool isArabic = false,
  }) async {
    final pdfBytes = await generateStudentInvoiceBytes(
      enrollment: enrollment,
      institute: institute,
      country: country,
      invoiceData: invoiceData,
      isArabic: isArabic,
    );
    await Printing.layoutPdf(
      onLayout: (format) => pdfBytes,
      name: 'Invoice_Student_${enrollment.referenceNumber}.pdf',
    );
  }

  /// Triggers browser print / PDF download for institute invoice
  static Future<void> printInstituteLetter({
    required EnrollmentModel enrollment,
    InstituteModel? institute,
    CountryModel? country,
    InvoiceData? invoiceData,
  }) async {
    final pdfBytes = await generateInstituteCopyBytes(
      enrollment: enrollment,
      institute: institute,
      country: country,
      invoiceData: invoiceData,
      isArabic: false,
    );
    await Printing.layoutPdf(
      onLayout: (format) => pdfBytes,
      name: 'Invoice_Institute_${enrollment.referenceNumber}.pdf',
    );
  }
}
