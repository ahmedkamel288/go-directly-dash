import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_directly_dash/core/theme/theme.dart';
import 'package:go_directly_dash/core/localization/app_localizations.dart';
import 'package:go_directly_dash/shared/widgets/shared_widgets.dart';
import '../../data/models/company_info_model.dart';
import '../../data/repositories/company_info_repository.dart';
import 'package:go_directly_dash/features/enrollment/presentation/services/resend_email_service.dart';
import 'package:go_directly_dash/core/services/auto_translate_helper.dart';

class AdminCompanyInfoScreen extends ConsumerStatefulWidget {
  const AdminCompanyInfoScreen({super.key});

  @override
  ConsumerState<AdminCompanyInfoScreen> createState() => _AdminCompanyInfoScreenState();
}

class _AdminCompanyInfoScreenState extends ConsumerState<AdminCompanyInfoScreen> {
  final _formKey = GlobalKey<FormState>();

  late TextEditingController _emailCtrl;
  late TextEditingController _admissionsEmailCtrl;
  late TextEditingController _partnershipEmailCtrl;
  late TextEditingController _nameEnCtrl;
  late TextEditingController _nameArCtrl;
  late TextEditingController _phoneCtrl;
  late TextEditingController _websiteCtrl;
  late TextEditingController _addressEnCtrl;
  late TextEditingController _addressArCtrl;

  late TextEditingController _bannerTitleArCtrl;
  late TextEditingController _bannerTitleEnCtrl;
  late TextEditingController _bannerSubtitleArCtrl;
  late TextEditingController _bannerSubtitleEnCtrl;

  late TextEditingController _resendApiKeyCtrl;
  late TextEditingController _resendSenderEmailCtrl;
  late TextEditingController _resendSenderNameCtrl;
  late TextEditingController _resendEndpointCtrl;
  bool _obscureApiKey = true;
  bool _isTestingResend = false;

  late final AutoTranslateController _nameTranslate;
  late final AutoTranslateController _addressTranslate;
  late final AutoTranslateController _bannerTitleTranslate;
  late final AutoTranslateController _bannerSubtitleTranslate;

  bool _initialized = false;
  bool _isSaving = false;

  @override
  void initState() {
    super.initState();
    _emailCtrl = TextEditingController();
    _admissionsEmailCtrl = TextEditingController();
    _partnershipEmailCtrl = TextEditingController();
    _nameEnCtrl = TextEditingController();
    _nameArCtrl = TextEditingController();
    _phoneCtrl = TextEditingController();
    _websiteCtrl = TextEditingController();
    _addressEnCtrl = TextEditingController();
    _addressArCtrl = TextEditingController();
    _bannerTitleArCtrl = TextEditingController();
    _bannerTitleEnCtrl = TextEditingController();
    _bannerSubtitleArCtrl = TextEditingController();
    _bannerSubtitleEnCtrl = TextEditingController();
    _resendApiKeyCtrl = TextEditingController();
    _resendSenderEmailCtrl = TextEditingController();
    _resendSenderNameCtrl = TextEditingController();
    _resendEndpointCtrl = TextEditingController();

    _nameTranslate = AutoTranslateController(
      arCtrl: _nameArCtrl,
      enCtrl: _nameEnCtrl,
      notifyState: (fn) => setState(fn),
    );
    _addressTranslate = AutoTranslateController(
      arCtrl: _addressArCtrl,
      enCtrl: _addressEnCtrl,
      notifyState: (fn) => setState(fn),
    );
    _bannerTitleTranslate = AutoTranslateController(
      arCtrl: _bannerTitleArCtrl,
      enCtrl: _bannerTitleEnCtrl,
      notifyState: (fn) => setState(fn),
    );
    _bannerSubtitleTranslate = AutoTranslateController(
      arCtrl: _bannerSubtitleArCtrl,
      enCtrl: _bannerSubtitleEnCtrl,
      notifyState: (fn) => setState(fn),
    );
  }

  @override
  void dispose() {
    _nameTranslate.dispose();
    _addressTranslate.dispose();
    _bannerTitleTranslate.dispose();
    _bannerSubtitleTranslate.dispose();
    _emailCtrl.dispose();
    _admissionsEmailCtrl.dispose();
    _partnershipEmailCtrl.dispose();
    _nameEnCtrl.dispose();
    _nameArCtrl.dispose();
    _phoneCtrl.dispose();
    _websiteCtrl.dispose();
    _addressEnCtrl.dispose();
    _addressArCtrl.dispose();
    _bannerTitleArCtrl.dispose();
    _bannerTitleEnCtrl.dispose();
    _bannerSubtitleArCtrl.dispose();
    _bannerSubtitleEnCtrl.dispose();
    _resendApiKeyCtrl.dispose();
    _resendSenderEmailCtrl.dispose();
    _resendSenderNameCtrl.dispose();
    _resendEndpointCtrl.dispose();
    super.dispose();
  }

  void _populateControllers(CompanyInfoModel info) {
    if (_initialized) return;
    _emailCtrl.text = info.email;
    _admissionsEmailCtrl.text = info.admissionsEmail;
    _partnershipEmailCtrl.text = info.partnershipEmail;
    _nameEnCtrl.text = info.companyName;
    _nameArCtrl.text = info.companyNameAr;
    _phoneCtrl.text = info.phone;
    _websiteCtrl.text = info.website;
    _addressEnCtrl.text = info.address;
    _addressArCtrl.text = info.addressAr;
    _bannerTitleArCtrl.text = info.bannerTitleAr.replaceAll('\n', ' ').trim();
    _bannerTitleEnCtrl.text = info.bannerTitleEn.replaceAll('\n', ' ').trim();
    _bannerSubtitleArCtrl.text = info.bannerSubtitleAr.replaceAll('\n', ' ').trim();
    _bannerSubtitleEnCtrl.text = info.bannerSubtitleEn.replaceAll('\n', ' ').trim();
    _resendApiKeyCtrl.text = info.resendApiKey;
    _resendSenderEmailCtrl.text = info.resendSenderEmail;
    _resendSenderNameCtrl.text = info.resendSenderName;
    _resendEndpointCtrl.text = info.resendEndpoint.isNotEmpty ? info.resendEndpoint : 'https://api.resend.com/emails';
    _initialized = true;
  }

  Future<void> _saveInfo() async {
    if (!_formKey.currentState!.validate()) return;

    setState(() => _isSaving = true);
    final isAr = context.isArabic;

    try {
      final updatedInfo = CompanyInfoModel(
        email: _emailCtrl.text.trim(),
        admissionsEmail: _admissionsEmailCtrl.text.trim(),
        partnershipEmail: _partnershipEmailCtrl.text.trim(),
        companyName: _nameEnCtrl.text.trim(),
        companyNameAr: _nameArCtrl.text.trim(),
        phone: _phoneCtrl.text.trim(),
        website: _websiteCtrl.text.trim(),
        address: _addressEnCtrl.text.trim(),
        addressAr: _addressArCtrl.text.trim(),
        bannerTitleAr: _bannerTitleArCtrl.text.trim(),
        bannerTitleEn: _bannerTitleEnCtrl.text.trim(),
        bannerSubtitleAr: _bannerSubtitleArCtrl.text.trim(),
        bannerSubtitleEn: _bannerSubtitleEnCtrl.text.trim(),
        resendApiKey: _resendApiKeyCtrl.text.trim(),
        resendSenderEmail: _resendSenderEmailCtrl.text.trim(),
        resendSenderName: _resendSenderNameCtrl.text.trim(),
        resendEndpoint: _resendEndpointCtrl.text.trim().isNotEmpty
            ? _resendEndpointCtrl.text.trim()
            : 'https://api.resend.com/emails',
      );

      await ref.read(companyInfoRepositoryProvider).saveCompanyInfo(updatedInfo);

      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Row(
            children: [
              const Icon(Icons.check_circle_rounded, color: Colors.white),
              const SizedBox(width: 10),
              Text(isAr ? 'تم حفظ بيانات الشركة وإعدادات الإيميل بنجاح!' : 'Company info & email settings saved successfully!'),
            ],
          ),
          backgroundColor: const Color(0xFF16A34A),
          behavior: SnackBarBehavior.floating,
        ),
      );
    } catch (e) {
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text(isAr ? 'فشل حفظ البيانات: $e' : 'Failed to save: $e'),
          backgroundColor: AppColors.error,
          behavior: SnackBarBehavior.floating,
        ),
      );
    } finally {
      if (mounted) setState(() => _isSaving = false);
    }
  }

  Future<void> _handleTestResend() async {
    final apiKey = _resendApiKeyCtrl.text.trim();
    final isAr = context.isArabic;
    if (apiKey.isEmpty) {
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text(isAr ? 'يرجى إدخال Resend API Key أولاً' : 'Please enter Resend API Key first'),
          backgroundColor: AppColors.error,
        ),
      );
      return;
    }

    // Default test recipient
    final recipientCtrl = TextEditingController(
      text: _admissionsEmailCtrl.text.isNotEmpty ? _admissionsEmailCtrl.text.trim() : _emailCtrl.text.trim(),
    );

    final shouldSend = await showDialog<bool>(
      context: context,
      builder: (ctx) => AlertDialog(
        title: Text(isAr ? 'إرسال إيميل تجريبي عبر Resend' : 'Send Resend Test Email'),
        content: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(
              isAr
                ? 'أدخل الإيميل الذي تود استلام رسالة الفحص التجريبية عليه:'
                : 'Enter the destination email for this test:',
              style: AppTextStyles.bodySm,
            ),
            const SizedBox(height: 12),
            TextField(
              controller: recipientCtrl,
              decoration: InputDecoration(
                labelText: isAr ? 'البريد المستلم' : 'Recipient Email',
                prefixIcon: const Icon(Icons.email_outlined),
                border: const OutlineInputBorder(),
              ),
            ),
          ],
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(ctx, false),
            child: Text(isAr ? 'إلغاء' : 'Cancel'),
          ),
          ElevatedButton(
            onPressed: () => Navigator.pop(ctx, true),
            style: ElevatedButton.styleFrom(backgroundColor: AppColors.coral),
            child: Text(isAr ? 'إرسال الفحص' : 'Send Test'),
          ),
        ],
      ),
    );

    if (shouldSend != true || recipientCtrl.text.trim().isEmpty) return;

    setState(() => _isTestingResend = true);

    try {
      final info = CompanyInfoModel(
        resendApiKey: _resendApiKeyCtrl.text.trim(),
        resendSenderEmail: _resendSenderEmailCtrl.text.trim(),
        resendSenderName: _resendSenderNameCtrl.text.trim(),
        resendEndpoint: _resendEndpointCtrl.text.trim().isNotEmpty
            ? _resendEndpointCtrl.text.trim()
            : 'https://api.resend.com/emails',
      );

      final result = await ResendEmailService.sendTestEmail(
        companyInfo: info,
        testRecipientEmail: recipientCtrl.text.trim(),
      );

      if (!mounted) return;

      if (result.isSuccess) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Row(
              children: [
                const Icon(Icons.check_circle_rounded, color: Colors.white),
                const SizedBox(width: 8),
                Expanded(
                  child: Text(
                    isAr
                        ? 'تم الاتصال بـ Resend بنجاح وإرسال الإيميل التجريبي! (ID: ${result.messageId})'
                        : 'Successfully connected to Resend and sent test email! (ID: ${result.messageId})',
                  ),
                ),
              ],
            ),
            backgroundColor: const Color(0xFF16A34A),
            duration: const Duration(seconds: 5),
          ),
        );
      } else if (result.isDomainNotVerified) {
        showDialog(
          context: context,
          builder: (ctx) => AlertDialog(
            title: Row(
              children: [
                const Icon(Icons.warning_amber_rounded, color: Colors.amber, size: 28),
                const SizedBox(width: 10),
                Text(isAr ? 'الدومين غير موثق بعد' : 'Domain Not Verified Yet'),
              ],
            ),
            content: Text(
              isAr
                  ? 'تم التحقق من الـ API Key بنجاح والاتصال يعمل! ولكن الدومين (${_resendSenderEmailCtrl.text.split('@').last}) يحتاج إلى خطوة التوثيق (Verification) في حسابك على resend.com لتفعيل إرسال الإيميلات منه.\n\nبمجرد توثيق الدومين، سيعمل الإرسال تلقائياً بنسبة 100%.'
                  : 'API Key is valid and connected! However, your domain needs DNS verification in resend.com before sending live emails from it.',
              style: AppTextStyles.bodyMd.copyWith(height: 1.5),
            ),
            actions: [
              ElevatedButton(
                onPressed: () => Navigator.pop(ctx),
                child: Text(isAr ? 'حسناً، فهمت' : 'Understood'),
              ),
            ],
          ),
        );
      } else {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text('${isAr ? "فشل الاختبار: " : "Test failed: "}${result.errorMessage}'),
            backgroundColor: AppColors.error,
            duration: const Duration(seconds: 6),
          ),
        );
      }
    } catch (e) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text('Error: $e'), backgroundColor: AppColors.error),
        );
      }
    } finally {
      if (mounted) setState(() => _isTestingResend = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final companyInfoAsync = ref.watch(companyInfoStreamProvider);
    final isAr = context.isArabic;

    return Scaffold(
      backgroundColor: Colors.transparent,
      body: companyInfoAsync.when(
        data: (info) {
          _populateControllers(info);

          return SingleChildScrollView(
            padding: EdgeInsets.all(AppDimens.s8),
            child: Form(
              key: _formKey,
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  // ─── Header ───────────────────────────────────────────────
                  Row(
                    mainAxisAlignment: MainAxisAlignment.spaceBetween,
                    children: [
                      Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(
                            isAr ? 'معلومات الشركة' : 'Company Information',
                            style: AppTextStyles.h1.copyWith(color: AppColors.navyDeep),
                          ),
                          SizedBox(height: AppDimens.s2),
                          Text(
                            isAr
                                ? 'إدارة البريد الإلكتروني الرسمي، بيانات الفواتير، ونصوص البنر في تطبيق الطلاب.'
                                : 'Manage official emails, invoice details, and home banner in the student app.',
                            style: AppTextStyles.bodyLg.copyWith(color: AppColors.grey600),
                          ),
                        ],
                      ),
                      ElevatedButton.icon(
                        onPressed: _isSaving ? null : _saveInfo,
                        style: ElevatedButton.styleFrom(
                          backgroundColor: AppColors.coral,
                          foregroundColor: Colors.white,
                          padding: EdgeInsets.symmetric(horizontal: AppDimens.s6, vertical: AppDimens.s3),
                          shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(AppDimens.radiusLg)),
                        ),
                        icon: _isSaving
                            ? const SizedBox(width: 18, height: 18, child: CircularProgressIndicator(color: Colors.white, strokeWidth: 2))
                            : const Icon(Icons.save_rounded, size: 20),
                        label: Text(
                          _isSaving ? (isAr ? 'جارِ الحفظ...' : 'Saving...') : (isAr ? 'حفظ التعديلات' : 'Save Changes'),
                          style: AppTextStyles.labelLg.copyWith(color: Colors.white),
                        ),
                      ),
                    ],
                  ),
                  SizedBox(height: AppDimens.s8),

                  // ─── Email Card (Invoices & Support) ──────────────────────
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
                                  color: AppColors.coral.withAlpha(30),
                                  borderRadius: BorderRadius.circular(AppDimens.radiusLg),
                                ),
                                child: const Icon(Icons.email_rounded, color: AppColors.coral),
                              ),
                              SizedBox(width: AppDimens.s4),
                              Column(
                                crossAxisAlignment: CrossAxisAlignment.start,
                                children: [
                                  Text(
                                    isAr ? 'البريد الإلكتروني للفواتير والخدمة' : 'Invoicing & Service Emails',
                                    style: AppTextStyles.h3.copyWith(color: AppColors.navyDeep),
                                  ),
                                  Text(
                                    isAr
                                        ? 'هذا البريد يظهر في أسفل الفواتير ونسخة الطالب ونموذج الإرسال.'
                                        : 'These emails appear in generated invoices, student copies, and dispatch notes.',
                                    style: AppTextStyles.bodySm.copyWith(color: AppColors.grey500),
                                  ),
                                ],
                              ),
                            ],
                          ),
                          SizedBox(height: AppDimens.s6),
                          LayoutBuilder(
                            builder: (ctx, constraints) {
                              final isWide = constraints.maxWidth > 700;
                              return Column(
                                children: [
                                  _buildField(
                                    label: isAr ? 'البريد الرسمي الأساسي (يظهر بالفاتورة / الدعم)' : 'Primary Invoicing & Support Email',
                                    controller: _emailCtrl,
                                    hint: 'help@godirectly.com',
                                    icon: Icons.alternate_email_rounded,
                                    textDirection: TextDirection.ltr,
                                    validator: (v) => v == null || !v.contains('@') ? (isAr ? 'يرجى إدخال بريد إلكتروني صحيح' : 'Enter a valid email') : null,
                                  ),
                                  SizedBox(height: AppDimens.s4),
                                  if (isWide)
                                    Row(
                                      children: [
                                        Expanded(
                                          child: _buildField(
                                            label: isAr ? 'بريد الشراكات والمعاهد (نسخة المعهد)' : 'Partnership Email (Institute Copy)',
                                            controller: _partnershipEmailCtrl,
                                            hint: 'partnership@godirectly.com',
                                            icon: Icons.handshake_rounded,
                                            textDirection: TextDirection.ltr,
                                          ),
                                        ),
                                        SizedBox(width: AppDimens.s4),
                                        Expanded(
                                          child: _buildField(
                                            label: isAr ? 'بريد القبول والتسجيل (خطابات الإرسال)' : 'Admissions Email (Dispatch Letters)',
                                            controller: _admissionsEmailCtrl,
                                            hint: 'admissions@godirectly.app',
                                            icon: Icons.school_rounded,
                                            textDirection: TextDirection.ltr,
                                          ),
                                        ),
                                      ],
                                    )
                                  else ...[
                                    _buildField(
                                      label: isAr ? 'بريد الشراكات والمعاهد (نسخة المعهد)' : 'Partnership Email (Institute Copy)',
                                      controller: _partnershipEmailCtrl,
                                      hint: 'partnership@godirectly.com',
                                      icon: Icons.handshake_rounded,
                                      textDirection: TextDirection.ltr,
                                    ),
                                    SizedBox(height: AppDimens.s4),
                                    _buildField(
                                      label: isAr ? 'بريد القبول والتسجيل (خطابات الإرسال)' : 'Admissions Email (Dispatch Letters)',
                                      controller: _admissionsEmailCtrl,
                                      hint: 'admissions@godirectly.app',
                                      icon: Icons.school_rounded,
                                      textDirection: TextDirection.ltr,
                                    ),
                                  ],
                                ],
                              );
                            },
                          ),
                        ],
                      ),
                    ),
                  ),
                  SizedBox(height: AppDimens.s6),

                  // ─── Home Screen Hero Banner (User App) ────────────────────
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
                                  color: const Color(0xFFF59E0B).withAlpha(30),
                                  borderRadius: BorderRadius.circular(AppDimens.radiusLg),
                                ),
                                child: const Icon(Icons.campaign_rounded, color: Color(0xFFD97706)),
                              ),
                              SizedBox(width: AppDimens.s4),
                              Column(
                                crossAxisAlignment: CrossAxisAlignment.start,
                                children: [
                                  Text(
                                    isAr ? 'بنر الواجهة الرئيسية (تطبيق الطلاب)' : 'Home Screen Hero Banner (User App)',
                                    style: AppTextStyles.h3.copyWith(color: AppColors.navyDeep),
                                  ),
                                  Text(
                                    isAr
                                        ? 'العنوان والوصف الذي يظهر في أعلى الشاشة الرئيسية لتطبيق الطلاب.'
                                        : 'Title and subtitle displayed at the top of the mobile home screen.',
                                    style: AppTextStyles.bodySm.copyWith(color: AppColors.grey500),
                                  ),
                                ],
                              ),
                            ],
                          ),
                          SizedBox(height: AppDimens.s6),
                          LayoutBuilder(
                            builder: (ctx, constraints) {
                              final isWide = constraints.maxWidth > 700;
                              return Column(
                                children: [
                                  if (isWide)
                                    Row(
                                      crossAxisAlignment: CrossAxisAlignment.start,
                                      children: [
                                        Expanded(
                                          child: _buildField(
                                            label: isAr ? 'عنوان البنر بالعربية' : 'Banner Title (AR)',
                                            controller: _bannerTitleArCtrl,
                                            hint: 'بوابتك إلى المعاهد العالمية',
                                            icon: Icons.title_rounded,
                                            textDirection: TextDirection.rtl,
                                          ),
                                        ),
                                        SizedBox(width: AppDimens.s4),
                                        Expanded(
                                          child: _buildField(
                                            label: isAr ? 'عنوان البنر بالإنجليزية' : 'Banner Title (EN)',
                                            controller: _bannerTitleEnCtrl,
                                            hint: 'Your Gateway to Global Institutes',
                                            icon: Icons.title_rounded,
                                            textDirection: TextDirection.ltr,
                                            suffixIcon: _bannerTitleTranslate.buildSuffixIcon(),
                                          ),
                                        ),
                                      ],
                                    )
                                  else ...[
                                    _buildField(
                                      label: isAr ? 'عنوان البنر بالعربية' : 'Banner Title (AR)',
                                      controller: _bannerTitleArCtrl,
                                      hint: 'بوابتك إلى المعاهد العالمية',
                                      icon: Icons.title_rounded,
                                      textDirection: TextDirection.rtl,
                                    ),
                                    SizedBox(height: AppDimens.s4),
                                    _buildField(
                                      label: isAr ? 'عنوان البنر بالإنجليزية' : 'Banner Title (EN)',
                                      controller: _bannerTitleEnCtrl,
                                      hint: 'Your Gateway to Global Institutes',
                                      icon: Icons.title_rounded,
                                      textDirection: TextDirection.ltr,
                                      suffixIcon: _bannerTitleTranslate.buildSuffixIcon(),
                                    ),
                                  ],
                                  SizedBox(height: AppDimens.s4),
                                  _buildField(
                                    label: isAr ? 'وصف البنر بالعربية' : 'Banner Subtitle (AR)',
                                    controller: _bannerSubtitleArCtrl,
                                    hint: 'اكتشف أفضل المعاهد التعليمية حول العالم وابدأ رحلتك التعليمية بسهولة',
                                    icon: Icons.subtitles_rounded,
                                    maxLines: 2,
                                    textDirection: TextDirection.rtl,
                                  ),
                                  SizedBox(height: AppDimens.s4),
                                  _buildField(
                                    label: isAr ? 'وصف البنر بالإنجليزية' : 'Banner Subtitle (EN)',
                                    controller: _bannerSubtitleEnCtrl,
                                    hint: 'Discover top educational institutes worldwide and start your learning journey easily',
                                    icon: Icons.subtitles_rounded,
                                    maxLines: 2,
                                    textDirection: TextDirection.ltr,
                                    suffixIcon: _bannerSubtitleTranslate.buildSuffixIcon(),
                                  ),
                                ],
                              );
                            },
                          ),
                        ],
                      ),
                    ),
                  ),
                  SizedBox(height: AppDimens.s6),

                  // ─── Company Identity Card ───────────────────────────────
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
                                child: const Icon(Icons.business_rounded, color: AppColors.navy),
                              ),
                              SizedBox(width: AppDimens.s4),
                              Text(
                                isAr ? 'بيانات هوية ومقر الشركة' : 'Company Identity & Headquarters',
                                style: AppTextStyles.h3.copyWith(color: AppColors.navyDeep),
                              ),
                            ],
                          ),
                          SizedBox(height: AppDimens.s6),
                          LayoutBuilder(
                            builder: (ctx, constraints) {
                              final isWide = constraints.maxWidth > 700;
                              return Column(
                                children: [
                                  if (isWide)
                                    Row(
                                      children: [
                                        Expanded(
                                          child: _buildField(
                                            label: isAr ? 'اسم الشركة بالإنجليزية' : 'Company Name (EN)',
                                            controller: _nameEnCtrl,
                                            hint: 'Go Directly Sdn. Bhd.',
                                            icon: Icons.domain_rounded,
                                            textDirection: TextDirection.ltr,
                                            suffixIcon: _nameTranslate.buildSuffixIcon(),
                                          ),
                                        ),
                                        SizedBox(width: AppDimens.s4),
                                        Expanded(
                                          child: _buildField(
                                            label: isAr ? 'اسم الشركة بالعربية' : 'Company Name (AR)',
                                            controller: _nameArCtrl,
                                            hint: 'جو دايركتلي',
                                            icon: Icons.domain_rounded,
                                            textDirection: TextDirection.rtl,
                                          ),
                                        ),
                                      ],
                                    )
                                  else ...[
                                    _buildField(
                                      label: isAr ? 'اسم الشركة بالإنجليزية' : 'Company Name (EN)',
                                      controller: _nameEnCtrl,
                                      hint: 'Go Directly Sdn. Bhd.',
                                      icon: Icons.domain_rounded,
                                      textDirection: TextDirection.ltr,
                                      suffixIcon: _nameTranslate.buildSuffixIcon(),
                                    ),
                                    SizedBox(height: AppDimens.s4),
                                    _buildField(
                                      label: isAr ? 'اسم الشركة بالعربية' : 'Company Name (AR)',
                                      controller: _nameArCtrl,
                                      hint: 'جو دايركتلي',
                                      icon: Icons.domain_rounded,
                                      textDirection: TextDirection.rtl,
                                    ),
                                  ],
                                  SizedBox(height: AppDimens.s4),
                                  if (isWide)
                                    Row(
                                      children: [
                                        Expanded(
                                          child: _buildField(
                                            label: isAr ? 'الموقع الإلكتروني' : 'Official Website',
                                            controller: _websiteCtrl,
                                            hint: 'www.godirectly.com',
                                            icon: Icons.language_rounded,
                                            textDirection: TextDirection.ltr,
                                          ),
                                        ),
                                        SizedBox(width: AppDimens.s4),
                                        Expanded(
                                          child: _buildField(
                                            label: isAr ? 'هاتف / واتساب التواصل الرسمي' : 'Official Phone / WhatsApp',
                                            controller: _phoneCtrl,
                                            hint: '+60 11-2345 6789',
                                            icon: Icons.phone_rounded,
                                            textDirection: TextDirection.ltr,
                                          ),
                                        ),
                                      ],
                                    )
                                  else ...[
                                    _buildField(
                                      label: isAr ? 'الموقع الإلكتروني' : 'Official Website',
                                      controller: _websiteCtrl,
                                      hint: 'www.godirectly.com',
                                      icon: Icons.language_rounded,
                                      textDirection: TextDirection.ltr,
                                    ),
                                    SizedBox(height: AppDimens.s4),
                                    _buildField(
                                      label: isAr ? 'هاتف / واتساب التواصل الرسمي' : 'Official Phone / WhatsApp',
                                      controller: _phoneCtrl,
                                      hint: '+60 11-2345 6789',
                                      icon: Icons.phone_rounded,
                                      textDirection: TextDirection.ltr,
                                    ),
                                  ],
                                  SizedBox(height: AppDimens.s4),
                                  if (isWide)
                                    Row(
                                      crossAxisAlignment: CrossAxisAlignment.start,
                                      children: [
                                        Expanded(
                                          child: _buildField(
                                            label: isAr ? 'عنوان المقر بالعربية' : 'Headquarters Address (AR)',
                                            controller: _addressArCtrl,
                                            hint: 'كوالالمبور، ماليزيا',
                                            icon: Icons.location_on_rounded,
                                            textDirection: TextDirection.rtl,
                                          ),
                                        ),
                                        SizedBox(width: AppDimens.s4),
                                        Expanded(
                                          child: _buildField(
                                            label: isAr ? 'عنوان المقر بالإنجليزية (يظهر في أسفل الفاتورة)' : 'Headquarters Address (EN - On Invoice)',
                                            controller: _addressEnCtrl,
                                            hint: 'Kuala Lumpur, Malaysia',
                                            icon: Icons.location_on_rounded,
                                            textDirection: TextDirection.ltr,
                                            suffixIcon: _addressTranslate.buildSuffixIcon(),
                                          ),
                                        ),
                                      ],
                                    )
                                  else ...[
                                    _buildField(
                                      label: isAr ? 'عنوان المقر بالعربية' : 'Headquarters Address (AR)',
                                      controller: _addressArCtrl,
                                      hint: 'كوالالمبور، ماليزيا',
                                      icon: Icons.location_on_rounded,
                                      textDirection: TextDirection.rtl,
                                    ),
                                    SizedBox(height: AppDimens.s4),
                                    _buildField(
                                      label: isAr ? 'عنوان المقر بالإنجليزية (يظهر في أسفل الفاتورة)' : 'Headquarters Address (EN - On Invoice)',
                                      controller: _addressEnCtrl,
                                      hint: 'Kuala Lumpur, Malaysia',
                                      icon: Icons.location_on_rounded,
                                      textDirection: TextDirection.ltr,
                                      suffixIcon: _addressTranslate.buildSuffixIcon(),
                                    ),
                                  ],
                                ],
                              );
                            },
                          ),
                        ],
                      ),
                    ),
                  ),
                  SizedBox(height: AppDimens.s6),

                  // ─── Resend Official Email Dispatch Card ────────────────────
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
                                  color: const Color(0xFF16A34A).withAlpha(35),
                                  borderRadius: BorderRadius.circular(AppDimens.radiusLg),
                                ),
                                child: const Icon(Icons.mark_email_read_rounded, color: Color(0xFF16A34A)),
                              ),
                              SizedBox(width: AppDimens.s4),
                              Expanded(
                                child: Column(
                                  crossAxisAlignment: CrossAxisAlignment.start,
                                  children: [
                                    Text(
                                      isAr ? 'خدمة الإرسال الرسمي للفواتير (Resend API)' : 'Official Email Dispatch (Resend API)',
                                      style: AppTextStyles.h3.copyWith(color: AppColors.navyDeep),
                                    ),
                                    SizedBox(height: AppDimens.s1),
                                    Text(
                                      isAr
                                          ? 'إرسال الفواتير وخطابات القبول الرسمية تلقائياً من إيميل الشركة المعتمد مع إرفاق الفاتورة PDF دون استخدام الإيميل الشخصي'
                                          : 'Send official invoices & acceptance letters directly from domain email with attached PDF invoice',
                                      style: AppTextStyles.caption.copyWith(color: AppColors.grey600),
                                    ),
                                  ],
                                ),
                              ),
                            ],
                          ),
                          SizedBox(height: AppDimens.s4),

                          // Notice about domain verification
                          Container(
                            padding: EdgeInsets.all(AppDimens.s4),
                            decoration: BoxDecoration(
                              color: const Color(0xFFEFF6FF),
                              borderRadius: BorderRadius.circular(AppDimens.radiusMd),
                              border: Border.all(color: const Color(0xFFBFDBFE)),
                            ),
                            child: Row(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                const Icon(Icons.info_outline_rounded, color: Color(0xFF1D4ED8), size: 20),
                                SizedBox(width: AppDimens.s3),
                                Expanded(
                                  child: Text(
                                    isAr
                                        ? 'ملاحظة: لضمان وصول الإيميلات من (admissions@godirectly.com) مباشرة للـ Inbox، يرجى استكمال خطوة توثيق الدومين (Domains) في حسابك على resend.com. الكود مجهز الآن بالكامل ومستعد للإرسال الفوري بمجرد التوثيق.'
                                        : 'Note: To ensure delivery from admissions@godirectly.com directly to Inbox, verify your domain in resend.com. The integration is ready for immediate dispatch upon verification.',
                                    style: AppTextStyles.bodySm.copyWith(color: const Color(0xFF1E40AF), height: 1.4),
                                  ),
                                ),
                              ],
                            ),
                          ),
                          SizedBox(height: AppDimens.s6),

                          LayoutBuilder(
                            builder: (ctx, constraints) {
                              final isWide = constraints.maxWidth > 700;
                              return Column(
                                children: [
                                  // API Key field with obscure toggle
                                  Column(
                                    crossAxisAlignment: CrossAxisAlignment.start,
                                    children: [
                                      Text(
                                        isAr ? 'مفتاح الربط (Resend API Key)' : 'Resend API Key',
                                        style: AppTextStyles.labelMd.copyWith(color: AppColors.navyDeep, fontWeight: FontWeight.w600),
                                      ),
                                      SizedBox(height: AppDimens.s1_5),
                                      TextFormField(
                                        controller: _resendApiKeyCtrl,
                                        obscureText: _obscureApiKey,
                                        style: AppTextStyles.bodyMd.copyWith(fontFamily: 'monospace'),
                                        textDirection: TextDirection.ltr,
                                        decoration: InputDecoration(
                                          hintText: 're_xxxxxxxxxxxxxxxxxxxx',
                                          prefixIcon: const Icon(Icons.vpn_key_rounded, color: AppColors.grey500, size: 20),
                                          suffixIcon: IconButton(
                                            icon: Icon(
                                              _obscureApiKey ? Icons.visibility_outlined : Icons.visibility_off_outlined,
                                              color: AppColors.grey600,
                                              size: 20,
                                            ),
                                            onPressed: () => setState(() => _obscureApiKey = !_obscureApiKey),
                                            tooltip: isAr ? 'إظهار / إخفاء' : 'Toggle visibility',
                                          ),
                                          filled: true,
                                          fillColor: AppColors.offWhite,
                                          border: OutlineInputBorder(
                                            borderRadius: BorderRadius.circular(AppDimens.radiusLg),
                                            borderSide: BorderSide(color: AppColors.grey200),
                                          ),
                                          enabledBorder: OutlineInputBorder(
                                            borderRadius: BorderRadius.circular(AppDimens.radiusLg),
                                            borderSide: BorderSide(color: AppColors.grey200),
                                          ),
                                          focusedBorder: OutlineInputBorder(
                                            borderRadius: BorderRadius.circular(AppDimens.radiusLg),
                                            borderSide: const BorderSide(color: AppColors.coral, width: 1.5),
                                          ),
                                          contentPadding: EdgeInsets.symmetric(horizontal: AppDimens.s4, vertical: AppDimens.s3),
                                        ),
                                      ),
                                    ],
                                  ),
                                  SizedBox(height: AppDimens.s4),

                                  if (isWide)
                                    Row(
                                      children: [
                                        Expanded(
                                          child: _buildField(
                                            label: isAr ? 'اسم المرسل الرسمي (يظهر للمعهد والطالب)' : 'Official Sender Display Name',
                                            controller: _resendSenderNameCtrl,
                                            hint: 'Go Directly Admissions',
                                            icon: Icons.badge_rounded,
                                            textDirection: TextDirection.ltr,
                                          ),
                                        ),
                                        SizedBox(width: AppDimens.s4),
                                        Expanded(
                                          child: _buildField(
                                            label: isAr ? 'إيميل المرسل المعتمد (Sender Email)' : 'Authorized Sender Email',
                                            controller: _resendSenderEmailCtrl,
                                            hint: 'admissions@godirectly.app',
                                            icon: Icons.alternate_email_rounded,
                                            textDirection: TextDirection.ltr,
                                          ),
                                        ),
                                      ],
                                    )
                                  else ...[
                                    _buildField(
                                      label: isAr ? 'اسم المرسل الرسمي (يظهر للمعهد والطالب)' : 'Official Sender Display Name',
                                      controller: _resendSenderNameCtrl,
                                      hint: 'Go Directly Admissions',
                                      icon: Icons.badge_rounded,
                                      textDirection: TextDirection.ltr,
                                    ),
                                    SizedBox(height: AppDimens.s4),
                                    _buildField(
                                      label: isAr ? 'إيميل المرسل المعتمد (Sender Email)' : 'Authorized Sender Email',
                                      controller: _resendSenderEmailCtrl,
                                      hint: 'admissions@godirectly.app',
                                      icon: Icons.alternate_email_rounded,
                                      textDirection: TextDirection.ltr,
                                    ),
                                  ],
                                  SizedBox(height: AppDimens.s4),

                                  _buildField(
                                    label: isAr ? 'رابط خادم الإرسال / الوسيط (Resend API Endpoint / Cloudflare Proxy)' : 'Resend API Endpoint / Cloudflare Proxy',
                                    controller: _resendEndpointCtrl,
                                    hint: 'https://api.resend.com/emails',
                                    icon: Icons.alt_route_rounded,
                                    textDirection: TextDirection.ltr,
                                  ),
                                  SizedBox(height: AppDimens.s4),

                                  // Test connection button
                                  Align(
                                    alignment: isAr ? Alignment.centerRight : Alignment.centerLeft,
                                    child: OutlinedButton.icon(
                                      onPressed: _isTestingResend ? null : _handleTestResend,
                                      style: OutlinedButton.styleFrom(
                                        foregroundColor: AppColors.navy,
                                        side: const BorderSide(color: AppColors.navy),
                                        padding: EdgeInsets.symmetric(horizontal: AppDimens.s5, vertical: AppDimens.s3),
                                        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(AppDimens.radiusMd)),
                                      ),
                                      icon: _isTestingResend
                                          ? const SizedBox(width: 16, height: 16, child: CircularProgressIndicator(strokeWidth: 2))
                                          : const Icon(Icons.send_rounded, size: 18),
                                      label: Text(
                                        _isTestingResend
                                            ? (isAr ? 'جارِ فحص الاتصال...' : 'Testing connection...')
                                            : (isAr ? 'اختبار اتصال Resend' : 'Test Resend Connection'),
                                        style: AppTextStyles.labelMd.copyWith(fontWeight: FontWeight.w600),
                                      ),
                                    ),
                                  ),
                                ],
                              );
                            },
                          ),
                        ],
                      ),
                    ),
                  ),

                  SizedBox(height: AppDimens.s8),
                  Align(
                    alignment: isAr ? Alignment.centerLeft : Alignment.centerRight,
                    child: ElevatedButton.icon(
                      onPressed: _isSaving ? null : _saveInfo,
                      style: ElevatedButton.styleFrom(
                        backgroundColor: AppColors.coral,
                        foregroundColor: Colors.white,
                        padding: EdgeInsets.symmetric(horizontal: AppDimens.s8, vertical: AppDimens.s4),
                        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(AppDimens.radiusLg)),
                      ),
                      icon: _isSaving
                          ? const SizedBox(width: 18, height: 18, child: CircularProgressIndicator(color: Colors.white, strokeWidth: 2))
                          : const Icon(Icons.save_rounded, size: 20),
                      label: Text(
                        _isSaving ? (isAr ? 'جارِ الحفظ...' : 'Saving...') : (isAr ? 'حفظ التعديلات' : 'Save Changes'),
                        style: AppTextStyles.labelLg.copyWith(color: Colors.white, fontWeight: FontWeight.bold),
                      ),
                    ),
                  ),
                ],
              ),
            ),
          );
        },
        loading: () => const Center(child: CircularProgressIndicator()),
        error: (err, _) => Center(child: Text('Error loading company info: $err')),
      ),
    );
  }

  Widget _buildField({
    required String label,
    required TextEditingController controller,
    required String hint,
    required IconData icon,
    String? Function(String?)? validator,
    int maxLines = 1,
    int? minLines,
    TextDirection? textDirection,
    Widget? suffixIcon,
  }) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(label, style: AppTextStyles.labelMd.copyWith(color: AppColors.navyDeep, fontWeight: FontWeight.w600)),
        SizedBox(height: AppDimens.s1_5),
        TextFormField(
          controller: controller,
          validator: validator,
          style: AppTextStyles.bodyMd,
          maxLines: maxLines,
          minLines: minLines,
          textDirection: textDirection,
          decoration: InputDecoration(
            hintText: hint,
            prefixIcon: Icon(icon, color: AppColors.grey500, size: 20),
            suffixIcon: suffixIcon,
            filled: true,
            fillColor: AppColors.offWhite,
            border: OutlineInputBorder(
              borderRadius: BorderRadius.circular(AppDimens.radiusLg),
              borderSide: BorderSide(color: AppColors.grey200),
            ),
            enabledBorder: OutlineInputBorder(
              borderRadius: BorderRadius.circular(AppDimens.radiusLg),
              borderSide: BorderSide(color: AppColors.grey200),
            ),
            focusedBorder: OutlineInputBorder(
              borderRadius: BorderRadius.circular(AppDimens.radiusLg),
              borderSide: const BorderSide(color: AppColors.coral, width: 1.5),
            ),
            contentPadding: EdgeInsets.symmetric(horizontal: AppDimens.s4, vertical: AppDimens.s3),
          ),
        ),
      ],
    );
  }
}
