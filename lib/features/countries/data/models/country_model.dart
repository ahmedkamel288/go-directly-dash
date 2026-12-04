import 'package:cloud_firestore/cloud_firestore.dart';

/// Country model — represents a study destination country
class CountryModel {
  final String id;
  final String nameAr;
  final String nameEn;
  final String flag;        // emoji flag e.g. 🇬🇧
  final String currency;   // USD, GBP, EUR, etc.
  final String currencySymbol; // $, £, €
  final int institutesCount;
  final bool isActive;
  final int sortOrder;
  final bool requiresInternalHousing;
  final DateTime? createdAt;

  const CountryModel({
    required this.id,
    required this.nameAr,
    required this.nameEn,
    required this.flag,
    required this.currency,
    required this.currencySymbol,
    required this.institutesCount,
    this.isActive = true,
    this.sortOrder = 0,
    this.requiresInternalHousing = false,
    this.createdAt,
  });

  // ─── Localised name helper ──────────────────────────────────────────────
  String localizedName(String languageCode) =>
      languageCode == 'ar' ? nameAr : nameEn;

  // ─── JSON Serialization ─────────────────────────────────────────────────
  factory CountryModel.fromMap(Map<String, dynamic> map, {String? id}) {
    return CountryModel(
      id: id ?? map['id'] as String? ?? '',
      nameAr: map['nameAr'] as String? ?? '',
      nameEn: map['nameEn'] as String? ?? '',
      flag: (map['flag'] as String?)?.isNotEmpty == true ? (map['flag'] as String) : '🌍',
      currency: map['currency'] as String? ?? 'USD',
      currencySymbol: map['currencySymbol'] as String? ?? '\$',
      institutesCount: map['institutesCount'] as int? ?? 0,
      isActive: map['isActive'] as bool? ?? true,
      sortOrder: map['sortOrder'] as int? ?? 0,
      requiresInternalHousing: map['requiresInternalHousing'] as bool? ?? false,
      createdAt: (map['createdAt'] as Timestamp?)?.toDate(),
    );
  }

  factory CountryModel.fromFirestore(DocumentSnapshot doc) {
    return CountryModel.fromMap(
      doc.data() as Map<String, dynamic>,
      id: doc.id,
    );
  }

  Map<String, dynamic> toMap() => {
    'nameAr': nameAr,
    'nameEn': nameEn,
    'flag': flag,
    'currency': currency,
    'currencySymbol': currencySymbol,
    'institutesCount': institutesCount,
    'isActive': isActive,
    'sortOrder': sortOrder,
    'requiresInternalHousing': requiresInternalHousing,
    'createdAt': createdAt != null ? Timestamp.fromDate(createdAt!) : FieldValue.serverTimestamp(),
  };

  CountryModel copyWith({
    String? id,
    String? nameAr,
    String? nameEn,
    String? flag,
    String? currency,
    String? currencySymbol,
    int? institutesCount,
    bool? isActive,
    int? sortOrder,
    bool? requiresInternalHousing,
    DateTime? createdAt,
  }) {
    return CountryModel(
      id: id ?? this.id,
      nameAr: nameAr ?? this.nameAr,
      nameEn: nameEn ?? this.nameEn,
      flag: flag ?? this.flag,
      currency: currency ?? this.currency,
      currencySymbol: currencySymbol ?? this.currencySymbol,
      institutesCount: institutesCount ?? this.institutesCount,
      isActive: isActive ?? this.isActive,
      sortOrder: sortOrder ?? this.sortOrder,
      requiresInternalHousing: requiresInternalHousing ?? this.requiresInternalHousing,
      createdAt: createdAt ?? this.createdAt,
    );
  }

  @override
  bool operator ==(Object other) =>
      identical(this, other) || other is CountryModel && id == other.id;

  @override
  int get hashCode => id.hashCode;

  @override
  String toString() => 'CountryModel(id: $id, nameEn: $nameEn)';
}

// ─── Mock Data ─────────────────────────────────────────────────────────────

final List<CountryModel> mockCountries = [
  const CountryModel(id: 'uk', nameAr: 'المملكة المتحدة', nameEn: 'United Kingdom', flag: '🇬🇧', currency: 'GBP', currencySymbol: '£', institutesCount: 12),
  const CountryModel(id: 'usa', nameAr: 'الولايات المتحدة', nameEn: 'United States', flag: '🇺🇸', currency: 'USD', currencySymbol: '\$', institutesCount: 18),
  const CountryModel(id: 'canada', nameAr: 'كندا', nameEn: 'Canada', flag: '🇨🇦', currency: 'CAD', currencySymbol: 'C\$', institutesCount: 8),
  const CountryModel(id: 'australia', nameAr: 'أستراليا', nameEn: 'Australia', flag: '🇦🇺', currency: 'AUD', currencySymbol: 'A\$', institutesCount: 10),
  const CountryModel(id: 'germany', nameAr: 'ألمانيا', nameEn: 'Germany', flag: '🇩🇪', currency: 'EUR', currencySymbol: '€', institutesCount: 6),
  const CountryModel(id: 'ireland', nameAr: 'أيرلندا', nameEn: 'Ireland', flag: '🇮🇪', currency: 'EUR', currencySymbol: '€', institutesCount: 5),
  const CountryModel(id: 'malta', nameAr: 'مالطا', nameEn: 'Malta', flag: '🇲🇹', currency: 'EUR', currencySymbol: '€', institutesCount: 4),
  const CountryModel(id: 'newzealand', nameAr: 'نيوزيلندا', nameEn: 'New Zealand', flag: '🇳🇿', currency: 'NZD', currencySymbol: 'NZ\$', institutesCount: 5),
  const CountryModel(id: 'uae', nameAr: 'الإمارات', nameEn: 'UAE', flag: '🇦🇪', currency: 'AED', currencySymbol: 'د.إ', institutesCount: 7),
  const CountryModel(id: 'turkey', nameAr: 'تركيا', nameEn: 'Turkey', flag: '🇹🇷', currency: 'TRY', currencySymbol: '₺', institutesCount: 9),
  const CountryModel(id: 'korea', nameAr: 'كوريا الجنوبية', nameEn: 'South Korea', flag: '🇰🇷', currency: 'KRW', currencySymbol: '₩', institutesCount: 3),
  const CountryModel(id: 'japan', nameAr: 'اليابان', nameEn: 'Japan', flag: '🇯🇵', currency: 'JPY', currencySymbol: '¥', institutesCount: 4),
  const CountryModel(id: 'france', nameAr: 'فرنسا', nameEn: 'France', flag: '🇫🇷', currency: 'EUR', currencySymbol: '€', institutesCount: 5),
  const CountryModel(id: 'spain', nameAr: 'إسبانيا', nameEn: 'Spain', flag: '🇪🇸', currency: 'EUR', currencySymbol: '€', institutesCount: 4),
  const CountryModel(id: 'netherlands', nameAr: 'هولندا', nameEn: 'Netherlands', flag: '🇳🇱', currency: 'EUR', currencySymbol: '€', institutesCount: 3),
];
