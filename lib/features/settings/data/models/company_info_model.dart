import 'package:cloud_firestore/cloud_firestore.dart';

class CompanyInfoModel {
  final String email;
  final String admissionsEmail;
  final String partnershipEmail;
  final String companyName;
  final String companyNameAr;
  final String phone;
  final String website;
  final String address;
  final String addressAr;

  // ─── Home Screen Hero Banner (User App) ───────────────────────────────────
  final String bannerTitleAr;
  final String bannerTitleEn;
  final String bannerSubtitleAr;
  final String bannerSubtitleEn;

  // ─── Transactional Email Dispatch (Resend) ────────────────────────────────
  final String resendApiKey;
  final String resendSenderEmail;
  final String resendSenderName;
  final String resendEndpoint;

  final DateTime? updatedAt;

  const CompanyInfoModel({
    this.email = 'help@godirectly.app',
    this.admissionsEmail = 'admissions@godirectly.app',
    this.partnershipEmail = 'partnership@godirectly.app',
    this.companyName = 'Go Directly Sdn. Bhd.',
    this.companyNameAr = 'جو دايركتلي',
    this.phone = '+60 11-2345 6789',
    this.website = 'www.godirectly.app',
    this.address = 'Kuala Lumpur, Malaysia',
    this.addressAr = 'كوالالمبور، ماليزيا',
    this.bannerTitleAr = 'بوابتك إلى المعاهد العالمية',
    this.bannerTitleEn = 'Your Gateway to Global Institutes',
    this.bannerSubtitleAr = 'اكتشف أفضل المعاهد التعليمية حول العالم وابدأ رحلتك التعليمية بسهولة',
    this.bannerSubtitleEn = 'Discover top educational institutes worldwide and start your learning journey easily',
    this.resendApiKey = '',
    this.resendSenderEmail = 'admissions@godirectly.app',
    this.resendSenderName = 'Go Directly Admissions',
    this.resendEndpoint = 'https://api.resend.com/emails',
    this.updatedAt,
  });

  factory CompanyInfoModel.fromMap(Map<String, dynamic> map) {
    return CompanyInfoModel(
      email: map['email'] as String? ?? 'help@godirectly.app',
      admissionsEmail: map['admissionsEmail'] as String? ?? 'admissions@godirectly.app',
      partnershipEmail: map['partnershipEmail'] as String? ?? 'partnership@godirectly.app',
      companyName: map['companyName'] as String? ?? 'Go Directly Sdn. Bhd.',
      companyNameAr: map['companyNameAr'] as String? ?? 'جو دايركتلي',
      phone: map['phone'] as String? ?? '+60 11-2345 6789',
      website: map['website'] as String? ?? 'www.godirectly.app',
      address: map['address'] as String? ?? 'Kuala Lumpur, Malaysia',
      addressAr: map['addressAr'] as String? ?? 'كوالالمبور، ماليزيا',
      bannerTitleAr: (map['bannerTitleAr'] as String? ?? 'بوابتك إلى المعاهد العالمية').replaceAll('\n', ' ').trim(),
      bannerTitleEn: (map['bannerTitleEn'] as String? ?? 'Your Gateway to Global Institutes').replaceAll('\n', ' ').trim(),
      bannerSubtitleAr: (map['bannerSubtitleAr'] as String? ?? 'اكتشف أفضل المعاهد التعليمية حول العالم وابدأ رحلتك التعليمية بسهولة').replaceAll('\n', ' ').trim(),
      bannerSubtitleEn: (map['bannerSubtitleEn'] as String? ?? 'Discover top educational institutes worldwide and start your learning journey easily').replaceAll('\n', ' ').trim(),
      resendApiKey: (map['resendApiKey'] as String? ?? '').trim(),
      resendSenderEmail: (map['resendSenderEmail'] as String? ?? 'admissions@godirectly.app').trim(),
      resendSenderName: (map['resendSenderName'] as String? ?? 'Go Directly Admissions').trim(),
      resendEndpoint: (map['resendEndpoint'] as String? ?? 'https://api.resend.com/emails').trim(),
      updatedAt: (map['updatedAt'] as Timestamp?)?.toDate(),
    );
  }

  factory CompanyInfoModel.fromFirestore(DocumentSnapshot doc) {
    if (!doc.exists || doc.data() == null) {
      return const CompanyInfoModel();
    }
    return CompanyInfoModel.fromMap(doc.data() as Map<String, dynamic>);
  }

  Map<String, dynamic> toMap() {
    return {
      'email': email.trim(),
      'admissionsEmail': admissionsEmail.trim(),
      'partnershipEmail': partnershipEmail.trim(),
      'companyName': companyName.trim(),
      'companyNameAr': companyNameAr.trim(),
      'phone': phone.trim(),
      'website': website.trim(),
      'address': address.trim(),
      'addressAr': addressAr.trim(),
      'bannerTitleAr': bannerTitleAr.trim(),
      'bannerTitleEn': bannerTitleEn.trim(),
      'bannerSubtitleAr': bannerSubtitleAr.trim(),
      'bannerSubtitleEn': bannerSubtitleEn.trim(),
      'resendApiKey': resendApiKey.trim(),
      'resendSenderEmail': resendSenderEmail.trim(),
      'resendSenderName': resendSenderName.trim(),
      'resendEndpoint': resendEndpoint.trim(),
      'updatedAt': FieldValue.serverTimestamp(),
    };
  }

  CompanyInfoModel copyWith({
    String? email,
    String? admissionsEmail,
    String? partnershipEmail,
    String? companyName,
    String? companyNameAr,
    String? phone,
    String? website,
    String? address,
    String? addressAr,
    String? bannerTitleAr,
    String? bannerTitleEn,
    String? bannerSubtitleAr,
    String? bannerSubtitleEn,
    String? resendApiKey,
    String? resendSenderEmail,
    String? resendSenderName,
    String? resendEndpoint,
    DateTime? updatedAt,
  }) {
    return CompanyInfoModel(
      email: email ?? this.email,
      admissionsEmail: admissionsEmail ?? this.admissionsEmail,
      partnershipEmail: partnershipEmail ?? this.partnershipEmail,
      companyName: companyName ?? this.companyName,
      companyNameAr: companyNameAr ?? this.companyNameAr,
      phone: phone ?? this.phone,
      website: website ?? this.website,
      address: address ?? this.address,
      addressAr: addressAr ?? this.addressAr,
      bannerTitleAr: bannerTitleAr ?? this.bannerTitleAr,
      bannerTitleEn: bannerTitleEn ?? this.bannerTitleEn,
      bannerSubtitleAr: bannerSubtitleAr ?? this.bannerSubtitleAr,
      bannerSubtitleEn: bannerSubtitleEn ?? this.bannerSubtitleEn,
      resendApiKey: resendApiKey ?? this.resendApiKey,
      resendSenderEmail: resendSenderEmail ?? this.resendSenderEmail,
      resendSenderName: resendSenderName ?? this.resendSenderName,
      resendEndpoint: resendEndpoint ?? this.resendEndpoint,
      updatedAt: updatedAt ?? this.updatedAt,
    );
  }
}
