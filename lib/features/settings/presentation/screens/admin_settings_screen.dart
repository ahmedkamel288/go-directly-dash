import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:go_directly_dash/core/theme/theme.dart';
import 'package:go_directly_dash/core/localization/app_localizations.dart';
import 'package:go_directly_dash/core/services/translation_service.dart';
import 'package:go_directly_dash/shared/widgets/shared_widgets.dart';

class AdminSettingsScreen extends ConsumerWidget {
  const AdminSettingsScreen({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final currentLocale = ref.watch(localeProvider);
    final isAr = currentLocale.languageCode == 'ar';

    return Scaffold(
      backgroundColor: Colors.transparent,
      body: SingleChildScrollView(
        padding: EdgeInsets.all(AppDimens.s8),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            // Header
            Text(
              context.isArabic ? 'الإعدادات' : 'Settings',
              style: AppTextStyles.h1.copyWith(color: AppColors.navyDeep),
            ),
            SizedBox(height: AppDimens.s2),
            Text(
              context.isArabic ? 'إدارة إعدادات النظام وتفضيلاتك الشخصية.' : 'Manage system settings and personal preferences.',
              style: AppTextStyles.bodyLg.copyWith(color: AppColors.grey600),
            ),
            SizedBox(height: AppDimens.s8),

            // Language Settings
            GlassCard(
              child: Padding(
                padding: EdgeInsets.all(AppDimens.s6),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Row(
                      children: [
                        Container(
                          padding: EdgeInsets.all(AppDimens.s3),
                          decoration: BoxDecoration(
                            color: AppColors.lavender.withAlpha(50),
                            borderRadius: BorderRadius.circular(AppDimens.radiusLg),
                          ),
                          child: const Icon(Icons.language_rounded, color: AppColors.navy),
                        ),
                        SizedBox(width: AppDimens.s4),
                        Text(
                          context.isArabic ? 'لغة واجهة المستخدم' : 'Interface Language',
                          style: AppTextStyles.h3.copyWith(color: AppColors.navyDeep),
                        ),
                      ],
                    ),
                    SizedBox(height: AppDimens.s6),
                    Row(
                      mainAxisAlignment: MainAxisAlignment.spaceBetween,
                      children: [
                        Expanded(
                          child: Text(
                            context.isArabic ? 'اللغة الحالية:' : 'Current Language:',
                            style: AppTextStyles.bodyLg,
                          ),
                        ),
                        Row(
                          children: [
                            Text(
                              'English',
                              style: AppTextStyles.labelLg.copyWith(
                                color: !isAr ? AppColors.coral : AppColors.grey600,
                                fontWeight: !isAr ? FontWeight.bold : FontWeight.normal,
                              ),
                            ),
                            Switch(
                              value: isAr,
                              activeThumbColor: AppColors.coral,
                              inactiveThumbColor: AppColors.lavender,
                              inactiveTrackColor: AppColors.lavender.withAlpha(50),
                              onChanged: (val) {
                                ref.read(localeProvider.notifier).toggle();
                              },
                            ),
                            Text(
                              'العربية',
                              style: AppTextStyles.labelLg.copyWith(
                                color: isAr ? AppColors.coral : AppColors.grey600,
                                fontWeight: isAr ? FontWeight.bold : FontWeight.normal,
                              ),
                            ),
                          ],
                        ),
                      ],
                    ),
                  ],
                ),
              ),
            ),
            SizedBox(height: AppDimens.s6),

            // Company Info Settings Card
            GlassCard(
              child: Padding(
                padding: EdgeInsets.all(AppDimens.s6),
                child: Row(
                  mainAxisAlignment: MainAxisAlignment.spaceBetween,
                  children: [
                    Row(
                      children: [
                        Container(
                          padding: EdgeInsets.all(AppDimens.s3),
                          decoration: BoxDecoration(
                            color: AppColors.coral.withAlpha(40),
                            borderRadius: BorderRadius.circular(AppDimens.radiusLg),
                          ),
                          child: const Icon(Icons.business_rounded, color: AppColors.coral),
                        ),
                        SizedBox(width: AppDimens.s4),
                        Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Text(
                              context.isArabic ? 'معلومات الشركة والفواتير' : 'Company & Invoicing Info',
                              style: AppTextStyles.h3.copyWith(color: AppColors.navyDeep),
                            ),
                            SizedBox(height: AppDimens.s1),
                            Text(
                              context.isArabic
                                  ? 'تعديل البريد الإلكتروني المعتمد للفواتير وبيانات التواصل الرسمية.'
                                  : 'Manage official invoice email, website, and headquarters info.',
                              style: AppTextStyles.bodySm.copyWith(color: AppColors.grey500),
                            ),
                          ],
                        ),
                      ],
                    ),
                    ElevatedButton.icon(
                      onPressed: () => context.go('/company-info'),
                      style: ElevatedButton.styleFrom(
                        backgroundColor: AppColors.navy,
                        foregroundColor: Colors.white,
                        padding: EdgeInsets.symmetric(horizontal: AppDimens.s5, vertical: AppDimens.s3),
                        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(AppDimens.radiusLg)),
                      ),
                      icon: const Icon(Icons.edit_note_rounded, size: 18),
                      label: Text(
                        context.isArabic ? 'إدارة البيانات' : 'Manage Info',
                        style: AppTextStyles.labelMd.copyWith(color: Colors.white),
                      ),
                    ),
                  ],
                ),
              ),
            ),
            SizedBox(height: AppDimens.s6),

            // Google Translate API Settings Card
            _GoogleTranslateSettingsCard(isAr: isAr),
          ],
        ),
      ),
    );
  }
}

class _GoogleTranslateSettingsCard extends ConsumerStatefulWidget {
  final bool isAr;
  const _GoogleTranslateSettingsCard({required this.isAr});

  @override
  ConsumerState<_GoogleTranslateSettingsCard> createState() => _GoogleTranslateSettingsCardState();
}

class _GoogleTranslateSettingsCardState extends ConsumerState<_GoogleTranslateSettingsCard> {
  late final TextEditingController _keyCtrl;
  bool _obscureKey = true;
  bool _isTesting = false;
  String? _testMessage;
  bool? _testSuccess;

  @override
  void initState() {
    super.initState();
    final service = ref.read(translationServiceProvider);
    _keyCtrl = TextEditingController(text: service.apiKey);
  }

  @override
  void dispose() {
    _keyCtrl.dispose();
    super.dispose();
  }

  Future<void> _saveKey() async {
    final key = _keyCtrl.text.trim();
    await ref.read(translationServiceProvider).setApiKey(key);
    if (!mounted) return;
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        content: Text(widget.isAr ? 'تم حفظ مفتاح Google Translate بنجاح' : 'Google Translate key saved successfully'),
        backgroundColor: Colors.green.shade700,
      ),
    );
  }

  Future<void> _testKey() async {
    final key = _keyCtrl.text.trim();
    if (key.isEmpty) {
      setState(() {
        _testSuccess = false;
        _testMessage = widget.isAr ? 'يرجى إدخال المفتاح أولاً لاختباره' : 'Please enter an API key first';
      });
      return;
    }

    setState(() {
      _isTesting = true;
      _testMessage = null;
      _testSuccess = null;
    });

    final error = await ref.read(translationServiceProvider).testApiKeyDetailed(key);
    if (!mounted) return;

    setState(() {
      _isTesting = false;
      _testSuccess = error == null;
      _testMessage = error ??
          (widget.isAr ? 'تم الاتصال بنجاح! المفتاح صالح ومفعّل ويعمل بترجمة رسمية معتمدة من Google Cloud.' : 'Connection successful! API key is active.');
    });
  }

  @override
  Widget build(BuildContext context) {
    final service = ref.watch(translationServiceProvider);
    final isAr = widget.isAr;

    return GlassCard(
      child: Padding(
        padding: EdgeInsets.all(AppDimens.s6),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              children: [
                Row(
                  children: [
                    Container(
                      padding: EdgeInsets.all(AppDimens.s3),
                      decoration: BoxDecoration(
                        color: Colors.blue.withAlpha(40),
                        borderRadius: BorderRadius.circular(AppDimens.radiusLg),
                      ),
                      child: const Icon(Icons.g_translate_rounded, color: Colors.blueAccent),
                    ),
                    SizedBox(width: AppDimens.s4),
                    Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          isAr ? 'خدمة الترجمة التلقائية (Google Translate)' : 'Auto-Translation (Google Translate)',
                          style: AppTextStyles.h3.copyWith(color: AppColors.navyDeep),
                        ),
                        SizedBox(height: AppDimens.s1),
                        Text(
                          isAr
                              ? 'ترجمة الحقول الإنجليزية تلقائياً فور إدخال النصوص العربية في لوحة التحكم.'
                              : 'Automatically translates English fields when entering Arabic texts.',
                          style: AppTextStyles.bodySm.copyWith(color: AppColors.grey500),
                        ),
                      ],
                    ),
                  ],
                ),
                Row(
                  children: [
                    Text(
                      isAr ? 'تفعيل الترجمة التلقائية' : 'Enable Auto-Translate',
                      style: AppTextStyles.labelMd.copyWith(color: AppColors.navy),
                    ),
                    SizedBox(width: AppDimens.s2),
                    Switch(
                      value: service.isAutoTranslateEnabled,
                      activeThumbColor: AppColors.coral,
                      onChanged: (val) {
                        service.setAutoTranslateEnabled(val);
                      },
                    ),
                  ],
                ),
              ],
            ),
            SizedBox(height: AppDimens.s6),
            Text(
              isAr ? 'مفتاح Google Cloud Translation API Key:' : 'Google Cloud Translation API Key:',
              style: AppTextStyles.labelMd.copyWith(color: AppColors.navyDeep),
            ),
            SizedBox(height: AppDimens.s2),
            Row(
              children: [
                Expanded(
                  child: TextFormField(
                    controller: _keyCtrl,
                    obscureText: _obscureKey,
                    decoration: InputDecoration(
                      hintText: 'AIzaSy...',
                      prefixIcon: const Icon(Icons.key_rounded, size: 20),
                      suffixIcon: IconButton(
                        icon: Icon(_obscureKey ? Icons.visibility_off : Icons.visibility, size: 20),
                        onPressed: () => setState(() => _obscureKey = !_obscureKey),
                      ),
                      filled: true,
                      fillColor: Colors.white,
                      border: OutlineInputBorder(
                        borderRadius: BorderRadius.circular(AppDimens.radiusMd),
                        borderSide: BorderSide(color: AppColors.grey300),
                      ),
                    ),
                  ),
                ),
                SizedBox(width: AppDimens.s3),
                ElevatedButton.icon(
                  onPressed: _saveKey,
                  icon: const Icon(Icons.save_rounded, size: 18),
                  label: Text(isAr ? 'حفظ المفتاح' : 'Save Key'),
                  style: ElevatedButton.styleFrom(
                    backgroundColor: AppColors.navy,
                    foregroundColor: Colors.white,
                    padding: EdgeInsets.symmetric(horizontal: AppDimens.s5, vertical: AppDimens.s3),
                    shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(AppDimens.radiusMd)),
                  ),
                ),
                SizedBox(width: AppDimens.s2),
                OutlinedButton.icon(
                  onPressed: _isTesting ? null : _testKey,
                  icon: _isTesting
                      ? const SizedBox(width: 16, height: 16, child: CircularProgressIndicator(strokeWidth: 2))
                      : const Icon(Icons.check_circle_outline_rounded, size: 18),
                  label: Text(isAr ? 'اختبار الاتصال' : 'Test Connection'),
                  style: OutlinedButton.styleFrom(
                    padding: EdgeInsets.symmetric(horizontal: AppDimens.s5, vertical: AppDimens.s3),
                    shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(AppDimens.radiusMd)),
                  ),
                ),
              ],
            ),
            if (_testMessage != null) ...[
              SizedBox(height: AppDimens.s3),
              Row(
                children: [
                  Icon(
                    _testSuccess == true ? Icons.check_circle_rounded : Icons.error_outline_rounded,
                    color: _testSuccess == true ? Colors.green : Colors.red,
                    size: 18,
                  ),
                  SizedBox(width: AppDimens.s2),
                  Text(
                    _testMessage!,
                    style: TextStyle(
                      color: _testSuccess == true ? Colors.green.shade800 : Colors.red.shade800,
                      fontWeight: FontWeight.w600,
                      fontSize: 13,
                    ),
                  ),
                ],
              ),
            ],
            SizedBox(height: AppDimens.s3),
            Container(
              padding: EdgeInsets.all(AppDimens.s3),
              decoration: BoxDecoration(
                color: Colors.blue.shade50.withAlpha(120),
                borderRadius: BorderRadius.circular(AppDimens.radiusMd),
                border: Border.all(color: Colors.blue.shade200, width: 0.8),
              ),
              child: Row(
                children: [
                  const Icon(Icons.info_outline_rounded, size: 18, color: Colors.blueAccent),
                  SizedBox(width: AppDimens.s2),
                  Expanded(
                    child: Text(
                      isAr
                          ? 'ملاحظة: يمكنك جلب المفتاح من Google Cloud Console (عبر تفعيل Cloud Translation API وإنشاء API Key). في حال عدم إدخال مفتاح، يعمل النظام عبر المحرك الذكي التلقائي فوراً.'
                          : 'Note: You can obtain an API key from Google Cloud Console (Enable Cloud Translation API & Create API Key). The system also includes smart zero-config translation fallback out-of-the-box.',
                      style: TextStyle(fontSize: 12, color: Colors.blue.shade900),
                    ),
                  ),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }
}
