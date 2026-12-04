import 'package:flutter/material.dart';
import 'package:flutter_animate/flutter_animate.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_directly_dash/core/theme/theme.dart';
import 'package:go_directly_dash/core/localization/app_localizations.dart';
import '../../data/models/service_model.dart';
import '../../data/repositories/services_repository.dart';
import 'package:go_directly_dash/core/services/auto_translate_helper.dart';

class AdminServicesScreen extends ConsumerWidget {
  const AdminServicesScreen({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final servicesAsync = ref.watch(servicesStreamProvider);

    return Scaffold(
      backgroundColor: Colors.transparent,
      body: SingleChildScrollView(
        padding: EdgeInsets.all(AppDimens.s8),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            // Header
            Wrap(
              alignment: WrapAlignment.spaceBetween,
              crossAxisAlignment: WrapCrossAlignment.center,
              spacing: AppDimens.s4,
              runSpacing: AppDimens.s4,
              children: [
                Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      context.isArabic ? 'الخدمات الإضافية' : 'Additional Services',
                      style: AppTextStyles.h1.copyWith(color: AppColors.navyDeep),
                    ).animate().fade().slideX(begin: -0.1),
                    SizedBox(height: AppDimens.s1),
                    Text(
                      context.isArabic ? 'إدارة الخدمات الإضافية التي يمكن للمعاهد تقديمها.' : 'Manage additional services that institutes can offer.',
                      style: AppTextStyles.bodyLg.copyWith(color: AppColors.grey600),
                    ).animate().fade(delay: 100.ms).slideX(begin: -0.1),
                  ],
                ),
                ElevatedButton.icon(
                  onPressed: () => _showAddEditServiceDialog(context, ref, null),
                  icon: const Icon(Icons.add_rounded),
                  label: Text(context.isArabic ? 'إضافة خدمة' : 'Add Service'),
                  style: ElevatedButton.styleFrom(
                    backgroundColor: AppColors.coral,
                    foregroundColor: AppColors.white,
                    padding: EdgeInsets.symmetric(horizontal: AppDimens.s6, vertical: AppDimens.s4),
                  ),
                ).animate().fade(delay: 200.ms).slideY(begin: -0.2),
              ],
            ),
            SizedBox(height: AppDimens.s8),
            
            // List of Services
            servicesAsync.when(
              data: (services) {
                if (services.isEmpty) {
                  return Center(child: Text(context.isArabic ? 'لا توجد خدمات حتى الآن.' : 'No services added yet.'));
                }
                return ListView.separated(
                  shrinkWrap: true,
                  physics: const NeverScrollableScrollPhysics(),
                  itemCount: services.length,
                  separatorBuilder: (context, index) => SizedBox(height: AppDimens.s4),
                  itemBuilder: (context, index) {
                    final service = services[index];
                    return Card(
                      color: AppColors.white,
                      shape: RoundedRectangleBorder(borderRadius: AppDimens.bRadiusLg),
                      child: ListTile(
                        contentPadding: EdgeInsets.symmetric(horizontal: AppDimens.s4, vertical: AppDimens.s2),
                        leading: Container(
                          padding: EdgeInsets.all(AppDimens.s3),
                          decoration: BoxDecoration(color: AppColors.white, borderRadius: AppDimens.bRadiusMd),
                          child: Icon(Icons.home_repair_service, color: AppColors.navy),
                        ),
                        title: Text(service.localizedName(context.isArabic ? 'ar' : 'en'), style: AppTextStyles.h4),
                        subtitle: service.priceFrom > 0
                            ? Text(
                                context.isArabic
                                    ? 'الأسعار تبدأ من ${service.currency} ${service.priceFrom.toStringAsFixed(0)}'
                                    : 'Prices start from ${service.currency} ${service.priceFrom.toStringAsFixed(0)}',
                                style: AppTextStyles.bodySm.copyWith(color: AppColors.grey600),
                              )
                            : null,
                        trailing: Row(
                          mainAxisSize: MainAxisSize.min,
                          children: [
                            IconButton(
                              icon: const Icon(Icons.edit, color: AppColors.coral),
                              onPressed: () => _showAddEditServiceDialog(context, ref, service),
                            ),
                            IconButton(
                              icon: const Icon(Icons.delete, color: AppColors.coral),
                              onPressed: () {
                                showDialog(
                                  context: context,
                                  builder: (ctx) => AlertDialog(
                                    title: Text(context.isArabic ? 'حذف الخدمة' : 'Delete Service'),
                                    content: Text(context.isArabic ? 'هل أنت متأكد من حذف هذه الخدمة؟' : 'Are you sure you want to delete this service?'),
                                    actions: [
                                      TextButton(onPressed: () => Navigator.pop(ctx), child: Text(context.isArabic ? 'إلغاء' : 'Cancel')),
                                      ElevatedButton(
                                        onPressed: () {
                                          ref.read(servicesRepositoryProvider).deleteService(service.id);
                                          Navigator.pop(ctx);
                                        },
                                        style: ElevatedButton.styleFrom(backgroundColor: AppColors.coral, foregroundColor: AppColors.white),
                                        child: Text(context.isArabic ? 'حذف' : 'Delete'),
                                      )
                                    ],
                                  ),
                                );
                              },
                            ),
                          ],
                        ),
                      ),
                    ).animate().fade(delay: Duration(milliseconds: 300 + (index * 50))).slideY(begin: 0.1);
                  },
                );
              },
              loading: () => const Center(child: CircularProgressIndicator()),
              error: (e, st) => Center(child: Text('Error: $e')),
            ),
          ],
        ),
      ),
    );
  }

  void _showAddEditServiceDialog(BuildContext context, WidgetRef ref, ServiceModel? serviceToEdit) {
    final nameArCtrl = TextEditingController(text: serviceToEdit?.nameAr ?? '');
    final nameEnCtrl = TextEditingController(text: serviceToEdit?.nameEn ?? '');
    final priceFromCtrl = TextEditingController(
      text: (serviceToEdit?.priceFrom != null && serviceToEdit!.priceFrom > 0)
          ? serviceToEdit.priceFrom.toStringAsFixed(0)
          : '',
    );
    String selectedCurrency = (serviceToEdit?.currency != null && serviceToEdit!.currency.isNotEmpty)
        ? serviceToEdit.currency
        : 'USD';
    final isEdit = serviceToEdit != null;

    showDialog(
      context: context,
      builder: (ctx) => StatefulBuilder(
        builder: (dialogCtx, setDialogState) {
          final serviceTranslate = AutoTranslateController(
            arCtrl: nameArCtrl,
            enCtrl: nameEnCtrl,
            ref: ref,
            notifyState: (fn) => setDialogState(fn),
          );

          return AlertDialog(
            title: Text(isEdit 
              ? (context.isArabic ? 'تعديل الخدمة' : 'Edit Service') 
              : (context.isArabic ? 'إضافة خدمة' : 'Add Service')),
            content: SingleChildScrollView(
              child: Column(
                mainAxisSize: MainAxisSize.min,
                children: [
                  TextField(
                    controller: nameArCtrl,
                    decoration: InputDecoration(labelText: context.isArabic ? 'اسم الخدمة (عربي)' : 'Service Name (Ar)'),
                  ),
                  SizedBox(height: AppDimens.s2),
                  TextField(
                    controller: nameEnCtrl,
                    decoration: InputDecoration(
                      labelText: context.isArabic ? 'اسم الخدمة (إنجليزي)' : 'Service Name (En)',
                      suffixIcon: serviceTranslate.buildSuffixIcon(),
                    ),
                  ),
                  SizedBox(height: AppDimens.s3),
                  Row(
                    children: [
                      Expanded(
                        flex: 2,
                        child: TextField(
                          controller: priceFromCtrl,
                          keyboardType: const TextInputType.numberWithOptions(decimal: true),
                          decoration: InputDecoration(
                            labelText: context.isArabic ? 'الأسعار تبدأ من (اختياري)' : 'Price starts from (Optional)',
                            hintText: '0',
                          ),
                        ),
                      ),
                      SizedBox(width: AppDimens.s2),
                      Expanded(
                        flex: 1,
                        child: DropdownButtonFormField<String>(
                          initialValue: selectedCurrency,
                          decoration: InputDecoration(
                            labelText: context.isArabic ? 'العملة' : 'Currency',
                          ),
                          items: const [
                            DropdownMenuItem(value: 'USD', child: Text('USD')),
                            DropdownMenuItem(value: 'RM', child: Text('RM')),
                            DropdownMenuItem(value: 'SAR', child: Text('SAR')),
                            DropdownMenuItem(value: 'JPY', child: Text('JPY')),
                            DropdownMenuItem(value: 'EUR', child: Text('EUR')),
                            DropdownMenuItem(value: 'GBP', child: Text('GBP')),
                            DropdownMenuItem(value: 'PHP', child: Text('PHP')),
                            DropdownMenuItem(value: 'ZAR', child: Text('ZAR')),
                            DropdownMenuItem(value: 'AED', child: Text('AED')),
                            DropdownMenuItem(value: 'AUD', child: Text('AUD')),
                            DropdownMenuItem(value: 'CAD', child: Text('CAD')),
                          ],
                          onChanged: (v) {
                            if (v != null) {
                              setDialogState(() => selectedCurrency = v);
                            }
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
                  serviceTranslate.dispose();
                  Navigator.pop(ctx);
                },
                child: Text(context.isArabic ? 'إلغاء' : 'Cancel'),
              ),
              ElevatedButton(
                onPressed: () {
                  if (nameArCtrl.text.trim().isNotEmpty && nameEnCtrl.text.trim().isNotEmpty) {
                    final repo = ref.read(servicesRepositoryProvider);
                    final price = double.tryParse(priceFromCtrl.text.trim()) ?? 0.0;
                    final service = ServiceModel(
                      id: isEdit ? serviceToEdit.id : DateTime.now().millisecondsSinceEpoch.toString(),
                      nameAr: nameArCtrl.text.trim(),
                      nameEn: nameEnCtrl.text.trim(),
                      priceFrom: price,
                      currency: selectedCurrency,
                    );
                    
                    if (isEdit) {
                      repo.updateService(service);
                    } else {
                      repo.addService(service);
                    }
                    serviceTranslate.dispose();
                    Navigator.pop(ctx);
                  }
                },
                child: Text(context.isArabic ? 'حفظ' : 'Save'),
              )
            ],
          );
        },
      ),
    );
  }
}
