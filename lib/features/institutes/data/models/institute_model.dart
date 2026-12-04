import 'package:cloud_firestore/cloud_firestore.dart';

// ─── Sub-models ─────────────────────────────────────────────────────────────

class CostItem {
  final String id;
  final String nameAr;
  final String nameEn;
  final double amount;

  const CostItem({
    required this.id,
    required this.nameAr,
    required this.nameEn,
    this.amount = 0.0,
  });

  String localizedName(String lang) => lang == 'ar' ? nameAr : (nameEn.isNotEmpty ? nameEn : nameAr);

  CostItem copyWith({String? id, String? nameAr, String? nameEn, double? amount}) {
    return CostItem(
      id: id ?? this.id,
      nameAr: nameAr ?? this.nameAr,
      nameEn: nameEn ?? this.nameEn,
      amount: amount ?? this.amount,
    );
  }

  factory CostItem.fromMap(Map<String, dynamic> m) => CostItem(
    id: m['id'] as String? ?? '',
    nameAr: m['nameAr'] as String? ?? '',
    nameEn: m['nameEn'] as String? ?? '',
    amount: (m['amount'] as num?)?.toDouble() ?? (m['price'] as num?)?.toDouble() ?? 0.0,
  );

  Map<String, dynamic> toMap() => {
    'id': id,
    'nameAr': nameAr,
    'nameEn': nameEn,
    'amount': amount,
  };
}

class LocalCostItem {
  final String id;
  final String nameAr;
  final String nameEn;
  final double amount;
  final String currency;

  const LocalCostItem({
    required this.id,
    required this.nameAr,
    required this.nameEn,
    this.amount = 0.0,
    this.currency = 'RM',
  });

  String localizedName(String lang) => lang == 'ar' ? nameAr : (nameEn.isNotEmpty ? nameEn : nameAr);

  LocalCostItem copyWith({String? id, String? nameAr, String? nameEn, double? amount, String? currency}) {
    return LocalCostItem(
      id: id ?? this.id,
      nameAr: nameAr ?? this.nameAr,
      nameEn: nameEn ?? this.nameEn,
      amount: amount ?? this.amount,
      currency: currency ?? this.currency,
    );
  }

  factory LocalCostItem.fromMap(Map<String, dynamic> m) => LocalCostItem(
    id: m['id'] as String? ?? '',
    nameAr: m['nameAr'] as String? ?? '',
    nameEn: m['nameEn'] as String? ?? '',
    amount: (m['amount'] as num?)?.toDouble() ?? (m['price'] as num?)?.toDouble() ?? 0.0,
    currency: m['currency'] as String? ?? 'RM',
  );

  Map<String, dynamic> toMap() => {
    'id': id,
    'nameAr': nameAr,
    'nameEn': nameEn,
    'amount': amount,
    'currency': currency,
  };
}

// ─── Month & Season Helper ───────────────────────────────────────────────────

class MonthHelper {
  static const List<String> monthsAr = [
    'يناير', 'فبراير', 'مارس', 'أبريل',
    'مايو', 'يونيو', 'يوليو', 'أغسطس',
    'سبتمبر', 'أكتوبر', 'نوفمبر', 'ديسمبر'
  ];

  static const List<String> monthsEn = [
    'January', 'February', 'March', 'April',
    'May', 'June', 'July', 'August',
    'September', 'October', 'November', 'December'
  ];

  static String getMonthName(int month, {bool isAr = true}) {
    if (month < 1 || month > 12) return '';
    return isAr ? monthsAr[month - 1] : monthsEn[month - 1];
  }

  static int? parseMonth(String? str) {
    if (str == null || str.trim().isEmpty) return null;
    final s = str.trim().toLowerCase();
    for (int i = 0; i < 12; i++) {
      if (s.contains(monthsAr[i].toLowerCase()) || s.contains(monthsEn[i].toLowerCase())) {
        return i + 1;
      }
    }
    const shortEn = ['jan', 'feb', 'mar', 'apr', 'may', 'jun', 'jul', 'aug', 'sep', 'oct', 'nov', 'dec'];
    for (int i = 0; i < 12; i++) {
      if (s.contains(shortEn[i])) return i + 1;
    }
    final numMatch = RegExp(r'\b(1[0-2]|[1-9])\b').firstMatch(s);
    if (numMatch != null) return int.tryParse(numMatch.group(0)!);
    return null;
  }
}


class DurationHelper {
  static (int, String) parse(String? durationStr, [CourseModel? course]) {
    if (durationStr == null || durationStr.trim().isEmpty) {
      return (1, 'months');
    }
    final s = durationStr.trim();

    // 1. Direct match with course duration options
    if (course != null) {
      for (final opt in course.durationOptions) {
        final labelAr = opt.unit == 'weeks'
            ? (opt.duration == 1 ? 'أسبوع' : (opt.duration == 2 ? 'أسبوعان' : '${opt.duration} أسابيع'))
            : (opt.duration == 1 ? 'شهر' : (opt.duration == 2 ? 'شهران' : '${opt.duration} أشهر'));
        final labelEn = '${opt.duration} ${opt.unit == 'weeks' ? (opt.duration == 1 ? 'Week' : 'Weeks') : (opt.duration == 1 ? 'Month' : 'Months')}';
        if (s == labelAr || s == labelEn || s == '${opt.duration} ${opt.unit}' || s == '${opt.duration}') {
          return (opt.duration, opt.unit);
        }
      }
    }

    // 2. Dual & singular forms in Arabic without digits
    final isWeeks = s.contains('أسابيع') || s.contains('أسبوع') || s.contains('اسابيع') || s.contains('اسبوع') || s.toLowerCase().contains('week');
    final unit = isWeeks ? 'weeks' : 'months';

    if (s.contains('شهران')) return (2, 'months');
    if (s.contains('أسبوعان') || s.contains('اسبوعان')) return (2, 'weeks');
    if (s == 'شهر') return (1, 'months');
    if (s == 'أسبوع' || s == 'اسبوع') return (1, 'weeks');

    // 3. Extract integer digits
    final match = RegExp(r'\d+').firstMatch(s);
    if (match != null) {
      final d = int.tryParse(match.group(0)!) ?? 1;
      return (d, unit);
    }

    return (1, unit);
  }
}

class CountryPriceRule {
  final String id;
  final List<String> countryIds; // Empty means default for all countries
  final List<int> applicableMonths; // Empty or 1..12 means all year round / default
  final String seasonNameAr; // e.g. 'موسم الصيف'
  final String seasonNameEn; // e.g. 'Summer Peak Season'
  final Map<String, double> prices; // e.g. {'USD': 1500.0, 'SAR': 5600.0}
  final List<CostItem> costItems;
  final List<LocalCostItem> localCostItems;
  final String priceNoteAr;
  final String priceNoteEn;
  final bool isComposite; // True if calculated as composite across multiple seasonal rules

  const CountryPriceRule({
    required this.id,
    this.countryIds = const [],
    this.applicableMonths = const [],
    this.seasonNameAr = '',
    this.seasonNameEn = '',
    this.prices = const {},
    this.costItems = const [],
    this.localCostItems = const [],
    this.priceNoteAr = '',
    this.priceNoteEn = '',
    this.isComposite = false,
  });

  bool get isAllYear => applicableMonths.isEmpty || applicableMonths.length == 12;

  String localizedNote(String lang) => lang == 'ar' ? priceNoteAr : (priceNoteEn.isNotEmpty ? priceNoteEn : priceNoteAr);

  String localizedSeasonMonths(String lang) {
    if (isAllYear) {
      return lang == 'ar' ? 'طوال العام' : 'All Year';
    }
    final isAr = lang == 'ar';
    final names = applicableMonths.map((m) => MonthHelper.getMonthName(m, isAr: isAr)).toList();
    return names.join(isAr ? '، ' : ', ');
  }

  String localizedSeasonTitle(String lang) {
    final title = lang == 'ar' ? seasonNameAr : (seasonNameEn.isNotEmpty ? seasonNameEn : seasonNameAr);
    if (title.isNotEmpty) return title;
    return localizedSeasonMonths(lang);
  }

  double get totalCost {
    if (costItems.isNotEmpty) {
      return costItems.fold(0.0, (acc, item) => acc + item.amount);
    }
    if (prices.isNotEmpty) {
      return prices.values.first;
    }
    return 0.0;
  }

  double get totalLocalCost {
    return localCostItems.fold(0.0, (acc, item) => acc + item.amount);
  }

  CountryPriceRule copyWith({
    String? id,
    List<String>? countryIds,
    List<int>? applicableMonths,
    String? seasonNameAr,
    String? seasonNameEn,
    Map<String, double>? prices,
    List<CostItem>? costItems,
    List<LocalCostItem>? localCostItems,
    String? priceNoteAr,
    String? priceNoteEn,
    bool? isComposite,
  }) {
    return CountryPriceRule(
      id: id ?? this.id,
      countryIds: countryIds ?? this.countryIds,
      applicableMonths: applicableMonths ?? this.applicableMonths,
      seasonNameAr: seasonNameAr ?? this.seasonNameAr,
      seasonNameEn: seasonNameEn ?? this.seasonNameEn,
      prices: prices ?? this.prices,
      costItems: costItems ?? this.costItems,
      localCostItems: localCostItems ?? this.localCostItems,
      priceNoteAr: priceNoteAr ?? this.priceNoteAr,
      priceNoteEn: priceNoteEn ?? this.priceNoteEn,
      isComposite: isComposite ?? this.isComposite,
    );
  }

  factory CountryPriceRule.fromMap(Map<String, dynamic> m) => CountryPriceRule(
    id: m['id'] as String? ?? '',
    countryIds: m['countryIds'] != null ? List<String>.from(m['countryIds']) : [],
    applicableMonths: m['applicableMonths'] != null 
        ? (m['applicableMonths'] as List).map((e) => (e as num).toInt()).toList() 
        : [],
    seasonNameAr: m['seasonNameAr'] as String? ?? '',
    seasonNameEn: m['seasonNameEn'] as String? ?? '',
    prices: m['prices'] != null ? Map<String, double>.from(m['prices'].map((k, v) => MapEntry(k, (v as num).toDouble()))) : {},
    costItems: m['costItems'] != null 
        ? (m['costItems'] as List).map((e) => CostItem.fromMap(e as Map<String, dynamic>)).toList()
        : [],
    localCostItems: m['localCostItems'] != null 
        ? (m['localCostItems'] as List).map((e) => LocalCostItem.fromMap(e as Map<String, dynamic>)).toList()
        : [],
    priceNoteAr: m['priceNoteAr'] as String? ?? '',
    priceNoteEn: m['priceNoteEn'] as String? ?? '',
    isComposite: m['isComposite'] as bool? ?? false,
  );

  Map<String, dynamic> toMap() => {
    'id': id,
    'countryIds': countryIds,
    'applicableMonths': applicableMonths,
    'seasonNameAr': seasonNameAr,
    'seasonNameEn': seasonNameEn,
    'prices': prices,
    'costItems': costItems.map((e) => e.toMap()).toList(),
    'localCostItems': localCostItems.map((e) => e.toMap()).toList(),
    'priceNoteAr': priceNoteAr,
    'priceNoteEn': priceNoteEn,
    'isComposite': isComposite,
  };
}

class DurationPricingOption {
  final String id;
  final int duration;
  final String unit; // 'months' or 'weeks'
  final List<CountryPriceRule> rules;
  final List<CostItem> defaultCostItems;
  final List<LocalCostItem> defaultLocalCostItems;

  const DurationPricingOption({
    required this.id,
    required this.duration,
    this.unit = 'months',
    this.rules = const [],
    this.defaultCostItems = const [],
    this.defaultLocalCostItems = const [],
  });

  factory DurationPricingOption.fromMap(Map<String, dynamic> m) => DurationPricingOption(
    id: m['id'] as String? ?? '',
    duration: (m['duration'] as int?) ?? (m['months'] as int? ?? 1),
    unit: m['unit'] as String? ?? 'months',
    rules: m['rules'] != null 
        ? (m['rules'] as List).map((e) => CountryPriceRule.fromMap(e as Map<String, dynamic>)).toList()
        : [],
    defaultCostItems: m['defaultCostItems'] != null 
        ? (m['defaultCostItems'] as List).map((e) => CostItem.fromMap(e as Map<String, dynamic>)).toList()
        : [],
    defaultLocalCostItems: m['defaultLocalCostItems'] != null 
        ? (m['defaultLocalCostItems'] as List).map((e) => LocalCostItem.fromMap(e as Map<String, dynamic>)).toList()
        : [],
  );

  Map<String, dynamic> toMap() => {
    'id': id,
    'duration': duration,
    'unit': unit,
    'rules': rules.map((e) => e.toMap()).toList(),
    'defaultCostItems': defaultCostItems.map((e) => e.toMap()).toList(),
    'defaultLocalCostItems': defaultLocalCostItems.map((e) => e.toMap()).toList(),
  };
}

class CourseFeature {
  final String id;
  final String nameAr;
  final String nameEn;

  const CourseFeature({
    required this.id,
    required this.nameAr,
    required this.nameEn,
  });

  factory CourseFeature.fromMap(Map<String, dynamic> m) => CourseFeature(
    id: m['id'] as String? ?? '',
    nameAr: m['nameAr'] as String? ?? '',
    nameEn: m['nameEn'] as String? ?? '',
  );

  Map<String, dynamic> toMap() => {
    'id': id,
    'nameAr': nameAr,
    'nameEn': nameEn,
  };
}

class CourseSection {
  final String titleAr;
  final String titleEn;
  final String contentAr;
  final String contentEn;
  final List<String> itemsAr;
  final List<String> itemsEn;

  const CourseSection({
    required this.titleAr,
    required this.titleEn,
    this.contentAr = '',
    this.contentEn = '',
    this.itemsAr = const [],
    this.itemsEn = const [],
  });

  String localizedTitle(String lang) => lang == 'ar' ? titleAr : (titleEn.isNotEmpty ? titleEn : titleAr);
  String localizedContent(String lang) => lang == 'ar' ? contentAr : (contentEn.isNotEmpty ? contentEn : contentAr);

  List<String> localizedItems(String lang) {
    if (lang == 'ar') {
      if (itemsAr.isNotEmpty) return itemsAr;
      if (contentAr.isNotEmpty) {
        return contentAr.split('\n').map((s) => s.trim().replaceFirst(RegExp(r'^[•\-\*]\s*'), '')).where((s) => s.isNotEmpty).toList();
      }
      return itemsEn;
    } else {
      if (itemsEn.isNotEmpty) return itemsEn;
      if (contentEn.isNotEmpty) {
        return contentEn.split('\n').map((s) => s.trim().replaceFirst(RegExp(r'^[•\-\*]\s*'), '')).where((s) => s.isNotEmpty).toList();
      }
      return itemsAr;
    }
  }

  factory CourseSection.fromMap(Map<String, dynamic> m) => CourseSection(
    titleAr: m['titleAr'] as String? ?? '',
    titleEn: m['titleEn'] as String? ?? '',
    contentAr: m['contentAr'] as String? ?? '',
    contentEn: m['contentEn'] as String? ?? '',
    itemsAr: m['itemsAr'] != null ? List<String>.from(m['itemsAr']) : [],
    itemsEn: m['itemsEn'] != null ? List<String>.from(m['itemsEn']) : [],
  );

  Map<String, dynamic> toMap() => {
    'titleAr': titleAr,
    'titleEn': titleEn,
    'contentAr': contentAr.isNotEmpty ? contentAr : itemsAr.join('\n'),
    'contentEn': contentEn.isNotEmpty ? contentEn : itemsEn.join('\n'),
    'itemsAr': itemsAr,
    'itemsEn': itemsEn,
  };
}

class CourseModel {
  final String id;
  final String nameAr;
  final String nameEn;
  final String descriptionAr;
  final String descriptionEn;
  final String coordinatorName;
  final int minAge;
  final List<String> supportedCurrencies;
  final List<DurationPricingOption> durationOptions;
  final List<CourseFeature> features;
  final List<CourseSection> sections;

  const CourseModel({
    required this.id,
    required this.nameAr,
    required this.nameEn,
    this.descriptionAr = '',
    this.descriptionEn = '',
    required this.coordinatorName,
    this.minAge = 0,
    this.supportedCurrencies = const ['USD'],
    this.durationOptions = const [],
    this.features = const [],
    this.sections = const [],
  });

  String localizedName(String lang) => lang == 'ar' ? nameAr : nameEn;
  String localizedDescription(String lang) => lang == 'ar' 
      ? (descriptionAr.isNotEmpty ? descriptionAr : descriptionEn) 
      : (descriptionEn.isNotEmpty ? descriptionEn : descriptionAr);

  bool get hasSeasonalPricing => durationOptions.any((o) => o.rules.any((r) => !r.isAllYear));

  bool hasSeasonalRulesForDuration(int duration, String durationUnit) {
    final opt = durationOptions.where((o) => o.duration == duration && o.unit == durationUnit).firstOrNull;
    if (opt == null) return false;
    return opt.rules.any((r) => !r.isAllYear);
  }

  CountryPriceRule? getPriceRule(
    int duration,
    String durationUnit,
    String countryId, {
    String? startDate,
    int? startMonth,
  }) {
    try {
      final opt = durationOptions.where((o) => o.duration == duration && o.unit == durationUnit).firstOrNull;
      if (opt == null || opt.rules.isEmpty) return null;

      final sMonth = startMonth ?? MonthHelper.parseMonth(startDate);

      // If no start month is provided or duration <= 0, return general default rule
      if (sMonth == null || duration <= 0) {
        var rule = opt.rules.where((r) => r.countryIds.contains(countryId) && r.isAllYear).firstOrNull;
        rule ??= opt.rules.where((r) => r.countryIds.isEmpty && r.isAllYear).firstOrNull;
        rule ??= opt.rules.where((r) => r.countryIds.contains(countryId)).firstOrNull;
        rule ??= opt.rules.where((r) => r.countryIds.isEmpty).firstOrNull;
        rule ??= opt.rules.firstOrNull;
        return rule;
      }

      // Calculate number of months covered by this course duration
      int numMonths = durationUnit == 'weeks' ? (duration / 4.0).ceil() : duration;
      if (numMonths < 1) numMonths = 1;

      final coveredMonths = List.generate(numMonths, (i) => ((sMonth - 1 + i) % 12) + 1);

      // Helper to find the best matching rule for a specific month
      CountryPriceRule findRuleForMonth(int m) {
        // Priority 1: Specific Country AND Specific Month
        var r = opt.rules.where((rule) => rule.countryIds.contains(countryId) && rule.applicableMonths.contains(m)).firstOrNull;
        // Priority 2: All Countries AND Specific Month
        r ??= opt.rules.where((rule) => rule.countryIds.isEmpty && rule.applicableMonths.contains(m)).firstOrNull;
        // Priority 3: Specific Country AND All-Year default
        r ??= opt.rules.where((rule) => rule.countryIds.contains(countryId) && rule.isAllYear).firstOrNull;
        // Priority 4: All Countries AND All-Year default
        r ??= opt.rules.where((rule) => rule.countryIds.isEmpty && rule.isAllYear).firstOrNull;
        // Priority 5: Any rule matching country
        r ??= opt.rules.where((rule) => rule.countryIds.contains(countryId)).firstOrNull;
        // Priority 6: Fallback to first available rule
        r ??= opt.rules.first;
        return r;
      }

      final monthRules = coveredMonths.map(findRuleForMonth).toList();

      // Case A: All covered months map to the exact same price rule
      final firstRule = monthRules.first;
      final allSame = monthRules.every((r) => r.id == firstRule.id);
      if (allSame) {
        return firstRule;
      }

      // Case B: Cross-season intersection (different rates across months)
      // Synthesize prorated cost items
      final Map<String, CostItem> mergedCostItems = {};
      final Map<String, double> costItemSums = {};

      for (int i = 0; i < numMonths; i++) {
        final rule = monthRules[i];
        for (var item in rule.costItems) {
          final key = item.id.isNotEmpty ? item.id : item.nameEn;
          mergedCostItems[key] = item;
          costItemSums[key] = (costItemSums[key] ?? 0.0) + (item.amount / numMonths);
        }
      }

      final List<CostItem> finalCostItems = mergedCostItems.entries.map((e) {
        return e.value.copyWith(amount: costItemSums[e.key] ?? 0.0);
      }).toList();

      // Synthesize prorated local cost items
      final Map<String, LocalCostItem> mergedLocalItems = {};
      final Map<String, double> localItemSums = {};

      for (int i = 0; i < numMonths; i++) {
        final rule = monthRules[i];
        for (var item in rule.localCostItems) {
          final key = item.id.isNotEmpty ? item.id : item.nameEn;
          mergedLocalItems[key] = item;
          localItemSums[key] = (localItemSums[key] ?? 0.0) + (item.amount / numMonths);
        }
      }

      final List<LocalCostItem> finalLocalCostItems = mergedLocalItems.entries.map((e) {
        return e.value.copyWith(amount: localItemSums[e.key] ?? 0.0);
      }).toList();

      // Total composite fee
      double totalCompositePrice = 0.0;
      if (finalCostItems.isNotEmpty) {
        totalCompositePrice = finalCostItems.fold(0.0, (acc, item) => acc + item.amount);
      } else {
        totalCompositePrice = monthRules.fold(0.0, (acc, r) => acc + (r.totalCost / numMonths));
      }

      // Build crystal-clear seasonal breakdown note
      final seasonPartsAr = <String>[];
      final seasonPartsEn = <String>[];
      for (int i = 0; i < numMonths; i++) {
        final m = coveredMonths[i];
        final r = monthRules[i];
        final mNameAr = MonthHelper.getMonthName(m, isAr: true);
        final mNameEn = MonthHelper.getMonthName(m, isAr: false);
        final sNameAr = r.seasonNameAr.isNotEmpty ? r.seasonNameAr : (r.isAllYear ? 'سعر قياسي' : 'موسم مخصص');
        final sNameEn = r.seasonNameEn.isNotEmpty ? r.seasonNameEn : (r.isAllYear ? 'Standard' : 'Seasonal');
        seasonPartsAr.add('$mNameAr ($sNameAr)');
        seasonPartsEn.add('$mNameEn ($sNameEn)');
      }

      return CountryPriceRule(
        id: 'composite_${duration}_${sMonth}_$countryId',
        countryIds: countryId.isNotEmpty ? [countryId] : [],
        applicableMonths: coveredMonths,
        seasonNameAr: 'سعر موسمي مركب',
        seasonNameEn: 'Composite Seasonal Rate',
        prices: {'RM': totalCompositePrice},
        costItems: finalCostItems,
        localCostItems: finalLocalCostItems,
        priceNoteAr: '',
        priceNoteEn: '',
        isComposite: true,
      );
    } catch (_) {}
    return null;
  }

  double? getPrice(
    int duration,
    String durationUnit,
    String countryId,
    String currency, {
    String? startDate,
    int? startMonth,
  }) {
    final rule = getPriceRule(
      duration,
      durationUnit,
      countryId,
      startDate: startDate,
      startMonth: startMonth,
    );
    if (rule != null) {
      if (rule.costItems.isNotEmpty) {
        final total = rule.totalCost;
        if (total > 0) return total;
      }
      if (rule.prices.containsKey(currency)) {
        return rule.prices[currency];
      }
      if (rule.prices.isNotEmpty) {
        return rule.prices.values.first;
      }
    }
    return null;
  }

  factory CourseModel.fromMap(Map<String, dynamic> m) => CourseModel(
    id: m['id'] as String? ?? '',
    nameAr: m['nameAr'] as String? ?? '',
    nameEn: m['nameEn'] as String? ?? '',
    descriptionAr: m['descriptionAr'] as String? ?? '',
    descriptionEn: m['descriptionEn'] as String? ?? '',
    coordinatorName: m['coordinatorName'] as String? ?? '',
    minAge: m['minAge'] as int? ?? 0,
    supportedCurrencies: m['supportedCurrencies'] != null ? List<String>.from(m['supportedCurrencies']) : ['USD'],
    durationOptions: (m['durationOptions'] as List<dynamic>?)
        ?.map((e) => DurationPricingOption.fromMap(e as Map<String, dynamic>)).toList() 
        ?? (m['monthlyOptions'] as List<dynamic>?)
        ?.map((e) => DurationPricingOption.fromMap(e as Map<String, dynamic>)).toList() 
        ?? [],
    features: m['features'] != null 
        ? (m['features'] as List).map((e) => CourseFeature.fromMap(e as Map<String, dynamic>)).toList()
        : [],
    sections: (m['sections'] as List<dynamic>?)
        ?.map((e) => CourseSection.fromMap(e as Map<String, dynamic>)).toList()
        ?? [],
  );

  Map<String, dynamic> toMap() => {
    'id': id,
    'nameAr': nameAr,
    'nameEn': nameEn,
    'descriptionAr': descriptionAr,
    'descriptionEn': descriptionEn,
    'coordinatorName': coordinatorName,
    'minAge': minAge,
    'supportedCurrencies': supportedCurrencies,
    'durationOptions': durationOptions.map((e) => e.toMap()).toList(),
    'features': features.map((e) => e.toMap()).toList(),
    'sections': sections.map((e) => e.toMap()).toList(),
  };
}

class HousingOption {
  final String key;          // single / medium / large / double / triple
  final String nameAr;
  final String nameEn;
  final double priceFrom;
  final String currency;
  final List<String> imageUrls;

  const HousingOption({
    required this.key,
    required this.nameAr,
    required this.nameEn,
    required this.priceFrom,
    required this.currency,
    this.imageUrls = const [],
  });

  String localizedName(String lang) => lang == 'ar' ? nameAr : nameEn;

  factory HousingOption.fromMap(Map<String, dynamic> m) => HousingOption(
    key: m['key'] as String? ?? '',
    nameAr: m['nameAr'] as String? ?? '',
    nameEn: m['nameEn'] as String? ?? '',
    priceFrom: (m['priceFrom'] as num?)?.toDouble() ?? 0,
    currency: m['currency'] as String? ?? 'USD',
    imageUrls: m['imageUrls'] != null 
        ? List<String>.from(m['imageUrls']) 
        : (m['imageUrl'] != null ? [m['imageUrl'] as String] : []),
  );

  Map<String, dynamic> toMap() => {
    'key': key,
    'nameAr': nameAr,
    'nameEn': nameEn,
    'priceFrom': priceFrom,
    'currency': currency,
    'imageUrls': imageUrls,
  };
}



class InstituteSection {
  final String titleAr;
  final String titleEn;
  final String contentAr;
  final String contentEn;

  const InstituteSection({
    required this.titleAr,
    required this.titleEn,
    required this.contentAr,
    required this.contentEn,
  });

  factory InstituteSection.fromMap(Map<String, dynamic> m) => InstituteSection(
    titleAr: m['titleAr'] as String? ?? '',
    titleEn: m['titleEn'] as String? ?? '',
    contentAr: m['contentAr'] as String? ?? '',
    contentEn: m['contentEn'] as String? ?? '',
  );

  Map<String, dynamic> toMap() => {
    'titleAr': titleAr,
    'titleEn': titleEn,
    'contentAr': contentAr,
    'contentEn': contentEn,
  };
}

// ─── Institute Contact Model ────────────────────────────────────────────────

class InstituteContact {
  final String id;
  final String title; // e.g. "مكتب القبول والتسجيل", "Admissions Office", "مسؤول الواتساب"
  final String value; // Phone number or email
  final String type; // 'phone' | 'whatsapp' | 'email'
  final bool isPrimary;

  const InstituteContact({
    required this.id,
    required this.title,
    required this.value,
    this.type = 'phone',
    this.isPrimary = false,
  });

  bool get isEmail => type == 'email';
  bool get isWhatsApp => type == 'whatsapp';
  bool get isPhone => type == 'phone';

  factory InstituteContact.fromMap(Map<String, dynamic> m) => InstituteContact(
    id: m['id'] as String? ?? '',
    title: m['title'] as String? ?? '',
    value: m['value'] as String? ?? '',
    type: m['type'] as String? ?? 'phone',
    isPrimary: m['isPrimary'] as bool? ?? false,
  );

  Map<String, dynamic> toMap() => {
    'id': id,
    'title': title,
    'value': value,
    'type': type,
    'isPrimary': isPrimary,
  };

  InstituteContact copyWith({
    String? id,
    String? title,
    String? value,
    String? type,
    bool? isPrimary,
  }) {
    return InstituteContact(
      id: id ?? this.id,
      title: title ?? this.title,
      value: value ?? this.value,
      type: type ?? this.type,
      isPrimary: isPrimary ?? this.isPrimary,
    );
  }
}

// ─── Institute Bank Details & Payment Methods Model ─────────────────────────

class InstituteBankDetails {
  final String instituteName;       // 1. المعهد / الجامعة
  final String country;             // 2. الدولة
  final String currency;            // 3. العملة
  final String onlinePaymentLink;   // 4. رابط الدفع الإلكتروني
  final String beneficiaryName;     // 5. اسم المستفيد
  final String accountNumber;       // 6. رقم الحساب
  final String iban;                // 7. رقم الآيبان
  final String bankName;            // 8. اسم البنك
  final String swiftCode;           // 9. رمز السويفت
  final String intermediaryBank;    // 10. البنك الوسيط / رقم التوجيه
  final String branch;              // 11. الفرع
  final String branchCode;          // 12. رمز الفرع / رمز التوجيه
  final String bankAddress;         // 13. عنوان البنك
  final String otherPaymentMethods; // 14. قنوات دفع أخرى
  final Map<String, String> additionalPaymentMethods; // 14. طرق دفع إضافية مفصلة (Method -> Details)
  final String notes;               // 15. ملاحظات

  const InstituteBankDetails({
    this.instituteName = '',
    this.country = '',
    this.currency = 'USD',
    this.onlinePaymentLink = '',
    this.beneficiaryName = '',
    this.accountNumber = '',
    this.iban = '',
    this.bankName = '',
    this.swiftCode = '',
    this.intermediaryBank = '',
    this.branch = '',
    this.branchCode = '',
    this.bankAddress = '',
    this.otherPaymentMethods = '',
    this.additionalPaymentMethods = const {},
    this.notes = '',
  });

  bool get isEmpty =>
      instituteName.isEmpty &&
      country.isEmpty &&
      onlinePaymentLink.isEmpty &&
      beneficiaryName.isEmpty &&
      accountNumber.isEmpty &&
      iban.isEmpty &&
      bankName.isEmpty &&
      swiftCode.isEmpty &&
      intermediaryBank.isEmpty &&
      branch.isEmpty &&
      branchCode.isEmpty &&
      bankAddress.isEmpty &&
      otherPaymentMethods.isEmpty &&
      additionalPaymentMethods.isEmpty &&
      notes.isEmpty;

  bool get isNotEmpty => !isEmpty;

  factory InstituteBankDetails.fromMap(Map<String, dynamic> m) {
    final rawAdditional = m['additionalPaymentMethods'];
    final Map<String, String> parsedAdditional = {};
    if (rawAdditional is Map) {
      rawAdditional.forEach((k, v) {
        if (k != null && v != null && v.toString().trim().isNotEmpty) {
          parsedAdditional[k.toString().trim()] = v.toString().trim();
        }
      });
    }

    final rawOther = (m['otherPaymentMethods'] as String? ?? '').trim();

    // Auto-parse from otherPaymentMethods if map was empty
    if (parsedAdditional.isEmpty && rawOther.isNotEmpty) {
      final parts = rawOther.split(RegExp(r'[,|]\s*|\n'));
      for (final p in parts) {
        final trimmed = p.trim();
        if (trimmed.isEmpty) continue;
        final colonIdx = trimmed.indexOf(':');
        if (colonIdx > 0 && colonIdx < trimmed.length - 1) {
          final key = trimmed.substring(0, colonIdx).trim();
          final val = trimmed.substring(colonIdx + 1).trim();
          parsedAdditional[key] = val;
        } else {
          parsedAdditional[trimmed] = trimmed;
        }
      }
    }

    return InstituteBankDetails(
      instituteName: m['instituteName'] as String? ?? '',
      country: m['country'] as String? ?? '',
      currency: m['currency'] as String? ?? 'USD',
      onlinePaymentLink: m['onlinePaymentLink'] as String? ?? '',
      beneficiaryName: m['beneficiaryName'] as String? ?? '',
      accountNumber: m['accountNumber'] as String? ?? '',
      iban: m['iban'] as String? ?? '',
      bankName: m['bankName'] as String? ?? '',
      swiftCode: m['swiftCode'] as String? ?? '',
      intermediaryBank: m['intermediaryBank'] as String? ?? '',
      branch: m['branch'] as String? ?? '',
      branchCode: m['branchCode'] as String? ?? '',
      bankAddress: m['bankAddress'] as String? ?? '',
      otherPaymentMethods: rawOther.isNotEmpty
          ? rawOther
          : parsedAdditional.entries.map((e) => '${e.key}: ${e.value}').join(', '),
      additionalPaymentMethods: parsedAdditional,
      notes: m['notes'] as String? ?? '',
    );
  }

  Map<String, dynamic> toMap() => {
    'instituteName': instituteName,
    'country': country,
    'currency': currency,
    'onlinePaymentLink': onlinePaymentLink,
    'beneficiaryName': beneficiaryName,
    'accountNumber': accountNumber,
    'iban': iban,
    'bankName': bankName,
    'swiftCode': swiftCode,
    'intermediaryBank': intermediaryBank,
    'branch': branch,
    'branchCode': branchCode,
    'bankAddress': bankAddress,
    'otherPaymentMethods': otherPaymentMethods.isNotEmpty
        ? otherPaymentMethods
        : additionalPaymentMethods.entries.map((e) => '${e.key}: ${e.value}').join(', '),
    'additionalPaymentMethods': additionalPaymentMethods,
    'notes': notes,
  };

  InstituteBankDetails copyWith({
    String? instituteName,
    String? country,
    String? currency,
    String? onlinePaymentLink,
    String? beneficiaryName,
    String? accountNumber,
    String? iban,
    String? bankName,
    String? swiftCode,
    String? intermediaryBank,
    String? branch,
    String? branchCode,
    String? bankAddress,
    String? otherPaymentMethods,
    Map<String, String>? additionalPaymentMethods,
    String? notes,
  }) {
    return InstituteBankDetails(
      instituteName: instituteName ?? this.instituteName,
      country: country ?? this.country,
      currency: currency ?? this.currency,
      onlinePaymentLink: onlinePaymentLink ?? this.onlinePaymentLink,
      beneficiaryName: beneficiaryName ?? this.beneficiaryName,
      accountNumber: accountNumber ?? this.accountNumber,
      iban: iban ?? this.iban,
      bankName: bankName ?? this.bankName,
      swiftCode: swiftCode ?? this.swiftCode,
      intermediaryBank: intermediaryBank ?? this.intermediaryBank,
      branch: branch ?? this.branch,
      branchCode: branchCode ?? this.branchCode,
      bankAddress: bankAddress ?? this.bankAddress,
      otherPaymentMethods: otherPaymentMethods ?? this.otherPaymentMethods,
      additionalPaymentMethods: additionalPaymentMethods ?? this.additionalPaymentMethods,
      notes: notes ?? this.notes,
    );
  }
}

// ─── Institute Model ─────────────────────────────────────────────────────────

class InstituteModel {
  final String id;
  final String countryId;
  final String cityAr;
  final String cityEn;
  final String code;
  final String nameAr;
  final String nameEn;
  final String logoUrl;
  final List<String> imageUrls;
  final double rating;
  final int studentsCount;
  final double pricePerMonth;
  final String currency;
  final String currencySymbol;
  final String overviewAr;
  final String overviewEn;
  final String aboutAr;
  final String aboutEn;
  final List<InstituteSection> additionalSections;
  final List<CourseModel> courses;
  final List<HousingOption> housingOptions;
  final List<String> providedServiceIds;
  final List<InstituteContact> contacts;
  final InstituteBankDetails? bankDetails;
  final bool isActive;
  final DateTime? createdAt;

  const InstituteModel({
    required this.id,
    required this.countryId,
    this.cityAr = '',
    this.cityEn = '',
    this.code = '',
    required this.nameAr,
    required this.nameEn,
    this.logoUrl = '',
    required this.imageUrls,
    required this.rating,
    required this.studentsCount,
    required this.pricePerMonth,
    required this.currency,
    required this.currencySymbol,
    required this.overviewAr,
    required this.overviewEn,
    this.aboutAr = '',
    this.aboutEn = '',
    this.additionalSections = const [],
    required this.courses,
    required this.housingOptions,
    this.providedServiceIds = const [],
    this.contacts = const [],
    this.bankDetails,
    this.isActive = true,
    this.createdAt,
  });

  String localizedName(String lang) => lang == 'ar' ? nameAr : nameEn;
  String localizedOverview(String lang) => lang == 'ar' ? overviewAr : overviewEn;
  String get displayLogoUrl => logoUrl.isNotEmpty ? logoUrl : (imageUrls.isNotEmpty ? imageUrls.first : '');

  // Contact helpers
  List<InstituteContact> get phoneContacts =>
      contacts.where((c) => c.type == 'phone' || c.type == 'whatsapp').toList();

  List<InstituteContact> get emailContacts =>
      contacts.where((c) => c.type == 'email').toList();

  InstituteContact? get primaryPhone =>
      phoneContacts.where((c) => c.isPrimary).firstOrNull ?? phoneContacts.firstOrNull;

  InstituteContact? get primaryEmail =>
      emailContacts.where((c) => c.isPrimary).firstOrNull ?? emailContacts.firstOrNull;

  factory InstituteModel.fromMap(Map<String, dynamic> m, {String? id}) {
    return InstituteModel(
      id: id ?? m['id'] as String? ?? '',
      countryId: m['countryId'] as String? ?? '',
      cityAr: m['cityAr'] as String? ?? '',
      cityEn: m['cityEn'] as String? ?? '',
      code: m['code'] as String? ?? '',
      nameAr: m['nameAr'] as String? ?? '',
      nameEn: m['nameEn'] as String? ?? '',
      logoUrl: m['logoUrl'] as String? ?? '',
      imageUrls: m['imageUrls'] != null 
          ? List<String>.from(m['imageUrls']) 
          : (m['imageUrl'] != null && (m['imageUrl'] as String).isNotEmpty ? [m['imageUrl'] as String] : []),
      rating: (m['rating'] as num?)?.toDouble() ?? 0,
      studentsCount: m['studentsCount'] as int? ?? 0,
      pricePerMonth: (m['pricePerMonth'] as num?)?.toDouble() ?? 0,
      currency: m['currency'] as String? ?? 'USD',
      currencySymbol: m['currencySymbol'] as String? ?? '\$',
      overviewAr: m['overviewAr'] as String? ?? '',
      overviewEn: m['overviewEn'] as String? ?? '',
      aboutAr: m['aboutAr'] as String? ?? '',
      aboutEn: m['aboutEn'] as String? ?? '',
      additionalSections: (m['additionalSections'] as List<dynamic>?)
          ?.map((e) => InstituteSection.fromMap(e as Map<String, dynamic>))
          .toList() ?? [],
      courses: (m['courses'] as List<dynamic>?)
          ?.map((e) => CourseModel.fromMap(e as Map<String, dynamic>))
          .toList() ?? [],
      housingOptions: (m['housingOptions'] as List<dynamic>?)
          ?.map((e) => HousingOption.fromMap(e as Map<String, dynamic>))
          .toList() ?? [],
      providedServiceIds: (m['providedServiceIds'] as List<dynamic>?)
          ?.map((e) => e.toString())
          .toList() ?? [],
      contacts: (m['contacts'] as List<dynamic>?)
          ?.map((e) => InstituteContact.fromMap(e as Map<String, dynamic>))
          .toList() ?? [],
      bankDetails: m['bankDetails'] != null
          ? InstituteBankDetails.fromMap(m['bankDetails'] as Map<String, dynamic>)
          : null,
      isActive: m['isActive'] as bool? ?? true,
      createdAt: (m['createdAt'] as Timestamp?)?.toDate(),
    );
  }

  factory InstituteModel.fromFirestore(DocumentSnapshot doc) =>
      InstituteModel.fromMap(doc.data() as Map<String, dynamic>, id: doc.id);

  Map<String, dynamic> toMap() => {
    'countryId': countryId,
    'cityAr': cityAr,
    'cityEn': cityEn,
    'code': code,
    'nameAr': nameAr,
    'nameEn': nameEn,
    'logoUrl': logoUrl,
    'imageUrls': imageUrls,
    'rating': rating,
    'studentsCount': studentsCount,
    'pricePerMonth': pricePerMonth,
    'currency': currency,
    'currencySymbol': currencySymbol,
    'overviewAr': overviewAr,
    'overviewEn': overviewEn,
    'aboutAr': aboutAr,
    'aboutEn': aboutEn,
    'additionalSections': additionalSections.map((s) => s.toMap()).toList(),
    'courses': courses.map((c) => c.toMap()).toList(),
    'housingOptions': housingOptions.map((h) => h.toMap()).toList(),
    'providedServiceIds': providedServiceIds,
    'contacts': contacts.map((c) => c.toMap()).toList(),
    'bankDetails': bankDetails?.toMap(),
    'isActive': isActive,
    'createdAt': createdAt != null ? Timestamp.fromDate(createdAt!) : FieldValue.serverTimestamp(),
  };

  InstituteModel copyWith({
    String? id,
    String? countryId,
    String? cityAr,
    String? cityEn,
    String? code,
    String? nameAr,
    String? nameEn,
    String? logoUrl,
    List<String>? imageUrls,
    double? rating,
    int? studentsCount,
    double? pricePerMonth,
    String? currency,
    String? currencySymbol,
    String? overviewAr,
    String? overviewEn,
    String? aboutAr,
    String? aboutEn,
    List<InstituteSection>? additionalSections,
    List<CourseModel>? courses,
    List<HousingOption>? housingOptions,
    List<String>? providedServiceIds,
    List<InstituteContact>? contacts,
    InstituteBankDetails? bankDetails,
    bool? isActive,
    DateTime? createdAt,
  }) {
    return InstituteModel(
      id: id ?? this.id,
      countryId: countryId ?? this.countryId,
      cityAr: cityAr ?? this.cityAr,
      cityEn: cityEn ?? this.cityEn,
      code: code ?? this.code,
      nameAr: nameAr ?? this.nameAr,
      nameEn: nameEn ?? this.nameEn,
      logoUrl: logoUrl ?? this.logoUrl,
      imageUrls: imageUrls ?? this.imageUrls,
      rating: rating ?? this.rating,
      studentsCount: studentsCount ?? this.studentsCount,
      pricePerMonth: pricePerMonth ?? this.pricePerMonth,
      currency: currency ?? this.currency,
      currencySymbol: currencySymbol ?? this.currencySymbol,
      overviewAr: overviewAr ?? this.overviewAr,
      overviewEn: overviewEn ?? this.overviewEn,
      aboutAr: aboutAr ?? this.aboutAr,
      aboutEn: aboutEn ?? this.aboutEn,
      additionalSections: additionalSections ?? this.additionalSections,
      courses: courses ?? this.courses,
      housingOptions: housingOptions ?? this.housingOptions,
      providedServiceIds: providedServiceIds ?? this.providedServiceIds,
      contacts: contacts ?? this.contacts,
      bankDetails: bankDetails ?? this.bankDetails,
      isActive: isActive ?? this.isActive,
      createdAt: createdAt ?? this.createdAt,
    );
  }

  @override
  bool operator ==(Object other) =>
      identical(this, other) || other is InstituteModel && id == other.id;

  @override
  int get hashCode => id.hashCode;
}

// ─── Mock Data ───────────────────────────────────────────────────────────────

final List<InstituteModel> mockInstitutes = [
  InstituteModel(
    id: 'ems-uk',
    countryId: 'uk',
    nameAr: 'أكاديمية EMS',
    nameEn: 'EMS Academy',
    imageUrls: ['https://images.unsplash.com/photo-1498243691581-b145c3f54a5a?auto=format&fit=crop&q=80&w=800'],
    rating: 4.6,
    studentsCount: 820,
    pricePerMonth: 7000,
    currency: 'USD',
    currencySymbol: '\$',
    overviewAr: 'معهد لتعليم اللغة الأنجليزية ويُعد من البرامج المعروفة دوليًا، يقدم برامج متكاملة للمستويات المختلفة بأحدث أساليب التعليم',
    overviewEn: 'An internationally recognized English language institute offering comprehensive programs for all levels using modern teaching methods',
    courses: [
      const CourseModel(id: 'c1', nameAr: 'لغة إنجليزية عامة', nameEn: 'General English', coordinatorName: 'Mohamed Ali', minAge: 16, supportedCurrencies: ['USD', 'SAR', 'RM'], durationOptions: [
        DurationPricingOption(id: 'm1', duration: 1, rules: [CountryPriceRule(id: 'r1', prices: {'USD': 500, 'SAR': 1875, 'RM': 2350})]),
        DurationPricingOption(id: 'm2', duration: 3, rules: [CountryPriceRule(id: 'r2', prices: {'USD': 1400, 'SAR': 5250, 'RM': 6580})]),
      ]),
      const CourseModel(id: 'c2', nameAr: 'الإنجليزية للأعمال', nameEn: 'Business English', coordinatorName: 'Sarah Johnson', minAge: 18, supportedCurrencies: ['USD', 'SAR', 'RM'], durationOptions: [
        DurationPricingOption(id: 'm3', duration: 1, rules: [CountryPriceRule(id: 'r3', prices: {'USD': 600, 'SAR': 2250, 'RM': 2820})]),
      ]),
    ],
    housingOptions: const [
      HousingOption(key: 'single', nameAr: 'غرفة صغيرة', nameEn: 'Single Room', priceFrom: 500, currency: 'USD'),
      HousingOption(key: 'medium', nameAr: 'غرفة متوسطة', nameEn: 'Medium Room', priceFrom: 700, currency: 'USD'),
      HousingOption(key: 'large', nameAr: 'غرفة كبيرة', nameEn: 'Large Room', priceFrom: 900, currency: 'USD'),
      HousingOption(key: 'double', nameAr: 'غرفتين وصالة', nameEn: 'Two Rooms + Hall', priceFrom: 1100, currency: 'USD'),
      HousingOption(key: 'triple', nameAr: 'ثلاث غرف وصالة', nameEn: 'Three Rooms + Hall', priceFrom: 1400, currency: 'USD'),
    ],
    providedServiceIds: [],
  ),
  InstituteModel(
    id: 'oxford-uk',
    countryId: 'uk',
    nameAr: 'مركز أكسفورد للغات',
    nameEn: 'Oxford Language Centre',
    imageUrls: ['https://images.unsplash.com/photo-1562774053-701939374585?auto=format&fit=crop&q=80&w=800'],
    rating: 4.8,
    studentsCount: 2500,
    pricePerMonth: 12000,
    currency: 'USD',
    currencySymbol: '\$',
    overviewAr: 'معهد تعليمي متميز تابع لجامعة هارفارد العريقة، يوفر أفضل برامج اللغة الإنجليزية والدراسات الأكاديمية',
    overviewEn: 'A leading language centre in Oxford with a rich academic heritage, offering intensive programs and internationally recognized certificates',
    courses: [
      const CourseModel(id: 'c3', nameAr: 'برنامج الصيف المكثف', nameEn: 'Intensive Summer Program', coordinatorName: 'David Smith', minAge: 16, supportedCurrencies: ['USD', 'SAR'], durationOptions: [
        DurationPricingOption(id: 'm4', duration: 2, rules: [CountryPriceRule(id: 'r4', prices: {'USD': 1800, 'SAR': 6750})]),
      ]),
      const CourseModel(id: 'c4', nameAr: 'تحضير لاختبار الآيلتس', nameEn: 'IELTS Preparation', coordinatorName: 'Emily Brown', minAge: 16, supportedCurrencies: ['USD', 'SAR'], durationOptions: [
        DurationPricingOption(id: 'm5', duration: 1, rules: [CountryPriceRule(id: 'r5', prices: {'USD': 800, 'SAR': 3000})]),
        DurationPricingOption(id: 'm6', duration: 3, rules: [CountryPriceRule(id: 'r6', prices: {'USD': 2200, 'SAR': 8250})]),
      ]),
    ],
    housingOptions: const [
      HousingOption(key: 'single', nameAr: 'غرفة صغيرة', nameEn: 'Single Room', priceFrom: 650, currency: 'USD'),
      HousingOption(key: 'medium', nameAr: 'غرفة متوسطة', nameEn: 'Medium Room', priceFrom: 900, currency: 'USD'),
      HousingOption(key: 'large', nameAr: 'غرفة كبيرة', nameEn: 'Large Room', priceFrom: 1200, currency: 'USD'),
      HousingOption(key: 'double', nameAr: 'غرفتين وصالة', nameEn: 'Two Rooms + Hall', priceFrom: 1500, currency: 'USD'),
      HousingOption(key: 'triple', nameAr: 'ثلاث غرف وصالة', nameEn: 'Three Rooms + Hall', priceFrom: 1900, currency: 'USD'),
    ],
    providedServiceIds: [],
  ),
  InstituteModel(
    id: 'harvard-usa',
    countryId: 'uk',
    nameAr: 'مركز لندن للغات',
    nameEn: 'London Language Center',
    imageUrls: ['https://images.unsplash.com/photo-1541339907198-e08756dedf3f?auto=format&fit=crop&q=80&w=800'],
    rating: 4.6,
    studentsCount: 2500,
    pricePerMonth: 12000,
    currency: 'USD',
    currencySymbol: '\$',
    overviewAr: 'معهد تعليمي متميز تابع لجامعة هارفارد العريقة، يوفر أفضل برامج اللغة الإنجليزية والدراسات الأكاديمية',
    overviewEn: 'A distinguished educational institute affiliated with Harvard University, providing the best English language and academic study programs',
    courses: [
      const CourseModel(id: 'c5', nameAr: 'الإنجليزية للجامعة', nameEn: 'University English', coordinatorName: 'Dr. Robert Smith', minAge: 18, supportedCurrencies: ['USD'], durationOptions: [
        DurationPricingOption(id: 'm7', duration: 6, rules: [CountryPriceRule(id: 'r7', prices: {'USD': 6000})]),
      ]),
    ],
    housingOptions: const [
      HousingOption(key: 'single', nameAr: 'غرفة صغيرة', nameEn: 'Single Room', priceFrom: 800, currency: 'USD'),
      HousingOption(key: 'medium', nameAr: 'غرفة متوسطة', nameEn: 'Medium Room', priceFrom: 1100, currency: 'USD'),
      HousingOption(key: 'large', nameAr: 'غرفة كبيرة', nameEn: 'Large Room', priceFrom: 1500, currency: 'USD'),
    ],
    providedServiceIds: [],
  ),
];
