import 'package:flutter/material.dart';
import 'package:flutter_animate/flutter_animate.dart';
import 'package:go_directly_dash/core/theme/theme.dart';
import 'package:go_directly_dash/core/localization/app_localizations.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../../data/repositories/institutes_repository.dart';
import 'package:go_router/go_router.dart';
import '../../../../features/countries/data/repositories/countries_repository.dart';
import '../widgets/institute_contacts_dialog.dart';
class AdminInstitutesScreen extends ConsumerStatefulWidget {
  const AdminInstitutesScreen({super.key});

  @override
  ConsumerState<AdminInstitutesScreen> createState() => _AdminInstitutesScreenState();
}

class _AdminInstitutesScreenState extends ConsumerState<AdminInstitutesScreen> {
  String _searchQuery = '';
  String? _selectedCountryId;

  @override
  Widget build(BuildContext context) {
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
                      context.isArabic ? 'إدارة المعاهد' : 'Institutes Management',
                      style: AppTextStyles.h1.copyWith(color: AppColors.navyDeep),
                    ).animate().fade().slideX(begin: -0.1),
                    SizedBox(height: AppDimens.s1),
                    Text(
                      context.isArabic ? 'إدارة، إضافة، وتعديل المعاهد التعليمية.' : 'Manage, add, and edit educational institutes.',
                      style: AppTextStyles.bodyLg.copyWith(color: AppColors.grey600),
                    ).animate().fade(delay: 100.ms).slideX(begin: -0.1),
                  ],
                ),
                ElevatedButton.icon(
                  onPressed: () {
                    context.go('/institutes/add');
                  },
                  icon: const Icon(Icons.add_rounded),
                  label: Text(context.isArabic ? 'إضافة معهد' : 'Add Institute'),
                  style: ElevatedButton.styleFrom(
                    backgroundColor: AppColors.coral,
                    foregroundColor: AppColors.white,
                    padding: EdgeInsets.symmetric(horizontal: AppDimens.s6, vertical: AppDimens.s4),
                  ),
                ).animate().fade(delay: 200.ms).slideY(begin: -0.2),
              ],
            ),
            SizedBox(height: AppDimens.s8),
            
            // Filters and Search (Glass style)
            Container(
              padding: EdgeInsets.all(AppDimens.s4),
              decoration: BoxDecoration(
                color: AppColors.white.withAlpha(200),
                borderRadius: BorderRadius.circular(AppDimens.radius2xl),
                border: Border.all(color: AppColors.white, width: 2.r),
                boxShadow: [
                  BoxShadow(
                    color: AppColors.navy.withAlpha(10),
                    blurRadius: 15,
                    offset: const Offset(0, 5),
                  )
                ],
              ),
              child: LayoutBuilder(
                builder: (context, constraints) {
                  final isMobile = constraints.maxWidth < 600;
                  if (isMobile) {
                    return Column(
                      children: [
                        _buildSearchField(context),
                        SizedBox(height: AppDimens.s4),
                        Row(
                          children: [
                            Expanded(child: _buildCountryDropdown(context)),
                            SizedBox(width: AppDimens.s4),
                            _buildFilterButton(),
                          ],
                        ),
                      ],
                    );
                  }
                  return Row(
                    children: [
                      Expanded(
                        flex: 2,
                        child: _buildSearchField(context),
                      ),
                      SizedBox(width: AppDimens.s4),
                      Expanded(
                        flex: 1,
                        child: _buildCountryDropdown(context),
                      ),
                      SizedBox(width: AppDimens.s4),
                      _buildFilterButton(),
                    ],
                  );
                },
              ),
            ).animate().fade(delay: 300.ms).slideY(begin: 0.1),
            
            SizedBox(height: AppDimens.s8),
            
            // Grid of Institutes
            ref.watch(institutesStreamProvider).when(
              data: (institutes) {
                var filtered = institutes;
                
                if (_selectedCountryId != null) {
                  filtered = filtered.where((i) => i.countryId == _selectedCountryId).toList();
                }
                
                if (_searchQuery.trim().isNotEmpty) {
                  final query = _searchQuery.trim().toLowerCase();
                  filtered = filtered.where((i) {
                    return i.nameAr.toLowerCase().contains(query) || 
                           i.nameEn.toLowerCase().contains(query);
                  }).toList();
                }

                if (filtered.isEmpty) {
                  return Center(
                    child: Padding(
                      padding: EdgeInsets.all(AppDimens.s8),
                      child: Text(context.isArabic ? 'لا توجد معاهد.' : 'No institutes found.'),
                    ),
                  );
                }
                return LayoutBuilder(
                  builder: (context, constraints) {
                    final crossAxisCount = constraints.maxWidth > 1200 ? 3 : constraints.maxWidth > 800 ? 2 : 1;
                    return GridView.builder(
                      shrinkWrap: true,
                      physics: const NeverScrollableScrollPhysics(),
                      itemCount: filtered.length,
                      gridDelegate: SliverGridDelegateWithFixedCrossAxisCount(
                        crossAxisCount: crossAxisCount,
                        crossAxisSpacing: AppDimens.s6,
                        mainAxisSpacing: AppDimens.s6,
                        childAspectRatio: constraints.maxWidth > 1200 ? 0.80 : constraints.maxWidth > 800 ? 0.74 : 0.68,
                      ),
                      itemBuilder: (context, index) {
                        return _buildInstituteCard(filtered[index], context, ref).animate().fade(delay: Duration(milliseconds: 100 + (index * 50))).slideY(begin: 0.1);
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

  Widget _buildSearchField(BuildContext context) {
    return TextField(
      onChanged: (val) {
        setState(() {
          _searchQuery = val;
        });
      },
      decoration: InputDecoration(
        hintText: context.isArabic ? 'ابحث عن المعاهد بالاسم أو الدولة...' : 'Search institutes by name or country...',
        prefixIcon: const Icon(Icons.search_rounded),
        filled: true,
        fillColor: AppColors.offWhite,
        border: OutlineInputBorder(
          borderRadius: BorderRadius.circular(AppDimens.radiusXl),
          borderSide: BorderSide.none,
        ),
        enabledBorder: OutlineInputBorder(
          borderRadius: BorderRadius.circular(AppDimens.radiusXl),
          borderSide: BorderSide.none,
        ),
      ),
    );
  }

  Widget _buildCountryDropdown(BuildContext context) {
    final allCountries = context.isArabic ? 'جميع الدول' : 'All Countries';
    return Container(
      padding: EdgeInsets.symmetric(horizontal: AppDimens.s4),
      decoration: BoxDecoration(
        color: AppColors.offWhite,
        borderRadius: BorderRadius.circular(AppDimens.radiusXl),
      ),
      child: ref.watch(countriesStreamProvider).when(
        data: (countries) {
          final items = <DropdownMenuItem<String>>[
            DropdownMenuItem(value: 'ALL', child: Text(allCountries, style: AppTextStyles.bodyMd)),
            ...countries.map((c) => DropdownMenuItem(
              value: c.id, 
              child: Text(context.isArabic ? c.nameAr : c.nameEn, style: AppTextStyles.bodyMd),
            )),
          ];
          return DropdownButtonHideUnderline(
            child: DropdownButton<String>(
              value: _selectedCountryId ?? 'ALL',
              isExpanded: true,
              icon: const Icon(Icons.keyboard_arrow_down_rounded, color: AppColors.navy),
              items: items,
              onChanged: (val) {
                setState(() {
                  _selectedCountryId = val == 'ALL' ? null : val;
                });
              },
            ),
          );
        },
        loading: () => const Center(child: CircularProgressIndicator()),
        error: (_, __) => Text(context.isArabic ? 'خطأ في تحميل الدول' : 'Error loading countries'),
      ),
    );
  }

  Widget _buildFilterButton() {
    return IconButton(
      onPressed: () {},
      icon: const Icon(Icons.filter_list_rounded, color: AppColors.navy),
      style: IconButton.styleFrom(
        backgroundColor: AppColors.offWhite,
        padding: EdgeInsets.all(AppDimens.s3),
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(AppDimens.radiusLg)),
      ),
    );
  }

  Widget _buildInstituteCard(dynamic institute, BuildContext context, WidgetRef ref) {
    final countriesState = ref.watch(countriesStreamProvider);
    final countriesList = countriesState.valueOrNull ?? [];
    final matchingCountry = countriesList.where((c) => c.id == institute.countryId).firstOrNull;
    final isCountryActive = matchingCountry?.isActive ?? true;

    final countryName = matchingCountry != null
        ? (context.isArabic ? matchingCountry.nameAr : matchingCountry.nameEn)
        : institute.countryId.toUpperCase();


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
          // Image Section
          Expanded(
            child: ClipRRect(
              borderRadius: BorderRadius.vertical(top: Radius.circular(AppDimens.radius2xl)),
              child: Stack(
                fit: StackFit.expand,
                children: [
                  if (institute.imageUrls.isNotEmpty && institute.imageUrls.first.trim().isNotEmpty)
                    Image.network(
                      institute.imageUrls.first,
                      fit: BoxFit.cover,
                      errorBuilder: (context, error, stackTrace) => Container(
                        color: AppColors.lavenderLight,
                        child: Center(
                          child: Icon(Icons.school_rounded, size: AppDimens.icon2xl, color: AppColors.lavender),
                        ),
                      ),
                    )
                  else
                    Container(
                      color: AppColors.lavenderLight,
                      child: Center(
                        child: Icon(Icons.school_rounded, size: AppDimens.icon2xl, color: AppColors.lavender),
                      ),
                    ),
                  Positioned(
                    top: AppDimens.s3,
                    right: context.isArabic ? null : AppDimens.s3,
                    left: context.isArabic ? AppDimens.s3 : null,
                    child: Container(
                      padding: EdgeInsets.symmetric(horizontal: AppDimens.s3, vertical: AppDimens.s1),
                      decoration: BoxDecoration(
                        color: AppColors.white.withAlpha(220),
                        borderRadius: BorderRadius.circular(AppDimens.radiusFull),
                      ),
                      child: Row(
                        mainAxisSize: MainAxisSize.min,
                        children: [
                          Icon(Icons.star_rounded, color: Colors.amber, size: AppDimens.iconXs),
                          SizedBox(width: AppDimens.s1),
                          Text('${institute.rating}', style: AppTextStyles.labelMd.copyWith(fontWeight: FontWeight.bold)),
                        ],
                      ),
                    ),
                  ),
                  Positioned(
                    top: AppDimens.s3,
                    right: context.isArabic ? AppDimens.s3 : null,
                    left: context.isArabic ? null : AppDimens.s3,
                    child: Container(
                      padding: EdgeInsets.symmetric(horizontal: AppDimens.s3, vertical: AppDimens.s1),
                      decoration: BoxDecoration(
                        color: !isCountryActive
                            ? const Color(0xFFD97706).withAlpha(230) // Amber for disabled country
                            : (institute.isActive
                                ? const Color(0xFF16A34A).withAlpha(220)
                                : const Color(0xFFEF4444).withAlpha(220)),
                        borderRadius: BorderRadius.circular(AppDimens.radiusFull),
                        boxShadow: [
                          BoxShadow(
                            color: (!isCountryActive
                                    ? const Color(0xFFD97706)
                                    : (institute.isActive ? const Color(0xFF16A34A) : const Color(0xFFEF4444)))
                                .withAlpha(80),
                            blurRadius: 4,
                            offset: const Offset(0, 2),
                          ),
                        ],
                      ),
                      child: Row(
                        mainAxisSize: MainAxisSize.min,
                        children: [
                          Icon(
                            !isCountryActive
                                ? Icons.block_rounded
                                : (institute.isActive ? Icons.check_circle_rounded : Icons.pause_circle_rounded),
                            color: Colors.white,
                            size: AppDimens.iconXs,
                          ),
                          SizedBox(width: AppDimens.s1),
                          Text(
                            !isCountryActive
                                ? (context.isArabic ? 'الدولة معطلة' : 'Country Disabled')
                                : (institute.isActive
                                    ? (context.isArabic ? 'مفعّل' : 'Active')
                                    : (context.isArabic ? 'معطل' : 'Inactive')),
                            style: AppTextStyles.labelSm.copyWith(color: Colors.white, fontWeight: FontWeight.bold),
                          ),
                        ],
                      ),
                    ),
                  ),
                  Positioned(
                    bottom: AppDimens.s3,
                    right: context.isArabic ? AppDimens.s3 : null,
                    left: context.isArabic ? null : AppDimens.s3,
                    child: Container(
                      padding: EdgeInsets.symmetric(horizontal: AppDimens.s3, vertical: AppDimens.s1),
                      decoration: BoxDecoration(
                        color: AppColors.navy.withAlpha(200),
                        borderRadius: BorderRadius.circular(AppDimens.radiusFull),
                      ),
                      child: Text(
                        countryName,
                        style: AppTextStyles.labelSm.copyWith(color: AppColors.white),
                      ),
                    ),
                  ),
                ],
              ),
            ),
          ),
          // Info Section
          Padding(
              padding: EdgeInsets.all(AppDimens.s4),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    institute.localizedName(context.isArabic ? 'ar' : 'en'),
                    style: AppTextStyles.h4.copyWith(color: AppColors.navyDeep),
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                  ),
                  SizedBox(height: AppDimens.s2),
                  Row(
                    children: [
                      Icon(Icons.location_on_outlined, size: AppDimens.iconXs, color: AppColors.grey600),
                      SizedBox(width: AppDimens.s1),
                      Expanded(
                        child: Text(
                          countryName,
                          style: AppTextStyles.bodySm.copyWith(color: AppColors.grey600),
                          overflow: TextOverflow.ellipsis,
                        ),
                      ),
                      Text(
                        '${institute.currencySymbol}${institute.pricePerMonth}/${context.isArabic ? 'شهر' : 'mo'}',
                        style: AppTextStyles.labelLg.copyWith(color: AppColors.coral),
                      ),
                    ],
                  ),
                  SizedBox(height: AppDimens.s3),
                  Row(
                    children: [
                      // Contacts Button
                      Expanded(
                        child: ElevatedButton.icon(
                          onPressed: () => showInstituteContactsDialog(context, institute),
                          icon: const Icon(Icons.contact_phone_rounded, size: 15),
                          label: Text(
                            context.isArabic
                                ? 'التواصل ${institute.contacts.isNotEmpty ? "(${institute.contacts.length})" : ""}'
                                : 'Contacts ${institute.contacts.isNotEmpty ? "(${institute.contacts.length})" : ""}',
                            overflow: TextOverflow.ellipsis,
                            style: const TextStyle(fontSize: 12),
                          ),
                          style: ElevatedButton.styleFrom(
                            backgroundColor: AppColors.navy,
                            foregroundColor: Colors.white,
                            shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(AppDimens.radiusLg)),
                            padding: EdgeInsets.symmetric(vertical: AppDimens.s2),
                          ),
                        ),
                      ),
                      SizedBox(width: AppDimens.s2),
                      // Toggle Active Button
                      Expanded(
                        child: OutlinedButton.icon(
                          onPressed: () {
                            if (!isCountryActive) {
                              // Cannot activate because country is disabled!
                              showDialog(
                                context: context,
                                builder: (ctx) => AlertDialog(
                                  title: Row(
                                    children: [
                                      const Icon(Icons.warning_amber_rounded, color: Color(0xFFD97706), size: 28),
                                      const SizedBox(width: 8),
                                      Text(context.isArabic ? 'لا يمكن تفعيل المعهد' : 'Cannot Activate Institute'),
                                    ],
                                  ),
                                  content: Text(
                                    context.isArabic
                                        ? 'لا يمكن تفعيل معهد (${institute.localizedName("ar")}) لأن الدولة التابع لها (${matchingCountry?.nameAr ?? "غير محددة"}) معطلة حالياً في النظام.\n\nيرجى تفعيل الدولة أولاً من شاشة "الدول" لتتمكن من إتاحة المعهد للمستخدمين.'
                                        : 'Cannot activate (${institute.localizedName("en")}) because its country (${matchingCountry?.nameEn ?? "Unknown"}) is currently deactivated.\n\nPlease activate the country first from the Countries screen.',
                                    style: AppTextStyles.bodyMd.copyWith(height: 1.5),
                                  ),
                                  actions: [
                                    TextButton(
                                      onPressed: () => Navigator.pop(ctx),
                                      child: Text(context.isArabic ? 'إلغاء' : 'Cancel'),
                                    ),
                                    ElevatedButton.icon(
                                      onPressed: () {
                                        Navigator.pop(ctx);
                                        context.go('/countries');
                                      },
                                      style: ElevatedButton.styleFrom(backgroundColor: AppColors.coral),
                                      icon: const Icon(Icons.public_rounded, size: 18),
                                      label: Text(context.isArabic ? 'الانتقال لقسم الدول' : 'Go to Countries'),
                                    ),
                                  ],
                                ),
                              );
                              return;
                            }

                            final isCurrentlyActive = institute.isActive;
                            showDialog(
                              context: context,
                              builder: (ctx) => AlertDialog(
                                title: Text(isCurrentlyActive
                                    ? (context.isArabic ? 'إلغاء تفعيل المعهد' : 'Deactivate Institute')
                                    : (context.isArabic ? 'تفعيل المعهد' : 'Activate Institute')),
                                content: Text(isCurrentlyActive
                                    ? (context.isArabic
                                        ? 'هل تريد إلغاء تفعيل هذا المعهد؟ لن يظهر للمستخدمين في التطبيق.'
                                        : 'Do you want to deactivate this institute? It will be hidden from the user app.')
                                    : (context.isArabic
                                        ? 'هل تريد تفعيل هذا المعهد ليظهر للمستخدمين في التطبيق مجدداً؟'
                                        : 'Do you want to activate this institute so it appears in the user app again?')),
                                actions: [
                                  TextButton(
                                    onPressed: () => Navigator.pop(ctx),
                                    child: Text(context.isArabic ? 'إلغاء' : 'Cancel'),
                                  ),
                                  ElevatedButton(
                                    style: ElevatedButton.styleFrom(
                                      backgroundColor: isCurrentlyActive ? Colors.amber.shade800 : const Color(0xFF16A34A),
                                    ),
                                    onPressed: () async {
                                      Navigator.pop(ctx);
                                      await ref.read(institutesRepositoryProvider).toggleActiveStatus(institute.id, isCurrentlyActive);
                                      if (context.mounted) {
                                        ScaffoldMessenger.of(context).showSnackBar(
                                          SnackBar(
                                            content: Text(isCurrentlyActive
                                                ? (context.isArabic ? 'تم إلغاء تفعيل المعهد بنجاح' : 'Institute deactivated')
                                                : (context.isArabic ? 'تم تفعيل المعهد بنجاح' : 'Institute activated')),
                                            backgroundColor: isCurrentlyActive ? Colors.amber.shade800 : const Color(0xFF16A34A),
                                          ),
                                        );
                                      }
                                    },
                                    child: Text(
                                      isCurrentlyActive
                                          ? (context.isArabic ? 'تعطيل' : 'Deactivate')
                                          : (context.isArabic ? 'تفعيل' : 'Activate'),
                                      style: const TextStyle(color: Colors.white),
                                    ),
                                  ),
                                ],
                              ),
                            );
                          },
                          icon: Icon(
                            !isCountryActive
                                ? Icons.lock_outline_rounded
                                : (institute.isActive ? Icons.pause_circle_outline_rounded : Icons.play_circle_outline_rounded),
                            size: 15,
                            color: !isCountryActive
                                ? const Color(0xFFD97706)
                                : (institute.isActive ? Colors.amber.shade800 : const Color(0xFF16A34A)),
                          ),
                          label: Text(
                            !isCountryActive
                                ? (context.isArabic ? 'تفعيل (الدولة معطلة)' : 'Activate (Country Off)')
                                : (institute.isActive
                                    ? (context.isArabic ? 'تعطيل' : 'Deactivate')
                                    : (context.isArabic ? 'تفعيل' : 'Activate')),
                            style: TextStyle(
                              color: !isCountryActive
                                  ? const Color(0xFFD97706)
                                  : (institute.isActive ? Colors.amber.shade800 : const Color(0xFF16A34A)),
                              fontWeight: FontWeight.bold,
                              fontSize: 11.5,
                            ),
                            overflow: TextOverflow.ellipsis,
                          ),
                          style: OutlinedButton.styleFrom(
                            side: BorderSide(
                              color: !isCountryActive
                                  ? const Color(0xFFD97706).withAlpha(150)
                                  : (institute.isActive ? Colors.amber.shade800.withAlpha(150) : const Color(0xFF16A34A).withAlpha(150)),
                            ),
                            shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(AppDimens.radiusLg)),
                            padding: EdgeInsets.symmetric(vertical: AppDimens.s2),
                          ),
                        ),
                      ),
                    ],
                  ),
                  SizedBox(height: AppDimens.s2),
                  Row(
                    children: [
                      Expanded(
                        child: OutlinedButton(
                          onPressed: () {
                            context.push('/institutes/edit/${institute.id}', extra: institute);
                          },
                          style: OutlinedButton.styleFrom(
                            side: const BorderSide(color: AppColors.lavender),
                            shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(AppDimens.radiusLg)),
                            padding: EdgeInsets.symmetric(vertical: AppDimens.s2),
                          ),
                          child: Text(context.isArabic ? 'تعديل' : 'Edit'),
                        ),
                      ),
                      SizedBox(width: AppDimens.s2),
                      Expanded(
                        child: ElevatedButton(
                          onPressed: () {
                            showDialog(
                              context: context,
                              builder: (ctx) => AlertDialog(
                                title: Text(context.isArabic ? 'تأكيد الحذف' : 'Confirm Delete'),
                                content: Text(context.isArabic ? 'هل أنت متأكد من حذف هذا المعهد؟' : 'Are you sure you want to delete this institute?'),
                                actions: [
                                  TextButton(
                                    onPressed: () => Navigator.pop(ctx),
                                    child: Text(context.isArabic ? 'إلغاء' : 'Cancel'),
                                  ),
                                  ElevatedButton(
                                    style: ElevatedButton.styleFrom(backgroundColor: AppColors.coral),
                                    onPressed: () {
                                      ref.read(institutesRepositoryProvider).deleteInstitute(institute.id);
                                      Navigator.pop(ctx);
                                    },
                                    child: Text(context.isArabic ? 'حذف' : 'Delete', style: const TextStyle(color: Colors.white)),
                                  ),
                                ],
                              ),
                            );
                          },
                          style: ElevatedButton.styleFrom(
                            backgroundColor: AppColors.coral,
                            shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(AppDimens.radiusLg)),
                            padding: EdgeInsets.symmetric(vertical: AppDimens.s2),
                          ),
                          child: Text(context.isArabic ? 'حذف' : 'Delete', style: const TextStyle(color: Colors.white)),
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
