import 'package:cloud_firestore/cloud_firestore.dart';

/// Model representing a single student within an enrollment request
class StudentEntryModel {
  final String name;
  final String passportNumber;
  final String age;
  final String nationality;
  final String nationalityCode;
  final String courseType;
  final String months;
  final String startDate;

  const StudentEntryModel({
    required this.name,
    required this.passportNumber,
    required this.age,
    required this.nationality,
    required this.nationalityCode,
    required this.courseType,
    required this.months,
    required this.startDate,
  });

  Map<String, dynamic> toMap() {
    return {
      'name': name,
      'passportNumber': passportNumber,
      'age': age,
      'nationality': nationality,
      'nationalityCode': nationalityCode,
      'courseType': courseType,
      'months': months,
      'startDate': startDate,
    };
  }

  factory StudentEntryModel.fromMap(Map<String, dynamic> map) {
    return StudentEntryModel(
      name: map['name'] as String? ?? '',
      passportNumber: map['passportNumber'] as String? ?? '',
      age: map['age']?.toString() ?? '',
      nationality: map['nationality'] as String? ?? '',
      nationalityCode: map['nationalityCode'] as String? ?? '',
      courseType: map['courseType'] as String? ?? '',
      months: map['months']?.toString() ?? '',
      startDate: map['startDate'] as String? ?? '',
    );
  }
}

/// Comprehensive model representing an entire Enrollment / Student Application
class EnrollmentModel {
  final String id;
  final String referenceNumber; // e.g. "GD-84920"
  final String instituteId;
  final String instituteNameAr;
  final String instituteNameEn;
  final String? instituteLogo;
  final String countryId;
  final String countryName;
  final List<StudentEntryModel> students;
  final String? housingId;
  final String? housingTitle;
  final double? housingPrice;
  final List<String> services; // List of selected service names
  final String contactWhatsapp;
  final String contactCountryCode;
  final String contactEmail;
  final String status; // 'pending' | 'reviewing' | 'approved' | 'rejected' | 'completed'
  final String? adminNotes;
  final double? totalEstimatedPrice;
  final String currency;
  final DateTime createdAt;
  final DateTime? updatedAt;

  const EnrollmentModel({
    required this.id,
    required this.referenceNumber,
    required this.instituteId,
    required this.instituteNameAr,
    required this.instituteNameEn,
    this.instituteLogo,
    required this.countryId,
    required this.countryName,
    required this.students,
    this.housingId,
    this.housingTitle,
    this.housingPrice,
    this.services = const [],
    required this.contactWhatsapp,
    required this.contactCountryCode,
    required this.contactEmail,
    this.status = 'pending',
    this.adminNotes,
    this.totalEstimatedPrice,
    this.currency = 'USD',
    required this.createdAt,
    this.updatedAt,
  });

  String get fullPhoneNumber {
    final cleanWa = contactWhatsapp.replaceAll(RegExp(r'[\s\-]'), '');
    if (cleanWa.startsWith('+')) return cleanWa;
    return '$contactCountryCode$cleanWa';
  }

  String localizedInstituteName(bool isArabic) => isArabic ? instituteNameAr : instituteNameEn;

  Map<String, dynamic> toMap() {
    return {
      'referenceNumber': referenceNumber,
      'instituteId': instituteId,
      'instituteNameAr': instituteNameAr,
      'instituteNameEn': instituteNameEn,
      'instituteLogo': instituteLogo,
      'countryId': countryId,
      'countryName': countryName,
      'students': students.map((s) => s.toMap()).toList(),
      'housingId': housingId,
      'housingTitle': housingTitle,
      'housingPrice': housingPrice,
      'services': services,
      'contactWhatsapp': contactWhatsapp,
      'contactCountryCode': contactCountryCode,
      'contactEmail': contactEmail,
      'status': status,
      'adminNotes': adminNotes,
      'totalEstimatedPrice': totalEstimatedPrice,
      'currency': currency,
      'createdAt': Timestamp.fromDate(createdAt),
      'updatedAt': updatedAt != null ? Timestamp.fromDate(updatedAt!) : null,
    };
  }

  factory EnrollmentModel.fromFirestore(DocumentSnapshot doc) {
    final data = doc.data() as Map<String, dynamic>? ?? {};
    return EnrollmentModel.fromMap(data, doc.id);
  }

  factory EnrollmentModel.fromMap(Map<String, dynamic> map, String id) {
    DateTime parseDate(dynamic val) {
      if (val is Timestamp) return val.toDate();
      if (val is String) return DateTime.tryParse(val) ?? DateTime.now();
      return DateTime.now();
    }

    final rawStudents = map['students'] as List<dynamic>? ?? [];
    final studentsList = rawStudents
        .whereType<Map<String, dynamic>>()
        .map((s) => StudentEntryModel.fromMap(s))
        .toList();

    return EnrollmentModel(
      id: id,
      referenceNumber: map['referenceNumber'] as String? ??
          'GD-${id.substring(0, id.length > 6 ? 6 : id.length).toUpperCase()}',
      instituteId: map['instituteId'] as String? ?? '',
      instituteNameAr: map['instituteNameAr'] as String? ?? '',
      instituteNameEn: map['instituteNameEn'] as String? ?? '',
      instituteLogo: map['instituteLogo'] as String?,
      countryId: map['countryId'] as String? ?? '',
      countryName: map['countryName'] as String? ?? '',
      students: studentsList,
      housingId: map['housingId'] as String?,
      housingTitle: map['housingTitle'] as String?,
      housingPrice: (map['housingPrice'] as num?)?.toDouble(),
      services: (map['services'] as List<dynamic>?)?.map((e) => e.toString()).toList() ?? [],
      contactWhatsapp: map['contactWhatsapp'] as String? ?? '',
      contactCountryCode: map['contactCountryCode'] as String? ?? '+966',
      contactEmail: map['contactEmail'] as String? ?? '',
      status: map['status'] as String? ?? 'pending',
      adminNotes: map['adminNotes'] as String?,
      totalEstimatedPrice: (map['totalEstimatedPrice'] as num?)?.toDouble(),
      currency: map['currency'] as String? ?? 'USD',
      createdAt: parseDate(map['createdAt']),
      updatedAt: map['updatedAt'] != null ? parseDate(map['updatedAt']) : null,
    );
  }

  EnrollmentModel copyWith({
    String? id,
    String? referenceNumber,
    String? instituteId,
    String? instituteNameAr,
    String? instituteNameEn,
    String? instituteLogo,
    String? countryId,
    String? countryName,
    List<StudentEntryModel>? students,
    String? housingId,
    String? housingTitle,
    double? housingPrice,
    List<String>? services,
    String? contactWhatsapp,
    String? contactCountryCode,
    String? contactEmail,
    String? status,
    String? adminNotes,
    double? totalEstimatedPrice,
    String? currency,
    DateTime? createdAt,
    DateTime? updatedAt,
  }) {
    return EnrollmentModel(
      id: id ?? this.id,
      referenceNumber: referenceNumber ?? this.referenceNumber,
      instituteId: instituteId ?? this.instituteId,
      instituteNameAr: instituteNameAr ?? this.instituteNameAr,
      instituteNameEn: instituteNameEn ?? this.instituteNameEn,
      instituteLogo: instituteLogo ?? this.instituteLogo,
      countryId: countryId ?? this.countryId,
      countryName: countryName ?? this.countryName,
      students: students ?? this.students,
      housingId: housingId ?? this.housingId,
      housingTitle: housingTitle ?? this.housingTitle,
      housingPrice: housingPrice ?? this.housingPrice,
      services: services ?? this.services,
      contactWhatsapp: contactWhatsapp ?? this.contactWhatsapp,
      contactCountryCode: contactCountryCode ?? this.contactCountryCode,
      contactEmail: contactEmail ?? this.contactEmail,
      status: status ?? this.status,
      adminNotes: adminNotes ?? this.adminNotes,
      totalEstimatedPrice: totalEstimatedPrice ?? this.totalEstimatedPrice,
      currency: currency ?? this.currency,
      createdAt: createdAt ?? this.createdAt,
      updatedAt: updatedAt ?? this.updatedAt,
    );
  }
}
