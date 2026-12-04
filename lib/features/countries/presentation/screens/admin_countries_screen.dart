import 'package:flutter/material.dart';
import 'package:flutter_animate/flutter_animate.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:go_directly_dash/core/theme/theme.dart';
import 'package:go_directly_dash/core/localization/app_localizations.dart';
import '../../data/models/country_model.dart';
import '../../data/repositories/countries_repository.dart';
import 'package:go_directly_dash/features/institutes/data/repositories/institutes_repository.dart';

class AdminCountriesScreen extends ConsumerWidget {
  const AdminCountriesScreen({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final countriesAsync = ref.watch(countriesStreamProvider);
    final institutesAsync = ref.watch(institutesStreamProvider);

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
                      context.isArabic ? 'الدول المتاحة' : 'Supported Countries',
                      style: AppTextStyles.h1.copyWith(color: AppColors.navyDeep),
                    ).animate().fade().slideX(begin: -0.1),
                    SizedBox(height: AppDimens.s1),
                    Text(
                      context.isArabic ? 'إدارة الوجهات المتاحة وتفعيلها أو إيقافها.' : 'Manage available destinations and activate/deactivate them.',
                      style: AppTextStyles.bodyLg.copyWith(color: AppColors.grey600),
                    ).animate().fade(delay: 100.ms).slideX(begin: -0.1),
                  ],
                ),
                Wrap(
                  spacing: AppDimens.s3,
                  runSpacing: AppDimens.s2,
                  crossAxisAlignment: WrapCrossAlignment.center,
                  children: [
                    OutlinedButton.icon(
                      onPressed: () => _showJapanHousingRuleDialog(context, ref, countriesAsync.value ?? []),
                      icon: const Icon(Icons.hotel_rounded, color: AppColors.navy),
                      label: Text(
                        context.isArabic ? 'قاعدة اليابان الخاصة (السكن الإجباري)' : 'Japan Rule (Mandatory Housing)',
                        style: TextStyle(fontWeight: FontWeight.bold, color: AppColors.navy, fontSize: 13.sp),
                      ),
                      style: OutlinedButton.styleFrom(
                        side: const BorderSide(color: AppColors.navy, width: 1.5),
                        padding: EdgeInsets.symmetric(horizontal: AppDimens.s5, vertical: AppDimens.s4),
                        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(AppDimens.radiusMd)),
                      ),
                    ),
                    ElevatedButton.icon(
                      onPressed: () {
                        context.push('/countries/add');
                      },
                      icon: const Icon(Icons.add_rounded),
                      label: Text(context.isArabic ? 'إضافة دولة' : 'Add Country'),
                      style: ElevatedButton.styleFrom(
                        backgroundColor: AppColors.coral,
                        foregroundColor: AppColors.white,
                        padding: EdgeInsets.symmetric(horizontal: AppDimens.s6, vertical: AppDimens.s4),
                      ),
                    ),
                  ],
                ).animate().fade(delay: 200.ms).slideY(begin: -0.2),
              ],
            ),
            SizedBox(height: AppDimens.s8),
            
            // List of Countries
            countriesAsync.when(
              data: (countries) {
                if (countries.isEmpty) {
                  return const Center(child: Text('No countries added yet.'));
                }
                final institutes = institutesAsync.value ?? [];
                
                return LayoutBuilder(
                  builder: (context, constraints) {
                    final isMobile = constraints.maxWidth < 600;
                    
                    if (isMobile) {
                      return ListView.separated(
                        shrinkWrap: true,
                        physics: const NeverScrollableScrollPhysics(),
                        itemCount: countries.length,
                        separatorBuilder: (context, index) => SizedBox(height: AppDimens.s4),
                        itemBuilder: (context, index) {
                          final country = countries[index];
                          final count = institutes.where((i) => 
                            i.countryId == country.id || 
                            i.countryId.toLowerCase() == country.nameEn.toLowerCase() ||
                            i.countryId.toLowerCase() == country.nameAr.toLowerCase()
                          ).length;
                          return _buildCountryRow(country, count, context, ref).animate().fade(delay: Duration(milliseconds: 300 + (index * 50))).slideY(begin: 0.1);
                        },
                      );
                    }
                    
                    final crossAxisCount = constraints.maxWidth > 1000 ? 2 : 1;
                    return GridView.builder(
                      shrinkWrap: true,
                      physics: const NeverScrollableScrollPhysics(),
                      itemCount: countries.length,
                      gridDelegate: SliverGridDelegateWithFixedCrossAxisCount(
                        crossAxisCount: crossAxisCount,
                        crossAxisSpacing: AppDimens.s6,
                        mainAxisSpacing: AppDimens.s4,
                        childAspectRatio: constraints.maxWidth > 1000 ? 5 : 4,
                      ),
                      itemBuilder: (context, index) {
                        final country = countries[index];
                        final count = institutes.where((i) => 
                          i.countryId == country.id || 
                          i.countryId.toLowerCase() == country.nameEn.toLowerCase() ||
                          i.countryId.toLowerCase() == country.nameAr.toLowerCase()
                        ).length;
                        return _buildCountryRow(country, count, context, ref).animate().fade(delay: Duration(milliseconds: 300 + (index * 50))).slideY(begin: 0.1);
                      },
                    );
                  }
                );
              },
              loading: () => const Center(child: CircularProgressIndicator()),
              error: (err, stack) => Center(child: Text('Error: $err')),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildCountryRow(CountryModel country, int institutesCount, BuildContext context, WidgetRef ref) {
    final isAr = context.isArabic;
    return Container(
      padding: EdgeInsets.symmetric(horizontal: AppDimens.s4, vertical: AppDimens.s3),
      decoration: BoxDecoration(
        color: AppColors.white.withAlpha(220),
        borderRadius: BorderRadius.circular(AppDimens.radius2xl),
        border: Border.all(color: AppColors.white, width: 2.r),
        boxShadow: [
          BoxShadow(
            color: AppColors.navy.withAlpha(8),
            blurRadius: 12,
            offset: const Offset(0, 4),
          )
        ],
      ),
      child: Row(
        children: [
          // Flag Avatar
          Container(
            width: AppDimens.avatarMd,
            height: AppDimens.avatarMd,
            decoration: const BoxDecoration(
              color: AppColors.lavenderLight,
              shape: BoxShape.circle,
            ),
            alignment: Alignment.center,
            child: Text(
              country.flag.isNotEmpty ? country.flag : '🌍',
              style: TextStyle(fontSize: 26.sp),
            ),
          ),
          SizedBox(width: AppDimens.s4),
          // Info
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              mainAxisAlignment: MainAxisAlignment.center,
              children: [
                Row(
                  children: [
                    Flexible(
                      child: Text(
                        isAr ? country.nameAr : country.nameEn,
                        style: AppTextStyles.h4.copyWith(color: AppColors.navyDeep, fontSize: 16.sp),
                        overflow: TextOverflow.ellipsis,
                      ),
                    ),
                    if (country.requiresInternalHousing) ...[
                      SizedBox(width: 6.w),
                      Container(
                        padding: EdgeInsets.symmetric(horizontal: 6.w, vertical: 2.h),
                        decoration: BoxDecoration(
                          color: Colors.amber.shade100,
                          borderRadius: BorderRadius.circular(4.r),
                          border: Border.all(color: Colors.amber.shade600, width: 0.8),
                        ),
                        child: Row(
                          mainAxisSize: MainAxisSize.min,
                          children: [
                            Icon(Icons.hotel_rounded, size: 11.r, color: Colors.amber.shade900),
                            SizedBox(width: 3.w),
                            Text(
                              isAr ? 'سكن إجباري' : 'Mandatory Housing',
                              style: TextStyle(
                                fontSize: 10.sp,
                                fontWeight: FontWeight.bold,
                                color: Colors.amber.shade900,
                              ),
                            ),
                          ],
                        ),
                      ),
                    ],
                  ],
                ),
                SizedBox(height: AppDimens.s1),
                Text(
                  '$institutesCount ${isAr ? 'معهد' : 'Institutes'}',
                  style: AppTextStyles.bodyMd.copyWith(color: AppColors.grey600, fontWeight: FontWeight.w500),
                ),
              ],
            ),
          ),
          // Actions
          Column(
            mainAxisAlignment: MainAxisAlignment.center,
            crossAxisAlignment: CrossAxisAlignment.center,
            children: [
              Transform.scale(
                scale: 0.85,
                child: Switch(
                  value: country.isActive,
                  onChanged: (val) async {
                    await ref.read(countriesRepositoryProvider).updateCountry(country.copyWith(
                      institutesCount: institutesCount,
                      isActive: val,
                    ));

                    if (!val) {
                      // Cascade deactivate all institutes under this country
                      await ref.read(institutesRepositoryProvider).deactivateInstitutesByCountry(country.id);
                      if (context.mounted) {
                        ScaffoldMessenger.of(context).showSnackBar(
                          SnackBar(
                            content: Text(isAr
                                ? 'تم إلغاء تفعيل دولة (${country.nameAr}) وتعطيل جميع معاهدها التابعة لها تلقائياً.'
                                : 'Country (${country.nameEn}) and all its institutes have been deactivated.'),
                            backgroundColor: Colors.amber.shade800,
                          ),
                        );
                      }
                    }
                  },
                  activeThumbColor: AppColors.coral,
                  activeTrackColor: AppColors.coral.withAlpha(50),
                ),
              ),
              Text(
                country.isActive 
                    ? (isAr ? 'مفعل' : 'Active')
                    : (isAr ? 'معطل' : 'Inactive'),
                style: AppTextStyles.labelSm.copyWith(
                  color: country.isActive ? AppColors.coral : AppColors.grey600,
                  fontWeight: FontWeight.bold,
                ),
              ),
            ],
          ),
          IconButton(
            onPressed: () {
              showDialog(
                context: context,
                builder: (ctx) => AlertDialog(
                  title: Text(isAr ? 'تأكيد الحذف' : 'Confirm Delete'),
                  content: Text(isAr ? 'هل أنت متأكد من حذف هذه الدولة؟' : 'Are you sure you want to delete this country?'),
                  actions: [
                    TextButton(
                      onPressed: () => Navigator.pop(ctx),
                      child: Text(isAr ? 'إلغاء' : 'Cancel'),
                    ),
                    ElevatedButton(
                      style: ElevatedButton.styleFrom(backgroundColor: AppColors.coral),
                      onPressed: () {
                        ref.read(countriesRepositoryProvider).deleteCountry(country.id);
                        Navigator.pop(ctx);
                      },
                      child: Text(isAr ? 'حذف' : 'Delete', style: const TextStyle(color: Colors.white)),
                    ),
                  ],
                ),
              );
            },
            icon: const Icon(Icons.delete_outline_rounded, color: AppColors.navy),
            tooltip: isAr ? 'حذف الدولة' : 'Delete Country',
          ),
        ],
      ),
    );
  }

  void _showJapanHousingRuleDialog(BuildContext context, WidgetRef ref, List<CountryModel> allCountries) {
    final isAr = context.isArabic;
    final activeCountries = allCountries.where((c) => c.isActive).toList();

    showDialog(
      context: context,
      builder: (ctx) => StatefulBuilder(
        builder: (dialogCtx, setDialogState) {
          return AlertDialog(
            shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16.r)),
            title: Row(
              children: [
                Icon(Icons.hotel_rounded, color: AppColors.coral, size: 24.r),
                SizedBox(width: 8.w),
                Expanded(
                  child: Text(
                    isAr ? 'قاعدة اليابان الخاصة (السكن الداخلي الإجباري)' : 'Special Japan Rule (Mandatory Housing)',
                    style: TextStyle(fontWeight: FontWeight.bold, fontSize: 16.sp, color: AppColors.navyDeep),
                  ),
                ),
              ],
            ),
            content: ConstrainedBox(
              constraints: BoxConstraints(
                maxWidth: 550.w,
                maxHeight: MediaQuery.of(context).size.height * 0.7,
              ),
              child: SingleChildScrollView(
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Container(
                      padding: EdgeInsets.all(AppDimens.s3),
                      decoration: BoxDecoration(
                        color: Colors.amber.shade50,
                        borderRadius: BorderRadius.circular(10.r),
                        border: Border.all(color: Colors.amber.shade400, width: 1.2),
                      ),
                      child: Row(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Icon(Icons.info_outline_rounded, color: Colors.amber.shade900, size: 20.r),
                          SizedBox(width: 8.w),
                          Expanded(
                            child: Text(
                              isAr
                                  ? 'عند تفعيل هذه القاعدة على دولة معينة (مثل اليابان)، يصبح اختيار السكن الداخلي إجبارياً على الطالب عند حجز أي معهد في هذه الدولة، مع إخفاء خيار "ما أحتاج سكن" وإظهار تنبيه رسمي للطالب باللغتين.'
                                  : 'Enabling this rule forces mandatory internal accommodation for all students enrolling in institutes within this destination (e.g. Japan), hiding the "No housing needed" option and displaying an official notice in both languages.',
                              style: TextStyle(fontSize: 12.sp, color: Colors.amber.shade900, height: 1.4),
                            ),
                          ),
                        ],
                      ),
                    ),
                    SizedBox(height: AppDimens.s4),
                    Text(
                      isAr ? 'اختر الدول لتطبيق قاعدة السكن الإجباري عليها:' : 'Select countries to enforce mandatory housing rule:',
                      style: TextStyle(fontWeight: FontWeight.bold, fontSize: 13.5.sp, color: AppColors.navy),
                    ),
                    SizedBox(height: AppDimens.s2),
                    if (activeCountries.isEmpty)
                      Padding(
                        padding: EdgeInsets.all(AppDimens.s4),
                        child: Text(isAr ? 'لا توجد دول مفعلة حالياً.' : 'No active countries found.'),
                      )
                    else
                      ...activeCountries.map((c) {
                        return Container(
                          margin: EdgeInsets.only(bottom: AppDimens.s2),
                          decoration: BoxDecoration(
                            color: c.requiresInternalHousing ? AppColors.coral.withValues(alpha: 0.08) : AppColors.white,
                            borderRadius: BorderRadius.circular(10.r),
                            border: Border.all(
                              color: c.requiresInternalHousing ? AppColors.coral : AppColors.grey200,
                              width: c.requiresInternalHousing ? 1.5 : 1,
                            ),
                          ),
                          child: SwitchListTile(
                            secondary: Text(c.flag.isNotEmpty ? c.flag : '🌍', style: TextStyle(fontSize: 22.sp)),
                            title: Text(
                              isAr ? c.nameAr : c.nameEn,
                              style: TextStyle(fontWeight: FontWeight.bold, fontSize: 14.sp, color: AppColors.navyDeep),
                            ),
                            subtitle: Text(
                              c.requiresInternalHousing
                                  ? (isAr ? '✅ السكن الداخلي إجباري في هذه الدولة' : '✅ Mandatory internal housing active')
                                  : (isAr ? 'السكن اختياري (القاعدة غير مفعلة)' : 'Housing optional (Rule inactive)'),
                              style: TextStyle(
                                fontSize: 11.5.sp,
                                color: c.requiresInternalHousing ? AppColors.coral : AppColors.grey600,
                                fontWeight: c.requiresInternalHousing ? FontWeight.w600 : FontWeight.normal,
                              ),
                            ),
                            value: c.requiresInternalHousing,
                            activeThumbColor: AppColors.coral,
                            activeTrackColor: AppColors.coral.withAlpha(50),
                            onChanged: (val) async {
                              final updated = c.copyWith(requiresInternalHousing: val);
                              await ref.read(countriesRepositoryProvider).updateCountry(updated);
                              setDialogState(() {
                                final idx = activeCountries.indexWhere((x) => x.id == c.id);
                                if (idx >= 0) {
                                  activeCountries[idx] = updated;
                                }
                              });
                            },
                          ),
                        );
                      }),
                  ],
                ),
              ),
            ),
            actions: [
              ElevatedButton(
                style: ElevatedButton.styleFrom(backgroundColor: AppColors.navy, foregroundColor: Colors.white),
                onPressed: () => Navigator.pop(ctx),
                child: Text(isAr ? 'إغلاق' : 'Close'),
              ),
            ],
          );
        },
      ),
    );
  }
}
