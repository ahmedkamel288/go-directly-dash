import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:image_picker/image_picker.dart';
import 'package:go_router/go_router.dart';
import 'package:go_directly_dash/core/theme/theme.dart';
import 'package:go_directly_dash/core/localization/app_localizations.dart';
import 'package:go_directly_dash/shared/widgets/shared_widgets.dart';
import '../../data/models/institute_model.dart';
import '../../data/repositories/institutes_repository.dart';
import '../../../../features/countries/data/repositories/countries_repository.dart';
import '../../../../features/countries/data/models/country_model.dart';
import 'package:go_directly_dash/core/services/storage_service.dart';
import 'package:go_directly_dash/features/institutes/presentation/screens/course_builder_dialog.dart';
import '../../../../features/services/data/repositories/services_repository.dart';
import '../widgets/bank_details_form_section.dart';
import 'package:go_directly_dash/core/services/auto_translate_helper.dart';

class EditInstituteScreen extends ConsumerStatefulWidget {
  final InstituteModel institute;

  const EditInstituteScreen({super.key, required this.institute});

  @override
  ConsumerState<EditInstituteScreen> createState() => _EditInstituteScreenState();
}

class _EditInstituteScreenState extends ConsumerState<EditInstituteScreen> {
  final _formKey = GlobalKey<FormState>();
  late final TextEditingController _nameArCtrl;
  late final TextEditingController _nameEnCtrl;
  late final TextEditingController _codeCtrl;
  late final TextEditingController _overviewArCtrl;
  late final TextEditingController _overviewEnCtrl;
  late final TextEditingController _cityArCtrl;
  late final TextEditingController _cityEnCtrl;
  late final TextEditingController _ratingCtrl;
  late final TextEditingController _studentsCountCtrl;
  late final TextEditingController _aboutArCtrl;
  late final TextEditingController _aboutEnCtrl;
  
  late String _selectedCountry;
  late String _selectedCurrency;
  static const List<Map<String, String>> _availableCurrencies = [
    {'code': 'RM', 'nameAr': 'RM (رينجت ماليزي - MYR)', 'nameEn': 'RM (Malaysian Ringgit - MYR)', 'symbol': 'RM'},
    {'code': 'USD', 'nameAr': 'USD (دولار أمريكي - US Dollar)', 'nameEn': 'USD (US Dollar)', 'symbol': r'$'},
    {'code': 'SAR', 'nameAr': 'SAR (ريال سعودي - Saudi Riyal)', 'nameEn': 'SAR (Saudi Riyal)', 'symbol': 'SAR'},
    {'code': 'EUR', 'nameAr': 'EUR (يورو - Euro)', 'nameEn': 'EUR (Euro)', 'symbol': '€'},
    {'code': 'GBP', 'nameAr': 'GBP (جنيه إسترليني - British Pound)', 'nameEn': 'GBP (British Pound)', 'symbol': '£'},
    {'code': 'JPY', 'nameAr': 'JPY (ين ياباني - Japanese Yen)', 'nameEn': 'JPY (Japanese Yen)', 'symbol': '¥'},
    {'code': 'PHP', 'nameAr': 'PHP (بيزو فلبيني - Philippine Peso)', 'nameEn': 'PHP (Philippine Peso)', 'symbol': '₱'},
    {'code': 'ZAR', 'nameAr': 'ZAR (راند جنوب أفريقي - South African Rand)', 'nameEn': 'ZAR (South African Rand)', 'symbol': 'R'},
    {'code': 'AED', 'nameAr': 'AED (درهم إماراتي - UAE Dirham)', 'nameEn': 'AED (UAE Dirham)', 'symbol': 'AED'},
    {'code': 'AUD', 'nameAr': 'AUD (دولار أسترالي - Australian Dollar)', 'nameEn': 'AUD (Australian Dollar)', 'symbol': r'$'},
    {'code': 'CAD', 'nameAr': 'CAD (دولار كندي - Canadian Dollar)', 'nameEn': 'CAD (Canadian Dollar)', 'symbol': r'$'},
  ];

  String _getCurrencySymbol(String code) {
    switch (code) {
      case 'USD': return r'$';
      case 'SAR': return 'SAR';
      case 'EUR': return '€';
      case 'GBP': return '£';
      case 'JPY': return '¥';
      case 'AED': return 'AED';
      case 'AUD':
      case 'CAD': return r'$';
      case 'Peso':
      case 'PHP': return '₱';
      case 'ZAR': return 'R';
      case 'RM':
      case 'MYR':
      default: return 'RM';
    }
  }

  PickedImageData? _logoData;
  String? _existingLogoUrl;
  final List<PickedImageData> _imageFiles = [];
  List<String> _existingImageUrls = [];
  List<CourseModel> _courses = [];
  List<HousingOption> _housingOptions = [];
  List<InstituteSection> _additionalSections = [];
  List<String> _selectedServiceIds = [];
  InstituteBankDetails? _bankDetails;
  bool _isLoading = false;
  String? _savingSection;

  late final AutoTranslateController _nameTranslate;
  late final AutoTranslateController _cityTranslate;
  late final AutoTranslateController _overviewTranslate;
  late final AutoTranslateController _aboutTranslate;

  @override
  void initState() {
    super.initState();
    _nameArCtrl = TextEditingController(text: widget.institute.nameAr);
    _nameEnCtrl = TextEditingController(text: widget.institute.nameEn);
    _codeCtrl = TextEditingController(text: widget.institute.code);
    _overviewArCtrl = TextEditingController(text: widget.institute.overviewAr);
    _overviewEnCtrl = TextEditingController(text: widget.institute.overviewEn);
    _cityArCtrl = TextEditingController(text: widget.institute.cityAr);
    _cityEnCtrl = TextEditingController(text: widget.institute.cityEn);
    _ratingCtrl = TextEditingController(text: widget.institute.rating.toString());
    _studentsCountCtrl = TextEditingController(text: widget.institute.studentsCount.toString());
    _aboutArCtrl = TextEditingController(text: widget.institute.aboutAr);
    _aboutEnCtrl = TextEditingController(text: widget.institute.aboutEn);

    _nameTranslate = AutoTranslateController(
      arCtrl: _nameArCtrl,
      enCtrl: _nameEnCtrl,
      ref: ref,
      notifyState: (fn) => setState(fn),
    );
    _cityTranslate = AutoTranslateController(
      arCtrl: _cityArCtrl,
      enCtrl: _cityEnCtrl,
      ref: ref,
      notifyState: (fn) => setState(fn),
    );
    _overviewTranslate = AutoTranslateController(
      arCtrl: _overviewArCtrl,
      enCtrl: _overviewEnCtrl,
      ref: ref,
      notifyState: (fn) => setState(fn),
    );
    _aboutTranslate = AutoTranslateController(
      arCtrl: _aboutArCtrl,
      enCtrl: _aboutEnCtrl,
      ref: ref,
      notifyState: (fn) => setState(fn),
    );

    _selectedCountry = widget.institute.countryId;
    _selectedCurrency = widget.institute.currency.isNotEmpty ? widget.institute.currency : 'RM';
    _existingLogoUrl = widget.institute.logoUrl;
    _existingImageUrls = List.from(widget.institute.imageUrls);
    _courses = List.from(widget.institute.courses);
    _housingOptions = List.from(widget.institute.housingOptions);
    _additionalSections = List.from(widget.institute.additionalSections);
    _selectedServiceIds = List.from(widget.institute.providedServiceIds);
    _bankDetails = widget.institute.bankDetails;
  }

  @override
  void dispose() {
    _nameTranslate.dispose();
    _cityTranslate.dispose();
    _overviewTranslate.dispose();
    _aboutTranslate.dispose();

    _nameArCtrl.dispose();
    _nameEnCtrl.dispose();
    _codeCtrl.dispose();
    _overviewArCtrl.dispose();
    _overviewEnCtrl.dispose();
    _cityArCtrl.dispose();
    _cityEnCtrl.dispose();
    _ratingCtrl.dispose();
    _studentsCountCtrl.dispose();
    _aboutArCtrl.dispose();
    _aboutEnCtrl.dispose();
    super.dispose();
  }

  Future<void> _pickLogo() async {
    final picker = ImagePicker();
    final picked = await picker.pickImage(source: ImageSource.gallery);
    if (picked != null) {
      final data = await PickedImageData.fromXFile(picked);
      setState(() {
        _logoData = data;
      });
    }
  }

  void _removeLogo() {
    setState(() {
      _logoData = null;
      _existingLogoUrl = null;
    });
  }

  Future<void> _pickImages() async {
    final picker = ImagePicker();
    final pickedFiles = await picker.pickMultiImage();
    if (pickedFiles.isNotEmpty) {
      final items = await Future.wait(pickedFiles.map((f) => PickedImageData.fromXFile(f)));
      setState(() {
        _imageFiles.addAll(items);
      });
    }
  }

  void _removeNewImage(int index) {
    setState(() {
      _imageFiles.removeAt(index);
    });
  }

  void _removeExistingImage(int index) {
    setState(() {
      _existingImageUrls.removeAt(index);
    });
  }

  void _showAddCourseDialog(List<CountryModel> activeCountries, {CourseModel? courseToEdit, int? indexToEdit}) {
    showDialog(
      context: context,
      builder: (ctx) => CourseBuilderDialog(
        courseToEdit: courseToEdit,
        activeCountries: activeCountries,
        instituteCurrency: _selectedCurrency,
        onSave: (CourseModel course) {
          setState(() {
            if (indexToEdit != null && indexToEdit >= 0) {
              _courses[indexToEdit] = course;
            } else {
              _courses.add(course);
            }
          });
        },
      ),
    );
  }

  void _showAddHousingDialog({HousingOption? housingToEdit, int? indexToEdit}) {
    final nameArCtrl = TextEditingController(text: housingToEdit?.nameAr ?? '');
    final nameEnCtrl = TextEditingController(text: housingToEdit?.nameEn ?? '');
    final priceCtrl = TextEditingController(text: housingToEdit?.priceFrom.toString() ?? '');
    final isEdit = housingToEdit != null;
    String housingCurrency = housingToEdit?.currency ?? _selectedCurrency;

    showDialog(
      context: context,
      builder: (ctx) => StatefulBuilder(
        builder: (dialogCtx, setDialogState) {
          final housingTranslate = AutoTranslateController(
            arCtrl: nameArCtrl,
            enCtrl: nameEnCtrl,
            ref: ref,
            notifyState: (fn) => setDialogState(fn),
          );

          return AlertDialog(
            title: Text(context.isArabic ? (isEdit ? 'تعديل السكن' : 'إضافة سكن') : (isEdit ? 'Edit Housing' : 'Add Housing')),
            content: SingleChildScrollView(
              child: Column(
                mainAxisSize: MainAxisSize.min,
                children: [
                  TextFormField(
                    controller: nameArCtrl,
                    decoration: InputDecoration(
                      labelText: context.isArabic ? 'الاسم (عربي) مثال: غرفة صغيرة' : 'Name (Arabic) e.g. غرفة صغيرة',
                    ),
                  ),
                  SizedBox(height: AppDimens.s2),
                  TextFormField(
                    controller: nameEnCtrl,
                    decoration: InputDecoration(
                      labelText: context.isArabic ? 'الاسم (إنجليزي)' : 'Name (English)',
                      suffixIcon: housingTranslate.buildSuffixIcon(),
                    ),
                  ),
                  SizedBox(height: AppDimens.s2),
                  Row(
                    children: [
                      Expanded(
                        flex: 2,
                        child: TextFormField(
                          controller: priceCtrl,
                          decoration: InputDecoration(labelText: context.isArabic ? 'يبدأ من السعر' : 'Starting Price'),
                          keyboardType: TextInputType.number,
                        ),
                      ),
                      SizedBox(width: AppDimens.s2),
                      Expanded(
                        flex: 1,
                        child: DropdownButtonFormField<String>(
                          value: housingCurrency,
                          isExpanded: true,
                          decoration: InputDecoration(
                            labelText: context.isArabic ? 'العملة' : 'Currency',
                            isDense: true,
                          ),
                          items: ['USD', 'RM', 'SAR', 'JPY', 'EUR', 'GBP', 'PHP', 'ZAR', 'AED', 'TRY', 'AUD', 'CAD']
                              .map((c) => DropdownMenuItem(value: c, child: Text(c)))
                              .toList(),
                          onChanged: (v) {
                            if (v != null) setDialogState(() => housingCurrency = v);
                          },
                        ),
                      ),
                    ],
                  ),
                ],
              ),
            ),
            actions: [
              TextButton(
                onPressed: () {
                  housingTranslate.dispose();
                  Navigator.pop(ctx);
                },
                child: Text(context.isArabic ? 'إلغاء' : 'Cancel'),
              ),
              ElevatedButton(
                onPressed: () {
                  if (nameArCtrl.text.isEmpty || priceCtrl.text.isEmpty) return;
                  final newHousing = HousingOption(
                    key: isEdit ? housingToEdit.key : DateTime.now().millisecondsSinceEpoch.toString(),
                    nameAr: nameArCtrl.text.trim(),
                    nameEn: nameEnCtrl.text.trim().isNotEmpty ? nameEnCtrl.text.trim() : nameArCtrl.text.trim(),
                    priceFrom: double.tryParse(priceCtrl.text) ?? 0,
                    currency: housingCurrency,
                    imageUrls: isEdit ? housingToEdit.imageUrls : const [],
                  );
                  setState(() {
                    if (isEdit && indexToEdit != null) {
                      _housingOptions[indexToEdit] = newHousing;
                    } else {
                      _housingOptions.add(newHousing);
                    }
                  });
                  housingTranslate.dispose();
                  Navigator.pop(ctx);
                },
                child: Text(
                  context.isArabic ? (isEdit ? 'تعديل' : 'إضافة') : (isEdit ? 'Save' : 'Add'),
                  style: AppTextStyles.labelMd.copyWith(color: AppColors.white),
                ),
              ),
            ],
          );
        },
      ),
    );
  }

  void _showAddSectionDialog(BuildContext parentCtx, {InstituteSection? sectionToEdit, int? indexToEdit}) {
    final titleArCtrl = TextEditingController(text: sectionToEdit?.titleAr ?? '');
    final titleEnCtrl = TextEditingController(text: sectionToEdit?.titleEn ?? '');
    final contentArCtrl = TextEditingController(text: sectionToEdit?.contentAr ?? '');
    final contentEnCtrl = TextEditingController(text: sectionToEdit?.contentEn ?? '');
    final isEdit = sectionToEdit != null;

    showDialog(
      context: parentCtx,
      builder: (ctx) => StatefulBuilder(
        builder: (dialogCtx, setDialogState) {
          final titleTranslate = AutoTranslateController(
            arCtrl: titleArCtrl,
            enCtrl: titleEnCtrl,
            ref: ref,
            notifyState: (fn) => setDialogState(fn),
          );
          final contentTranslate = AutoTranslateController(
            arCtrl: contentArCtrl,
            enCtrl: contentEnCtrl,
            ref: ref,
            notifyState: (fn) => setDialogState(fn),
          );

          return AlertDialog(
            backgroundColor: AppColors.white,
            shape: RoundedRectangleBorder(borderRadius: AppDimens.bRadius2xl),
            title: Text(
              context.isArabic ? (isEdit ? 'تعديل الحقل' : 'إضافة حقل نصي إضافي') : (isEdit ? 'Edit Section' : 'Add Additional Section'),
              style: AppTextStyles.h4.copyWith(color: AppColors.navy),
            ),
            content: SizedBox(
              width: context.responsiveDialogWidth(),
              child: SingleChildScrollView(
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    TextFormField(
                      controller: titleArCtrl,
                      decoration: InputDecoration(
                        labelText: context.isArabic ? 'العنوان (عربي)' : 'Title (Arabic)',
                        border: OutlineInputBorder(borderRadius: AppDimens.bRadiusLg),
                      ),
                    ),
                    SizedBox(height: AppDimens.s3),
                    TextFormField(
                      controller: titleEnCtrl,
                      decoration: InputDecoration(
                        labelText: context.isArabic ? 'العنوان (إنجليزي)' : 'Title (English)',
                        border: OutlineInputBorder(borderRadius: AppDimens.bRadiusLg),
                        suffixIcon: titleTranslate.buildSuffixIcon(),
                      ),
                    ),
                    SizedBox(height: AppDimens.s3),
                    TextFormField(
                      controller: contentArCtrl,
                      decoration: InputDecoration(
                        labelText: context.isArabic ? 'المحتوى (عربي)' : 'Content (Arabic)',
                        border: OutlineInputBorder(borderRadius: AppDimens.bRadiusLg),
                      ),
                      maxLines: 3,
                    ),
                    SizedBox(height: AppDimens.s3),
                    TextFormField(
                      controller: contentEnCtrl,
                      decoration: InputDecoration(
                        labelText: context.isArabic ? 'المحتوى (إنجليزي)' : 'Content (English)',
                        border: OutlineInputBorder(borderRadius: AppDimens.bRadiusLg),
                        suffixIcon: contentTranslate.buildSuffixIcon(),
                      ),
                      maxLines: 3,
                    ),
                  ],
                ),
              ),
            ),
            actions: [
              TextButton(
                onPressed: () {
                  titleTranslate.dispose();
                  contentTranslate.dispose();
                  Navigator.pop(ctx);
                },
                child: Text(context.isArabic ? 'إلغاء' : 'Cancel', style: const TextStyle(color: AppColors.coral)),
              ),
              ElevatedButton(
                style: ElevatedButton.styleFrom(
                  backgroundColor: AppColors.coral,
                  shape: RoundedRectangleBorder(borderRadius: AppDimens.bRadiusLg),
                  padding: EdgeInsets.symmetric(horizontal: AppDimens.s4, vertical: AppDimens.s2),
                ),
                onPressed: () {
                  if (titleArCtrl.text.isEmpty || contentArCtrl.text.isEmpty) return;
                  final newSection = InstituteSection(
                    titleAr: titleArCtrl.text.trim(),
                    titleEn: titleEnCtrl.text.trim().isEmpty ? titleArCtrl.text.trim() : titleEnCtrl.text.trim(),
                    contentAr: contentArCtrl.text.trim(),
                    contentEn: contentEnCtrl.text.trim().isEmpty ? contentArCtrl.text.trim() : contentEnCtrl.text.trim(),
                  );
                  setState(() {
                    if (isEdit && indexToEdit != null) {
                      _additionalSections[indexToEdit] = newSection;
                    } else {
                      _additionalSections.add(newSection);
                    }
                  });
                  titleTranslate.dispose();
                  contentTranslate.dispose();
                  Navigator.pop(ctx);
                },
                child: Text(
                  context.isArabic ? (isEdit ? 'تعديل' : 'إضافة') : (isEdit ? 'Save' : 'Add'),
                  style: AppTextStyles.labelMd.copyWith(color: AppColors.white),
                ),
              ),
            ],
          );
        },
      ),
    );
  }

  Widget _buildSectionSaveButton({
    required String sectionKey,
    required String label,
    required Future<void> Function() onSave,
  }) {
    final isSavingThis = _savingSection == sectionKey;
    return ElevatedButton.icon(
      onPressed: _savingSection != null || _isLoading ? null : () => onSave(),
      icon: isSavingThis
          ? const SizedBox(
              width: 14,
              height: 14,
              child: CircularProgressIndicator(strokeWidth: 2, color: Colors.white),
            )
          : const Icon(Icons.check_circle_outline_rounded, size: 16),
      label: Text(label, style: const TextStyle(fontSize: 12.5, fontWeight: FontWeight.bold)),
      style: ElevatedButton.styleFrom(
        backgroundColor: const Color(0xFF0D9488),
        foregroundColor: Colors.white,
        padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 8),
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(8)),
        elevation: 0,
      ),
    );
  }

  Future<void> _saveBasicInfoOnly() async {
    final isAr = context.isArabic;
    if (_nameArCtrl.text.trim().isEmpty || _nameEnCtrl.text.trim().isEmpty) {
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text(isAr ? 'يرجى إدخال اسم المعهد بالعربي والإنجليزي' : 'Please enter institute name in Arabic and English'),
          backgroundColor: AppColors.coral,
        ),
      );
      return;
    }

    setState(() => _savingSection = 'basic');
    try {
      final repo = ref.read(institutesRepositoryProvider);
      final storageService = ref.read(storageServiceProvider);

      String? uploadedLogo;
      if (_logoData != null) {
        uploadedLogo = await storageService.uploadPickedImage(_logoData!, 'institutes/logos');
        _existingLogoUrl = uploadedLogo;
        _logoData = null;
      }

      final Map<String, dynamic> data = {
        'nameAr': _nameArCtrl.text.trim(),
        'nameEn': _nameEnCtrl.text.trim(),
        'code': _codeCtrl.text.trim().replaceAll(RegExp(r'[\s\-_]'), '').toUpperCase(),
        'countryId': _selectedCountry,
        'currency': _selectedCurrency,
        'currencySymbol': _getCurrencySymbol(_selectedCurrency),
        'cityAr': _cityArCtrl.text.trim(),
        'cityEn': _cityEnCtrl.text.trim(),
        'rating': double.tryParse(_ratingCtrl.text.trim()) ?? widget.institute.rating,
        'studentsCount': int.tryParse(_studentsCountCtrl.text.trim()) ?? widget.institute.studentsCount,
        'overviewAr': _overviewArCtrl.text.trim(),
        'overviewEn': _overviewEnCtrl.text.trim(),
        'aboutAr': _aboutArCtrl.text.trim(),
        'aboutEn': _aboutEnCtrl.text.trim(),
      };
      if (uploadedLogo != null) {
        data['logoUrl'] = uploadedLogo;
      }

      await repo.updateInstituteFields(widget.institute.id, data);
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text(isAr ? 'تم حفظ البيانات الأساسية للمعهد بنجاح' : 'Basic info saved successfully'),
            backgroundColor: Colors.green.shade700,
          ),
        );
      }
    } catch (e) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text('Error: $e'), backgroundColor: AppColors.coral),
        );
      }
    } finally {
      if (mounted) setState(() => _savingSection = null);
    }
  }

  Future<void> _saveAdditionalSectionsOnly() async {
    final isAr = context.isArabic;
    setState(() => _savingSection = 'additional');
    try {
      final repo = ref.read(institutesRepositoryProvider);
      await repo.updateInstituteFields(widget.institute.id, {
        'additionalSections': _additionalSections.map((s) => s.toMap()).toList(),
      });
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text(isAr ? 'تم حفظ المعلومات الإضافية بنجاح' : 'Additional sections saved successfully'),
            backgroundColor: Colors.green.shade700,
          ),
        );
      }
    } catch (e) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text('Error: $e'), backgroundColor: AppColors.coral),
        );
      }
    } finally {
      if (mounted) setState(() => _savingSection = null);
    }
  }

  Future<void> _saveCoursesOnly() async {
    final isAr = context.isArabic;
    setState(() => _savingSection = 'courses');
    try {
      double minPrice = 0;
      if (_courses.isNotEmpty) {
        double currentMin = double.infinity;
        for (var c in _courses) {
          for (var opt in c.durationOptions) {
            for (var r in opt.rules) {
              for (var p in r.prices.values) {
                if (p < currentMin) currentMin = p;
              }
            }
          }
        }
        minPrice = currentMin == double.infinity ? 0 : currentMin;
      }

      final repo = ref.read(institutesRepositoryProvider);
      await repo.updateInstituteFields(widget.institute.id, {
        'courses': _courses.map((c) => c.toMap()).toList(),
        'pricePerMonth': minPrice,
      });
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text(isAr ? 'تم حفظ الدورات والأسعار بنجاح' : 'Courses saved successfully'),
            backgroundColor: Colors.green.shade700,
          ),
        );
      }
    } catch (e) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text('Error: $e'), backgroundColor: AppColors.coral),
        );
      }
    } finally {
      if (mounted) setState(() => _savingSection = null);
    }
  }

  Future<void> _saveHousingOnly() async {
    final isAr = context.isArabic;
    setState(() => _savingSection = 'housing');
    try {
      final repo = ref.read(institutesRepositoryProvider);
      await repo.updateInstituteFields(widget.institute.id, {
        'housingOptions': _housingOptions.map((h) => h.toMap()).toList(),
      });
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text(isAr ? 'تم حفظ خيارات السكن بنجاح' : 'Housing options saved successfully'),
            backgroundColor: Colors.green.shade700,
          ),
        );
      }
    } catch (e) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text('Error: $e'), backgroundColor: AppColors.coral),
        );
      }
    } finally {
      if (mounted) setState(() => _savingSection = null);
    }
  }

  Future<void> _saveServicesOnly() async {
    final isAr = context.isArabic;
    setState(() => _savingSection = 'services');
    try {
      final repo = ref.read(institutesRepositoryProvider);
      await repo.updateInstituteFields(widget.institute.id, {
        'providedServiceIds': _selectedServiceIds,
      });
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text(isAr ? 'تم حفظ الخدمات الإضافية بنجاح' : 'Services saved successfully'),
            backgroundColor: Colors.green.shade700,
          ),
        );
      }
    } catch (e) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text('Error: $e'), backgroundColor: AppColors.coral),
        );
      }
    } finally {
      if (mounted) setState(() => _savingSection = null);
    }
  }

  Future<void> _saveBankDetailsOnly() async {
    final isAr = context.isArabic;
    setState(() => _savingSection = 'bank');
    try {
      final repo = ref.read(institutesRepositoryProvider);
      await repo.updateInstituteFields(widget.institute.id, {
        'bankDetails': _bankDetails?.toMap(),
      });
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text(isAr ? 'تم حفظ بيانات الحساب البنكي والدفع بنجاح' : 'Bank & payment details saved successfully'),
            backgroundColor: Colors.green.shade700,
          ),
        );
      }
    } catch (e) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text('Error: $e'), backgroundColor: AppColors.coral),
        );
      }
    } finally {
      if (mounted) setState(() => _savingSection = null);
    }
  }

  Future<void> _saveGalleryOnly() async {
    final isAr = context.isArabic;
    setState(() => _savingSection = 'gallery');
    try {
      final storageService = ref.read(storageServiceProvider);
      final repo = ref.read(institutesRepositoryProvider);

      List<String> imageUrls = List.from(_existingImageUrls);
      for (var file in _imageFiles) {
        final url = await storageService.uploadPickedImage(file, 'institutes/gallery');
        imageUrls.add(url);
      }
      _existingImageUrls = imageUrls;
      _imageFiles.clear();

      await repo.updateInstituteFields(widget.institute.id, {
        'imageUrls': imageUrls,
      });
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text(isAr ? 'تم حفظ معرض صور المعهد بنجاح' : 'Gallery photos saved successfully'),
            backgroundColor: Colors.green.shade700,
          ),
        );
      }
    } catch (e) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text('Error: $e'), backgroundColor: AppColors.coral),
        );
      }
    } finally {
      if (mounted) setState(() => _savingSection = null);
    }
  }

  Future<void> _saveInstitute() async {
    final isAr = context.isArabic;
    if (!_formKey.currentState!.validate()) return;
    if (_logoData == null && (_existingLogoUrl == null || _existingLogoUrl!.isEmpty)) {
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text(isAr ? 'الرجاء اختيار صورة أيقونة / شعار المعهد أولاً' : 'Please select the institute logo/icon first'),
          backgroundColor: AppColors.coral,
        ),
      );
      return;
    }

    setState(() => _isLoading = true);

    try {
      final storageService = ref.read(storageServiceProvider);
      final repo = ref.read(institutesRepositoryProvider);

      // Handle Logo Upload
      String logoUrl = _existingLogoUrl ?? '';
      if (_logoData != null) {
        logoUrl = await storageService.uploadPickedImage(_logoData!, 'institutes/logos');
      }

      // Handle Gallery Images Upload
      List<String> imageUrls = List.from(_existingImageUrls);
      for (var file in _imageFiles) {
        final url = await storageService.uploadPickedImage(file, 'institutes/gallery');
        imageUrls.add(url);
      }
      if (imageUrls.isEmpty) {
        imageUrls.add(logoUrl);
      }

      double minPrice = 0;
      if (_courses.isNotEmpty) {
        double currentMin = double.infinity;
        for (var c in _courses) {
          for (var opt in c.durationOptions) {
            for (var r in opt.rules) {
              for (var p in r.prices.values) {
                if (p < currentMin) currentMin = p;
              }
            }
          }
        }
        minPrice = currentMin == double.infinity ? 0 : currentMin;
      }

      // Create updated model
      final institute = InstituteModel(
        id: widget.institute.id, // Keep existing ID
        countryId: _selectedCountry,
        isActive: (ref.read(countriesStreamProvider).valueOrNull?.where((c) => c.id == _selectedCountry).firstOrNull?.isActive ?? true) ? widget.institute.isActive : false,
        code: _codeCtrl.text.trim().replaceAll(RegExp(r'[\s\-_]'), '').toUpperCase(),
        nameAr: _nameArCtrl.text.trim(),
        nameEn: _nameEnCtrl.text.trim(),
        cityAr: _cityArCtrl.text.trim(),
        cityEn: _cityEnCtrl.text.trim(),
        logoUrl: logoUrl,
        imageUrls: imageUrls,
        overviewAr: _overviewArCtrl.text.trim(),
        overviewEn: _overviewEnCtrl.text.trim(),
        aboutAr: _aboutArCtrl.text.trim(),
        aboutEn: _aboutEnCtrl.text.trim(),
        additionalSections: _additionalSections,
        pricePerMonth: minPrice,
        rating: double.tryParse(_ratingCtrl.text.trim()) ?? widget.institute.rating,
        studentsCount: int.tryParse(_studentsCountCtrl.text.trim()) ?? widget.institute.studentsCount,
        currency: _selectedCurrency,
        currencySymbol: _getCurrencySymbol(_selectedCurrency),
        courses: _courses,
        housingOptions: _housingOptions,
        providedServiceIds: _selectedServiceIds,
        contacts: widget.institute.contacts,
        bankDetails: _bankDetails,
      );

      // Save to Firestore
      await repo.updateInstitute(institute);
      
      if (mounted) {
        context.pop();
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text(isAr ? 'تم حفظ التعديلات بنجاح' : 'Updated successfully'),
            backgroundColor: !institute.isActive ? Colors.amber.shade800 : Colors.green.shade700,
          ),
        );
      }
    } catch (e) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text('Error: $e'), backgroundColor: AppColors.coral),
        );
      }
    } finally {
      if (mounted) setState(() => _isLoading = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final countriesAsync = ref.watch(countriesStreamProvider);
    final isAr = context.isArabic;
    final hasLogo = _logoData != null || (_existingLogoUrl != null && _existingLogoUrl!.isNotEmpty);
    
    return Scaffold(
      backgroundColor: AppColors.offWhite,
      appBar: AppBar(
        title: Text(isAr ? 'تعديل المعهد' : 'Edit Institute'),
        backgroundColor: AppColors.navy,
        foregroundColor: AppColors.white,
      ),
      body: Stack(
        children: [
          SingleChildScrollView(
            padding: EdgeInsets.all(AppDimens.s6),
            child: Form(
              key: _formKey,
              child: GlassCard(
                child: Padding(
                  padding: EdgeInsets.all(AppDimens.s6),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      // ─── Basic Information Section Header ────────────────
                      Container(
                        padding: EdgeInsets.symmetric(vertical: AppDimens.s3, horizontal: AppDimens.s4),
                        margin: EdgeInsets.only(bottom: AppDimens.s4),
                        decoration: BoxDecoration(
                          color: AppColors.lavenderLight.withAlpha(128),
                          borderRadius: AppDimens.bRadiusLg,
                          border: Border.all(color: AppColors.lavender),
                        ),
                        child: Row(
                          children: [
                            const Icon(Icons.info_outline_rounded, color: AppColors.navy, size: 20),
                            SizedBox(width: AppDimens.s2),
                            Expanded(
                              child: Text(
                                isAr ? 'البيانات الأساسية للمعهد' : 'Basic Institute Information',
                                style: AppTextStyles.h4.copyWith(color: AppColors.navy),
                              ),
                            ),
                            _buildSectionSaveButton(
                              sectionKey: 'basic',
                              label: isAr ? 'حفظ البيانات الأساسية' : 'Save Basic Info',
                              onSave: _saveBasicInfoOnly,
                            ),
                          ],
                        ),
                      ),

                      // ─── Logo Picker (Required) ──────────────────────────
                      Text(
                        isAr ? 'أيقونة / شعار المعهد (مطلوب):' : 'Institute Logo / Icon (Required):',
                        style: TextStyle(fontWeight: FontWeight.bold, fontSize: 14.sp, color: AppColors.navy),
                      ),
                      SizedBox(height: AppDimens.s2),
                      Center(
                        child: GestureDetector(
                          onTap: _pickLogo,
                          child: Container(
                            width: AppDimens.logoPickerSize,
                            height: AppDimens.logoPickerSize,
                            decoration: BoxDecoration(
                              color: AppColors.lavender.withAlpha(40),
                              borderRadius: AppDimens.bRadiusXl,
                              border: Border.all(color: hasLogo ? AppColors.coral : AppColors.navy, width: 2.r),
                            ),
                            child: ClipRRect(
                              borderRadius: AppDimens.bRadiusXl,
                              child: !hasLogo
                                  ? Column(
                                      mainAxisAlignment: MainAxisAlignment.center,
                                      children: [
                                        Icon(Icons.add_a_photo_rounded, size: AppDimens.iconLg, color: AppColors.navy),
                                        SizedBox(height: AppDimens.s1_5),
                                        Text(isAr ? 'اختيار الأيقونة' : 'Select Logo', style: TextStyle(fontSize: 12.sp, fontWeight: FontWeight.bold)),
                                      ],
                                    )
                                  : Stack(
                                      fit: StackFit.expand,
                                      children: [
                                        if (_logoData != null)
                                          Image.memory(_logoData!.bytes, fit: BoxFit.cover)
                                        else if (_existingLogoUrl != null && _existingLogoUrl!.isNotEmpty)
                                          Image.network(
                                            _existingLogoUrl!,
                                            fit: BoxFit.cover,
                                            errorBuilder: (ctx, err, stack) => const Center(
                                              child: Icon(Icons.broken_image_rounded, color: AppColors.grey500),
                                            ),
                                          ),
                                        Positioned(
                                          top: AppDimens.s1,
                                          right: AppDimens.s1,
                                          child: GestureDetector(
                                            onTap: _removeLogo,
                                            child: Container(
                                              padding: EdgeInsets.all(AppDimens.s1),
                                              decoration: const BoxDecoration(color: Colors.black54, shape: BoxShape.circle),
                                              child: Icon(Icons.close, color: Colors.white, size: AppDimens.iconXs),
                                            ),
                                          ),
                                        ),
                                      ],
                                    ),
                            ),
                          ),
                        ),
                      ),
                      SizedBox(height: AppDimens.s6),
                      
                      // ─── Form Fields ──────────────────────────────────────
                      TextFormField(
                        controller: _nameArCtrl,
                        decoration: InputDecoration(labelText: isAr ? 'الاسم (عربي)' : 'Name (Arabic)'),
                        validator: (v) => v!.isEmpty ? (isAr ? 'مطلوب' : 'Required') : null,
                      ),
                      SizedBox(height: AppDimens.s4),
                      TextFormField(
                        controller: _nameEnCtrl,
                        decoration: InputDecoration(
                          labelText: isAr ? 'الاسم (إنجليزي)' : 'Name (English)',
                          suffixIcon: _nameTranslate.buildSuffixIcon(),
                        ),
                        validator: (v) => v!.isEmpty ? (isAr ? 'مطلوب' : 'Required') : null,
                      ),
                      SizedBox(height: AppDimens.s4),
                      TextFormField(
                        controller: _codeCtrl,
                        textCapitalization: TextCapitalization.characters,
                        decoration: InputDecoration(
                          labelText: isAr ? 'رمز المعهد (كود المعهد في الفاتورة)' : 'Institute Code (Used in Invoice ID)',
                          helperText: isAr
                              ? 'كود المعهد المستخدم في رقم الفاتورة بدون مسافات أو شرطات (مثال: BER)'
                              : 'Institute code used in Invoice ID with no dashes or spaces (e.g. BER)',
                          prefixIcon: const Icon(Icons.tag_rounded, color: AppColors.navy),
                        ),
                      ),
                      SizedBox(height: AppDimens.s4),
                      countriesAsync.when(
                        data: (countries) {
                          final selectedCountryObj = countries.where((c) => c.id == _selectedCountry).firstOrNull;
                          final isSelectedCountryDisabled = selectedCountryObj != null && !selectedCountryObj.isActive;

                          return Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              DropdownButtonFormField<String>(
                          initialValue: _selectedCountry.isNotEmpty ? _selectedCountry : null,
                          decoration: InputDecoration(
                            labelText: isAr ? 'الدولة' : 'Country',
                            prefixIcon: const Icon(Icons.public_rounded, color: AppColors.navy),
                          ),
                          items: countries.map((c) => DropdownMenuItem(
                            value: c.id,
                            child: Row(
                              mainAxisSize: MainAxisSize.min,
                              children: [
                                Text(c.flag, style: const TextStyle(fontSize: 18)),
                                const SizedBox(width: 8),
                                Text(c.localizedName(isAr ? 'ar' : 'en'), style: const TextStyle(fontWeight: FontWeight.w600)),
                                if (!c.isActive) ...[
                                  const SizedBox(width: 8),
                                  Container(
                                    padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 2),
                                    decoration: BoxDecoration(
                                      color: Colors.amber.shade100,
                                      borderRadius: BorderRadius.circular(4),
                                      border: Border.all(color: Colors.amber.shade400),
                                    ),
                                    child: Text(
                                      isAr ? 'معطلة' : 'Disabled',
                                      style: TextStyle(color: Colors.amber.shade900, fontSize: 11, fontWeight: FontWeight.bold),
                                    ),
                                  ),
                                ],
                              ],
                            ),
                          )).toList(),
                          onChanged: (v) => setState(() => _selectedCountry = v ?? ''),
                          validator: (v) => v == null ? (isAr ? 'مطلوب' : 'Required') : null,
                        ),
                        if (isSelectedCountryDisabled) ...[
                          const SizedBox(height: 8),
                          Container(
                            padding: const EdgeInsets.all(10),
                            decoration: BoxDecoration(
                              color: const Color(0xFFFFFBEB),
                              border: Border.all(color: const Color(0xFFFDE68A)),
                              borderRadius: BorderRadius.circular(8),
                            ),
                            child: Row(
                              children: [
                                const Icon(Icons.warning_amber_rounded, color: Color(0xFFD97706), size: 20),
                                const SizedBox(width: 8),
                                Expanded(
                                  child: Text(
                                    isAr
                                        ? 'تنبيه: دولة (${selectedCountryObj.nameAr}) معطلة حالياً. هذا المعهد بحالة (غير مفعل) تلقائياً ولن يظهر للمستخدمين حتى يتم تفعيل الدولة.'
                                        : 'Notice: (${selectedCountryObj.nameEn}) is currently disabled. This institute is saved as Inactive automatically.',
                                    style: const TextStyle(color: Color(0xFF92400E), fontSize: 12, height: 1.4),
                                  ),
                                ),
                              ],
                            ),
                          ),
                        ],
                      ],
                    );
                  },
                        loading: () => const Center(child: CircularProgressIndicator()),
                        error: (e, _) => Text(isAr ? 'خطأ في تحميل الدول' : 'Error loading countries'),
                      ),

                      SizedBox(height: AppDimens.s4),
                      Builder(
                        builder: (context) {
                          final normCur = _selectedCurrency == 'Peso' ? 'PHP' : (_selectedCurrency == 'R' ? 'ZAR' : (_selectedCurrency == 'MYR' ? 'RM' : _selectedCurrency));
                          final itemsList = List<Map<String, String>>.from(_availableCurrencies);
                          if (normCur.isNotEmpty && !itemsList.any((c) => c['code'] == normCur)) {
                            itemsList.insert(0, {
                              'code': normCur,
                              'nameAr': '$normCur (عملة المعهد)',
                              'nameEn': '$normCur (Institute Currency)',
                              'symbol': normCur,
                            });
                          }
                          final effectiveVal = itemsList.any((c) => c['code'] == normCur) ? normCur : itemsList.first['code']!;

                          return DropdownButtonFormField<String>(
                            initialValue: effectiveVal,
                            decoration: InputDecoration(
                              labelText: isAr ? 'عملة المعهد (عملة الفاتورة الرسمية)' : 'Institute Currency (Official Invoice Currency)',
                              helperText: isAr
                                  ? 'سيتم إصدار الفاتورة الرسمية (نسخة المعهد والطالب) بهذه العملة المحددة'
                                  : 'Official invoices (both institute & student copies) will be issued in this currency',
                              prefixIcon: const Icon(Icons.payments_outlined, color: AppColors.navy),
                            ),
                            items: itemsList.map((c) => DropdownMenuItem(
                              value: c['code'],
                              child: Text(isAr ? c['nameAr']! : c['nameEn']!, style: const TextStyle(fontWeight: FontWeight.w600)),
                            )).toList(),
                            onChanged: (v) => setState(() => _selectedCurrency = v ?? 'RM'),
                          );
                        },
                      ),

                      SizedBox(height: AppDimens.s4),
                      Row(
                        children: [
                          Expanded(child: TextFormField(controller: _cityArCtrl, decoration: InputDecoration(labelText: isAr ? 'المدينة (عربي)' : 'City (Arabic)'))),
                          SizedBox(width: AppDimens.s4),
                          Expanded(
                            child: TextFormField(
                              controller: _cityEnCtrl,
                              decoration: InputDecoration(
                                labelText: isAr ? 'المدينة (إنجليزي)' : 'City (English)',
                                suffixIcon: _cityTranslate.buildSuffixIcon(),
                              ),
                            ),
                          ),
                        ],
                      ),
                      SizedBox(height: AppDimens.s4),
                      Row(
                        children: [
                          Expanded(
                            child: TextFormField(
                              controller: _ratingCtrl,
                              decoration: InputDecoration(
                                labelText: isAr ? 'التقييم (من 5)' : 'Rating (out of 5)',
                                prefixIcon: const Icon(Icons.star_rounded, color: Colors.amber),
                              ),
                              keyboardType: const TextInputType.numberWithOptions(decimal: true),
                            ),
                          ),
                          SizedBox(width: AppDimens.s4),
                          Expanded(
                            child: TextFormField(
                              controller: _studentsCountCtrl,
                              decoration: InputDecoration(
                                labelText: isAr ? 'عدد الطلاب بالمعهد' : 'Students Count',
                                hintText: '0',
                                prefixIcon: const Icon(Icons.people_alt_rounded),
                              ),
                              keyboardType: TextInputType.number,
                            ),
                          ),
                        ],
                      ),

                      SizedBox(height: AppDimens.s4),
                      TextFormField(
                        controller: _overviewArCtrl,
                        decoration: InputDecoration(labelText: isAr ? 'نبذة (عربي)' : 'Overview (Arabic)'),
                        maxLines: 3,
                      ),
                      SizedBox(height: AppDimens.s4),
                      TextFormField(
                        controller: _overviewEnCtrl,
                        decoration: InputDecoration(
                          labelText: isAr ? 'نبذة (إنجليزي)' : 'Overview (English)',
                          suffixIcon: _overviewTranslate.buildSuffixIcon(),
                        ),
                        maxLines: 3,
                      ),
                      SizedBox(height: AppDimens.s4),
                      TextFormField(
                        controller: _aboutArCtrl,
                        decoration: InputDecoration(labelText: isAr ? 'عن المعهد (عربي)' : 'About Institute (Arabic)'),
                        maxLines: 3,
                      ),
                      SizedBox(height: AppDimens.s4),
                      TextFormField(
                        controller: _aboutEnCtrl,
                        decoration: InputDecoration(
                          labelText: isAr ? 'عن المعهد (إنجليزي)' : 'About Institute (English)',
                          suffixIcon: _aboutTranslate.buildSuffixIcon(),
                        ),
                        maxLines: 3,
                      ),
                      SizedBox(height: AppDimens.s6),

                      // ─── Additional Sections ─────────────────────────────
                      Row(
                        children: [
                          Expanded(
                            child: Text(isAr ? 'معلومات إضافية' : 'Additional Information', style: AppTextStyles.h3),
                          ),
                          _buildSectionSaveButton(
                            sectionKey: 'additional',
                            label: isAr ? 'حفظ هذا القسم' : 'Save Section',
                            onSave: _saveAdditionalSectionsOnly,
                          ),
                          SizedBox(width: AppDimens.s2),
                          TextButton.icon(
                            onPressed: () => _showAddSectionDialog(context),
                            icon: const Icon(Icons.add, color: AppColors.coral),
                            label: Text(isAr ? 'إضافة حقل' : 'Add Field', style: const TextStyle(color: AppColors.coral)),
                          ),
                        ],
                      ),
                      if (_additionalSections.isEmpty)
                        Text(isAr ? 'لا يوجد معلومات إضافية' : 'No additional information added', style: const TextStyle(color: AppColors.grey400)),
                      ...List.generate(_additionalSections.length, (idx) {
                        final sec = _additionalSections[idx];
                        return Container(
                          margin: EdgeInsets.only(bottom: AppDimens.s2),
                          decoration: BoxDecoration(border: Border.all(color: AppColors.grey200), borderRadius: AppDimens.bRadiusLg),
                          child: ListTile(
                            title: Text(isAr ? sec.titleAr : sec.titleEn, style: AppTextStyles.labelLg.copyWith(color: AppColors.navy)),
                            subtitle: Text(isAr ? sec.contentAr : sec.contentEn, maxLines: 2, overflow: TextOverflow.ellipsis),
                            trailing: Row(
                              mainAxisSize: MainAxisSize.min,
                              children: [
                                IconButton(icon: const Icon(Icons.edit_outlined, color: AppColors.navy), onPressed: () => _showAddSectionDialog(context, sectionToEdit: sec, indexToEdit: idx)),
                                IconButton(icon: const Icon(Icons.delete_outline, color: AppColors.coral), onPressed: () => setState(() => _additionalSections.removeAt(idx))),
                              ],
                            ),
                          ),
                        );
                      }),
                      SizedBox(height: AppDimens.s6),

                      // ─── Courses Section ──────────────────────────────────
                      Row(
                        children: [
                          Expanded(
                            child: Text(isAr ? 'الدورات المتاحة' : 'Courses', style: AppTextStyles.h3),
                          ),
                          _buildSectionSaveButton(
                            sectionKey: 'courses',
                            label: isAr ? 'حفظ الدورات فقط' : 'Save Courses',
                            onSave: _saveCoursesOnly,
                          ),
                          SizedBox(width: AppDimens.s2),
                          TextButton.icon(
                            onPressed: () {
                              countriesAsync.whenData((countries) {
                                _showAddCourseDialog(countries);
                              });
                            },
                            icon: const Icon(Icons.add),
                            label: Text(isAr ? 'إضافة دورة' : 'Add Course'),
                          ),
                        ],
                      ),
                      if (_courses.isNotEmpty)
                        ListView.builder(
                          shrinkWrap: true,
                          physics: const NeverScrollableScrollPhysics(),
                          itemCount: _courses.length,
                          itemBuilder: (ctx, i) {
                            final c = _courses[i];
                            return Card(
                              margin: EdgeInsets.only(bottom: AppDimens.s2),
                              child: ListTile(
                                title: Text(c.localizedName(isAr ? 'ar' : 'en')),
                                subtitle: Text('${c.durationOptions.length} ${isAr ? 'خيارات مدة | العملات:' : 'Duration Options | Currencies:'} ${c.supportedCurrencies.join(', ')}'),
                                trailing: Row(
                                  mainAxisSize: MainAxisSize.min,
                                  children: [
                                    IconButton(
                                      icon: const Icon(Icons.edit_outlined, color: AppColors.navy),
                                      onPressed: () {
                                        countriesAsync.whenData((countries) => _showAddCourseDialog(countries, courseToEdit: c, indexToEdit: i));
                                      },
                                    ),
                                    IconButton(
                                      icon: const Icon(Icons.delete_outline, color: AppColors.coral),
                                      onPressed: () => setState(() => _courses.removeAt(i)),
                                    ),
                                  ],
                                ),
                              ),
                            );
                          },
                        ),

                      SizedBox(height: AppDimens.s6),

                      // ─── Housing Section ──────────────────────────────────
                      Row(
                        children: [
                          Expanded(
                            child: Text(isAr ? 'خيارات السكن' : 'Housing Options', style: AppTextStyles.h3),
                          ),
                          _buildSectionSaveButton(
                            sectionKey: 'housing',
                            label: isAr ? 'حفظ السكن فقط' : 'Save Housing',
                            onSave: _saveHousingOnly,
                          ),
                          SizedBox(width: AppDimens.s2),
                          TextButton.icon(
                            onPressed: _showAddHousingDialog,
                            icon: const Icon(Icons.add),
                            label: Text(isAr ? 'إضافة سكن' : 'Add Housing'),
                          ),
                        ],
                      ),
                      if (_housingOptions.isNotEmpty)
                        ListView.builder(
                          shrinkWrap: true,
                          physics: const NeverScrollableScrollPhysics(),
                          itemCount: _housingOptions.length,
                          itemBuilder: (ctx, i) {
                            final h = _housingOptions[i];
                            return Card(
                              margin: EdgeInsets.only(bottom: AppDimens.s2),
                              child: ListTile(
                                title: Text(h.localizedName(isAr ? 'ar' : 'en')),
                                subtitle: Text('${isAr ? 'يبدأ من' : 'Starting from'} ${h.priceFrom} ${h.currency}'),
                                trailing: Row(
                                  mainAxisSize: MainAxisSize.min,
                                  children: [
                                    IconButton(
                                      icon: const Icon(Icons.edit_outlined, color: AppColors.navy),
                                      onPressed: () => _showAddHousingDialog(housingToEdit: h, indexToEdit: i),
                                    ),
                                    IconButton(
                                      icon: const Icon(Icons.delete_outline, color: AppColors.coral),
                                      onPressed: () => setState(() => _housingOptions.removeAt(i)),
                                    ),
                                  ],
                                ),
                              ),
                            );
                          },
                        ),
                      SizedBox(height: AppDimens.s6),

                      // ─── Services Section ─────────────────────────────────
                      Row(
                        children: [
                          Expanded(
                            child: Text(isAr ? 'الخدمات الإضافية' : 'Additional Services', style: AppTextStyles.h3),
                          ),
                          _buildSectionSaveButton(
                            sectionKey: 'services',
                            label: isAr ? 'حفظ الخدمات فقط' : 'Save Services',
                            onSave: _saveServicesOnly,
                          ),
                        ],
                      ),
                      SizedBox(height: AppDimens.s4),
                      Consumer(
                        builder: (ctx, ref, child) {
                          final servicesAsync = ref.watch(servicesStreamProvider);
                          return servicesAsync.when(
                            data: (services) {
                              if (services.isEmpty) return Text(isAr ? 'لا توجد خدمات متاحة' : 'No services available');
                              return Wrap(
                                spacing: 16,
                                runSpacing: 8,
                                children: services.map((s) {
                                  final isSelected = _selectedServiceIds.contains(s.id);
                                  return Row(
                                    mainAxisSize: MainAxisSize.min,
                                    children: [
                                      Checkbox(
                                        value: isSelected,
                                        onChanged: (val) {
                                          setState(() {
                                            if (val == true) {
                                              _selectedServiceIds.add(s.id);
                                            } else {
                                              _selectedServiceIds.remove(s.id);
                                            }
                                          });
                                        },
                                      ),
                                      Text(s.localizedName(isAr ? 'ar' : 'en')),
                                    ],
                                  );
                                }).toList(),
                              );
                            },
                            loading: () => const CircularProgressIndicator(),
                            error: (e, _) => Text(isAr ? 'خطأ في تحميل الخدمات' : 'Error loading services'),
                          );
                        },
                      ),
                      SizedBox(height: AppDimens.s6),

                      // ─── Bank Details & Payment Methods Section (15 fields) ───
                      Container(
                        padding: EdgeInsets.symmetric(vertical: AppDimens.s2, horizontal: AppDimens.s4),
                        margin: EdgeInsets.only(bottom: AppDimens.s3),
                        decoration: BoxDecoration(
                          color: AppColors.lavenderLight.withAlpha(128),
                          borderRadius: AppDimens.bRadiusLg,
                          border: Border.all(color: AppColors.lavender),
                        ),
                        child: Row(
                          children: [
                            const Icon(Icons.account_balance_wallet_rounded, color: AppColors.navy, size: 20),
                            SizedBox(width: AppDimens.s2),
                            Expanded(
                              child: Text(
                                isAr ? 'بيانات الحساب البنكي والدفع' : 'Bank & Payment Details',
                                style: AppTextStyles.h4.copyWith(color: AppColors.navy),
                              ),
                            ),
                            _buildSectionSaveButton(
                              sectionKey: 'bank',
                              label: isAr ? 'حفظ بيانات البنك والدفع' : 'Save Bank Details',
                              onSave: _saveBankDetailsOnly,
                            ),
                          ],
                        ),
                      ),
                      BankDetailsFormSection(
                        initialDetails: _bankDetails,
                        defaultInstituteName: _nameEnCtrl.text.isNotEmpty ? _nameEnCtrl.text : _nameArCtrl.text,
                        defaultCountry: _selectedCountry,
                        onChanged: (details) => _bankDetails = details,
                      ),
                      SizedBox(height: AppDimens.s6),

                      // ─── Gallery Images Section (Optional) ────────────────
                      Row(
                        children: [
                          Expanded(
                            child: Text(
                              isAr ? 'معرض صور المعهد (اختياري):' : 'Institute Photos Gallery (Optional):',
                              style: AppTextStyles.h3,
                            ),
                          ),
                          _buildSectionSaveButton(
                            sectionKey: 'gallery',
                            label: isAr ? 'حفظ الصور فقط' : 'Save Photos',
                            onSave: _saveGalleryOnly,
                          ),
                          SizedBox(width: AppDimens.s2),
                          TextButton.icon(
                            onPressed: _pickImages,
                            icon: Icon(Icons.add_photo_alternate_rounded, color: AppColors.coral, size: AppDimens.iconSm),
                            label: Text(isAr ? 'إضافة صور' : 'Add Photos', style: TextStyle(color: AppColors.coral, fontSize: 13.sp)),
                          ),
                        ],
                      ),
                      SizedBox(height: AppDimens.s2),
                      if (_existingImageUrls.isEmpty && _imageFiles.isEmpty)
                        Text(
                          isAr ? 'لم تتم إضافة صور للمعرض بعد (سيتم استخدام الأيقونة كصورة افتراضية).' : 'No gallery photos added yet (Logo will be used by default).',
                          style: TextStyle(color: AppColors.grey600, fontSize: 12.5.sp),
                        )
                      else
                        SizedBox(
                          height: AppDimens.galleryThumbSize,
                          child: ListView(
                            scrollDirection: Axis.horizontal,
                            children: [
                              // Existing Gallery Images
                              ..._existingImageUrls.asMap().entries.map((entry) {
                                final idx = entry.key;
                                final url = entry.value;
                                return Container(
                                  width: AppDimens.galleryThumbSize,
                                  margin: EdgeInsets.only(right: AppDimens.s3),
                                  decoration: BoxDecoration(
                                    borderRadius: AppDimens.bRadiusLg,
                                    color: AppColors.lavenderLight,
                                  ),
                                  child: ClipRRect(
                                    borderRadius: AppDimens.bRadiusLg,
                                    child: Stack(
                                      fit: StackFit.expand,
                                      children: [
                                        Image.network(
                                          url,
                                          fit: BoxFit.cover,
                                          errorBuilder: (ctx, err, stack) => const Center(
                                            child: Icon(Icons.broken_image_rounded, color: AppColors.grey500),
                                          ),
                                        ),
                                        Positioned(
                                          top: AppDimens.s1,
                                          right: AppDimens.s1,
                                          child: GestureDetector(
                                            onTap: () => _removeExistingImage(idx),
                                            child: Container(
                                              padding: EdgeInsets.all(AppDimens.s1),
                                              decoration: const BoxDecoration(
                                                color: Colors.black54,
                                                shape: BoxShape.circle,
                                              ),
                                              child: Icon(Icons.close, color: Colors.white, size: AppDimens.icon2xs),
                                            ),
                                          ),
                                        ),
                                      ],
                                    ),
                                  ),
                                );
                              }),
                              // New Picked Gallery Images
                              ..._imageFiles.asMap().entries.map((entry) {
                                final idx = entry.key;
                                final file = entry.value;
                                return Container(
                                  width: AppDimens.galleryThumbSize,
                                  margin: EdgeInsets.only(right: AppDimens.s3),
                                  decoration: BoxDecoration(
                                    borderRadius: AppDimens.bRadiusLg,
                                    image: DecorationImage(image: MemoryImage(file.bytes), fit: BoxFit.cover),
                                  ),
                                  child: Stack(
                                    children: [
                                      Positioned(
                                        top: AppDimens.s1,
                                        right: AppDimens.s1,
                                        child: GestureDetector(
                                          onTap: () => _removeNewImage(idx),
                                          child: Container(
                                            padding: EdgeInsets.all(AppDimens.s1),
                                            decoration: const BoxDecoration(
                                              color: Colors.black54,
                                              shape: BoxShape.circle,
                                            ),
                                            child: Icon(Icons.close, color: Colors.white, size: AppDimens.icon2xs),
                                          ),
                                        ),
                                      ),
                                    ],
                                  ),
                                );
                              }),
                            ],
                          ),
                        ),
                      SizedBox(height: AppDimens.s8),

                      // ─── Submit Button ────────────────────────────────────
                      SizedBox(
                        width: double.infinity,
                        child: AppPrimaryButton(
                          label: isAr ? 'حفظ التعديلات' : 'Save Changes',
                          onPressed: _isLoading ? null : _saveInstitute,
                        ),
                      ),
                    ],
                  ),
                ),
              ),
            ),
          ),
          if (_isLoading)
            Container(
              color: Colors.black54,
              child: const Center(child: CircularProgressIndicator()),
            ),
        ],
      ),
    );
  }
}
