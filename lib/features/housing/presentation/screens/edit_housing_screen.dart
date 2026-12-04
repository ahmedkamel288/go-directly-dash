import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:go_directly_dash/core/theme/theme.dart';
import 'package:go_directly_dash/core/localization/app_localizations.dart';
import 'package:go_directly_dash/shared/widgets/shared_widgets.dart';
import 'package:image_picker/image_picker.dart';
import 'package:go_directly_dash/features/institutes/data/models/institute_model.dart';
import 'package:go_directly_dash/features/housing/data/repositories/housing_repository.dart';
import 'package:go_directly_dash/core/services/storage_service.dart';
import 'package:go_directly_dash/core/services/auto_translate_helper.dart';

class EditHousingScreen extends ConsumerStatefulWidget {
  final HousingOption option;
  
  const EditHousingScreen({super.key, required this.option});

  @override
  ConsumerState<EditHousingScreen> createState() => _EditHousingScreenState();
}

class _EditHousingScreenState extends ConsumerState<EditHousingScreen> {
  final _formKey = GlobalKey<FormState>();
  late final TextEditingController _nameArCtrl;
  late final TextEditingController _nameEnCtrl;
  late final TextEditingController _priceCtrl;
  late final TextEditingController _currencyCtrl;
  final List<PickedImageData> _imageFiles = [];
  List<String> _existingImageUrls = [];
  bool _isLoading = false;
  late final AutoTranslateController _nameTranslate;

  @override
  void initState() {
    super.initState();
    _nameArCtrl = TextEditingController(text: widget.option.nameAr);
    _nameEnCtrl = TextEditingController(text: widget.option.nameEn);
    _priceCtrl = TextEditingController(text: widget.option.priceFrom.toString());
    _currencyCtrl = TextEditingController(text: widget.option.currency);
    _existingImageUrls = List.from(widget.option.imageUrls);
    _nameTranslate = AutoTranslateController(
      arCtrl: _nameArCtrl,
      enCtrl: _nameEnCtrl,
      notifyState: (fn) => setState(fn),
    );
  }

  @override
  void dispose() {
    _nameTranslate.dispose();
    _nameArCtrl.dispose();
    _nameEnCtrl.dispose();
    _priceCtrl.dispose();
    _currencyCtrl.dispose();
    super.dispose();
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

  Future<void> _saveHousing() async {
    if (!_formKey.currentState!.validate()) return;
    
    setState(() => _isLoading = true);

    try {
      final storageService = ref.read(storageServiceProvider);
      final repo = ref.read(housingRepositoryProvider);

      List<String> imageUrls = List.from(_existingImageUrls);
      if (_imageFiles.isNotEmpty) {
        for (var file in _imageFiles) {
          final url = await storageService.uploadPickedImage(file, 'housing');
          imageUrls.add(url);
        }
      }

      final option = HousingOption(
        key: widget.option.key, // Keep existing key
        nameAr: _nameArCtrl.text.trim(),
        nameEn: _nameEnCtrl.text.trim(),
        priceFrom: double.tryParse(_priceCtrl.text) ?? 0,
        currency: _currencyCtrl.text.trim(),
        imageUrls: imageUrls,
      );

      await repo.updateHousingOption(option);
      
      if (mounted) {
        context.pop();
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text(context.isArabic ? 'تم التعديل بنجاح' : 'Updated successfully')),
        );
      }
    } catch (e) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text('Error: $e')),
        );
      }
    } finally {
      if (mounted) setState(() => _isLoading = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: AppColors.offWhite,
      appBar: AppBar(
        title: Text(context.isArabic ? 'تعديل السكن' : 'Edit Housing Option'),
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
                      // Image Picker (Multi)
                      SizedBox(
                        height: AppDimens.logoPickerSize,
                        child: ListView(
                          scrollDirection: Axis.horizontal,
                          children: [
                            // Add Image Button
                            GestureDetector(
                              onTap: _pickImages,
                              child: Container(
                                width: AppDimens.logoPickerSize,
                                margin: EdgeInsets.only(right: AppDimens.s4),
                                decoration: BoxDecoration(
                                  color: AppColors.lavender.withAlpha(50),
                                  borderRadius: BorderRadius.circular(AppDimens.radiusLg),
                                  border: Border.all(color: AppColors.navy, width: 2.r),
                                ),
                                child: Column(
                                  mainAxisAlignment: MainAxisAlignment.center,
                                  children: [
                                    Icon(Icons.add_photo_alternate_rounded, size: AppDimens.iconLg, color: AppColors.navy),
                                    SizedBox(height: AppDimens.s2),
                                    Text('Add Image', style: TextStyle(fontSize: 12.sp)),
                                  ],
                                ),
                              ),
                            ),
                            // Existing Images List
                            ..._existingImageUrls.asMap().entries.map((entry) {
                              int idx = entry.key;
                              String url = entry.value;
                              return Container(
                                width: AppDimens.logoPickerSize,
                                margin: EdgeInsets.only(right: AppDimens.s4),
                                decoration: BoxDecoration(
                                  borderRadius: BorderRadius.circular(AppDimens.radiusLg),
                                  color: AppColors.lavenderLight,
                                ),
                                child: ClipRRect(
                                  borderRadius: BorderRadius.circular(AppDimens.radiusLg),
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
                                            child: Icon(Icons.close, color: Colors.white, size: AppDimens.iconXs),
                                          ),
                                        ),
                                      ),
                                    ],
                                  ),
                                ),
                              );
                            }),
                            // Picked Images List
                            ..._imageFiles.asMap().entries.map((entry) {
                              int idx = entry.key;
                              final file = entry.value;
                              return Container(
                                width: AppDimens.logoPickerSize,
                                margin: EdgeInsets.only(right: AppDimens.s4),
                                decoration: BoxDecoration(
                                  borderRadius: BorderRadius.circular(AppDimens.radiusLg),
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
                                          child: Icon(Icons.close, color: Colors.white, size: AppDimens.iconXs),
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
                      SizedBox(height: AppDimens.s6),

                      TextFormField(
                        controller: _nameArCtrl,
                        decoration: InputDecoration(
                          labelText: context.isArabic ? 'اسم السكن (عربي)' : 'Housing Name (Arabic)',
                          hintText: context.isArabic ? 'مثال: سكن مع عائلة - غرفة فردية' : 'e.g. Homestay - Single Room',
                        ),
                        validator: (v) => v!.isEmpty ? 'Required' : null,
                      ),
                      SizedBox(height: AppDimens.s4),
                      TextFormField(
                        controller: _nameEnCtrl,
                        decoration: InputDecoration(
                          labelText: context.isArabic ? 'اسم السكن (إنجليزي)' : 'Housing Name (English)',
                          hintText: context.isArabic ? 'مثال: Homestay - Single Room' : 'e.g. Homestay - Single Room',
                          suffixIcon: _nameTranslate.buildSuffixIcon(),
                        ),
                        validator: (v) => v!.isEmpty ? 'Required' : null,
                      ),
                      SizedBox(height: AppDimens.s4),
                      Row(
                        children: [
                          Expanded(
                            child: TextFormField(
                              controller: _priceCtrl,
                              decoration: const InputDecoration(labelText: 'Base Price (e.g. 500)'),
                              keyboardType: TextInputType.number,
                              validator: (v) => v!.isEmpty ? 'Required' : null,
                            ),
                          ),
                          SizedBox(width: AppDimens.s4),
                          Expanded(
                            child: TextFormField(
                              controller: _currencyCtrl,
                              decoration: const InputDecoration(labelText: 'Currency (e.g. USD)'),
                            ),
                          ),
                        ],
                      ),
                      SizedBox(height: AppDimens.s8),
                      
                      SizedBox(
                        width: double.infinity,
                        child: AppPrimaryButton(
                          label: context.isArabic ? 'حفظ التعديلات' : 'Save Changes',
                          onPressed: _isLoading ? null : _saveHousing,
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
