import 'package:flutter/material.dart';
import 'package:flutter_animate/flutter_animate.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:go_directly_dash/core/theme/theme.dart';
import 'package:go_directly_dash/core/localization/app_localizations.dart';
import '../../data/repositories/housing_repository.dart';
import '../../../institutes/data/models/institute_model.dart';

class AdminHousingScreen extends ConsumerWidget {
  const AdminHousingScreen({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final housingAsync = ref.watch(housingStreamProvider);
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
                      context.isArabic ? 'خيارات السكن' : 'Housing Options',
                      style: AppTextStyles.h1.copyWith(color: AppColors.navyDeep),
                    ).animate().fade().slideX(begin: -0.1),
                    SizedBox(height: AppDimens.s1),
                    Text(
                      context.isArabic ? 'إدارة خيارات الإقامة والأسعار.' : 'Manage accommodation options and pricing.',
                      style: AppTextStyles.bodyLg.copyWith(color: AppColors.grey600),
                    ).animate().fade(delay: 100.ms).slideX(begin: -0.1),
                  ],
                ),
                ElevatedButton.icon(
                  onPressed: () {
                    context.push('/housing/add');
                  },
                  icon: const Icon(Icons.add_rounded),
                  label: Text(context.isArabic ? 'إضافة خيار سكن' : 'Add Housing Option'),
                  style: ElevatedButton.styleFrom(
                    backgroundColor: AppColors.coral,
                    foregroundColor: AppColors.white,
                    padding: EdgeInsets.symmetric(horizontal: AppDimens.s6, vertical: AppDimens.s4),
                  ),
                ).animate().fade(delay: 200.ms).slideY(begin: -0.2),
              ],
            ),
            SizedBox(height: AppDimens.s8),
            LayoutBuilder(
              builder: (context, constraints) {
                return housingAsync.when(
                  data: (housingList) {
                    if (housingList.isEmpty) {
                      return const Center(child: Text('No housing options added yet.'));
                    }
                    final crossAxisCount = constraints.maxWidth > 1000 ? 3 : constraints.maxWidth > 600 ? 2 : 1;
                    return GridView.builder(
                      shrinkWrap: true,
                      physics: const NeverScrollableScrollPhysics(),
                      itemCount: housingList.length,
                      gridDelegate: SliverGridDelegateWithFixedCrossAxisCount(
                        crossAxisCount: crossAxisCount,
                        crossAxisSpacing: AppDimens.s6,
                        mainAxisSpacing: AppDimens.s6,
                        childAspectRatio: constraints.maxWidth > 1000 ? 1.0 : constraints.maxWidth > 600 ? 0.85 : 0.8,
                      ),
                      itemBuilder: (context, index) {
                        return _buildHousingCard(housingList[index], context, ref).animate().fade(delay: Duration(milliseconds: 300 + (index * 50))).slideY(begin: 0.1);
                      },
                    );
                  },
                  loading: () => const Center(child: CircularProgressIndicator()),
                  error: (e, st) => Center(child: Text('Error: \$e')),
                );
              }
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildHousingCard(HousingOption option, BuildContext context, WidgetRef ref) {
    return Container(
      decoration: BoxDecoration(
        color: AppColors.white,
        borderRadius: BorderRadius.circular(AppDimens.radius2xl),
        boxShadow: [
          BoxShadow(
            color: AppColors.navy.withAlpha(15),
            blurRadius: 20,
            offset: const Offset(0, 10),
          )
        ],
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Expanded(
            child: ClipRRect(
              borderRadius: BorderRadius.vertical(top: Radius.circular(AppDimens.radius2xl)),
              child: option.imageUrls.isNotEmpty && option.imageUrls.first.trim().isNotEmpty
                  ? Image.network(
                      option.imageUrls.first,
                      fit: BoxFit.cover,
                      errorBuilder: (context, error, stackTrace) => Container(
                        color: AppColors.lavender.withAlpha(50),
                        child: Center(
                          child: Icon(
                            Icons.king_bed,
                            size: AppDimens.icon2xl,
                            color: AppColors.lavender,
                          ),
                        ),
                      ),
                    )
                  : Container(
                      color: AppColors.lavender.withAlpha(50),
                      child: Center(
                        child: Icon(
                          Icons.king_bed,
                          size: AppDimens.icon2xl,
                          color: AppColors.lavender,
                        ),
                      ),
                    ),
            ),
          ),
          Padding(
              padding: EdgeInsets.all(AppDimens.s4),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    context.isArabic ? option.nameAr : option.nameEn,
                    style: AppTextStyles.h3.copyWith(color: AppColors.navyDeep),
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                  ),
                  SizedBox(height: AppDimens.s2),
                  Text(
                    context.isArabic ? 'متوسط السعر: \$${option.priceFrom}/شهر' : 'Average Price: \$${option.priceFrom}/month',
                    style: AppTextStyles.bodyMd.copyWith(color: AppColors.grey600),
                  ),
                  SizedBox(height: AppDimens.s3),
                  Row(
                    children: [
                      Expanded(
                        child: OutlinedButton(
                          onPressed: () {
                            showDialog(
                              context: context,
                              builder: (ctx) => AlertDialog(
                                title: Text(context.isArabic ? 'تأكيد الحذف' : 'Confirm Delete'),
                                content: Text(context.isArabic ? 'هل أنت متأكد من حذف هذا السكن؟' : 'Are you sure you want to delete this housing option?'),
                                actions: [
                                  TextButton(
                                    onPressed: () => Navigator.pop(ctx),
                                    child: Text(context.isArabic ? 'إلغاء' : 'Cancel'),
                                  ),
                                  ElevatedButton(
                                    style: ElevatedButton.styleFrom(backgroundColor: AppColors.coral),
                                    onPressed: () {
                                      ref.read(housingRepositoryProvider).deleteHousingOption(option.key);
                                      Navigator.pop(ctx);
                                    },
                                    child: Text(context.isArabic ? 'حذف' : 'Delete', style: const TextStyle(color: Colors.white)),
                                  ),
                                ],
                              ),
                            );
                          },
                          style: OutlinedButton.styleFrom(
                            side: const BorderSide(color: AppColors.coral),
                            foregroundColor: AppColors.coral,
                          ),
                          child: Text(context.isArabic ? 'حذف' : 'Delete'),
                        ),
                      ),
                      SizedBox(width: AppDimens.s3),
                      Expanded(
                        child: ElevatedButton(
                          onPressed: () {
                            context.push('/housing/edit/${option.key}', extra: option);
                          },
                          style: ElevatedButton.styleFrom(backgroundColor: AppColors.navy),
                          child: Text(context.isArabic ? 'تعديل' : 'Edit'),
                        ),
                      ),
                    ],
                  ),
                ],
              ),
            ),
        ],
      ),
    );
  }
}
