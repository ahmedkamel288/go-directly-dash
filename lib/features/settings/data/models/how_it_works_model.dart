import 'package:cloud_firestore/cloud_firestore.dart';

class HowItWorksStep {
  final String titleAr;
  final String titleEn;
  final String descAr;
  final String descEn;
  final String iconName;
  final String colorHex;

  HowItWorksStep({
    required this.titleAr,
    required this.titleEn,
    required this.descAr,
    required this.descEn,
    required this.iconName,
    required this.colorHex,
  });

  factory HowItWorksStep.fromMap(Map<String, dynamic> map) {
    return HowItWorksStep(
      titleAr: map['titleAr'] ?? '',
      titleEn: map['titleEn'] ?? '',
      descAr: map['descAr'] ?? '',
      descEn: map['descEn'] ?? '',
      iconName: map['iconName'] ?? 'star',
      colorHex: map['colorHex'] ?? '#000000',
    );
  }

  Map<String, dynamic> toMap() {
    return {
      'titleAr': titleAr,
      'titleEn': titleEn,
      'descAr': descAr,
      'descEn': descEn,
      'iconName': iconName,
      'colorHex': colorHex,
    };
  }
}

class HowItWorksModel {
  final String id;
  final String sectionTitleAr;
  final String sectionTitleEn;
  final List<HowItWorksStep> steps;

  HowItWorksModel({
    required this.id,
    required this.sectionTitleAr,
    required this.sectionTitleEn,
    required this.steps,
  });

  factory HowItWorksModel.fromFirestore(DocumentSnapshot doc) {
    final data = doc.data() as Map<String, dynamic>? ?? {};
    return HowItWorksModel(
      id: doc.id,
      sectionTitleAr: data['sectionTitleAr'] ?? 'كيف يعمل التطبيق',
      sectionTitleEn: data['sectionTitleEn'] ?? 'How it works',
      steps: (data['steps'] as List<dynamic>? ?? [])
          .map((s) => HowItWorksStep.fromMap(Map<String, dynamic>.from(s as Map)))
          .toList(),
    );
  }

  Map<String, dynamic> toMap() {
    return {
      'sectionTitleAr': sectionTitleAr,
      'sectionTitleEn': sectionTitleEn,
      'steps': steps.map((s) => s.toMap()).toList(),
    };
  }
}
