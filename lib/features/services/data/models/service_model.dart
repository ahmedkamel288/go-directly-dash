class ServiceModel {
  final String id;
  final String nameAr;
  final String nameEn;
  final double priceFrom;
  final String currency;

  const ServiceModel({
    required this.id,
    required this.nameAr,
    required this.nameEn,
    this.priceFrom = 0.0,
    this.currency = 'RM',
  });

  String localizedName(String lang) => lang == 'ar' ? nameAr : nameEn;

  factory ServiceModel.fromMap(Map<String, dynamic> m, {String? id}) {
    return ServiceModel(
      id: id ?? m['id'] as String? ?? '',
      nameAr: m['nameAr'] as String? ?? '',
      nameEn: m['nameEn'] as String? ?? '',
      priceFrom: (m['priceFrom'] as num?)?.toDouble() ?? 0.0,
      currency: m['currency'] as String? ?? 'RM',
    );
  }

  Map<String, dynamic> toMap() => {
    'id': id,
    'nameAr': nameAr,
    'nameEn': nameEn,
    'priceFrom': priceFrom,
    'currency': currency,
  };

  ServiceModel copyWith({
    String? id,
    String? nameAr,
    String? nameEn,
    double? priceFrom,
    String? currency,
  }) {
    return ServiceModel(
      id: id ?? this.id,
      nameAr: nameAr ?? this.nameAr,
      nameEn: nameEn ?? this.nameEn,
      priceFrom: priceFrom ?? this.priceFrom,
      currency: currency ?? this.currency,
    );
  }
}
