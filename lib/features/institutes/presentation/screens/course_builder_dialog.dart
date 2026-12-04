import 'package:flutter/material.dart';
import 'package:country_picker/country_picker.dart';
import 'package:go_directly_dash/core/theme/theme.dart';
import 'package:go_directly_dash/core/localization/app_localizations.dart';
import 'package:go_directly_dash/features/institutes/data/models/institute_model.dart';
import 'package:go_directly_dash/features/countries/data/models/country_model.dart';
import 'package:go_directly_dash/core/services/auto_translate_helper.dart';

class CourseBuilderDialog extends StatefulWidget {
  final CourseModel? courseToEdit;
  final List<CountryModel> activeCountries;
  final String instituteCurrency;
  final Function(CourseModel) onSave;

  const CourseBuilderDialog({
    super.key,
    this.courseToEdit,
    required this.activeCountries,
    this.instituteCurrency = 'USD',
    required this.onSave,
  });

  @override
  State<CourseBuilderDialog> createState() => _CourseBuilderDialogState();
}

class _CourseBuilderDialogState extends State<CourseBuilderDialog> {
  late TextEditingController _nameArCtrl;
  late TextEditingController _nameEnCtrl;
  late TextEditingController _minAgeCtrl;
  late final AutoTranslateController _nameTranslate;
  
  List<DurationPricingOption> _durationOptions = [];
  List<CourseFeature> _features = [];
  List<CourseSection> _sections = [];

  @override
  void initState() {
    super.initState();
    _nameArCtrl = TextEditingController(text: widget.courseToEdit?.nameAr ?? '');
    _nameEnCtrl = TextEditingController(text: widget.courseToEdit?.nameEn ?? '');
    _minAgeCtrl = TextEditingController(text: widget.courseToEdit?.minAge.toString() ?? '16');

    _nameTranslate = AutoTranslateController(
      arCtrl: _nameArCtrl,
      enCtrl: _nameEnCtrl,
      notifyState: (fn) => setState(fn),
    );
    
    if (widget.courseToEdit != null) {
      _durationOptions = List.from(widget.courseToEdit!.durationOptions);
      _features = List.from(widget.courseToEdit!.features);
      _sections = List.from(widget.courseToEdit!.sections);
    }
  }

  @override
  void dispose() {
    _nameTranslate.dispose();
    _nameArCtrl.dispose();
    _nameEnCtrl.dispose();
    _minAgeCtrl.dispose();
    super.dispose();
  }

  void _showAddCourseSectionDialog({CourseSection? sectionToEdit, int? indexToEdit}) {
    final titleArCtrl = TextEditingController(text: sectionToEdit?.titleAr ?? '');
    final titleEnCtrl = TextEditingController(text: sectionToEdit?.titleEn ?? '');
    final isEdit = sectionToEdit != null;
    final isAr = context.isArabic;

    final List<_SectionPointItem> pointItems = [];
    if (sectionToEdit != null) {
      final itemsAr = sectionToEdit.itemsAr.isNotEmpty 
          ? sectionToEdit.itemsAr 
          : (sectionToEdit.contentAr.isNotEmpty 
              ? sectionToEdit.contentAr.split('\n').map((s) => s.trim().replaceFirst(RegExp(r'^[•\-\*]\s*'), '')).where((s) => s.isNotEmpty).toList() 
              : <String>[]);
      final itemsEn = sectionToEdit.itemsEn.isNotEmpty 
          ? sectionToEdit.itemsEn 
          : (sectionToEdit.contentEn.isNotEmpty 
              ? sectionToEdit.contentEn.split('\n').map((s) => s.trim().replaceFirst(RegExp(r'^[•\-\*]\s*'), '')).where((s) => s.isNotEmpty).toList() 
              : <String>[]);
      
      final maxLen = itemsAr.length > itemsEn.length ? itemsAr.length : itemsEn.length;
      for (int i = 0; i < maxLen; i++) {
        pointItems.add(_SectionPointItem(
          ar: i < itemsAr.length ? itemsAr[i] : '',
          en: i < itemsEn.length ? itemsEn[i] : '',
        ));
      }
    }
    if (pointItems.isEmpty) {
      pointItems.add(_SectionPointItem());
    }

    showDialog(
      context: context,
      builder: (ctx) => StatefulBuilder(
        builder: (ctx, setDialogState) {
          final titleTranslate = AutoTranslateController(
            arCtrl: titleArCtrl,
            enCtrl: titleEnCtrl,
            notifyState: (fn) => setDialogState(fn),
          );

          for (var item in pointItems) {
            item.attachNotify(setDialogState);
          }

          return AlertDialog(
            shape: RoundedRectangleBorder(borderRadius: AppDimens.bRadiusXl),
            title: Text(
              isAr ? (isEdit ? 'تعديل قسم / تفاصيل الدورة' : 'إضافة تفاصيل / قسم للدورة') : (isEdit ? 'Edit Course Section' : 'Add Course Section'),
              style: TextStyle(fontWeight: FontWeight.bold, fontSize: 16.sp),
            ),
            content: ConstrainedBox(
              constraints: BoxConstraints(
                maxWidth: context.responsiveDialogWidth(maxWidth: 520),
                maxHeight: MediaQuery.of(context).size.height * 0.75,
              ),
              child: SingleChildScrollView(
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    // Title fields
                    TextField(
                      controller: titleArCtrl,
                      decoration: InputDecoration(
                        labelText: isAr ? 'عنوان القسم (عربي) مثال: محتوى الدورة' : 'Section Title (Arabic)',
                        hintText: isAr ? 'مثال: محتوى الدورة أو مميزات خاصة' : 'e.g. Course Content',
                        isDense: true,
                        border: OutlineInputBorder(borderRadius: AppDimens.bRadiusMd),
                      ),
                    ),
                    SizedBox(height: AppDimens.s2_5),
                    TextField(
                      controller: titleEnCtrl,
                      decoration: InputDecoration(
                        labelText: isAr ? 'عنوان القسم (إنجليزي) مثال: Course Content' : 'Section Title (English)',
                        hintText: 'e.g. Course Content or Schedule',
                        isDense: true,
                        border: OutlineInputBorder(borderRadius: AppDimens.bRadiusMd),
                        suffixIcon: titleTranslate.buildSuffixIcon(),
                      ),
                    ),
                  SizedBox(height: AppDimens.s4),

                  // Points header
                  Row(
                    mainAxisAlignment: MainAxisAlignment.spaceBetween,
                    children: [
                      Text(
                        isAr ? 'النقاط والبنود:' : 'Points & Items:',
                        style: TextStyle(fontWeight: FontWeight.bold, fontSize: 14.sp, color: AppColors.navy),
                      ),
                      TextButton.icon(
                        icon: Icon(Icons.add_circle_outline, size: 18.r, color: AppColors.coral),
                        label: Text(
                          isAr ? 'إضافة نقطة' : 'Add Point',
                          style: TextStyle(color: AppColors.coral, fontWeight: FontWeight.bold),
                        ),
                        onPressed: () {
                          setDialogState(() {
                            pointItems.add(_SectionPointItem(notifyState: setDialogState));
                          });
                        },
                      ),
                    ],
                  ),
                  SizedBox(height: AppDimens.s1_5),

                  if (pointItems.isEmpty)
                    Center(
                      child: Padding(
                        padding: EdgeInsets.symmetric(vertical: AppDimens.s3),
                        child: Text(
                          isAr ? 'لا توجد نقاط مضافة. اضغط على زر "إضافة نقطة".' : 'No points added. Click "Add Point".',
                          style: TextStyle(color: Colors.grey, fontSize: 13.sp),
                        ),
                      ),
                    ),

                  ...pointItems.asMap().entries.map((entry) {
                    final pIdx = entry.key;
                    final item = entry.value;
                    return Container(
                      margin: EdgeInsets.only(bottom: AppDimens.s2_5),
                      padding: EdgeInsets.all(AppDimens.s2_5),
                      decoration: BoxDecoration(
                        color: AppColors.offWhite,
                        borderRadius: AppDimens.bRadiusMd,
                        border: Border.all(color: AppColors.navy.withAlpha(25)),
                      ),
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Row(
                            mainAxisAlignment: MainAxisAlignment.spaceBetween,
                            children: [
                              Row(
                                children: [
                                  Container(
                                    padding: EdgeInsets.symmetric(horizontal: AppDimens.s1_5, vertical: AppDimens.s0_5),
                                    decoration: BoxDecoration(
                                      color: AppColors.navy,
                                      borderRadius: AppDimens.bRadiusSm,
                                    ),
                                    child: Text(
                                      '#${pIdx + 1}',
                                      style: TextStyle(color: Colors.white, fontSize: 11.sp, fontWeight: FontWeight.bold),
                                    ),
                                  ),
                                  SizedBox(width: AppDimens.s1_5),
                                  Text(
                                    isAr ? 'النقطة ${pIdx + 1}' : 'Point ${pIdx + 1}',
                                    style: TextStyle(fontWeight: FontWeight.bold, fontSize: 12.5.sp),
                                  ),
                                ],
                              ),
                              IconButton(
                                icon: Icon(Icons.delete_outline, color: AppColors.coral, size: 18.r),
                                padding: EdgeInsets.zero,
                                constraints: const BoxConstraints(),
                                onPressed: () {
                                  setDialogState(() {
                                    item.dispose();
                                    pointItems.removeAt(pIdx);
                                  });
                                },
                              ),
                            ],
                          ),
                          SizedBox(height: AppDimens.s2),
                          TextField(
                            controller: item.arCtrl,
                            decoration: InputDecoration(
                              labelText: isAr ? 'النقطة (عربي)' : 'Point (Arabic)',
                              hintText: isAr ? 'مثال: مدة المحاضرة ساعتان يومياً' : 'e.g. 2 hours daily',
                              isDense: true,
                              border: OutlineInputBorder(borderRadius: AppDimens.bRadiusMd),
                            ),
                          ),
                          SizedBox(height: AppDimens.s2),
                          TextField(
                            controller: item.enCtrl,
                            decoration: InputDecoration(
                              labelText: isAr ? 'النقطة (إنجليزي)' : 'Point (English)',
                              hintText: 'e.g. 2 hours daily lecture',
                              isDense: true,
                              border: OutlineInputBorder(borderRadius: AppDimens.bRadiusMd),
                              suffixIcon: item.translateCtrl?.buildSuffixIcon(),
                            ),
                          ),
                        ],
                      ),
                    );
                  }),
                ],
              ),
            ),
          ),
          actions: [
            TextButton(
              onPressed: () {
                titleTranslate.dispose();
                for (var p in pointItems) {
                  p.dispose();
                }
                Navigator.pop(ctx);
              },
              child: Text(isAr ? 'إلغاء' : 'Cancel'),
            ),
            ElevatedButton(
              style: ElevatedButton.styleFrom(minimumSize: Size(90, 40)),
              onPressed: () {
                final tAr = titleArCtrl.text.trim();
                final tEn = titleEnCtrl.text.trim();

                final List<String> finalItemsAr = [];
                final List<String> finalItemsEn = [];

                for (var p in pointItems) {
                  final ar = p.arCtrl.text.trim();
                  final en = p.enCtrl.text.trim();
                  if (ar.isNotEmpty || en.isNotEmpty) {
                    finalItemsAr.add(ar.isNotEmpty ? ar : en);
                    finalItemsEn.add(en.isNotEmpty ? en : ar);
                  }
                }

                if (tAr.isEmpty && tEn.isEmpty && finalItemsAr.isEmpty && finalItemsEn.isEmpty) {
                  return;
                }

                final newSection = CourseSection(
                  titleAr: tAr.isNotEmpty ? tAr : tEn,
                  titleEn: tEn.isNotEmpty ? tEn : tAr,
                  contentAr: finalItemsAr.join('\n'),
                  contentEn: finalItemsEn.join('\n'),
                  itemsAr: finalItemsAr,
                  itemsEn: finalItemsEn,
                );

                setState(() {
                  if (isEdit && indexToEdit != null) {
                    _sections[indexToEdit] = newSection;
                  } else {
                    _sections.add(newSection);
                  }
                });
                titleTranslate.dispose();
                for (var p in pointItems) {
                  p.dispose();
                }
                Navigator.pop(ctx);
              },
              child: Text(isAr ? (isEdit ? 'حفظ' : 'إضافة') : (isEdit ? 'Save' : 'Add')),
            ),
          ],
        );
      },
    ),
  );
}

  void _showAddFeatureDialog() {
    final nameArCtrl = TextEditingController();
    final nameEnCtrl = TextEditingController();
    showDialog(
      context: context,
      builder: (ctx) => StatefulBuilder(
        builder: (ctx, setDialogState) {
          final featureTranslate = AutoTranslateController(
            arCtrl: nameArCtrl,
            enCtrl: nameEnCtrl,
            notifyState: (fn) => setDialogState(fn),
          );

          return AlertDialog(
            title: Text(context.isArabic ? 'إضافة ميزة' : 'Add Feature'),
            content: ConstrainedBox(
              constraints: const BoxConstraints(maxWidth: 400),
              child: Column(
                mainAxisSize: MainAxisSize.min,
                children: [
                  TextField(
                    controller: nameArCtrl,
                    decoration: InputDecoration(labelText: context.isArabic ? 'الميزة (عربي)' : 'Feature (Ar)'),
                  ),
                  SizedBox(height: AppDimens.s2),
                  TextField(
                    controller: nameEnCtrl,
                    decoration: InputDecoration(
                      labelText: context.isArabic ? 'الميزة (إنجليزي)' : 'Feature (En)',
                      suffixIcon: featureTranslate.buildSuffixIcon(),
                    ),
                  ),
                ],
              ),
            ),
            actions: [
              TextButton(
                onPressed: () {
                  featureTranslate.dispose();
                  Navigator.pop(ctx);
                },
                child: Text(context.isArabic ? 'إلغاء' : 'Cancel'),
              ),
              ElevatedButton(
                style: ElevatedButton.styleFrom(minimumSize: Size(80.w, AppDimens.btnHeightSm), padding: EdgeInsets.symmetric(horizontal: AppDimens.p4)),
                onPressed: () {
                  if (nameArCtrl.text.trim().isNotEmpty || nameEnCtrl.text.trim().isNotEmpty) {
                    setState(() {
                      _features.add(CourseFeature(
                        id: DateTime.now().millisecondsSinceEpoch.toString(),
                        nameAr: nameArCtrl.text.trim().isNotEmpty ? nameArCtrl.text.trim() : nameEnCtrl.text.trim(),
                        nameEn: nameEnCtrl.text.trim().isNotEmpty ? nameEnCtrl.text.trim() : nameArCtrl.text.trim(),
                      ));
                    });
                    featureTranslate.dispose();
                    Navigator.pop(ctx);
                  }
                },
                child: Text(context.isArabic ? 'إضافة' : 'Add'),
              )
            ],
          );
        },
      ),
    );
  }

  void _showAddCostItemNameDialog(BuildContext context, Function(String nameAr, String nameEn) onAdd) {
    final nameArCtrl = TextEditingController();
    final nameEnCtrl = TextEditingController();
    showDialog(
      context: context,
      builder: (ctx) => StatefulBuilder(
        builder: (ctx, setDialogState) {
          final costItemTranslate = AutoTranslateController(
            arCtrl: nameArCtrl,
            enCtrl: nameEnCtrl,
            notifyState: (fn) => setDialogState(fn),
          );

          return AlertDialog(
            title: Text(context.isArabic ? 'إضافة بند تكلفة' : 'Add Cost Item'),
            content: ConstrainedBox(
              constraints: const BoxConstraints(maxWidth: 400),
              child: Column(
                mainAxisSize: MainAxisSize.min,
                children: [
                  TextField(
                    controller: nameArCtrl,
                    decoration: InputDecoration(labelText: context.isArabic ? 'اسم البند (عربي)' : 'Item Name (Ar)'),
                  ),
                  SizedBox(height: AppDimens.s3),
                  TextField(
                    controller: nameEnCtrl,
                    decoration: InputDecoration(
                      labelText: context.isArabic ? 'اسم البند (إنجليزي)' : 'Item Name (En)',
                      suffixIcon: costItemTranslate.buildSuffixIcon(),
                    ),
                  ),
                ],
              ),
            ),
            actions: [
              TextButton(
                onPressed: () {
                  costItemTranslate.dispose();
                  Navigator.pop(ctx);
                },
                child: Text(context.isArabic ? 'إلغاء' : 'Cancel'),
              ),
              ElevatedButton(
                onPressed: () {
                  final ar = nameArCtrl.text.trim();
                  final en = nameEnCtrl.text.trim();
                  if (ar.isNotEmpty || en.isNotEmpty) {
                    onAdd(ar.isNotEmpty ? ar : en, en.isNotEmpty ? en : ar);
                    costItemTranslate.dispose();
                    Navigator.pop(ctx);
                  }
                },
                child: Text(context.isArabic ? 'إضافة' : 'Add'),
              ),
            ],
          );
        },
      ),
    );
  }

  void _showAddDurationOptionDialog() {
    String selectedUnit = 'months';
    final Set<int> selectedDurations = {1};
    final customDurationCtrl = TextEditingController();
    final List<CostItem> templateCostItems = [
      const CostItem(id: 'tuition', nameAr: 'رسوم الدراسة', nameEn: 'Tuition Fee'),
      const CostItem(id: 'registration', nameAr: 'رسوم التسجيل', nameEn: 'Registration Fee'),
      const CostItem(id: 'visa', nameAr: 'رسوم التأشيرة', nameEn: 'Visa Fee'),
    ];
    final List<LocalCostItem> templateLocalCostItems = [];

    showDialog(
      context: context,
      builder: (ctx) => StatefulBuilder(
        builder: (ctx, setDialogState) {
          final isAr = context.isArabic;
          return AlertDialog(
            shape: RoundedRectangleBorder(borderRadius: AppDimens.bRadiusXl),
            title: Text(isAr ? 'إضافة خيارات المدة والتكاليف' : 'Add Duration Options & Costs', style: TextStyle(fontWeight: FontWeight.bold)),
            content: ConstrainedBox(
              constraints: BoxConstraints(
                maxWidth: context.responsiveDialogWidth(maxWidth: 600),
                maxHeight: MediaQuery.of(context).size.height * 0.75,
              ),
              child: SingleChildScrollView(
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    // Unit selector
                    Text(isAr ? 'نوع المدة:' : 'Duration Unit:', style: TextStyle(fontWeight: FontWeight.bold)),
                    SizedBox(height: AppDimens.s2),
                    Row(
                      children: [
                        ChoiceChip(
                          label: Text(isAr ? 'شهور' : 'Months'),
                          selected: selectedUnit == 'months',
                          onSelected: (val) {
                            if (val) setDialogState(() => selectedUnit = 'months');
                          },
                        ),
                        SizedBox(width: AppDimens.s3),
                        ChoiceChip(
                          label: Text(isAr ? 'أسابيع' : 'Weeks'),
                          selected: selectedUnit == 'weeks',
                          onSelected: (val) {
                            if (val) setDialogState(() => selectedUnit = 'weeks');
                          },
                        ),
                      ],
                    ),
                    SizedBox(height: AppDimens.s4),

                    // Multi Duration Selector
                    Text(isAr ? 'حدد المدد المطلوبة (يمكنك اختيار أكثر من مدة معاً):' : 'Select Durations (Bulk Selection):', style: TextStyle(fontWeight: FontWeight.bold)),
                    SizedBox(height: AppDimens.s2),
                    Wrap(
                      spacing: 8,
                      runSpacing: 8,
                      children: [1, 2, 3, 4, 5, 6, 7, 8, 9, 10, 11, 12, 16, 24, 36, 48].map((d) {
                        final isSelected = selectedDurations.contains(d);
                        final label = '$d ${isAr ? (selectedUnit == 'weeks' ? 'أسابيع' : 'شهور') : (selectedUnit == 'weeks' ? 'Weeks' : 'Months')}';
                        return FilterChip(
                          label: Text(label),
                          selected: isSelected,
                          selectedColor: AppColors.coral.withAlpha(40),
                          checkmarkColor: AppColors.coral,
                          onSelected: (val) {
                            setDialogState(() {
                              if (val) {
                                selectedDurations.add(d);
                              } else {
                                selectedDurations.remove(d);
                              }
                            });
                          },
                        );
                      }).toList(),
                    ),
                    SizedBox(height: AppDimens.s3),
                    Row(
                      children: [
                        Expanded(
                          child: TextField(
                            controller: customDurationCtrl,
                            keyboardType: TextInputType.number,
                            decoration: InputDecoration(
                              labelText: isAr ? 'مدة مخصصة' : 'Custom Duration',
                              hintText: 'مثلاً: 14',
                              isDense: true,
                            ),
                          ),
                        ),
                        SizedBox(width: AppDimens.s2),
                        ElevatedButton(
                          style: ElevatedButton.styleFrom(
                            minimumSize: Size(60, 44),
                            padding: EdgeInsets.symmetric(horizontal: AppDimens.s3_5),
                          ),
                          onPressed: () {
                            final d = int.tryParse(customDurationCtrl.text.trim());
                            if (d != null && d > 0) {
                              setDialogState(() {
                                selectedDurations.add(d);
                                customDurationCtrl.clear();
                              });
                            }
                          },
                          child: Text(isAr ? 'إضافة' : 'Add'),
                        ),
                      ],
                    ),
                    Divider(height: 28.h),

                    // Cost Items Breakdown Template
                    Wrap(
                      alignment: WrapAlignment.spaceBetween,
                      crossAxisAlignment: WrapCrossAlignment.center,
                      spacing: 8,
                      runSpacing: 4,
                      children: [
                        Text(isAr ? 'تقسيمة التكاليف (قالب البنود):' : 'Cost Breakdown (Item Template):', style: TextStyle(fontWeight: FontWeight.bold, fontSize: 14.sp)),
                        TextButton.icon(
                          icon: Icon(Icons.add, size: AppDimens.iconXs),
                          label: Text(isAr ? 'إضافة بند' : 'Add Item'),
                          onPressed: () {
                            _showAddCostItemNameDialog(context, (nameAr, nameEn) {
                              setDialogState(() {
                                templateCostItems.add(CostItem(
                                  id: DateTime.now().millisecondsSinceEpoch.toString(),
                                  nameAr: nameAr,
                                  nameEn: nameEn,
                                ));
                              });
                            });
                          },
                        ),
                      ],
                    ),
                    SizedBox(height: AppDimens.s1_5),
                    if (templateCostItems.isEmpty)
                      Text(isAr ? 'لا توجد بنود تكلفة محددة.' : 'No cost items added.', style: TextStyle(color: Colors.grey, fontSize: 13.sp)),
                    Wrap(
                      spacing: 8,
                      runSpacing: 8,
                      children: templateCostItems.map((item) {
                        return Chip(
                          backgroundColor: AppColors.offWhite,
                          label: Text(isAr ? item.nameAr : item.nameEn),
                          deleteIcon: Icon(Icons.close, size: AppDimens.iconXs),
                          onDeleted: () {
                            setDialogState(() {
                              templateCostItems.remove(item);
                            });
                          },
                        );
                      }).toList(),
                    ),
                    Divider(height: 28.h),

                    // Local Costs Template
                    Wrap(
                      alignment: WrapAlignment.spaceBetween,
                      crossAxisAlignment: WrapCrossAlignment.center,
                      spacing: 8,
                      runSpacing: 4,
                      children: [
                        Text(isAr ? 'تكاليف محلية (تدفع في بلد الدراسة):' : 'Local Costs (Paid on Arrival):', style: TextStyle(fontWeight: FontWeight.bold, fontSize: 14.sp)),
                        TextButton.icon(
                          icon: Icon(Icons.add, size: AppDimens.iconXs),
                          label: Text(isAr ? 'إضافة بند محلي' : 'Add Local Item'),
                          onPressed: () {
                            _showAddCostItemNameDialog(context, (nameAr, nameEn) {
                              setDialogState(() {
                                templateLocalCostItems.add(LocalCostItem(
                                  id: DateTime.now().millisecondsSinceEpoch.toString(),
                                  nameAr: nameAr,
                                  nameEn: nameEn,
                                ));
                              });
                            });
                          },
                        ),
                      ],
                    ),
                    SizedBox(height: AppDimens.s1_5),
                    if (templateLocalCostItems.isEmpty)
                      Text(isAr ? 'لا توجد تكاليف محلية محددة.' : 'No local costs added.', style: TextStyle(color: Colors.grey, fontSize: 13.sp)),
                    Wrap(
                      spacing: 8,
                      runSpacing: 8,
                      children: templateLocalCostItems.map((item) {
                        return Chip(
                          backgroundColor: Colors.orange.shade50,
                          label: Text(isAr ? item.nameAr : item.nameEn),
                          deleteIcon: Icon(Icons.close, size: AppDimens.iconXs),
                          onDeleted: () {
                            setDialogState(() {
                              templateLocalCostItems.remove(item);
                            });
                          },
                        );
                      }).toList(),
                    ),
                  ],
                ),
              ),
            ),
            actions: [
              TextButton(
                onPressed: () {
                  Navigator.pop(ctx);
                },
                child: Text(isAr ? 'إلغاء' : 'Cancel'),
              ),
              ElevatedButton(
                style: ElevatedButton.styleFrom(minimumSize: Size(120.w, AppDimens.btnHeightMd), padding: EdgeInsets.symmetric(horizontal: AppDimens.p4)),
                onPressed: () {
                  if (selectedDurations.isEmpty) {
                    ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text(isAr ? 'يرجى اختيار مدة واحدة على الأقل.' : 'Please select at least one duration.')));
                    return;
                  }
                  setState(() {
                    final sortedDurations = selectedDurations.toList()..sort();
                    for (var d in sortedDurations) {
                      final existsIndex = _durationOptions.indexWhere((o) => o.duration == d && o.unit == selectedUnit);
                      if (existsIndex >= 0) {
                        final existing = _durationOptions[existsIndex];
                        _durationOptions[existsIndex] = DurationPricingOption(
                          id: existing.id,
                          duration: existing.duration,
                          unit: existing.unit,
                          rules: existing.rules,
                          defaultCostItems: List.from(templateCostItems),
                          defaultLocalCostItems: List.from(templateLocalCostItems),
                        );
                      } else {
                        _durationOptions.add(DurationPricingOption(
                          id: '${DateTime.now().millisecondsSinceEpoch}_$d',
                          duration: d,
                          unit: selectedUnit,
                          rules: [],
                          defaultCostItems: List.from(templateCostItems),
                          defaultLocalCostItems: List.from(templateLocalCostItems),
                        ));
                      }
                    }
                  });
                  Navigator.pop(ctx);
                },
                child: Text(isAr ? 'إضافة الخيارات' : 'Add Options'),
              ),
            ],
          );
        },
      ),
    );
  }

  void _showAddPriceRuleDialog(int optionIndex, {CountryPriceRule? ruleToEdit}) {
    final option = _durationOptions[optionIndex];
    final isAr = context.isArabic;
    List<Country> selectedCountries = [];
    
    if (ruleToEdit != null) {
      for (var code in ruleToEdit.countryIds) {
        selectedCountries.add(Country(
          phoneCode: '',
          countryCode: code,
          e164Sc: 0,
          geographic: true,
          level: 1,
          name: code,
          example: '',
          displayName: code,
          displayNameNoCountryCode: code,
          e164Key: '',
        ));
      }
    }

    List<CostItem> ruleCostItems = [];
    if (ruleToEdit != null && ruleToEdit.costItems.isNotEmpty) {
      ruleCostItems = ruleToEdit.costItems.map((e) => e.copyWith()).toList();
    } else if (option.defaultCostItems.isNotEmpty) {
      ruleCostItems = option.defaultCostItems.map((e) => e.copyWith()).toList();
    } else {
      ruleCostItems = [
        const CostItem(id: 'tuition', nameAr: 'رسوم الدراسة', nameEn: 'Tuition Fee'),
        const CostItem(id: 'registration', nameAr: 'رسوم التسجيل', nameEn: 'Registration Fee'),
        const CostItem(id: 'visa', nameAr: 'رسوم التأشيرة', nameEn: 'Visa Fee'),
      ];
    }

    List<LocalCostItem> ruleLocalCostItems = [];
    if (ruleToEdit != null && ruleToEdit.localCostItems.isNotEmpty) {
      ruleLocalCostItems = ruleToEdit.localCostItems.map((e) => e.copyWith()).toList();
    } else if (option.defaultLocalCostItems.isNotEmpty) {
      ruleLocalCostItems = option.defaultLocalCostItems.map((e) => e.copyWith()).toList();
    }

    final Map<String, TextEditingController> costItemCtrls = {};
    for (var item in ruleCostItems) {
      costItemCtrls[item.id] = TextEditingController(text: item.amount > 0 ? item.amount.toStringAsFixed(0) : '');
    }

    final Map<String, TextEditingController> localCostItemCtrls = {};
    for (var item in ruleLocalCostItems) {
      localCostItemCtrls[item.id] = TextEditingController(text: item.amount > 0 ? item.amount.toStringAsFixed(0) : '');
    }

    final priceNoteArCtrl = TextEditingController(text: ruleToEdit?.priceNoteAr ?? '');
    final priceNoteEnCtrl = TextEditingController(text: ruleToEdit?.priceNoteEn ?? '');
    final seasonNameArCtrl = TextEditingController(text: ruleToEdit?.seasonNameAr ?? '');
    final seasonNameEnCtrl = TextEditingController(text: ruleToEdit?.seasonNameEn ?? '');
    List<int> selectedMonths = ruleToEdit != null ? List<int>.from(ruleToEdit.applicableMonths) : [];
    bool isAllYearSelected = ruleToEdit == null || ruleToEdit.isAllYear;

    final availableCurrencies = ['USD', 'RM', 'SAR', 'JPY', 'EUR', 'GBP', 'PHP', 'ZAR', 'AED', 'TRY', 'AUD', 'CAD', 'QAR', 'KWD', 'BHD', 'OMR'];
    String ruleCurrency = ruleToEdit?.prices.keys.firstOrNull ?? (widget.instituteCurrency.isNotEmpty ? widget.instituteCurrency : 'USD');
    if (!availableCurrencies.contains(ruleCurrency)) {
      availableCurrencies.add(ruleCurrency);
    }
    String localCurrency = ruleToEdit?.localCostItems.firstOrNull?.currency ?? (ruleCurrency == 'USD' && widget.instituteCurrency != 'USD' ? widget.instituteCurrency : (ruleCurrency == 'PHP' || widget.instituteCurrency == 'PHP' ? 'PHP' : ruleCurrency));
    if (!availableCurrencies.contains(localCurrency)) {
      availableCurrencies.add(localCurrency);
    }

    showDialog(
      context: context,
      builder: (ctx) => StatefulBuilder(
        builder: (ctx, setDialogState) {
          final seasonTranslate = AutoTranslateController(
            arCtrl: seasonNameArCtrl,
            enCtrl: seasonNameEnCtrl,
            notifyState: (fn) => setDialogState(fn),
          );
          final priceNoteTranslate = AutoTranslateController(
            arCtrl: priceNoteArCtrl,
            enCtrl: priceNoteEnCtrl,
            notifyState: (fn) => setDialogState(fn),
          );

          double liveTotal = 0.0;
          for (var item in ruleCostItems) {
            final ctrl = costItemCtrls[item.id];
            if (ctrl != null) {
              liveTotal += (double.tryParse(ctrl.text.trim()) ?? 0.0);
            }
          }

          double liveLocalTotal = 0.0;
          for (var item in ruleLocalCostItems) {
            final ctrl = localCostItemCtrls[item.id];
            if (ctrl != null) {
              liveLocalTotal += (double.tryParse(ctrl.text.trim()) ?? 0.0);
            }
          }

          return AlertDialog(
            shape: RoundedRectangleBorder(borderRadius: AppDimens.bRadiusXl),
            title: Text(
              ruleToEdit == null 
                  ? (isAr ? 'إضافة تسعير / موسم (${option.duration} ${option.unit == 'weeks' ? 'أسابيع' : 'شهور'})' : 'Add Price / Season (${option.duration} ${option.unit})')
                  : (isAr ? 'تعديل تسعير القاعدة / الموسم' : 'Edit Price Rule / Season'),
              style: TextStyle(fontWeight: FontWeight.bold, fontSize: 17.sp),
            ),
            content: ConstrainedBox(
              constraints: BoxConstraints(
                maxWidth: context.responsiveDialogWidth(maxWidth: 600),
                maxHeight: MediaQuery.of(context).size.height * 0.75,
              ),
              child: SingleChildScrollView(
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Container(
                      margin: EdgeInsets.only(bottom: AppDimens.s3),
                      padding: EdgeInsets.symmetric(horizontal: 10.w, vertical: 8.h),
                      decoration: BoxDecoration(
                        color: AppColors.navy.withValues(alpha: 0.05),
                        borderRadius: BorderRadius.circular(8.r),
                        border: Border.all(color: AppColors.navy.withValues(alpha: 0.15)),
                      ),
                      child: Row(
                        children: [
                          Icon(Icons.info_outline_rounded, size: 16.r, color: AppColors.navy),
                          SizedBox(width: 8.w),
                          Expanded(
                            child: Text(
                              isAr
                                  ? 'تلميح: كل قاعدة تسعير تمثل إما موسماً مخصصاً بشهوره وأسعاره، أو سعراً افتراضياً لطوال العام. يمكنك إضافة أكثر من موسم لنفس المدة بحفظ هذه القاعدة ثم الضغط على "+ إضافة تسعير / موسم" لنفس المدة مجدداً.'
                                  : 'Tip: Each rule represents a specific season or year-round default. You can add multiple seasons for the same duration by saving this rule and clicking "+ Add Price / Season".',
                              style: TextStyle(fontSize: 11.sp, color: AppColors.navy, height: 1.35),
                            ),
                          ),
                        ],
                      ),
                    ),
                    // Currency Selection Card
                    Container(
                      margin: EdgeInsets.only(bottom: AppDimens.s3),
                      padding: EdgeInsets.all(AppDimens.s2_5),
                      decoration: BoxDecoration(
                        color: AppColors.coral.withValues(alpha: 0.06),
                        borderRadius: AppDimens.bRadiusMd,
                        border: Border.all(color: AppColors.coral.withValues(alpha: 0.25)),
                      ),
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Row(
                            children: [
                              Icon(Icons.payments_outlined, color: AppColors.coral, size: 18.r),
                              SizedBox(width: 6.w),
                              Text(
                                isAr ? 'عملات التسعير لهذه القاعدة:' : 'Rule Pricing Currencies:',
                                style: TextStyle(fontWeight: FontWeight.bold, fontSize: 13.sp, color: AppColors.navy),
                              ),
                            ],
                          ),
                          SizedBox(height: AppDimens.s2),
                          Row(
                            children: [
                              Expanded(
                                child: DropdownButtonFormField<String>(
                                  value: ruleCurrency,
                                  isExpanded: true,
                                  decoration: InputDecoration(
                                    labelText: isAr ? 'عملة رسوم الدورة' : 'Course Fee Currency',
                                    isDense: true,
                                    border: OutlineInputBorder(borderRadius: AppDimens.bRadiusMd),
                                    contentPadding: EdgeInsets.symmetric(horizontal: 10.w, vertical: 10.h),
                                  ),
                                  items: availableCurrencies.map((c) => DropdownMenuItem(value: c, child: Text(c, style: TextStyle(fontSize: 12.5.sp)))).toList(),
                                  onChanged: (v) {
                                    if (v != null) {
                                      setDialogState(() {
                                        ruleCurrency = v;
                                      });
                                    }
                                  },
                                ),
                              ),
                              SizedBox(width: 10.w),
                              Expanded(
                                child: DropdownButtonFormField<String>(
                                  value: localCurrency,
                                  isExpanded: true,
                                  decoration: InputDecoration(
                                    labelText: isAr ? 'عملة التكاليف المحلية' : 'Local Costs Currency',
                                    isDense: true,
                                    border: OutlineInputBorder(borderRadius: AppDimens.bRadiusMd),
                                    contentPadding: EdgeInsets.symmetric(horizontal: 10.w, vertical: 10.h),
                                  ),
                                  items: availableCurrencies.map((c) => DropdownMenuItem(value: c, child: Text(c, style: TextStyle(fontSize: 12.5.sp)))).toList(),
                                  onChanged: (v) {
                                    if (v != null) {
                                      setDialogState(() {
                                        localCurrency = v;
                                      });
                                    }
                                  },
                                ),
                              ),
                            ],
                          ),
                        ],
                      ),
                    ),
                    // Target Countries
                    Text(isAr ? 'الدول المستهدفة (اتركه فارغاً لجميع الدول كافتراضي):' : 'Target Countries (Leave empty for Default/All):', style: TextStyle(fontWeight: FontWeight.bold)),
                    SizedBox(height: AppDimens.s2),
                    Wrap(
                      spacing: 8,
                      runSpacing: 8,
                      children: selectedCountries.map((c) {
                        return Chip(
                          label: Text(c.name),
                          deleteIcon: Icon(Icons.close, size: AppDimens.iconXs),
                          onDeleted: () {
                            setDialogState(() {
                              selectedCountries.remove(c);
                            });
                          },
                        );
                      }).toList(),
                    ),
                    SizedBox(height: AppDimens.s2),
                    ElevatedButton.icon(
                      style: ElevatedButton.styleFrom(
                        minimumSize: Size(100, 40),
                        padding: EdgeInsets.symmetric(horizontal: AppDimens.s3_5),
                      ),
                      onPressed: () {
                        showCountryPicker(
                          context: context,
                          showPhoneCode: false,
                          onSelect: (Country country) {
                            if (!selectedCountries.any((c) => c.countryCode == country.countryCode)) {
                              setDialogState(() {
                                selectedCountries.add(country);
                              });
                            }
                          },
                        );
                      },
                      icon: Icon(Icons.add, size: 18.r),
                      label: Text(isAr ? 'إضافة دولة' : 'Add Country'),
                    ),
                    Divider(height: 28.h),

                    // ─── Seasonal Months Section ─────────────────────────────
                    Text(
                      isAr ? 'الموسم والأشهر المستهدفة بالتسعير:' : 'Target Season & Applicable Months:',
                      style: TextStyle(fontWeight: FontWeight.bold, fontSize: 14.sp),
                    ),
                    SizedBox(height: AppDimens.s2),
                    Wrap(
                      spacing: 8,
                      children: [
                        ChoiceChip(
                          label: Text(isAr ? '📅 طوال العام (افتراضي لكافة الشهور)' : '📅 All Year (Default)'),
                          selected: isAllYearSelected,
                          selectedColor: AppColors.navy.withAlpha(25),
                          onSelected: (val) {
                            if (val) {
                              setDialogState(() {
                                isAllYearSelected = true;
                                selectedMonths.clear();
                              });
                            }
                          },
                        ),
                        ChoiceChip(
                          label: Text(isAr ? '☀️ موسم مخصص / أشهر محددة' : '☀️ Custom Season / Specific Months'),
                          selected: !isAllYearSelected,
                          selectedColor: AppColors.coral.withAlpha(35),
                          checkmarkColor: AppColors.coral,
                          onSelected: (val) {
                            if (val) {
                              setDialogState(() {
                                isAllYearSelected = false;
                                if (selectedMonths.isEmpty) {
                                  selectedMonths.addAll([6, 7, 8]);
                                }
                              });
                            }
                          },
                        ),
                      ],
                    ),
                    if (!isAllYearSelected) ...[
                      SizedBox(height: AppDimens.s3),
                      Row(
                        children: [
                          Expanded(
                            child: TextField(
                              controller: seasonNameArCtrl,
                              decoration: InputDecoration(
                                labelText: isAr ? 'اسم الموسم (عربي) - اختياري' : 'Season Name (Ar) - Optional',
                                hintText: isAr ? 'مثال: موسم الصيف المرتفع' : 'e.g. Summer Peak Season',
                                isDense: true,
                                border: OutlineInputBorder(borderRadius: AppDimens.bRadiusMd),
                              ),
                            ),
                          ),
                          SizedBox(width: AppDimens.s2),
                          Expanded(
                            child: TextField(
                              controller: seasonNameEnCtrl,
                              decoration: InputDecoration(
                                labelText: isAr ? 'اسم الموسم (إنجليزي) - اختياري' : 'Season Name (En) - Optional',
                                hintText: 'e.g. Summer Peak Season',
                                isDense: true,
                                border: OutlineInputBorder(borderRadius: AppDimens.bRadiusMd),
                                suffixIcon: seasonTranslate.buildSuffixIcon(),
                              ),
                            ),
                          ),
                        ],
                      ),
                      SizedBox(height: AppDimens.s2_5),
                      Text(
                        isAr ? 'تحديد سريع للمواسم الشائعة:' : 'Quick Season Presets:',
                        style: TextStyle(fontWeight: FontWeight.w600, fontSize: 12.sp, color: AppColors.grey700),
                      ),
                      SizedBox(height: AppDimens.s1_5),
                      Wrap(
                        spacing: 6,
                        runSpacing: 6,
                        children: [
                          ActionChip(
                            label: Text(isAr ? '☀️ الصيف (يونيو - أغسطس)' : '☀️ Summer (Jun-Aug)'),
                            onPressed: () => setDialogState(() {
                              selectedMonths = [6, 7, 8];
                            }),
                          ),
                          ActionChip(
                            label: Text(isAr ? '❄️ الشتاء (ديسمبر - فبراير)' : '❄️ Winter (Dec-Feb)'),
                            onPressed: () => setDialogState(() {
                              selectedMonths = [12, 1, 2];
                            }),
                          ),
                          ActionChip(
                            label: Text(isAr ? '🌸 الربيع (مارس - مايو)' : '🌸 Spring (Mar-May)'),
                            onPressed: () => setDialogState(() {
                              selectedMonths = [3, 4, 5];
                            }),
                          ),
                          ActionChip(
                            label: Text(isAr ? '🍂 الخريف (سبتمبر - نوفمبر)' : '🍂 Autumn (Sep-Nov)'),
                            onPressed: () => setDialogState(() {
                              selectedMonths = [9, 10, 11];
                            }),
                          ),
                          ActionChip(
                            label: Text(isAr ? 'تحديد الكل' : 'Select All'),
                            onPressed: () => setDialogState(() {
                              selectedMonths = List.generate(12, (i) => i + 1);
                            }),
                          ),
                          ActionChip(
                            label: Text(isAr ? 'مسح التحديد' : 'Clear'),
                            onPressed: () => setDialogState(() {
                              selectedMonths.clear();
                            }),
                          ),
                        ],
                      ),
                      SizedBox(height: AppDimens.s2_5),
                      Text(
                        isAr ? 'الشهور المشمولة في هذا السعر:' : 'Months covered by this price:',
                        style: TextStyle(fontWeight: FontWeight.w600, fontSize: 12.5.sp, color: AppColors.navy),
                      ),
                      SizedBox(height: AppDimens.s1_5),
                      Wrap(
                        spacing: 6,
                        runSpacing: 6,
                        children: List.generate(12, (index) {
                          final m = index + 1;
                          final isSel = selectedMonths.contains(m);
                          final mAr = MonthHelper.getMonthName(m, isAr: true);
                          final mEn = MonthHelper.getMonthName(m, isAr: false);
                          return FilterChip(
                            selected: isSel,
                            selectedColor: AppColors.coral.withAlpha(45),
                            checkmarkColor: AppColors.coral,
                            label: Text(
                              '$m. ${isAr ? mAr : mEn}',
                              style: TextStyle(
                                fontSize: 12.sp,
                                fontWeight: isSel ? FontWeight.bold : FontWeight.normal,
                                color: isSel ? AppColors.coral : AppColors.grey800,
                              ),
                            ),
                            onSelected: (selected) {
                              setDialogState(() {
                                if (selected) {
                                  if (!selectedMonths.contains(m)) selectedMonths.add(m);
                                } else {
                                  selectedMonths.remove(m);
                                }
                                selectedMonths.sort();
                              });
                            },
                          );
                        }),
                      ),
                      if (selectedMonths.isEmpty) ...[
                        SizedBox(height: AppDimens.s1),
                        Text(
                          isAr ? '⚠️ يرجى تحديد شهر واحد على الأقل، أو اختر "طوال العام".' : '⚠️ Please select at least one month or choose "All Year".',
                          style: TextStyle(color: Colors.red, fontSize: 11.5.sp),
                        ),
                      ],
                    ],
                    Divider(height: 28.h),

                    // Cost Items Breakdown Inputs
                    Wrap(
                      alignment: WrapAlignment.spaceBetween,
                      crossAxisAlignment: WrapCrossAlignment.center,
                      spacing: 8,
                      runSpacing: 4,
                      children: [
                        Text(isAr ? 'تقسيمة التكاليف (المبلغ بالـ $ruleCurrency):' : 'Cost Breakdown (Amount in $ruleCurrency):', style: TextStyle(fontWeight: FontWeight.bold, fontSize: 14.sp)),
                        TextButton.icon(
                          icon: Icon(Icons.add, size: AppDimens.iconXs),
                          label: Text(isAr ? 'إضافة بند تكلفة' : 'Add Cost Item'),
                          onPressed: () {
                            _showAddCostItemNameDialog(context, (nameAr, nameEn) {
                              setDialogState(() {
                                final newId = DateTime.now().millisecondsSinceEpoch.toString();
                                ruleCostItems.add(CostItem(id: newId, nameAr: nameAr, nameEn: nameEn));
                                costItemCtrls[newId] = TextEditingController();
                              });
                            });
                          },
                        ),
                      ],
                    ),
                    SizedBox(height: AppDimens.s2),
                    if (ruleCostItems.isEmpty)
                      Text(isAr ? 'لا توجد بنود تكلفة.' : 'No cost items.', style: TextStyle(color: Colors.grey)),
                    ...ruleCostItems.map((item) {
                      final ctrl = costItemCtrls.putIfAbsent(item.id, () => TextEditingController());
                      return Padding(
                        padding: EdgeInsets.only(bottom: AppDimens.s2),
                        child: Row(
                          children: [
                            Expanded(
                              flex: 2,
                              child: Text(
                                isAr ? item.nameAr : item.nameEn,
                                style: TextStyle(fontWeight: FontWeight.w600, fontSize: 13.sp),
                              ),
                            ),
                            SizedBox(width: AppDimens.s2),
                            Expanded(
                              flex: 2,
                              child: TextField(
                                controller: ctrl,
                                keyboardType: TextInputType.number,
                                onChanged: (_) => setDialogState(() {}),
                                decoration: InputDecoration(
                                  labelText: isAr ? 'القيمة ($ruleCurrency)' : 'Amount ($ruleCurrency)',
                                  isDense: true,
                                  border: OutlineInputBorder(borderRadius: AppDimens.bRadiusMd),
                                ),
                              ),
                            ),
                            IconButton(
                              icon: Icon(Icons.delete_outline, color: AppColors.coral, size: AppDimens.iconSm),
                              onPressed: () {
                                setDialogState(() {
                                  ruleCostItems.remove(item);
                                  costItemCtrls.remove(item.id);
                                });
                              },
                            ),
                          ],
                        ),
                      );
                    }),
                    Divider(height: AppDimens.s7),

                    // Local Costs Inputs
                    Wrap(
                      alignment: WrapAlignment.spaceBetween,
                      crossAxisAlignment: WrapCrossAlignment.center,
                      spacing: AppDimens.s2,
                      runSpacing: AppDimens.s1,
                      children: [
                        Text(isAr ? 'تكاليف محلية تدفع في بلد الدراسة (بالـ $localCurrency):' : 'Local Costs Paid in Destination (in $localCurrency):', style: TextStyle(fontWeight: FontWeight.bold, fontSize: 14.sp)),
                        TextButton.icon(
                          icon: Icon(Icons.add, size: AppDimens.iconXs),
                          label: Text(isAr ? 'إضافة بند محلي' : 'Add Local Item'),
                          onPressed: () {
                            _showAddCostItemNameDialog(context, (nameAr, nameEn) {
                              setDialogState(() {
                                final newId = DateTime.now().millisecondsSinceEpoch.toString();
                                ruleLocalCostItems.add(LocalCostItem(id: newId, nameAr: nameAr, nameEn: nameEn, currency: localCurrency));
                                localCostItemCtrls[newId] = TextEditingController();
                              });
                            });
                          },
                        ),
                      ],
                    ),
                    SizedBox(height: AppDimens.s2),
                    if (ruleLocalCostItems.isEmpty)
                      Text(isAr ? 'لا توجد تكاليف محلية لهذه القاعدة.' : 'No local costs for this rule.', style: TextStyle(color: Colors.grey, fontSize: 13.sp)),
                    ...ruleLocalCostItems.map((item) {
                      final ctrl = localCostItemCtrls.putIfAbsent(item.id, () => TextEditingController());
                      return Padding(
                        padding: EdgeInsets.only(bottom: AppDimens.s2),
                        child: Row(
                          children: [
                            Expanded(
                              flex: 2,
                              child: Text(
                                isAr ? item.nameAr : item.nameEn,
                                style: TextStyle(fontWeight: FontWeight.w600, fontSize: 13.sp),
                              ),
                            ),
                            SizedBox(width: AppDimens.s2),
                            Expanded(
                              flex: 2,
                              child: TextField(
                                controller: ctrl,
                                keyboardType: TextInputType.number,
                                onChanged: (_) => setDialogState(() {}),
                                decoration: InputDecoration(
                                  labelText: isAr ? 'القيمة ($localCurrency)' : 'Amount ($localCurrency)',
                                  isDense: true,
                                  border: OutlineInputBorder(borderRadius: AppDimens.bRadiusMd),
                                ),
                              ),
                            ),
                            IconButton(
                              icon: Icon(Icons.delete_outline, color: AppColors.coral, size: AppDimens.iconSm),
                              onPressed: () {
                                setDialogState(() {
                                  ruleLocalCostItems.remove(item);
                                  localCostItemCtrls.remove(item.id);
                                });
                              },
                            ),
                          ],
                        ),
                      );
                    }),
                    SizedBox(height: AppDimens.s4),

                    // Price Note Section
                    Divider(height: 24.h),
                    Text(isAr ? 'ملاحظة خاصة بالتسعير (تظهر للمستخدم تحت الإجمالي):' : 'Pricing Note (Shown to student under total):', style: TextStyle(fontWeight: FontWeight.bold, fontSize: 13.sp)),
                    SizedBox(height: AppDimens.s2),
                    TextField(
                      controller: priceNoteArCtrl,
                      decoration: InputDecoration(
                        labelText: isAr ? 'الملاحظة (عربي) - اختياري' : 'Pricing Note (Arabic) - Optional',
                        hintText: isAr ? 'مثال: الرسوم تشمل الكتب والفيزا واختبار تحديد المستوى' : 'e.g. Fees include books',
                        isDense: true,
                        border: OutlineInputBorder(borderRadius: AppDimens.bRadiusMd),
                      ),
                    ),
                    SizedBox(height: AppDimens.s2),
                    TextField(
                      controller: priceNoteEnCtrl,
                      decoration: InputDecoration(
                        labelText: isAr ? 'الملاحظة (إنجليزي) - اختياري' : 'Pricing Note (English) - Optional',
                        hintText: 'e.g. Fees include books, visa & placement test',
                        isDense: true,
                        border: OutlineInputBorder(borderRadius: AppDimens.bRadiusMd),
                        suffixIcon: priceNoteTranslate.buildSuffixIcon(),
                      ),
                    ),
                    SizedBox(height: AppDimens.s4),

                    // Live Auto-Sum Card
                    Container(
                      padding: EdgeInsets.all(AppDimens.s3),
                      decoration: BoxDecoration(
                        color: AppColors.offWhite,
                        borderRadius: AppDimens.bRadiusLg,
                        border: Border.all(color: AppColors.navy.withAlpha(30)),
                      ),
                      child: Column(
                        children: [
                          Row(
                            mainAxisAlignment: MainAxisAlignment.spaceBetween,
                            children: [
                              Text(isAr ? 'إجمالي رسوم الدورة:' : 'Total Course Price:', style: TextStyle(fontWeight: FontWeight.bold, fontSize: 15.sp)),
                              Text('${liveTotal.toStringAsFixed(0)} $ruleCurrency', style: TextStyle(fontWeight: FontWeight.bold, fontSize: 16.sp, color: AppColors.coral)),
                            ],
                          ),
                          if (liveLocalTotal > 0) ...[
                            SizedBox(height: AppDimens.s1_5),
                            Row(
                              mainAxisAlignment: MainAxisAlignment.spaceBetween,
                              children: [
                                Text(isAr ? 'إجمالي التكاليف المحلية:' : 'Total Local Costs:', style: TextStyle(fontSize: 13.sp, color: AppColors.grey600)),
                                Text('${liveLocalTotal.toStringAsFixed(0)} $localCurrency', style: TextStyle(fontWeight: FontWeight.bold, fontSize: 14.sp, color: Colors.orange)),
                              ],
                            ),
                          ],
                        ],
                      ),
                    ),
                  ],
                ),
              ),
            ),
            actions: [
              TextButton(
                onPressed: () {
                  seasonTranslate.dispose();
                  priceNoteTranslate.dispose();
                  Navigator.pop(ctx);
                },
                child: Text(isAr ? 'إلغاء' : 'Cancel'),
              ),
              ElevatedButton(
                style: ElevatedButton.styleFrom(minimumSize: Size(120.w, AppDimens.btnHeightMd), padding: EdgeInsets.symmetric(horizontal: AppDimens.p4)),
                onPressed: () {
                  final List<CostItem> finalCostItems = [];
                  for (var item in ruleCostItems) {
                    final amount = double.tryParse(costItemCtrls[item.id]?.text.trim() ?? '') ?? 0.0;
                    finalCostItems.add(item.copyWith(amount: amount));
                  }

                  final List<LocalCostItem> finalLocalCostItems = [];
                  for (var item in ruleLocalCostItems) {
                    final amount = double.tryParse(localCostItemCtrls[item.id]?.text.trim() ?? '') ?? 0.0;
                    finalLocalCostItems.add(item.copyWith(amount: amount, currency: localCurrency));
                  }

                  final total = finalCostItems.fold(0.0, (s, i) => s + i.amount);
                  if (total <= 0 && finalCostItems.isEmpty) {
                    ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text(isAr ? 'يرجى إدخال أسعار البنود.' : 'Please enter item prices.')));
                    return;
                  }

                  if (!isAllYearSelected && selectedMonths.isEmpty) {
                    ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text(isAr ? 'يرجى تحديد شهر واحد على الأقل للموسم، أو اختر طوال العام.' : 'Please select at least one month or choose All Year.')));
                    return;
                  }

                  final newRule = CountryPriceRule(
                    id: ruleToEdit?.id ?? DateTime.now().millisecondsSinceEpoch.toString(),
                    countryIds: selectedCountries.map((c) => c.countryCode).toList(),
                    applicableMonths: isAllYearSelected ? [] : selectedMonths,
                    seasonNameAr: seasonNameArCtrl.text.trim(),
                    seasonNameEn: seasonNameEnCtrl.text.trim(),
                    prices: {ruleCurrency: total},
                    costItems: finalCostItems,
                    localCostItems: finalLocalCostItems,
                    priceNoteAr: priceNoteArCtrl.text.trim(),
                    priceNoteEn: priceNoteEnCtrl.text.trim(),
                  );

                  setState(() {
                    final existingOption = _durationOptions[optionIndex];
                    final updatedRules = List<CountryPriceRule>.from(existingOption.rules);
                    if (ruleToEdit != null) {
                      final idx = updatedRules.indexWhere((r) => r.id == ruleToEdit.id);
                      if (idx >= 0) {
                        updatedRules[idx] = newRule;
                      } else {
                        updatedRules.add(newRule);
                      }
                    } else {
                      updatedRules.add(newRule);
                    }

                    _durationOptions[optionIndex] = DurationPricingOption(
                      id: existingOption.id,
                      duration: existingOption.duration,
                      unit: existingOption.unit,
                      rules: updatedRules,
                      defaultCostItems: existingOption.defaultCostItems,
                      defaultLocalCostItems: existingOption.defaultLocalCostItems,
                    );
                  });
                  seasonTranslate.dispose();
                  priceNoteTranslate.dispose();
                  Navigator.pop(ctx);
                },
                child: Text(ruleToEdit == null ? (isAr ? 'إضافة القاعدة' : 'Add Rule') : (isAr ? 'حفظ التعديل' : 'Save Changes')),
              ),
            ],
          );
        },
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final isAr = context.isArabic;
    return AlertDialog(
      backgroundColor: AppColors.white,
      shape: RoundedRectangleBorder(borderRadius: AppDimens.bRadius2xl),
      title: Text(isAr ? 'بناء الدورة' : 'Course Builder', style: AppTextStyles.h3.copyWith(color: AppColors.navy)),
      content: ConstrainedBox(
        constraints: BoxConstraints(
          maxWidth: 700,
          maxHeight: MediaQuery.of(context).size.height * 0.8,
        ),
        child: SingleChildScrollView(
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              // Basic Info
              Row(
                children: [
                  Expanded(child: TextField(controller: _nameArCtrl, decoration: InputDecoration(labelText: isAr ? 'الاسم (عربي)' : 'Name (Ar)'))),
                  SizedBox(width: AppDimens.s3),
                  Expanded(
                    child: TextField(
                      controller: _nameEnCtrl,
                      decoration: InputDecoration(
                        labelText: isAr ? 'الاسم (إنجليزي)' : 'Name (En)',
                        suffixIcon: _nameTranslate.buildSuffixIcon(),
                      ),
                    ),
                  ),
                ],
              ),
              SizedBox(height: AppDimens.s3),
              Row(
                children: [
                  Expanded(child: TextField(controller: _minAgeCtrl, decoration: InputDecoration(labelText: isAr ? 'العمر الأدنى' : 'Min Age'), keyboardType: TextInputType.number)),
                  SizedBox(width: AppDimens.s3),
                  const Spacer(),
                ],
              ),
              SizedBox(height: AppDimens.s5),

              // Course Features
              Wrap(
                alignment: WrapAlignment.spaceBetween,
                crossAxisAlignment: WrapCrossAlignment.center,
                spacing: 8,
                runSpacing: 4,
                children: [
                  Text(isAr ? 'مميزات الدورة (مختصرة):' : 'Course Features (Brief):', style: TextStyle(fontWeight: FontWeight.bold, fontSize: 15.sp, color: AppColors.navy)),
                  TextButton.icon(
                    icon: Icon(Icons.add, size: AppDimens.iconXs),
                    label: Text(isAr ? 'إضافة ميزة' : 'Add Feature'),
                    onPressed: _showAddFeatureDialog,
                  ),
                ],
              ),
              SizedBox(height: AppDimens.s1_5),
              if (_features.isEmpty)
                Text(isAr ? 'لا توجد مميزات مختصرة.' : 'No brief features added.', style: TextStyle(color: Colors.grey)),
              Wrap(
                spacing: 8,
                runSpacing: 8,
                children: _features.map((f) => Chip(
                  label: Text(isAr ? f.nameAr : f.nameEn),
                  deleteIcon: Icon(Icons.close, size: AppDimens.iconXs),
                  onDeleted: () {
                    setState(() {
                      _features.remove(f);
                    });
                  },
                )).toList(),
              ),
              SizedBox(height: AppDimens.s5),

              // Course Detailed Sections (Title + Points/Content)
              Wrap(
                alignment: WrapAlignment.spaceBetween,
                crossAxisAlignment: WrapCrossAlignment.center,
                spacing: 8,
                runSpacing: 4,
                children: [
                  Text(isAr ? 'تفاصيل وأقسام الدورة (عناوين ونقاط):' : 'Detailed Course Sections:', style: TextStyle(fontWeight: FontWeight.bold, fontSize: 15.sp, color: AppColors.navy)),
                  ElevatedButton.icon(
                    icon: Icon(Icons.add, size: AppDimens.iconXs),
                    label: Text(isAr ? 'إضافة قسم / تفاصيل' : 'Add Detailed Section'),
                    onPressed: () => _showAddCourseSectionDialog(),
                    style: ElevatedButton.styleFrom(
                      backgroundColor: AppColors.navy,
                      foregroundColor: AppColors.white,
                      minimumSize: Size(140.w, AppDimens.btnHeightSm),
                      padding: EdgeInsets.symmetric(horizontal: AppDimens.p3, vertical: AppDimens.p1_5),
                      textStyle: TextStyle(fontSize: 12.5.sp, fontWeight: FontWeight.bold),
                    ),
                  ),
                ],
              ),
              SizedBox(height: AppDimens.s2),
              if (_sections.isEmpty)
                Text(isAr ? 'لم تتم إضافة أقسام تفصيلية للدورة بعد.' : 'No detailed sections added yet.', style: TextStyle(color: Colors.grey, fontSize: 13.sp)),
              ..._sections.asMap().entries.map((entry) {
                final sIdx = entry.key;
                final sec = entry.value;
                return Container(
                  margin: EdgeInsets.only(bottom: AppDimens.s2),
                  padding: EdgeInsets.all(AppDimens.s2_5),
                  decoration: BoxDecoration(
                    color: AppColors.offWhite,
                    borderRadius: AppDimens.bRadiusMd,
                    border: Border.all(color: AppColors.grey200),
                  ),
                  child: Row(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Expanded(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Text(
                              isAr ? sec.titleAr : sec.titleEn,
                              style: TextStyle(fontWeight: FontWeight.bold, fontSize: 13.5.sp, color: AppColors.navy),
                            ),
                            SizedBox(height: AppDimens.s1),
                            ...sec.localizedItems(isAr ? 'ar' : 'en').map((pt) => Padding(
                              padding: EdgeInsets.only(bottom: AppDimens.s0_5),
                              child: Row(
                                crossAxisAlignment: CrossAxisAlignment.start,
                                children: [
                                  Text('• ', style: TextStyle(color: AppColors.coral, fontWeight: FontWeight.bold, fontSize: 13.sp)),
                                  Expanded(
                                    child: Text(
                                      pt,
                                      style: TextStyle(fontSize: 12.sp, color: AppColors.grey600, height: 1.35),
                                    ),
                                  ),
                                ],
                              ),
                            )),
                            if (sec.localizedItems(isAr ? 'ar' : 'en').isEmpty && (isAr ? sec.contentAr : sec.contentEn).isNotEmpty)
                              Text(
                                isAr ? sec.contentAr : sec.contentEn,
                                style: TextStyle(fontSize: 12.sp, color: AppColors.grey600, height: 1.35),
                              ),
                          ],
                        ),
                      ),
                      IconButton(
                        icon: Icon(Icons.edit_outlined, size: 18.r, color: AppColors.navy),
                        onPressed: () => _showAddCourseSectionDialog(sectionToEdit: sec, indexToEdit: sIdx),
                      ),
                      IconButton(
                        icon: Icon(Icons.delete_outline, size: 18.r, color: AppColors.coral),
                        onPressed: () {
                          setState(() {
                            _sections.removeAt(sIdx);
                          });
                        },
                      ),
                    ],
                  ),
                );
              }),
              SizedBox(height: AppDimens.s5),

              // Duration Options & Pricing
              Wrap(
                alignment: WrapAlignment.spaceBetween,
                crossAxisAlignment: WrapCrossAlignment.center,
                spacing: AppDimens.s2,
                runSpacing: AppDimens.s2,
                children: [
                  Text(isAr ? 'خيارات المدة والأسعار:' : 'Duration Options & Pricing:', style: TextStyle(fontWeight: FontWeight.bold, fontSize: 15.sp, color: AppColors.navy)),
                  ElevatedButton.icon(
                    icon: Icon(Icons.add, size: AppDimens.iconXs),
                    label: Text(isAr ? 'إضافة خيارات المدة' : 'Add Duration Options'),
                    onPressed: _showAddDurationOptionDialog,
                    style: ElevatedButton.styleFrom(
                      backgroundColor: AppColors.coral,
                      foregroundColor: AppColors.white,
                      minimumSize: Size(140.w, AppDimens.btnHeightMd),
                      padding: EdgeInsets.symmetric(horizontal: AppDimens.p3, vertical: AppDimens.p2),
                      textStyle: TextStyle(fontSize: 13.sp, fontWeight: FontWeight.bold),
                    ),
                  ),
                ],
              ),
              SizedBox(height: AppDimens.s3),
              
              if (_durationOptions.isEmpty)
                Container(
                  width: double.infinity,
                  padding: EdgeInsets.all(AppDimens.p5),
                  decoration: BoxDecoration(
                    color: AppColors.offWhite,
                    borderRadius: AppDimens.bRadiusLg,
                    border: Border.all(color: AppColors.grey100),
                  ),
                  child: Center(
                    child: Text(isAr ? 'لم تتم إضافة أي خيارات مدة بعد. اضغط على الزر أعلاه للبدء.' : 'No duration options added yet. Click the button above to begin.', style: TextStyle(color: Colors.grey)),
                  ),
                ),

              ..._durationOptions.asMap().entries.map((entry) {
                final idx = entry.key;
                final opt = entry.value;
                return Card(
                  margin: EdgeInsets.only(bottom: AppDimens.s3),
                  color: AppColors.offWhite,
                  shape: RoundedRectangleBorder(borderRadius: AppDimens.bRadiusLg),
                  child: Padding(
                    padding: EdgeInsets.all(AppDimens.p3),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Wrap(
                          alignment: WrapAlignment.spaceBetween,
                          crossAxisAlignment: WrapCrossAlignment.center,
                          spacing: AppDimens.s2,
                          runSpacing: AppDimens.s1,
                          children: [
                            Text(
                              '${opt.duration} ${isAr ? (opt.unit == 'weeks' ? 'أسابيع' : 'شهور') : (opt.unit == 'weeks' ? 'Weeks' : 'Months')}',
                              style: TextStyle(fontWeight: FontWeight.bold, fontSize: 15.sp, color: AppColors.navy),
                            ),
                            Row(
                              mainAxisSize: MainAxisSize.min,
                              children: [
                                TextButton.icon(
                                  icon: Icon(Icons.add, size: AppDimens.icon2xs),
                                  label: Text(isAr ? 'إضافة تسعير / موسم' : 'Add Price / Season'),
                                  onPressed: () => _showAddPriceRuleDialog(idx),
                                ),
                                IconButton(
                                  icon: Icon(Icons.delete_outline, color: AppColors.coral, size: 18.r),
                                  onPressed: () {
                                    setState(() {
                                      _durationOptions.removeAt(idx);
                                    });
                                  },
                                ),
                              ],
                            ),
                          ],
                        ),
                        SizedBox(height: AppDimens.s2),
                        if (opt.rules.isEmpty)
                          Text(isAr ? 'لم يتم إضافة قواعد أسعار بعد.' : 'No price rules added yet.', style: TextStyle(color: Colors.grey, fontSize: 13.sp)),
                        ...opt.rules.map((rule) {
                          final countryNames = rule.countryIds.isEmpty 
                              ? (isAr ? 'الافتراضي (جميع الدول)' : 'Default (All Countries)')
                              : rule.countryIds.map((id) => widget.activeCountries.firstWhere((c) => c.id == id, orElse: () => CountryModel(id: id, nameAr: id, nameEn: id, currency: '', currencySymbol: '', flag: '', institutesCount: 0)).nameAr).join(', ');
                          
                          return Container(
                            margin: EdgeInsets.only(bottom: AppDimens.s2),
                            padding: EdgeInsets.all(AppDimens.s2_5),
                            decoration: BoxDecoration(
                              color: AppColors.white,
                              borderRadius: AppDimens.bRadiusMd,
                              border: Border.all(color: AppColors.grey200),
                            ),
                            child: Row(
                              children: [
                                Expanded(
                                  child: Column(
                                    crossAxisAlignment: CrossAxisAlignment.start,
                                    children: [
                                      Row(
                                        children: [
                                          Expanded(child: Text(countryNames, style: TextStyle(fontWeight: FontWeight.bold, fontSize: 13.sp))),
                                          Builder(
                                            builder: (_) {
                                              final ruleCurr = rule.prices.keys.firstOrNull ?? widget.instituteCurrency;
                                              return Text('${rule.totalCost.toStringAsFixed(0)} $ruleCurr', style: TextStyle(fontWeight: FontWeight.bold, fontSize: 14.sp, color: AppColors.coral));
                                            },
                                          ),
                                        ],
                                      ),
                                      SizedBox(height: 4.h),
                                      Container(
                                        padding: EdgeInsets.symmetric(horizontal: 8.w, vertical: 3.h),
                                        decoration: BoxDecoration(
                                          color: rule.isAllYear ? AppColors.navy.withValues(alpha: 0.06) : Colors.orange.withValues(alpha: 0.12),
                                          borderRadius: BorderRadius.circular(6.r),
                                          border: Border.all(
                                            color: rule.isAllYear ? AppColors.navy.withValues(alpha: 0.18) : Colors.orange.withValues(alpha: 0.4),
                                            width: 0.8,
                                          ),
                                        ),
                                        child: Row(
                                          mainAxisSize: MainAxisSize.min,
                                          children: [
                                            Icon(
                                              rule.isAllYear ? Icons.calendar_today_rounded : Icons.wb_sunny_rounded,
                                              size: 11.r,
                                              color: rule.isAllYear ? AppColors.navy : Colors.orange.shade800,
                                            ),
                                            SizedBox(width: 5.w),
                                            Flexible(
                                              child: Text(
                                                rule.isAllYear
                                                    ? (isAr ? '📅 طوال العام (افتراضي لكافة الشهور)' : '📅 All Year (Default for all months)')
                                                    : '☀️ ${rule.localizedSeasonTitle(isAr ? "ar" : "en")}: ${rule.localizedSeasonMonths(isAr ? "ar" : "en")}',
                                                style: TextStyle(
                                                  fontSize: 11.sp,
                                                  fontWeight: FontWeight.w600,
                                                  color: rule.isAllYear ? AppColors.navy : Colors.orange.shade900,
                                                ),
                                                overflow: TextOverflow.ellipsis,
                                              ),
                                            ),
                                          ],
                                        ),
                                      ),
                                      if (rule.costItems.isNotEmpty) ...[
                                        SizedBox(height: AppDimens.s1),
                                        Wrap(
                                          spacing: 6,
                                          runSpacing: 2,
                                          children: rule.costItems.map((item) {
                                            final ruleCurr = rule.prices.keys.firstOrNull ?? widget.instituteCurrency;
                                            return Text('• ${isAr ? item.nameAr : item.nameEn}: ${item.amount.toStringAsFixed(0)} $ruleCurr', style: TextStyle(fontSize: 11.sp, color: AppColors.grey600));
                                          }).toList(),
                                        ),
                                      ],
                                      if (rule.localCostItems.isNotEmpty) ...[
                                        SizedBox(height: AppDimens.s1),
                                        Wrap(
                                          spacing: 6,
                                          runSpacing: 2,
                                          children: rule.localCostItems.map((item) {
                                            return Text('📍 ${isAr ? item.nameAr : item.nameEn}: ${item.amount.toStringAsFixed(0)} ${item.currency}', style: TextStyle(fontSize: 11.sp, color: Colors.orange));
                                          }).toList(),
                                        ),
                                      ],
                                    ],
                                  ),
                                ),
                                IconButton(
                                  icon: Icon(Icons.edit_outlined, size: AppDimens.iconXs, color: AppColors.navy),
                                  onPressed: () => _showAddPriceRuleDialog(idx, ruleToEdit: rule),
                                ),
                                IconButton(
                                  icon: Icon(Icons.delete_outline, color: AppColors.coral, size: AppDimens.iconXs),
                                  onPressed: () {
                                    setState(() {
                                      final newRules = List<CountryPriceRule>.from(opt.rules)..remove(rule);
                                      _durationOptions[idx] = DurationPricingOption(
                                        id: opt.id,
                                        duration: opt.duration,
                                        unit: opt.unit,
                                        rules: newRules,
                                        defaultCostItems: opt.defaultCostItems,
                                        defaultLocalCostItems: opt.defaultLocalCostItems,
                                      );
                                    });
                                  },
                                ),
                              ],
                            ),
                          );
                        }),
                      ],
                    ),
                  ),
                );
              }),
            ],
          ),
        ),
      ),
      actions: [
        TextButton(onPressed: () => Navigator.pop(context), child: Text(isAr ? 'إلغاء' : 'Cancel')),
        ElevatedButton(
          style: ElevatedButton.styleFrom(minimumSize: Size(120.w, AppDimens.btnHeightMd), padding: EdgeInsets.symmetric(horizontal: AppDimens.p4)),
          onPressed: () {
            if (_nameArCtrl.text.isEmpty || _durationOptions.isEmpty) {
              ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text(isAr ? 'الاسم وخيار مدة واحد على الأقل مطلوبان.' : 'Name and at least one duration option are required.')));
              return;
            }
            final Set<String> allCurrencies = {widget.instituteCurrency};
            for (final opt in _durationOptions) {
              for (final rule in opt.rules) {
                allCurrencies.addAll(rule.prices.keys);
              }
            }
            if (allCurrencies.isEmpty) allCurrencies.add('USD');

            widget.onSave(CourseModel(
              id: widget.courseToEdit?.id ?? DateTime.now().millisecondsSinceEpoch.toString(),
              nameAr: _nameArCtrl.text.trim(),
              nameEn: _nameEnCtrl.text.trim(),
              descriptionAr: '',
              descriptionEn: '',
              coordinatorName: '',
              minAge: int.tryParse(_minAgeCtrl.text) ?? 16,
              supportedCurrencies: allCurrencies.toList(),
              durationOptions: _durationOptions,
              features: _features,
              sections: _sections,
            ));
            Navigator.pop(context);
          },
          child: Text(isAr ? 'حفظ الدورة' : 'Save Course'),
        )
      ],
    );
  }
}

class _SectionPointItem {
  final TextEditingController arCtrl;
  final TextEditingController enCtrl;
  AutoTranslateController? translateCtrl;

  _SectionPointItem({String ar = '', String en = '', void Function(VoidCallback fn)? notifyState})
      : arCtrl = TextEditingController(text: ar),
        enCtrl = TextEditingController(text: en) {
    translateCtrl = AutoTranslateController(
      arCtrl: arCtrl,
      enCtrl: enCtrl,
      notifyState: notifyState,
    );
  }

  void attachNotify(void Function(VoidCallback fn) notifyState) {
    if (translateCtrl == null) {
      translateCtrl = AutoTranslateController(
        arCtrl: arCtrl,
        enCtrl: enCtrl,
        notifyState: notifyState,
      );
    } else {
      translateCtrl!.notifyState = notifyState;
    }
  }

  void dispose() {
    translateCtrl?.dispose();
    arCtrl.dispose();
    enCtrl.dispose();
  }
}


