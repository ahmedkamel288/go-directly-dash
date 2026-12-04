import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_directly_dash/core/theme/theme.dart';
import 'package:go_directly_dash/core/localization/app_localizations.dart';
import '../../data/models/how_it_works_model.dart';
import '../../data/repositories/how_it_works_repository.dart';
import 'package:go_directly_dash/core/services/auto_translate_helper.dart';

class AdminHowItWorksScreen extends ConsumerStatefulWidget {
  const AdminHowItWorksScreen({super.key});

  @override
  ConsumerState<AdminHowItWorksScreen> createState() => _AdminHowItWorksScreenState();
}

class _AdminHowItWorksScreenState extends ConsumerState<AdminHowItWorksScreen> {
  final _titleArCtrl = TextEditingController();
  final _titleEnCtrl = TextEditingController();
  List<HowItWorksStep> _steps = [];
  bool _isInitialized = false;
  bool _isLoading = false;

  late final AutoTranslateController _mainTitleTranslate;

  @override
  void initState() {
    super.initState();
    _mainTitleTranslate = AutoTranslateController(
      arCtrl: _titleArCtrl,
      enCtrl: _titleEnCtrl,
      notifyState: (fn) => setState(fn),
    );
  }

  @override
  void dispose() {
    _mainTitleTranslate.dispose();
    _titleArCtrl.dispose();
    _titleEnCtrl.dispose();
    super.dispose();
  }

  final List<String> _availableColors = [
    '#E8573A', '#1B2A4A', '#2E7D32', '#F57C00', '#1976D2', '#7B1FA2',
  ];
  final List<IconData> _availableIcons = [
    Icons.public_rounded,
    Icons.school_rounded,
    Icons.send_rounded,
    Icons.flight_takeoff_rounded,
    Icons.menu_book_rounded,
    Icons.check_circle_rounded,
  ];

  void _showAddEditStepDialog({HowItWorksStep? stepToEdit, int? index}) {
    final titleArCtrl = TextEditingController(text: stepToEdit?.titleAr ?? '');
    final titleEnCtrl = TextEditingController(text: stepToEdit?.titleEn ?? '');
    final descArCtrl = TextEditingController(text: stepToEdit?.descAr ?? '');
    final descEnCtrl = TextEditingController(text: stepToEdit?.descEn ?? '');
    String selectedColor = stepToEdit?.colorHex ?? _availableColors[0];
    int selectedIconIndex = stepToEdit != null ? _availableIcons.indexWhere((i) => i.codePoint.toString() == stepToEdit.iconName) : 0;
    if (selectedIconIndex == -1) selectedIconIndex = 0;

    final isEdit = stepToEdit != null;

    showDialog(
      context: context,
      builder: (ctx) => StatefulBuilder(
        builder: (ctx, setDialogState) {
          final titleTranslate = AutoTranslateController(
            arCtrl: titleArCtrl,
            enCtrl: titleEnCtrl,
            notifyState: (fn) => setDialogState(fn),
          );
          final descTranslate = AutoTranslateController(
            arCtrl: descArCtrl,
            enCtrl: descEnCtrl,
            notifyState: (fn) => setDialogState(fn),
          );

          return AlertDialog(
            backgroundColor: AppColors.white,
            shape: RoundedRectangleBorder(borderRadius: AppDimens.bRadius2xl),
            title: Text(isEdit ? (context.isArabic ? 'تعديل خطوة' : 'Edit Step') : (context.isArabic ? 'إضافة خطوة' : 'Add Step'), style: AppTextStyles.h4),
            content: SizedBox(
              width: context.responsiveDialogWidth(),
              child: SingleChildScrollView(
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    TextFormField(
                      controller: titleArCtrl,
                      decoration: InputDecoration(
                        labelText: context.isArabic ? 'عنوان الخطوة (عربي)' : 'Title (Arabic)',
                      ),
                    ),
                    SizedBox(height: AppDimens.s2),
                    TextFormField(
                      controller: titleEnCtrl,
                      decoration: InputDecoration(
                        labelText: context.isArabic ? 'عنوان الخطوة (إنجليزي)' : 'Title (English)',
                        suffixIcon: titleTranslate.buildSuffixIcon(),
                      ),
                    ),
                    SizedBox(height: AppDimens.s2),
                    TextFormField(
                      controller: descArCtrl,
                      decoration: InputDecoration(
                        labelText: context.isArabic ? 'وصف الخطوة (عربي)' : 'Description (Arabic)',
                      ),
                      maxLines: 2,
                    ),
                    SizedBox(height: AppDimens.s2),
                    TextFormField(
                      controller: descEnCtrl,
                      decoration: InputDecoration(
                        labelText: context.isArabic ? 'وصف الخطوة (إنجليزي)' : 'Description (English)',
                        suffixIcon: descTranslate.buildSuffixIcon(),
                      ),
                      maxLines: 2,
                    ),
                    SizedBox(height: AppDimens.s4),
                    Text('Color', style: AppTextStyles.labelMd),
                    SizedBox(height: AppDimens.s2),
                    Wrap(
                      spacing: AppDimens.s2,
                      children: _availableColors.map((c) {
                        return GestureDetector(
                          onTap: () => setDialogState(() => selectedColor = c),
                          child: Container(
                            width: AppDimens.s8, height: AppDimens.s8,
                            decoration: BoxDecoration(
                              color: Color(int.parse(c.replaceAll('#', '0xFF'))),
                              shape: BoxShape.circle,
                              border: Border.all(color: selectedColor == c ? Colors.black : Colors.transparent, width: 2.r),
                            ),
                          ),
                        );
                      }).toList(),
                    ),
                    SizedBox(height: AppDimens.s4),
                    Text('Icon', style: AppTextStyles.labelMd),
                    SizedBox(height: AppDimens.s2),
                    Wrap(
                      spacing: AppDimens.s2,
                      children: List.generate(_availableIcons.length, (idx) {
                        final icon = _availableIcons[idx];
                        return GestureDetector(
                          onTap: () => setDialogState(() => selectedIconIndex = idx),
                          child: Container(
                            padding: EdgeInsets.all(AppDimens.s2),
                            decoration: BoxDecoration(
                              color: selectedIconIndex == idx ? AppColors.offWhite : Colors.transparent,
                              borderRadius: AppDimens.bRadiusMd,
                              border: Border.all(color: selectedIconIndex == idx ? AppColors.navy : Colors.transparent),
                            ),
                            child: Icon(icon, color: AppColors.navy),
                          ),
                        );
                      }),
                    ),
                  ],
                ),
              ),
            ),
            actions: [
              TextButton(
                onPressed: () {
                  titleTranslate.dispose();
                  descTranslate.dispose();
                  Navigator.pop(ctx);
                },
                child: Text(context.isArabic ? 'إلغاء' : 'Cancel'),
              ),
              ElevatedButton(
                style: ElevatedButton.styleFrom(backgroundColor: AppColors.coral, foregroundColor: AppColors.white, minimumSize: Size(100.w, AppDimens.btnHeightSm)),
                onPressed: () {
                  if (titleArCtrl.text.isEmpty || descArCtrl.text.isEmpty) return;
                  final newStep = HowItWorksStep(
                    titleAr: titleArCtrl.text.trim(),
                    titleEn: titleEnCtrl.text.trim().isEmpty ? titleArCtrl.text.trim() : titleEnCtrl.text.trim(),
                    descAr: descArCtrl.text.trim(),
                    descEn: descEnCtrl.text.trim().isEmpty ? descArCtrl.text.trim() : descEnCtrl.text.trim(),
                    colorHex: selectedColor,
                    iconName: _availableIcons[selectedIconIndex].codePoint.toString(),
                  );
                  setState(() {
                    if (isEdit && index != null) {
                      _steps[index] = newStep;
                    } else {
                      _steps.add(newStep);
                    }
                  });
                  titleTranslate.dispose();
                  descTranslate.dispose();
                  Navigator.pop(ctx);
                },
                child: Text(context.isArabic ? (isEdit ? 'تعديل' : 'إضافة') : (isEdit ? 'Save' : 'Add')),
              ),
            ],
          );
        },
      ),
    );
  }

  Future<void> _saveChanges() async {
    setState(() => _isLoading = true);
    try {
      final model = HowItWorksModel(
        id: 'main',
        sectionTitleAr: _titleArCtrl.text.trim(),
        sectionTitleEn: _titleEnCtrl.text.trim(),
        steps: _steps,
      );
      await ref.read(howItWorksRepositoryProvider).saveHowItWorks(model);
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text(context.isArabic ? 'تم الحفظ بنجاح' : 'Saved successfully')));
      }
    } catch (e) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text('Error: $e')));
      }
    } finally {
      if (mounted) setState(() => _isLoading = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final asyncData = ref.watch(howItWorksStreamProvider);

    ref.listen<AsyncValue<HowItWorksModel?>>(
      howItWorksStreamProvider,
      (previous, next) {
        if (next.hasValue && next.value != null && !_isInitialized) {
          final model = next.value!;
          _titleArCtrl.text = model.sectionTitleAr;
          _titleEnCtrl.text = model.sectionTitleEn;
          setState(() {
            _steps = List.from(model.steps);
            _isInitialized = true;
          });
        } else if (next.hasValue && next.value == null && !_isInitialized) {
          _titleArCtrl.text = 'كيف يعمل التطبيق';
          _titleEnCtrl.text = 'How it works';
          setState(() {
            _isInitialized = true;
          });
        }
      },
    );

    return Scaffold(
      backgroundColor: Colors.transparent,
      body: asyncData.when(
        loading: () => const Center(child: CircularProgressIndicator()),
        error: (err, stack) => Center(child: Text('Error: $err', style: TextStyle(color: Colors.red, fontSize: 18.sp))),
        data: (model) {
          if (!_isInitialized) {
            // Initialize on first load if ref.listen hasn't fired yet
            if (model != null) {
              _titleArCtrl.text = model.sectionTitleAr;
              _titleEnCtrl.text = model.sectionTitleEn;
              _steps = List.from(model.steps);
            } else {
              _titleArCtrl.text = 'كيف يعمل التطبيق';
              _titleEnCtrl.text = 'How it works';
            }
            _isInitialized = true;
          }

          return SingleChildScrollView(
            padding: EdgeInsets.all(AppDimens.s8),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Row(
                  mainAxisAlignment: MainAxisAlignment.spaceBetween,
                  children: [
                    Expanded(
                      child: Text(context.isArabic ? 'كيف يعمل التطبيق' : 'How it works', style: AppTextStyles.h2.copyWith(color: AppColors.navyDeep)),
                    ),
                    SizedBox(width: AppDimens.s2),
                    ElevatedButton.icon(
                      style: ElevatedButton.styleFrom(
                        backgroundColor: AppColors.coral,
                        foregroundColor: AppColors.white,
                        padding: EdgeInsets.symmetric(horizontal: AppDimens.s6, vertical: AppDimens.s4),
                        minimumSize: Size(120.w, AppDimens.btnHeightMd),
                      ),
                      onPressed: _isLoading ? null : _saveChanges,
                      icon: _isLoading ? SizedBox(width: AppDimens.iconSm, height: AppDimens.iconSm, child: const CircularProgressIndicator(color: Colors.white, strokeWidth: 2)) : Icon(Icons.save, size: AppDimens.iconSm),
                      label: Text(context.isArabic ? 'حفظ التعديلات' : 'Save Changes'),
                    ),
                  ],
                ),
                SizedBox(height: AppDimens.s6),
                Container(
                  padding: EdgeInsets.all(AppDimens.s6),
                  decoration: BoxDecoration(
                    color: AppColors.white,
                    borderRadius: AppDimens.bRadius2xl,
                    boxShadow: AppColors.shadowSm,
                  ),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(context.isArabic ? 'العنوان الرئيسي للقسم' : 'Section Main Title', style: AppTextStyles.h4),
                      SizedBox(height: AppDimens.s4),
                      TextFormField(
                        controller: _titleArCtrl,
                        decoration: InputDecoration(labelText: context.isArabic ? 'العنوان (عربي)' : 'Title (Arabic)', border: OutlineInputBorder()),
                      ),
                      SizedBox(height: AppDimens.s4),
                      TextFormField(
                        controller: _titleEnCtrl,
                        decoration: InputDecoration(
                          labelText: context.isArabic ? 'العنوان (إنجليزي)' : 'Title (English)',
                          border: OutlineInputBorder(),
                          suffixIcon: _mainTitleTranslate.buildSuffixIcon(),
                        ),
                      ),
                    ],
                  ),
                ),
                SizedBox(height: AppDimens.s8),
                Row(
                  mainAxisAlignment: MainAxisAlignment.spaceBetween,
                  children: [
                    Text(context.isArabic ? 'الخطوات' : 'Steps', style: AppTextStyles.h3.copyWith(color: AppColors.navy)),
                    TextButton.icon(
                      onPressed: () => _showAddEditStepDialog(),
                      icon: const Icon(Icons.add),
                      label: Text(context.isArabic ? 'إضافة خطوة' : 'Add Step'),
                    ),
                  ],
                ),
                SizedBox(height: AppDimens.s4),
                if (_steps.isEmpty)
                  Center(child: Text(context.isArabic ? 'لا توجد خطوات مضافة' : 'No steps added', style: TextStyle(color: AppColors.grey400))),
                ReorderableListView.builder(
                  shrinkWrap: true,
                  physics: const NeverScrollableScrollPhysics(),
                  itemCount: _steps.length,
                  onReorder: (oldIndex, newIndex) {
                    setState(() {
                      if (newIndex > oldIndex) newIndex -= 1;
                      final item = _steps.removeAt(oldIndex);
                      _steps.insert(newIndex, item);
                    });
                  },
                  itemBuilder: (ctx, i) {
                    final step = _steps[i];
                    return Card(
                      key: ValueKey(i.toString()),
                      margin: EdgeInsets.only(bottom: AppDimens.s2),
                      child: ListTile(
                        leading: const Icon(Icons.drag_handle, color: AppColors.grey400),
                        title: Text(context.isArabic ? step.titleAr : step.titleEn, style: AppTextStyles.labelLg),
                        subtitle: Text(context.isArabic ? step.descAr : step.descEn),
                        trailing: Row(
                          mainAxisSize: MainAxisSize.min,
                          children: [
                            Container(
                              width: AppDimens.s6, height: AppDimens.s6,
                              decoration: BoxDecoration(color: Color(int.parse(step.colorHex.replaceAll('#', '0xFF'))), shape: BoxShape.circle),
                            ),
                            SizedBox(width: AppDimens.s2),
                            IconButton(icon: const Icon(Icons.edit_outlined, color: AppColors.navy), onPressed: () => _showAddEditStepDialog(stepToEdit: step, index: i)),
                            IconButton(icon: const Icon(Icons.delete_outline, color: AppColors.coral), onPressed: () => setState(() => _steps.removeAt(i))),
                          ],
                        ),
                      ),
                    );
                  },
                ),
              ],
            ),
          );
        },
      ),
    );
  }
}
