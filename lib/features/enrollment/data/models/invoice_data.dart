import 'package:go_directly_dash/features/services/data/models/service_model.dart';
import 'package:intl/intl.dart';
import '../../../../core/services/exchange_rate_service.dart';
import 'package:go_directly_dash/features/enrollment/data/models/enrollment_model.dart';
import 'package:go_directly_dash/features/institutes/data/models/institute_model.dart';
import 'package:go_directly_dash/features/countries/data/models/country_model.dart';
import 'package:go_directly_dash/features/settings/data/models/company_info_model.dart';

/// Represents a single fee item in Table 1 (Course & Service Fees)
class InvoiceFeeItem {
  final String id;
  String name;
  String paidTo; // e.g. "Go Directly - now"
  double amount;
  bool isDiscount;
  bool isRefundable;

  InvoiceFeeItem({
    required this.id,
    required this.name,
    this.paidTo = 'Go Directly - now',
    required this.amount,
    this.isDiscount = false,
    this.isRefundable = false,
  });

  InvoiceFeeItem copyWith({
    String? id,
    String? name,
    String? paidTo,
    double? amount,
    bool? isDiscount,
    bool? isRefundable,
  }) {
    return InvoiceFeeItem(
      id: id ?? this.id,
      name: name ?? this.name,
      paidTo: paidTo ?? this.paidTo,
      amount: amount ?? this.amount,
      isDiscount: isDiscount ?? this.isDiscount,
      isRefundable: isRefundable ?? this.isRefundable,
    );
  }
}

/// Represents a local fee item in Table 3 (Paid on Arrival / Local Fees)
class InvoiceLocalFeeItem {
  final String id;
  String name;
  String paidTo; // e.g. "Institute - on arrival" or "Landlord - on arrival"
  double localAmount;
  double approxUsd;
  bool isRefundable;

  InvoiceLocalFeeItem({
    required this.id,
    required this.name,
    this.paidTo = 'Institute - on arrival',
    required this.localAmount,
    this.approxUsd = 0.0,
    this.isRefundable = false,
  });

  InvoiceLocalFeeItem copyWith({
    String? id,
    String? name,
    String? paidTo,
    double? localAmount,
    double? approxUsd,
    bool? isRefundable,
  }) {
    return InvoiceLocalFeeItem(
      id: id ?? this.id,
      name: name ?? this.name,
      paidTo: paidTo ?? this.paidTo,
      localAmount: localAmount ?? this.localAmount,
      approxUsd: approxUsd ?? this.approxUsd,
      isRefundable: isRefundable ?? this.isRefundable,
    );
  }
}

/// Fully editable and dynamic Invoice Data Engine
class InvoiceData {
  String invoiceNo;
  DateTime invoiceDate;
  String studentName;
  String studentId;
  String passportNumber;
  String countryOfResidence;
  String instituteName;
  String location;
  String courseName;
  String duration;
  String lessonsPerDayOrWeek;
  String accommodation;
  String meals;
  String promotion;
  int numberOfStudents;
  String startDate;
  String endDate;
  String currency;
  String localCurrencyCode;
  double exchangeRate;

  List<InvoiceFeeItem> feeItems;
  List<InvoiceFeeItem> discountItems;

  // Commission details for Institute Copy
  String commissionDescription;
  double commissionRate; // e.g. 20.0 or 25.0
  double commissionAmount;
  String commissionPaidBy;
  String commissionBankName;
  String commissionBeneficiary;
  String commissionAccountNo;
  String commissionSwift;
  String commissionBranch;
  int commissionDueDays;

  // Selected settlement method & institute bank details
  String paymentMethod; // 'institute_bank' | 'online_link'
  InstituteBankDetails? instituteBankDetails;

  List<InvoiceLocalFeeItem> localFeeItems;

  // Notes
  List<String> studentNotes;
  List<String> instituteNotes;

  // Institute Contact & Student Currency
  String instituteEmail;
  String? studentSelectedCurrency;
  double? studentSelectedAmount;

  // Company Information (Dynamic from Firestore)
  String companyEmail;
  String companyPartnershipEmail;
  String companyName;
  String companyAddress;
  String companyWebsite;
  String companyPhone;

  InvoiceData({
    required this.invoiceNo,
    required this.invoiceDate,
    required this.studentName,
    required this.studentId,
    required this.passportNumber,
    required this.countryOfResidence,
    required this.instituteName,
    required this.location,
    required this.courseName,
    required this.duration,
    this.lessonsPerDayOrWeek = '',
    required this.accommodation,
    this.meals = '',
    required this.promotion,
    this.numberOfStudents = 1,
    required this.startDate,
    required this.endDate,
    required this.currency,
    required this.localCurrencyCode,
    required this.exchangeRate,
    required this.feeItems,
    required this.discountItems,
    required this.commissionDescription,
    required this.commissionRate,
    required this.commissionAmount,
    this.commissionPaidBy = 'Institute to Go Directly',
    this.commissionBankName = 'Sample Bank Berhad',
    this.commissionBeneficiary = 'Go Directly Sdn. Bhd.',
    this.commissionAccountNo = 'XXXX-XXXX-XXXX',
    this.commissionSwift = 'SMPLMYKL',
    this.commissionBranch = 'Kuala Lumpur Main Branch',
    this.commissionDueDays = 14,
    this.paymentMethod = 'institute_bank',
    this.instituteBankDetails,
    required this.localFeeItems,
    required this.studentNotes,
    required this.instituteNotes,
    this.instituteEmail = '',
    this.studentSelectedCurrency,
    this.studentSelectedAmount,
    this.companyEmail = 'help@godirectly.com',
    this.companyPartnershipEmail = 'partnership@godirectly.com',
    this.companyName = 'Go Directly Sdn. Bhd.',
    this.companyAddress = 'Kuala Lumpur, Malaysia',
    this.companyWebsite = 'www.godirectly.com',
    this.companyPhone = '+60 11-2345 6789',
  });

  // Calculations
  double get subtotal => feeItems.fold(0.0, (sum, item) => sum + item.amount);
  double get totalDiscounts => discountItems.fold(0.0, (sum, item) => sum + item.amount);
  double get totalPayableByStudent => (subtotal - totalDiscounts).clamp(0.0, double.infinity);

  double get totalLocalFees => localFeeItems.fold(0.0, (sum, item) => sum + item.localAmount);
  double get totalLocalFeesUsd => localFeeItems.fold(
      0.0,
      (sum, item) =>
          sum +
          (item.approxUsd > 0
              ? item.approxUsd
              : (exchangeRate > 0 ? item.localAmount / exchangeRate : 0.0)));

  double get estimatedGrandTotal {
    if (currency == 'USD') {
      return totalPayableByStudent + totalLocalFeesUsd;
    } else {
      return totalPayableByStudent + totalLocalFees;
    }
  }

  void recalculateCommission() {
    final tuition = feeItems.where((i) => i.name.toLowerCase().contains('tuition')).firstOrNull?.amount ?? 0.0;
    final accom = feeItems.where((i) => i.name.toLowerCase().contains('accom')).firstOrNull?.amount ?? 0.0;
    final instDisc = discountItems
            .where((i) => i.name.toLowerCase().contains('institute') || i.name.toLowerCase().contains('promo'))
            .firstOrNull
            ?.amount ??
        0.0;

    if (commissionDescription.contains('tuition + accommodation') || commissionDescription.contains('accommodation')) {
      final base = (tuition + accom - instDisc).clamp(0.0, double.infinity);
      commissionAmount = base * (commissionRate / 100.0);
    } else {
      final base = (tuition - instDisc).clamp(0.0, double.infinity);
      commissionAmount = base * (commissionRate / 100.0);
    }
  }

  InvoiceData copyWith({
    String? invoiceNo,
    DateTime? invoiceDate,
    String? studentName,
    String? studentId,
    String? passportNumber,
    String? countryOfResidence,
    String? instituteName,
    String? location,
    String? courseName,
    String? duration,
    String? lessonsPerDayOrWeek,
    String? accommodation,
    String? meals,
    String? promotion,
    int? numberOfStudents,
    String? startDate,
    String? endDate,
    String? currency,
    String? localCurrencyCode,
    double? exchangeRate,
    List<InvoiceFeeItem>? feeItems,
    List<InvoiceFeeItem>? discountItems,
    String? commissionDescription,
    double? commissionRate,
    double? commissionAmount,
    String? commissionPaidBy,
    String? commissionBankName,
    String? commissionBeneficiary,
    String? commissionAccountNo,
    String? commissionSwift,
    String? commissionBranch,
    int? commissionDueDays,
    String? paymentMethod,
    InstituteBankDetails? instituteBankDetails,
    List<InvoiceLocalFeeItem>? localFeeItems,
    List<String>? studentNotes,
    List<String>? instituteNotes,
    String? instituteEmail,
    String? studentSelectedCurrency,
    double? studentSelectedAmount,
  }) {
    return InvoiceData(
      invoiceNo: invoiceNo ?? this.invoiceNo,
      invoiceDate: invoiceDate ?? this.invoiceDate,
      studentName: studentName ?? this.studentName,
      studentId: studentId ?? this.studentId,
      passportNumber: passportNumber ?? this.passportNumber,
      countryOfResidence: countryOfResidence ?? this.countryOfResidence,
      instituteName: instituteName ?? this.instituteName,
      location: location ?? this.location,
      courseName: courseName ?? this.courseName,
      duration: duration ?? this.duration,
      lessonsPerDayOrWeek: lessonsPerDayOrWeek ?? this.lessonsPerDayOrWeek,
      accommodation: accommodation ?? this.accommodation,
      meals: meals ?? this.meals,
      promotion: promotion ?? this.promotion,
      numberOfStudents: numberOfStudents ?? this.numberOfStudents,
      startDate: startDate ?? this.startDate,
      endDate: endDate ?? this.endDate,
      currency: currency ?? this.currency,
      localCurrencyCode: localCurrencyCode ?? this.localCurrencyCode,
      exchangeRate: exchangeRate ?? this.exchangeRate,
      feeItems: feeItems ?? List.from(this.feeItems),
      discountItems: discountItems ?? List.from(this.discountItems),
      commissionDescription: commissionDescription ?? this.commissionDescription,
      commissionRate: commissionRate ?? this.commissionRate,
      commissionAmount: commissionAmount ?? this.commissionAmount,
      commissionPaidBy: commissionPaidBy ?? this.commissionPaidBy,
      commissionBankName: commissionBankName ?? this.commissionBankName,
      commissionBeneficiary: commissionBeneficiary ?? this.commissionBeneficiary,
      commissionAccountNo: commissionAccountNo ?? this.commissionAccountNo,
      commissionSwift: commissionSwift ?? this.commissionSwift,
      commissionBranch: commissionBranch ?? this.commissionBranch,
      commissionDueDays: commissionDueDays ?? this.commissionDueDays,
      paymentMethod: paymentMethod ?? this.paymentMethod,
      instituteBankDetails: instituteBankDetails ?? this.instituteBankDetails,
      localFeeItems: localFeeItems ?? List.from(this.localFeeItems),
      studentNotes: studentNotes ?? List.from(this.studentNotes),
      instituteNotes: instituteNotes ?? List.from(this.instituteNotes),
      instituteEmail: instituteEmail ?? this.instituteEmail,
      studentSelectedCurrency: studentSelectedCurrency ?? this.studentSelectedCurrency,
      studentSelectedAmount: studentSelectedAmount ?? this.studentSelectedAmount,
    );
  }

  /// Helper to convert standard Arabic enrollment/fee terms to clean professional English for the invoice
  static String toEnglishTerm(String raw) {
    final t = raw.trim();
    if (t.isEmpty) return '';
    final lower = t.toLowerCase();

    if (t.contains('رسوم دراسة') || t.contains('رسوم الدورة') || (t.contains('الدراسة') && !t.contains('بلد')) || lower.contains('tuition')) {
      return 'Course Tuition Fees';
    }
    if (t.contains('رسوم التسجيل') || t.contains('تسجيل') || lower.contains('registration')) {
      return 'Registration Fee';
    }
    if (t.contains('كتب') || t.contains('مواد') || lower.contains('book')) {
      return 'Books & Learning Materials';
    }
    if (t.contains('استقبال من المطار') || t.contains('استقبال المطار') || lower.contains('airport pickup') || lower.contains('airport transfer')) {
      return 'Airport Pickup & Transfer';
    }
    if (t.contains('توصيل للسكن') || t.contains('توصيل سكن') || lower.contains('housing transfer')) {
      return 'Accommodation Transfer';
    }
    if (t.contains('سكن مع عائلة') || lower.contains('homestay')) {
      return 'Homestay Accommodation';
    }
    if (t.contains('غرفة فردية') || lower.contains('single room')) {
      return 'Single Room Accommodation';
    }
    if (t.contains('غرفة مشتركة') || lower.contains('shared room') || lower.contains('twin')) {
      return 'Twin / Shared Room Accommodation';
    }
    if (t.contains('سكن') || lower.contains('housing') || lower.contains('accom')) {
      return 'Accommodation';
    }
    if (t.contains('تأشيرة') || t.contains('فيزا') || lower.contains('visa')) {
      return 'Visa & Processing Fee';
    }
    if (t.contains('تأمين صحي') || t.contains('تأمين') || lower.contains('insurance')) {
      return 'Medical & Health Insurance';
    }
    if (t.contains('اختبار تحديد المستوى') || lower.contains('placement')) {
      return 'Placement Test Fee';
    }
    if (t.contains('ما أحتاج سكن') || t.contains('بدون سكن') || lower.contains('none') || lower.contains('no housing')) {
      return 'None';
    }
    return raw;
  }

  factory InvoiceData.fromEnrollment({
    required EnrollmentModel enrollment,
    InstituteModel? institute,
    CountryModel? country,
    String? paymentMethod,
    CompanyInfoModel? companyInfo,
    List<ServiceModel>? servicesList,
  }) {
    final effectivePaymentMethod = paymentMethod ??
        (institute?.bankDetails != null && institute!.bankDetails!.bankName.isNotEmpty
            ? 'institute_bank'
            : (institute?.bankDetails != null && institute!.bankDetails!.onlinePaymentLink.isNotEmpty
                ? 'online_link'
                : (institute?.bankDetails != null && institute!.bankDetails!.additionalPaymentMethods.isNotEmpty
                    ? 'method:${institute.bankDetails!.additionalPaymentMethods.keys.first}'
                    : 'institute_bank')));
    final student = enrollment.students.isNotEmpty ? enrollment.students.first : null;
    final studentName = student?.name.isNotEmpty == true ? student!.name : 'Ahmed Ali Mohammed';
    final studentPassport = (student != null && student.passportNumber.isNotEmpty) ? student.passportNumber : 'Attached';
    final studentNationality = student?.nationality.isNotEmpty == true ? student!.nationality : 'Saudi Arabia';
    final courseType = student?.courseType.isNotEmpty == true ? student!.courseType : 'General English';
    final durationStr = student?.months.isNotEmpty == true ? student!.months : '8 Weeks';

    // ── Helper to resolve 2-3 letter country code without punctuation ────────
    String resolveCountryCode(String raw) {
      final clean = raw.replaceAll(RegExp(r'[^A-Za-z0-9]'), '').toUpperCase();
      if (clean.length >= 2 && clean.length <= 4) return clean;
      final lower = raw.trim().toLowerCase();
      if (lower.contains('saudi') || lower.contains('سعود')) return 'SA';
      if (lower.contains('egypt') || lower.contains('مصر')) return 'EG';
      if (lower.contains('malay') || lower.contains('ماليز')) return 'MY';
      if (lower.contains('philip') || lower.contains('فلبين')) return 'PH';
      if (lower.contains('united kingdom') || lower.contains('uk') || lower.contains('بريطانيا') || lower.contains('إنجلترا')) return 'GB';
      if (lower.contains('united states') || lower.contains('usa') || lower.contains('أمريكا') || lower.contains('امريكا')) return 'US';
      if (lower.contains('ireland') || lower.contains('أيرلندا') || lower.contains('ايرلندا')) return 'IE';
      if (lower.contains('south africa') || lower.contains('جنوب أفريقيا') || lower.contains('جنوب افريقيا')) return 'ZA';
      if (lower.contains('emirates') || lower.contains('uae') || lower.contains('إمارات') || lower.contains('امارات')) return 'AE';
      if (lower.contains('qatar') || lower.contains('قطر')) return 'QA';
      if (lower.contains('kuwait') || lower.contains('كويت')) return 'KW';
      if (lower.contains('oman') || lower.contains('عمان')) return 'OM';
      if (lower.contains('bahrain') || lower.contains('بحرين')) return 'BH';
      if (lower.contains('jordan') || lower.contains('أردن') || lower.contains('اردن')) return 'JO';
      if (clean.isNotEmpty) {
        return clean.substring(0, clean.length >= 2 ? 2 : clean.length);
      }
      return 'SA';
    }

    // ── Deterministic Non-Sequential Custom IDs (Per Ustaz Hilal) ────────────
    // Clean passport: alphanumeric uppercase, no dashes or spaces
    final rawPassport = (student != null && student.passportNumber.isNotEmpty)
        ? student.passportNumber
        : (enrollment.referenceNumber.isNotEmpty ? enrollment.referenceNumber : '123456');
    final cleanPassport = rawPassport.replaceAll(RegExp(r'[\s\-_]'), '').toUpperCase();

    // Student Nationality Code (e.g. EG, SA)
    final studentNatCode = resolveCountryCode(
      student?.nationalityCode.isNotEmpty == true
          ? student!.nationalityCode
          : (student?.nationality.isNotEmpty == true ? student!.nationality : 'SA'),
    );

    // 1) Student ID = [رمز الجنسية][رقم الجواز] (e.g. EG1231321321321) - No dashes
    final studentId = '$studentNatCode$cleanPassport';

    // Last 4 digits of contact phone number
    final rawPhone = enrollment.contactWhatsapp.isNotEmpty
        ? enrollment.contactWhatsapp
        : (enrollment.contactCountryCode.isNotEmpty ? enrollment.contactCountryCode : '0000');
    final phoneDigits = rawPhone.replaceAll(RegExp(r'\D'), '');
    final phoneLast4 = phoneDigits.length >= 4
        ? phoneDigits.substring(phoneDigits.length - 4)
        : phoneDigits.padLeft(4, '0');

    // Host Country Code (e.g. MY, PH, GB)
    final hostCountryCode = resolveCountryCode(
      country?.id.isNotEmpty == true
          ? country!.id
          : (country?.nameEn.isNotEmpty == true
              ? country!.nameEn
              : (enrollment.countryId.isNotEmpty
                  ? enrollment.countryId
                  : enrollment.countryName)),
    );

    // Institute Code (e.g. BER)
    String instCode = '';
    if (institute != null && institute.code.isNotEmpty) {
      instCode = institute.code.replaceAll(RegExp(r'[\s\-_]'), '').toUpperCase();
    } else if (institute != null && institute.nameEn.isNotEmpty) {
      instCode = institute.nameEn.replaceAll(RegExp(r'[^A-Za-z0-9]'), '').toUpperCase();
      if (instCode.length > 4) instCode = instCode.substring(0, 3);
    } else if (enrollment.instituteNameEn.isNotEmpty) {
      instCode = enrollment.instituteNameEn.replaceAll(RegExp(r'[^A-Za-z0-9]'), '').toUpperCase();
      if (instCode.length > 4) instCode = instCode.substring(0, 3);
    } else {
      instCode = 'INST';
    }

    // 2) Invoice ID = [رقم الجواز][آخر 4 أرقام من الهاتف][رمز الدولة][رمز الدولة المضيفة][رمز المعهد] - No dashes
    final invoiceNo = '$cleanPassport$phoneLast4$studentNatCode$hostCountryCode$instCode';

    final instituteName = institute != null
        ? institute.nameEn
        : (enrollment.instituteNameEn.isNotEmpty ? enrollment.instituteNameEn : enrollment.instituteNameAr);

    final countryName = country != null
        ? country.nameEn
        : (enrollment.countryName.isNotEmpty ? enrollment.countryName : 'International');

    final cityName = institute?.cityEn.isNotEmpty == true
        ? institute!.cityEn
        : (institute?.cityAr.isNotEmpty == true ? institute!.cityAr : '');

    final locationText = cityName.isNotEmpty ? '$cityName, $countryName' : countryName;

    final startParsed = student?.startDate.isNotEmpty == true
        ? (DateTime.tryParse(student!.startDate) ?? DateTime.now().add(const Duration(days: 14)))
        : DateTime.now().add(const Duration(days: 14));
    final endParsed = startParsed.add(const Duration(days: 56)); // default 8 weeks

    final startDateFormatted = DateFormat('MMMM dd, yyyy').format(startParsed);
    final endDateFormatted = DateFormat('MMMM dd, yyyy').format(endParsed);

    // Institute designated currency takes priority for all invoices (both institute & student copies)
    final currency = (institute != null && institute.currency.isNotEmpty)
        ? institute.currency
        : (institute?.bankDetails?.currency.isNotEmpty == true
            ? institute!.bankDetails!.currency
            : (enrollment.currency.isNotEmpty
                ? enrollment.currency
                : (country?.currency.isNotEmpty == true ? country!.currency : 'RM')));

    final isPhil = countryName.toLowerCase().contains('philip');
    final isJapan = countryName.toLowerCase().contains('japan') || countryName.contains('اليابان');
    final isMalay = countryName.toLowerCase().contains('malay') || currency == 'MYR' || currency == 'RM';
    final localCurrencyCode = isPhil
        ? 'PHP'
        : (isJapan
            ? 'JPY'
            : (isMalay
                ? 'MYR'
                : (country?.currency.isNotEmpty == true ? country!.currency : currency)));

    final liveRate = ExchangeRateService.instance.getRate(currency, localCurrencyCode);
    final exchangeRate = liveRate > 0 ? liveRate : (isPhil ? 58.0 : (isJapan ? 155.0 : 1.0));

    // ── 1. Resolve Course from Institute ──────────────────────────────────────
    CourseModel? matchedCourse;
    if (institute != null && institute.courses.isNotEmpty) {
      matchedCourse = institute.courses.where((c) {
        return c.id == courseType ||
            c.nameAr == courseType ||
            c.nameEn == courseType ||
            (courseType.isNotEmpty && c.nameAr.toLowerCase() == courseType.toLowerCase()) ||
            (courseType.isNotEmpty && c.nameEn.toLowerCase() == courseType.toLowerCase());
      }).firstOrNull;

      matchedCourse ??= institute.courses.where((c) {
        if (courseType.isEmpty) return false;
        return courseType.contains(c.nameAr) ||
            courseType.contains(c.nameEn) ||
            c.nameAr.contains(courseType) ||
            c.nameEn.contains(courseType);
      }).firstOrNull;

      matchedCourse ??= institute.courses.firstOrNull;
    }

    // ── 2. Resolve Duration & Unit ────────────────────────────────────────────
    final (duration, durationUnit) = DurationHelper.parse(durationStr, matchedCourse);
    final isWeeks = durationUnit == 'weeks';

    // ── 3. Resolve Pricing Rule ───────────────────────────────────────────────
    CountryPriceRule? matchedRule;
    if (matchedCourse != null) {
      final nationalityCode = student?.nationalityCode ?? '';
      matchedRule = matchedCourse.getPriceRule(
        duration,
        durationUnit,
        nationalityCode,
        startDate: student?.startDate,
      );
      matchedRule ??= matchedCourse.getPriceRule(
        duration,
        isWeeks ? 'months' : 'weeks',
        nationalityCode,
        startDate: student?.startDate,
      );

      if (matchedRule == null && matchedCourse.durationOptions.isNotEmpty) {
        final opt = matchedCourse.durationOptions.where((o) => o.duration == duration).firstOrNull ??
            matchedCourse.durationOptions.first;
        matchedRule = opt.rules.where((r) => r.countryIds.contains(nationalityCode)).firstOrNull ??
            opt.rules.where((r) => r.countryIds.isEmpty).firstOrNull ??
            opt.rules.firstOrNull;
        if (matchedRule == null && opt.defaultCostItems.isNotEmpty) {
          matchedRule = CountryPriceRule(
            id: opt.id,
            costItems: opt.defaultCostItems,
            localCostItems: opt.defaultLocalCostItems,
          );
        }
      }
    }

    // Duration formatted cleanly in English
    final durEnglish = isWeeks
        ? '$duration ${duration == 1 ? "Week" : "Weeks"}'
        : '$duration ${duration == 1 ? "Month" : "Months"}';

    // ── 4. Build Fee Items (Course, Services, Housing) ────────────────────────
    final List<InvoiceFeeItem> feeItems = [];
    final List<InvoiceFeeItem> discountItems = [];
    final List<InvoiceLocalFeeItem> localFees = [];

    if (matchedRule != null && matchedRule.costItems.isNotEmpty) {
      for (int i = 0; i < matchedRule.costItems.length; i++) {
        final item = matchedRule.costItems[i];
        final itemName = item.nameEn.isNotEmpty ? item.nameEn : toEnglishTerm(item.nameAr);
        feeItems.add(
          InvoiceFeeItem(
            id: item.id.isNotEmpty ? item.id : 'f_$i',
            name: itemName,
            paidTo: 'Go Directly - now',
            amount: item.amount,
          ),
        );
      }

      for (int i = 0; i < matchedRule.localCostItems.length; i++) {
        final lItem = matchedRule.localCostItems[i];
        final lName = lItem.nameEn.isNotEmpty ? lItem.nameEn : toEnglishTerm(lItem.nameAr);
        localFees.add(
          InvoiceLocalFeeItem(
            id: lItem.id.isNotEmpty ? lItem.id : 'l_$i',
            name: lName,
            paidTo: 'Institute - on arrival',
            localAmount: lItem.amount,
            approxUsd: exchangeRate > 0 ? lItem.amount / exchangeRate : lItem.amount,
          ),
        );
      }
    } else if (matchedRule != null && matchedRule.totalCost > 0) {
      final cName = matchedCourse?.nameEn.isNotEmpty == true ? matchedCourse!.nameEn : toEnglishTerm(courseType);
      feeItems.add(
        InvoiceFeeItem(
          id: 'tuition',
          name: 'Course Tuition - $cName ($durEnglish)',
          paidTo: 'Go Directly - now',
          amount: matchedRule.totalCost,
        ),
      );
    } else if (enrollment.totalEstimatedPrice != null && enrollment.totalEstimatedPrice! > 0) {
      final housingDeduction = enrollment.housingPrice ?? 0.0;
      final coursePrice = (enrollment.totalEstimatedPrice! - housingDeduction).clamp(0.0, double.infinity);
      final cName = matchedCourse?.nameEn.isNotEmpty == true ? matchedCourse!.nameEn : toEnglishTerm(courseType);
      feeItems.add(
        InvoiceFeeItem(
          id: 'tuition',
          name: 'Course Tuition - $cName ($durEnglish)',
          paidTo: 'Go Directly - now',
          amount: coursePrice > 0 ? coursePrice : enrollment.totalEstimatedPrice!,
        ),
      );
    } else {
      feeItems.add(
        InvoiceFeeItem(
          id: 'tuition',
          name: 'Tuition Fee ($durEnglish)',
          paidTo: 'Go Directly - now',
          amount: 500.0,
        ),
      );
    }

    // ── 5. Housing (Excluded from payable total, placed in Arrival/Local Fees) ──
    String resolvedHousing = 'None';
    if (enrollment.housingPrice != null && enrollment.housingPrice! > 0) {
      final hTitle = enrollment.housingTitle?.isNotEmpty == true
          ? toEnglishTerm(enrollment.housingTitle!)
          : (enrollment.housingId?.isNotEmpty == true ? toEnglishTerm(enrollment.housingId!) : 'Accommodation');
      resolvedHousing = hTitle;
      localFees.add(
        InvoiceLocalFeeItem(
          id: 'housing_arrival',
          name: 'Accommodation ($hTitle - $durEnglish) [Indicative / Paid on Arrival]',
          paidTo: 'Direct on Arrival',
          localAmount: enrollment.housingPrice!,
          approxUsd: exchangeRate > 0 ? enrollment.housingPrice! / exchangeRate : enrollment.housingPrice!,
        ),
      );
    } else if (enrollment.housingTitle?.isNotEmpty == true && !enrollment.housingTitle!.contains('ما أحتاج')) {
      resolvedHousing = toEnglishTerm(enrollment.housingTitle!);
    }

    // ── 5b. Add Selected Services (Airport Transfer, Housing Transfer, etc.) ──
    if (enrollment.services.isNotEmpty) {
      for (int i = 0; i < enrollment.services.length; i++) {
        final svcName = enrollment.services[i];
        double svcPrice = 0.0;
        String svcEnglish = toEnglishTerm(svcName);
        if (servicesList != null && servicesList.isNotEmpty) {
          final matchedSvc = servicesList.where((s) =>
            s.nameAr == svcName ||
            s.nameEn == svcName ||
            s.id == svcName ||
            svcName.contains(s.nameAr) ||
            svcName.toLowerCase().contains(s.nameEn.toLowerCase())
          ).firstOrNull;
          if (matchedSvc != null) {
            if (matchedSvc.priceFrom > 0) svcPrice = matchedSvc.priceFrom;
            if (matchedSvc.nameEn.isNotEmpty) svcEnglish = matchedSvc.nameEn;
          }
        }
        feeItems.add(
          InvoiceFeeItem(
            id: 'service_$i',
            name: svcEnglish,
            paidTo: 'Go Directly - now',
            amount: svcPrice,
          ),
        );
      }
    }

    // ── 6. Promotion / Notes ──────────────────────────────────────────────────
    final promoNote = matchedRule?.priceNoteEn.isNotEmpty == true
        ? matchedRule!.priceNoteEn
        : (matchedRule?.priceNoteAr.isNotEmpty == true ? toEnglishTerm(matchedRule!.priceNoteAr) : 'Standard Institute Rate');

    final totalTuitionOrFees = feeItems.fold(0.0, (acc, item) => acc + item.amount);
    const commissionRate = 20.0;
    final commissionAmount = totalTuitionOrFees * (commissionRate / 100.0);

    // Resolve Institute Email
    final instEmail = institute?.primaryEmail?.value ??
        institute?.emailContacts.firstOrNull?.value ??
        '';

    final inv = InvoiceData(
      invoiceNo: invoiceNo,
      invoiceDate: enrollment.createdAt,
      studentName: studentName,
      studentId: studentId,
      passportNumber: studentPassport,
      countryOfResidence: studentNationality,
      instituteName: instituteName,
      location: locationText,
      courseName: matchedCourse?.nameEn.isNotEmpty == true ? matchedCourse!.nameEn : toEnglishTerm(courseType),
      duration: durEnglish,
      lessonsPerDayOrWeek: '20 - 25 Lessons / Week',
      accommodation: resolvedHousing,
      meals: 'Self Catering / Campus Cafeteria',
      promotion: promoNote,
      numberOfStudents: enrollment.students.isNotEmpty ? enrollment.students.length : 1,
      startDate: startDateFormatted,
      endDate: endDateFormatted,
      currency: currency,
      localCurrencyCode: localCurrencyCode,
      exchangeRate: exchangeRate,
      feeItems: feeItems,
      discountItems: discountItems,
      commissionDescription: 'Go Directly Commission 20% (tuition)',
      commissionRate: commissionRate,
      commissionAmount: commissionAmount,
      commissionBankName: institute?.bankDetails?.bankName.isNotEmpty == true ? institute!.bankDetails!.bankName : 'Go Directly Bank',
      commissionBeneficiary: 'Go Directly Sdn. Bhd.',
      commissionAccountNo: 'XXXX-XXXX-XXXX',
      commissionSwift: 'SMPLMYKL',
      commissionBranch: 'Kuala Lumpur Main Branch',
      commissionDueDays: 14,
      paymentMethod: effectivePaymentMethod,
      instituteBankDetails: institute?.bankDetails,
      localFeeItems: localFees,
      instituteEmail: instEmail,
      studentSelectedCurrency: enrollment.currency.isNotEmpty ? enrollment.currency : null,
      studentSelectedAmount: enrollment.totalEstimatedPrice,
      companyEmail: companyInfo?.email.isNotEmpty == true ? companyInfo!.email : 'help@godirectly.com',
      companyPartnershipEmail: companyInfo?.partnershipEmail.isNotEmpty == true ? companyInfo!.partnershipEmail : 'partnership@godirectly.com',
      companyName: companyInfo?.companyName.isNotEmpty == true ? companyInfo!.companyName : 'Go Directly Sdn. Bhd.',
      companyAddress: companyInfo?.address.isNotEmpty == true ? companyInfo!.address : 'Kuala Lumpur, Malaysia',
      companyWebsite: companyInfo?.website.isNotEmpty == true ? companyInfo!.website : 'www.godirectly.com',
      companyPhone: companyInfo?.phone.isNotEmpty == true ? companyInfo!.phone : '+60 11-2345 6789',
      studentNotes: [
        'Notice: The final charged or transferred amount may slightly vary due to foreign exchange rate fluctuations, credit card processing fees (Visa / Mastercard), or intermediary / international banking commissions.',
        'Please present a valid passport matching the name on this invoice upon arrival.',
        'Your place is confirmed only after the amount marked TOTAL PAYABLE NOW is received.',
        'Accommodation fees are indicative/estimated and paid directly on arrival, and are not included in the Total Payable Now.',
        'Prices exclude flights, visas and personal expenses unless expressly listed above.',
        'Refund and cancellation terms follow the official policy of the institution sent with the offer letter.',
        'Items marked (Refundable) are returned at the end of the stay according to the institution\'s rules.',
        if (instEmail.isNotEmpty)
          'For direct inquiries with the institute admissions office: $instEmail',
        'For any questions about this invoice, please contact ${companyInfo?.email.isNotEmpty == true ? companyInfo!.email : "help@godirectly.com"}.',
      ],
      instituteNotes: [
        'The student pays the total shown on the student copy; the commission is added on top and is not deducted from it.',
        'Commission is calculated on tuition only, after any institute discount.',
        'Please issue the Letter of Acceptance / Offer Letter in the student\'s name shown above.',
        if (instEmail.isNotEmpty)
          'Institute official contact email: $instEmail',
        'For any questions about this invoice, please contact ${companyInfo?.partnershipEmail.isNotEmpty == true ? companyInfo!.partnershipEmail : "partnership@godirectly.com"}.',
      ],
    );
    inv.recalculateCommission();
    return inv;
  }
}
