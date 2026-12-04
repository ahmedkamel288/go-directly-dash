import 'package:flutter_test/flutter_test.dart';
import 'package:go_directly_dash/features/enrollment/data/models/enrollment_model.dart';
import 'package:go_directly_dash/features/enrollment/data/models/invoice_data.dart';
import 'package:go_directly_dash/features/institutes/data/models/institute_model.dart';
import 'package:go_directly_dash/features/countries/data/models/country_model.dart';
import 'package:go_directly_dash/features/services/data/models/service_model.dart';

void main() {
  group('Invoice & Student Custom Non-Sequential ID Generator Tests', () {
    test('Student ID and Invoice ID format adhere strictly to Ustaz Hilal requirements (no dashes)', () {
      final enrollment = EnrollmentModel(
        id: 'enr_123',
        createdAt: DateTime.now(),
        referenceNumber: '84920',
        instituteId: 'inst_berlitz',
        instituteNameAr: 'بيرلتز',
        instituteNameEn: 'Berlitz',
        countryId: 'malaysia',
        countryName: 'Malaysia',
        students: [
          StudentEntryModel(
            name: 'Ahmed Kamel',
            passportNumber: 'A-1231321321321', // contains a dash to verify cleaning
            age: '24',
            nationality: 'Egypt',
            nationalityCode: 'EG',
            courseType: 'General English',
            months: '2 Months',
            startDate: '2026-06-01',
          ),
        ],
        contactWhatsapp: '+20 10 1234 4455', // ends in 4455
        contactCountryCode: '+20',
        contactEmail: 'ahmed@test.com',
        status: 'pending',
        services: ['توصيل للسكن', 'استقبال المطار'],
        housingPrice: 600.0,
        housingTitle: 'Student Residence Private Room',
        totalEstimatedPrice: 2000.0,
      );

      final institute = InstituteModel(
        id: 'inst_berlitz',
        countryId: 'MY',
        nameAr: 'بيرلتز',
        nameEn: 'Berlitz',
        code: 'BER', // Institute Code
        cityAr: 'كوالالمبور',
        cityEn: 'Kuala Lumpur',
        imageUrls: const [],
        rating: 4.8,
        studentsCount: 100,
        pricePerMonth: 500.0,
        currency: 'USD',
        currencySymbol: r'$',
        overviewAr: 'نظرة عامة',
        overviewEn: 'Overview',
        courses: const [],
        housingOptions: const [],
        providedServiceIds: const ['svc_pickup', 'svc_dropoff'],
      );

      final country = CountryModel(
        id: 'MY',
        nameAr: 'ماليزيا',
        nameEn: 'Malaysia',
        flag: '🇲🇾',
        currency: 'USD',
        currencySymbol: r'$',
        institutesCount: 5,
      );

      final servicesList = [
        ServiceModel(
          id: 'svc_dropoff',
          nameAr: 'توصيل للسكن',
          nameEn: 'Housing Drop-off',
          priceFrom: 50.0,
          currency: 'USD',
        ),
        ServiceModel(
          id: 'svc_pickup',
          nameAr: 'استقبال المطار',
          nameEn: 'Airport Pickup',
          priceFrom: 70.0,
          currency: 'USD',
        ),
      ];

      final invoice = InvoiceData.fromEnrollment(
        enrollment: enrollment,
        institute: institute,
        country: country,
        servicesList: servicesList,
      );

      // 1. Verify Student ID: [رمز الجنسية][رقم الجواز] without dashes
      // Expected: 'EG' + 'A1231321321321' = 'EGA1231321321321'
      expect(invoice.studentId, equals('EGA1231321321321'));
      expect(invoice.studentId.contains('-'), isFalse, reason: 'Student ID must have no dashes');

      // 2. Verify Invoice ID: [رقم الجواز][آخر 4 أرقام من الهاتف][رمز دولة الطالب][رمز الدولة المضيفة][رمز المعهد] without dashes
      // Passport: 'A1231321321321'
      // Phone last 4: '4455'
      // Student country: 'EG'
      // Host country: 'MY'
      // Institute code: 'BER'
      // Expected: 'A12313213213214455EGMYBER'
      expect(invoice.invoiceNo, equals('A12313213213214455EGMYBER'));
      expect(invoice.invoiceNo.contains('-'), isFalse, reason: 'Invoice ID must have no dashes');

      // 3. Verify Housing is NOT included in feeItems (payable now total)
      final hasHousingInPayableFeeItems = invoice.feeItems.any((item) => item.id == 'housing');
      expect(hasHousingInPayableFeeItems, isFalse, reason: 'Housing must NOT be in payable feeItems');

      // Housing should be in localFeeItems
      final housingInLocalFees = invoice.localFeeItems.where((item) => item.id == 'housing_arrival').firstOrNull;
      expect(housingInLocalFees, isNotNull);
      expect(housingInLocalFees!.localAmount, equals(600.0));

      // 4. Verify Selected Services are included in invoice fee items
      final feeNames = invoice.feeItems.map((e) => e.name).toList();
      expect(feeNames.contains('توصيل للسكن'), isTrue, reason: 'Housing transfer must appear in invoice');
      expect(feeNames.contains('استقبال المطار'), isTrue, reason: 'Airport pickup must appear in invoice');

      // Check service prices were matched
      final dropoffFee = invoice.feeItems.firstWhere((e) => e.name == 'توصيل للسكن');
      expect(dropoffFee.amount, equals(50.0));
      final pickupFee = invoice.feeItems.firstWhere((e) => e.name == 'استقبال المطار');
      expect(pickupFee.amount, equals(70.0));

      // 5. Verify FX & Bank Commission Disclaimer in studentNotes
      final hasFxDisclaimer = invoice.studentNotes.any((note) =>
          note.contains('exchange rate') || note.contains('سعر الصرف'));
      expect(hasFxDisclaimer, isTrue, reason: 'Disclaimer for exchange rate & bank fees must be present');
    });

    test('Edge case: Auto-fallback for Country Code and Institute Code when missing or Arabic', () {
      final enrollment = EnrollmentModel(
        id: 'enr_456',
        createdAt: DateTime.now(),
        referenceNumber: '99881',
        instituteId: 'inst_oxford',
        instituteNameAr: 'أكسفورد',
        instituteNameEn: 'Oxford Academy',
        countryId: '',
        countryName: 'المملكة العربية السعودية',
        students: [
          StudentEntryModel(
            name: 'Sara Ali',
            passportNumber: 'K7654321',
            age: '20',
            nationality: 'السعودية',
            nationalityCode: '', // Empty code, must resolve from nationality
            courseType: 'IELTS Preparation',
            months: '1 Month',
            startDate: '2026-07-01',
          ),
        ],
        contactWhatsapp: '+966 50 987 1122', // ends in 1122
        contactCountryCode: '+966',
        contactEmail: 'sara@test.com',
        status: 'pending',
        services: const [],
      );

      final institute = InstituteModel(
        id: 'inst_oxford',
        countryId: 'GB',
        nameAr: 'أكسفورد',
        nameEn: 'Oxford Academy',
        code: '', // Empty code, should derive from Oxford -> OXF
        cityAr: 'لندن',
        cityEn: 'London',
        imageUrls: const [],
        rating: 4.9,
        studentsCount: 200,
        pricePerMonth: 800.0,
        currency: 'GBP',
        currencySymbol: '£',
        overviewAr: 'نظرة',
        overviewEn: 'Overview',
        courses: const [],
        housingOptions: const [],
      );

      final country = CountryModel(
        id: 'GB',
        nameAr: 'بريطانيا',
        nameEn: 'United Kingdom',
        flag: '🇬🇧',
        currency: 'GBP',
        currencySymbol: '£',
        institutesCount: 12,
      );

      final invoice = InvoiceData.fromEnrollment(
        enrollment: enrollment,
        institute: institute,
        country: country,
      );

      // Student ID: SA + K7654321 = SAK7654321
      expect(invoice.studentId, equals('SAK7654321'));

      // Invoice ID: K7654321 + 1122 + SA + GB + OXF = K76543211122SAGBOXF
      expect(invoice.invoiceNo, equals('K76543211122SAGBOXF'));
      expect(invoice.invoiceNo.contains('-'), isFalse);
    });
  });
}
