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

class AddInstituteScreen extends ConsumerStatefulWidget {
  const AddInstituteScreen({super.key});

  @override
  ConsumerState<AddInstituteScreen> createState() => _AddInstituteScreenState();
}

class _AddInstituteScreenState extends ConsumerState<AddInstituteScreen> {
  final _formKey = GlobalKey<FormState>();
  final _nameArCtrl = TextEditingController();
  final _nameEnCtrl = TextEditingController();
  final _codeCtrl = TextEditingController();
  bool _userCustomizedCode = false;
  final _overviewArCtrl = TextEditingController();
  final _overviewEnCtrl = TextEditingController();
  final _cityArCtrl = TextEditingController();
  final _cityEnCtrl = TextEditingController();
  final _ratingCtrl = TextEditingController(text: '5.0');
  final _studentsCountCtrl = TextEditingController(text: '0');
  final _aboutArCtrl = TextEditingController();
  final _aboutEnCtrl = TextEditingController();
  
  String? _selectedCountry;
  String _selectedCurrency = 'RM';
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
  final List<PickedImageData> _imageFiles = [];
  final List<CourseModel> _courses = [];
  final List<HousingOption> _housingOptions = [];
  final List<InstituteSection> _additionalSections = [];
  final List<String> _selectedServiceIds = [];
  InstituteBankDetails? _bankDetails;
  bool _isLoading = false;

  late final AutoTranslateController _nameTranslate;
  late final AutoTranslateController _cityTranslate;
  late final AutoTranslateController _overviewTranslate;
  late final AutoTranslateController _aboutTranslate;

  @override
  void initState() {
    super.initState();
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

    _nameEnCtrl.addListener(() {
      if (!_userCustomizedCode) {
        final val = _nameEnCtrl.text.trim();
        if (val.isNotEmpty) {
          final clean = val.replaceAll(RegExp(r'[^a-zA-Z0-9]'), '').toUpperCase();
          _codeCtrl.text = clean.length > 6 ? clean.substring(0, 6) : clean;
        } else {
          _codeCtrl.text = '';
        }
      }
    });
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

  void _removeImage(int index) {
    setState(() {
      _imageFiles.removeAt(index);
    });
  }

  void _showAddCourseDialog(List<CountryModel> activeCountries, {CourseModel? courseToEdit, int? indexToEdit}) {
    showDialog(
      context: context,
      builder: (ctx) => CourseBuilderDialog(
        courseToEdit: courseToEdit,
        activeCountries: activeCountries,
        instituteCurrency: _selectedCurrency,
        onSave: (CourseModel newCourse) {
          setState(() {
            if (courseToEdit != null && indexToEdit != null) {
              _courses[indexToEdit] = newCourse;
            } else {
              _courses.add(newCourse);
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
                child: Text(context.isArabic ? 'إلغاء' : 'Cancel', style: TextStyle(color: AppColors.coral)),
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

  Future<void> _saveInstitute() async {
    final isAr = context.isArabic;
    if (!_formKey.currentState!.validate()) return;
    if (_logoData == null) {
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text(isAr ? 'الرجاء اختيار صورة أيقونة / شعار المعهد أولاً' : 'Please select the institute logo/icon first'),
          backgroundColor: AppColors.coral,
        ),
      );
      return;
    }
    if (_selectedCountry == null || _selectedCountry!.isEmpty) {
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text(isAr ? 'الرجاء اختيار الدولة' : 'Please select a country'),
          backgroundColor: AppColors.coral,
        ),
      );
      return;
    }

    setState(() => _isLoading = true);

    try {
      final storageService = ref.read(storageServiceProvider);
      final repo = ref.read(institutesRepositoryProvider);

      // Upload Logo
      final logoUrl = await storageService.uploadPickedImage(_logoData!, 'institutes/logos');

      // Upload Gallery Images (Optional)
      List<String> imageUrls = [];
      for (var file in _imageFiles) {
        final url = await storageService.uploadPickedImage(file, 'institutes/gallery');
        imageUrls.add(url);
      }
      if (imageUrls.isEmpty) {
        imageUrls.add(logoUrl);
      }

      // Calculate minPrice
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

      final countriesList = ref.read(countriesStreamProvider).valueOrNull ?? [];
      final selectedCountryObj = countriesList.where((c) => c.id == _selectedCountry).firstOrNull;
      final isCountryActive = selectedCountryObj?.isActive ?? true;

      final institute = InstituteModel(
        id: DateTime.now().millisecondsSinceEpoch.toString(),
        countryId: _selectedCountry ?? '',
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
        rating: double.tryParse(_ratingCtrl.text.trim()) ?? 5.0,
        studentsCount: int.tryParse(_studentsCountCtrl.text.trim()) ?? 0,
        currency: _selectedCurrency,
        currencySymbol: _getCurrencySymbol(_selectedCurrency),
        courses: _courses,
        housingOptions: _housingOptions,
        providedServiceIds: _selectedServiceIds,
        bankDetails: _bankDetails,
        isActive: isCountryActive,
      );

      await repo.addInstitute(institute);
      
      if (mounted) {
        context.pop();
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text(
              !isCountryActive
                  ? (isAr
                      ? 'تمت إضافة المعهد بحالة (غير مفعل) لأن دولة (${selectedCountryObj?.nameAr ?? ""}) معطلة حالياً.'
                      : 'Institute added as Inactive because country is currently disabled.')
                  : (isAr ? 'تمت إضافة المعهد بنجاح' : 'Institute added successfully'),
            ),
            backgroundColor: !isCountryActive ? Colors.amber.shade800 : Colors.green.shade700,
            duration: const Duration(seconds: 4),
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
    
    return Scaffold(
      backgroundColor: AppColors.offWhite,
      appBar: AppBar(
        title: Text(isAr ? 'إضافة معهد جديد' : 'Add New Institute'),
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
                      // Logo Picker (Required)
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
                              border: Border.all(color: _logoData != null ? AppColors.coral : AppColors.navy, width: 2.r),
                              image: _logoData != null ? DecorationImage(image: MemoryImage(_logoData!.bytes), fit: BoxFit.cover) : null,
                            ),
                            child: _logoData == null
                                ? Column(
                                    mainAxisAlignment: MainAxisAlignment.center,
                                    children: [
                                      Icon(Icons.add_a_photo_rounded, size: AppDimens.iconLg, color: AppColors.navy),
                                      SizedBox(height: AppDimens.s1_5),
                                      Text(isAr ? 'اختيار الأيقونة' : 'Select Logo', style: TextStyle(fontSize: 12.sp, fontWeight: FontWeight.bold)),
                                    ],
                                  )
                                : Stack(
                                    children: [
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
                      SizedBox(height: AppDimens.s6),
                      
                      // Form Fields
                      TextFormField(
                        controller: _nameArCtrl,
                        decoration: InputDecoration(labelText: context.isArabic ? 'الاسم (عربي)' : 'Name (Arabic)'),
                        validator: (v) => v!.isEmpty ? (context.isArabic ? 'مطلوب' : 'Required') : null,
                      ),
                      SizedBox(height: AppDimens.s4),
                      TextFormField(
                        controller: _nameEnCtrl,
                        decoration: InputDecoration(
                          labelText: context.isArabic ? 'الاسم (إنجليزي)' : 'Name (English)',
                          suffixIcon: _nameTranslate.buildSuffixIcon(),
                        ),
                        validator: (v) => v!.isEmpty ? (context.isArabic ? 'مطلوب' : 'Required') : null,
                      ),
                      SizedBox(height: AppDimens.s4),
                      TextFormField(
                        controller: _codeCtrl,
                        textCapitalization: TextCapitalization.characters,
                        decoration: InputDecoration(
                          labelText: context.isArabic ? 'رمز المعهد (كود المعهد في الفاتورة)' : 'Institute Code (Used in Invoice ID)',
                          helperText: context.isArabic
                              ? 'يتم توليده تلقائياً من اسم المعهد، ويمكنك تعديله لأي رمز تريده بدون مسافات أو شرطات (مثال: BER)'
                              : 'Auto-suggested from institute name, editable anytime (e.g. BER)',
                          prefixIcon: const Icon(Icons.tag_rounded, color: AppColors.navy),
                        ),
                        onChanged: (val) {
                          _userCustomizedCode = true;
                        },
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
                                decoration: InputDecoration(
                                  labelText: context.isArabic ? 'الدولة' : 'Country',
                                  prefixIcon: const Icon(Icons.public_rounded, color: AppColors.navy),
                                ),
                                items: countries.map((c) => DropdownMenuItem(
                                  value: c.id,
                                  child: Row(
                                    mainAxisSize: MainAxisSize.min,
                                    children: [
                                      Text(c.flag, style: const TextStyle(fontSize: 18)),
                                      const SizedBox(width: 8),
                                      Text(c.localizedName(context.isArabic ? 'ar' : 'en'), style: const TextStyle(fontWeight: FontWeight.w600)),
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
                                            context.isArabic ? 'معطلة' : 'Disabled',
                                            style: TextStyle(color: Colors.amber.shade900, fontSize: 11, fontWeight: FontWeight.bold),
                                          ),
                                        ),
                                      ],
                                    ],
                                  ),
                                )).toList(),
                                onChanged: (v) => setState(() => _selectedCountry = v),
                                validator: (v) => v == null ? (context.isArabic ? 'مطلوب' : 'Required') : null,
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
                                          context.isArabic
                                              ? 'تنبيه: دولة (${selectedCountryObj.nameAr}) معطلة حالياً. سيتم حفظ المعهد بحالة (غير مفعل) تلقائياً ولن يظهر للمستخدمين حتى يتم تفعيل الدولة.'
                                              : 'Notice: (${selectedCountryObj.nameEn}) is currently disabled. This institute will be saved as Inactive automatically.',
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
                        error: (e, _) => Text(context.isArabic ? 'خطأ في تحميل الدول' : 'Error loading countries'),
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
                              labelText: context.isArabic ? 'عملة المعهد (عملة الفاتورة الرسمية)' : 'Institute Currency (Official Invoice Currency)',
                              helperText: context.isArabic
                                  ? 'سيتم إصدار الفاتورة الرسمية (نسخة المعهد والطالب) بهذه العملة المحددة'
                                  : 'Official invoices (both institute & student copies) will be issued in this currency',
                              prefixIcon: const Icon(Icons.payments_outlined, color: AppColors.navy),
                            ),
                            items: itemsList.map((c) => DropdownMenuItem(
                              value: c['code'],
                              child: Text(context.isArabic ? c['nameAr']! : c['nameEn']!, style: const TextStyle(fontWeight: FontWeight.w600)),
                            )).toList(),
                            onChanged: (v) => setState(() => _selectedCurrency = v ?? 'RM'),
                          );
                        },
                      ),

                      SizedBox(height: AppDimens.s4),
                      Row(
                        children: [
                          Expanded(child: TextFormField(controller: _cityArCtrl, decoration: InputDecoration(labelText: context.isArabic ? 'المدينة (عربي)' : 'City (Arabic)'))),
                          SizedBox(width: AppDimens.s4),
                          Expanded(
                            child: TextFormField(
                              controller: _cityEnCtrl,
                              decoration: InputDecoration(
                                labelText: context.isArabic ? 'المدينة (إنجليزي)' : 'City (English)',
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
                                labelText: context.isArabic ? 'التقييم (من 5)' : 'Rating (out of 5)',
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
                                labelText: context.isArabic ? 'عدد الطلاب بالمعهد' : 'Students Count',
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
                        decoration: InputDecoration(labelText: context.isArabic ? 'نبذة (عربي)' : 'Overview (Arabic)'),
                        maxLines: 3,
                      ),
                      SizedBox(height: AppDimens.s4),
                      TextFormField(
                        controller: _overviewEnCtrl,
                        decoration: InputDecoration(
                          labelText: context.isArabic ? 'نبذة (إنجليزي)' : 'Overview (English)',
                          suffixIcon: _overviewTranslate.buildSuffixIcon(),
                        ),
                        maxLines: 3,
                      ),
                      SizedBox(height: AppDimens.s4),
                      TextFormField(
                        controller: _aboutArCtrl,
                        decoration: InputDecoration(labelText: context.isArabic ? 'عن المعهد (عربي)' : 'About Institute (Arabic)'),
                        maxLines: 3,
                      ),
                      SizedBox(height: AppDimens.s4),
                      TextFormField(
                        controller: _aboutEnCtrl,
                        decoration: InputDecoration(
                          labelText: context.isArabic ? 'عن المعهد (إنجليزي)' : 'About Institute (English)',
                          suffixIcon: _aboutTranslate.buildSuffixIcon(),
                        ),
                        maxLines: 3,
                      ),
                      SizedBox(height: AppDimens.s6),
                      // Additional Sections
                      Row(
                        mainAxisAlignment: MainAxisAlignment.spaceBetween,
                        children: [
                          Expanded(
                            child: Text(context.isArabic ? 'معلومات إضافية' : 'Additional Information', style: AppTextStyles.h3),
                          ),
                          TextButton.icon(
                            onPressed: () => _showAddSectionDialog(context),
                            icon: const Icon(Icons.add, color: AppColors.coral),
                            label: Text(context.isArabic ? 'إضافة حقل' : 'Add Field', style: const TextStyle(color: AppColors.coral)),
                          ),
                        ],
                      ),
                      if (_additionalSections.isEmpty)
                        Text(context.isArabic ? 'لا يوجد معلومات إضافية' : 'No additional information added', style: const TextStyle(color: AppColors.grey400)),
                      ...List.generate(_additionalSections.length, (idx) {
                        final sec = _additionalSections[idx];
                        return Container(
                          margin: EdgeInsets.only(bottom: AppDimens.s2),
                          decoration: BoxDecoration(border: Border.all(color: AppColors.grey200), borderRadius: AppDimens.bRadiusLg),
                          child: ListTile(
                            title: Text(context.isArabic ? sec.titleAr : sec.titleEn, style: AppTextStyles.labelLg.copyWith(color: AppColors.navy)),
                            subtitle: Text(context.isArabic ? sec.contentAr : sec.contentEn, maxLines: 2, overflow: TextOverflow.ellipsis),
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
                      // Courses Section
                      Row(
                        mainAxisAlignment: MainAxisAlignment.spaceBetween,
                        children: [
                          Expanded(
                            child: Text(context.isArabic ? 'الدورات المتاحة' : 'Courses', style: AppTextStyles.h3),
                          ),
                          TextButton.icon(
                            onPressed: () {
                              countriesAsync.whenData((countries) {
                                _showAddCourseDialog(countries);
                              });
                            },
                            icon: const Icon(Icons.add),
                            label: Text(context.isArabic ? 'إضافة دورة' : 'Add Course'),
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
                                title: Text(c.localizedName(context.isArabic ? 'ar' : 'en')),
                                subtitle: Text('${c.durationOptions.length} ${context.isArabic ? 'خيارات مدة | العملات:' : 'Duration Options | Currencies:'} ${c.supportedCurrencies.join(', ')}'),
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
                      // Housing Section
                      Row(
                        mainAxisAlignment: MainAxisAlignment.spaceBetween,
                        children: [
                          Expanded(
                            child: Text(context.isArabic ? 'خيارات السكن' : 'Housing Options', style: AppTextStyles.h3),
                          ),
                          TextButton.icon(
                            onPressed: _showAddHousingDialog,
                            icon: const Icon(Icons.add),
                            label: Text(context.isArabic ? 'إضافة سكن' : 'Add Housing'),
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
                                title: Text(h.localizedName(context.isArabic ? 'ar' : 'en')),
                                subtitle: Text('${context.isArabic ? 'يبدأ من' : 'Starting from'} ${h.priceFrom} ${h.currency}'),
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
                      // Services Section
                      Text(context.isArabic ? 'الخدمات الإضافية' : 'Additional Services', style: AppTextStyles.h3),
                      SizedBox(height: AppDimens.s4),
                      Consumer(
                        builder: (ctx, ref, child) {
                          final servicesAsync = ref.watch(servicesStreamProvider);
                          return servicesAsync.when(
                            data: (services) {
                              if (services.isEmpty) return Text(context.isArabic ? 'لا توجد خدمات متاحة' : 'No services available');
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
                                      Text(s.localizedName(context.isArabic ? 'ar' : 'en')),
                                    ],
                                  );
                                }).toList(),
                              );
                            },
                            loading: () => const CircularProgressIndicator(),
                            error: (e, _) => Text('Error loading services'),
                          );
                        },
                      ),
                      SizedBox(height: AppDimens.s6),
                      // Bank Details & Payment Methods Section (15 fields)
                      BankDetailsFormSection(
                        initialDetails: _bankDetails,
                        defaultInstituteName: _nameEnCtrl.text.isNotEmpty ? _nameEnCtrl.text : _nameArCtrl.text,
                        defaultCountry: _selectedCountry,
                        onChanged: (details) => _bankDetails = details,
                      ),
                      SizedBox(height: AppDimens.s6),
                      // Gallery Images Section (Optional)
                      Row(
                        mainAxisAlignment: MainAxisAlignment.spaceBetween,
                        children: [
                          Expanded(
                            child: Text(
                              isAr ? 'معرض صور المعهد (اختياري):' : 'Institute Photos Gallery (Optional):',
                              style: AppTextStyles.h3,
                            ),
                          ),
                          SizedBox(width: AppDimens.s2),
                          TextButton.icon(
                            onPressed: _pickImages,
                            icon: const Icon(Icons.add_photo_alternate_rounded, color: AppColors.coral),
                            label: Text(isAr ? 'إضافة صور' : 'Add Photos', style: const TextStyle(color: AppColors.coral)),
                          ),
                        ],
                      ),
                      SizedBox(height: AppDimens.s2),
                      if (_imageFiles.isEmpty)
                        Text(
                          isAr ? 'لم تتم إضافة صور للمعرض بعد (سيتم استخدام الأيقونة كصورة افتراضية).' : 'No gallery photos added yet (Logo will be used by default).',
                          style: TextStyle(color: AppColors.grey600, fontSize: 12.5.sp),
                        )
                      else
                        SizedBox(
                          height: AppDimens.galleryThumbSize,
                          child: ListView.builder(
                            scrollDirection: Axis.horizontal,
                            itemCount: _imageFiles.length,
                            itemBuilder: (ctx, idx) {
                              final file = _imageFiles[idx];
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
                                        onTap: () => _removeImage(idx),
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
                            },
                          ),
                        ),

                      SizedBox(height: AppDimens.s8),

                      SizedBox(
                        width: double.infinity,
                        child: AppPrimaryButton(
                          label: isAr ? 'إضافة المعهد' : 'Add Institute',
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
