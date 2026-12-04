import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:url_launcher/url_launcher.dart';

import 'package:go_directly_dash/core/theme/theme.dart';
import 'package:go_directly_dash/core/localization/app_localizations.dart';
import 'package:go_directly_dash/features/institutes/data/models/institute_model.dart';
import 'package:go_directly_dash/features/institutes/data/repositories/institutes_repository.dart';

/// Shows the high-end Institute Contacts Management Dialog
void showInstituteContactsDialog(BuildContext context, InstituteModel institute) {
  showDialog(
    context: context,
    barrierDismissible: true,
    builder: (ctx) => _InstituteContactsDialog(institute: institute),
  );
}

class _InstituteContactsDialog extends ConsumerStatefulWidget {
  final InstituteModel institute;

  const _InstituteContactsDialog({required this.institute});

  @override
  ConsumerState<_InstituteContactsDialog> createState() => _InstituteContactsDialogState();
}

class _InstituteContactsDialogState extends ConsumerState<_InstituteContactsDialog> {
  late List<InstituteContact> _contacts;
  bool _isSaving = false;
  bool _isAddingNew = false;
  final _scrollController = ScrollController();

  // New Contact form controllers
  final _titleController = TextEditingController();
  final _valueController = TextEditingController();
  String _selectedType = 'whatsapp'; // 'whatsapp' | 'phone' | 'email'
  bool _setAsPrimary = false;
  final _formKey = GlobalKey<FormState>();

  @override
  void initState() {
    super.initState();
    _contacts = List<InstituteContact>.from(widget.institute.contacts);
  }

  @override
  void dispose() {
    _titleController.dispose();
    _valueController.dispose();
    _scrollController.dispose();
    super.dispose();
  }

  Future<void> _saveChanges() async {
    // 1. If user typed details into the add form, automatically validate and commit it
    if (_valueController.text.trim().isNotEmpty) {
      if (_formKey.currentState != null && !_formKey.currentState!.validate()) {
        return; // Validation failed, stop so the user sees the error
      }
      final newContact = InstituteContact(
        id: 'cnt_${DateTime.now().millisecondsSinceEpoch}',
        title: _titleController.text.trim(),
        value: _valueController.text.trim(),
        type: _selectedType,
        isPrimary: _setAsPrimary,
      );

      if (_setAsPrimary) {
        _contacts = _contacts.map((c) {
          if (c.type == _selectedType) return c.copyWith(isPrimary: false);
          return c;
        }).toList();
      }
      _contacts.add(newContact);
      _titleController.clear();
      _valueController.clear();
      _isAddingNew = false;
      _setAsPrimary = false;
    }

    setState(() => _isSaving = true);
    try {
      await ref.read(institutesRepositoryProvider).updateContacts(widget.institute.id, _contacts);
      if (mounted) {
        setState(() => _isSaving = false);
        Navigator.of(context).pop();
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Row(
              children: [
                const Icon(Icons.check_circle_rounded, color: Colors.white, size: 20),
                SizedBox(width: AppDimens.s2),
                Text(
                  context.isArabic
                      ? 'تم حفظ بيانات التواصل للمعهد بنجاح'
                      : 'Institute contact details saved successfully',
                ),
              ],
            ),
            backgroundColor: const Color(0xFF16A34A),
            behavior: SnackBarBehavior.floating,
          ),
        );
      }
    } catch (e) {
      if (mounted) {
        setState(() => _isSaving = false);
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text(context.isArabic ? 'فشل حفظ البيانات: $e' : 'Failed to save: $e'),
            backgroundColor: AppColors.error,
            behavior: SnackBarBehavior.floating,
          ),
        );
      }
    }
  }

  void _openAddForm() {
    setState(() => _isAddingNew = true);
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (_scrollController.hasClients) {
        _scrollController.animateTo(
          _scrollController.position.maxScrollExtent,
          duration: const Duration(milliseconds: 300),
          curve: Curves.easeOut,
        );
      }
    });
  }

  void _addNewContact() {
    if (!_formKey.currentState!.validate()) return;

    final newContact = InstituteContact(
      id: 'cnt_${DateTime.now().millisecondsSinceEpoch}',
      title: _titleController.text.trim(),
      value: _valueController.text.trim(),
      type: _selectedType,
      isPrimary: _setAsPrimary,
    );

    setState(() {
      if (_setAsPrimary) {
        // Demote existing primary with same category or all
        _contacts = _contacts.map((c) {
          if (c.type == _selectedType) return c.copyWith(isPrimary: false);
          return c;
        }).toList();
      }
      _contacts.add(newContact);
      _titleController.clear();
      _valueController.clear();
      _isAddingNew = false;
      _setAsPrimary = false;
    });
  }

  void _deleteContact(String id) {
    setState(() {
      _contacts.removeWhere((c) => c.id == id);
    });
  }

  void _togglePrimary(InstituteContact contact) {
    setState(() {
      _contacts = _contacts.map((c) {
        if (c.id == contact.id) {
          return c.copyWith(isPrimary: !c.isPrimary);
        } else if (c.type == contact.type && !contact.isPrimary) {
          // If turning this one primary, demote other of same type
          return c.copyWith(isPrimary: false);
        }
        return c;
      }).toList();
    });
  }

  Future<void> _testContact(InstituteContact contact) async {
    try {
      if (contact.isWhatsApp) {
        final clean = contact.value.replaceAll(RegExp(r'[^0-9]'), '');
        final nativeUri = Uri.parse('whatsapp://send?phone=$clean');
        final webUri = Uri.parse('https://wa.me/$clean');

        bool launched = false;
        try {
          launched = await launchUrl(nativeUri, mode: LaunchMode.externalApplication);
        } catch (_) {}
        if (!launched) {
          try {
            launched = await launchUrl(webUri, mode: LaunchMode.platformDefault);
          } catch (_) {}
        }
        if (!launched && mounted) {
          await Clipboard.setData(ClipboardData(text: contact.value));
          if (!mounted) return;
          ScaffoldMessenger.of(context).showSnackBar(
            SnackBar(
              content: Text(
                context.isArabic
                    ? 'تعذر فتح تطبيق واتساب مباشرة (قد لا يكون مثبتاً على الجهاز). تم نسخ الرقم للحافظة: ${contact.value}'
                    : 'WhatsApp app unavailable. Number copied: ${contact.value}',
              ),
              backgroundColor: AppColors.navy,
              behavior: SnackBarBehavior.floating,
            ),
          );
        }
      } else if (contact.isEmail) {
        final url = Uri.parse('mailto:${contact.value}');
        bool launched = false;
        try {
          launched = await launchUrl(url);
        } catch (_) {}
        if (!launched && mounted) {
          await Clipboard.setData(ClipboardData(text: contact.value));
          if (!mounted) return;
          ScaffoldMessenger.of(context).showSnackBar(
            SnackBar(
              content: Text(
                context.isArabic
                    ? 'تعذر فتح تطبيق البريد. تم نسخ الإيميل للحافظة: ${contact.value}'
                    : 'Email app unavailable. Email copied: ${contact.value}',
              ),
              backgroundColor: AppColors.navy,
              behavior: SnackBarBehavior.floating,
            ),
          );
        }
      } else {
        final clean = contact.value.replaceAll(RegExp(r'[^0-9+]'), '');
        final url = Uri.parse('tel:$clean');
        try {
          await launchUrl(url);
        } catch (_) {}
      }
    } catch (e) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text('Error: $e'), backgroundColor: AppColors.error),
        );
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    final isAr = context.isArabic;
    final instituteName = widget.institute.localizedName(isAr ? 'ar' : 'en');

    return Dialog(
      backgroundColor: Colors.transparent,
      insetPadding: EdgeInsets.symmetric(horizontal: AppDimens.s4, vertical: AppDimens.s6),
      child: Center(
        child: Container(
          width: 680.r,
          constraints: BoxConstraints(maxHeight: MediaQuery.of(context).size.height * 0.92),
          decoration: BoxDecoration(
            color: AppColors.white,
            borderRadius: BorderRadius.circular(AppDimens.radius2xl),
            boxShadow: [
              BoxShadow(
                color: AppColors.navy.withAlpha(40),
                blurRadius: 35,
                offset: const Offset(0, 15),
              ),
            ],
          ),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              // ── Header ─────────────────────────────────────────────
              Container(
                padding: EdgeInsets.all(AppDimens.s5),
                decoration: BoxDecoration(
                  color: AppColors.offWhite,
                  borderRadius: BorderRadius.vertical(top: Radius.circular(AppDimens.radius2xl)),
                  border: Border(bottom: BorderSide(color: AppColors.grey200)),
                ),
                child: Row(
                  children: [
                    // Institute Logo/Avatar
                    Container(
                      width: 48.r,
                      height: 48.r,
                      decoration: BoxDecoration(
                        color: AppColors.navy.withAlpha(15),
                        borderRadius: BorderRadius.circular(AppDimens.radiusLg),
                      ),
                      child: ClipRRect(
                        borderRadius: BorderRadius.circular(AppDimens.radiusLg),
                        child: widget.institute.displayLogoUrl.isNotEmpty
                            ? Image.network(
                                widget.institute.displayLogoUrl,
                                fit: BoxFit.cover,
                                errorBuilder: (_, __, ___) => const Icon(Icons.school_rounded, color: AppColors.navy),
                              )
                            : const Icon(Icons.school_rounded, color: AppColors.navy),
                      ),
                    ),
                    SizedBox(width: AppDimens.s4),
                    // Title & Institute Name
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(
                            isAr ? 'بيانات التواصل مع المعهد' : 'Institute Contact Information',
                            style: AppTextStyles.h4.copyWith(color: AppColors.navyDeep),
                          ),
                          SizedBox(height: 2.r),
                          Text(
                            instituteName,
                            style: AppTextStyles.bodySm.copyWith(color: AppColors.grey600),
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                          ),
                        ],
                      ),
                    ),
                    // Close button
                    IconButton(
                      onPressed: () => Navigator.pop(context),
                      icon: const Icon(Icons.close_rounded, color: AppColors.grey500),
                    ),
                  ],
                ),
              ),

              // ── Body ───────────────────────────────────────────────
              Flexible(
                child: SingleChildScrollView(
                  controller: _scrollController,
                  padding: EdgeInsets.all(AppDimens.s6),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.stretch,
                    children: [
                      // Overview summary chip
                      Container(
                        padding: EdgeInsets.symmetric(horizontal: AppDimens.s4, vertical: AppDimens.s3),
                        decoration: BoxDecoration(
                          color: const Color(0xFFEFF6FF),
                          borderRadius: BorderRadius.circular(AppDimens.radiusLg),
                          border: Border.all(color: const Color(0xFFBFDBFE)),
                        ),
                        child: Row(
                          children: [
                            const Icon(Icons.info_outline_rounded, color: Color(0xFF2563EB), size: 20),
                            SizedBox(width: AppDimens.s3),
                            Expanded(
                              child: Text(
                                isAr
                                    ? 'تُستخدم بيانات التواصل هنا لإرسال إشعارات القبول الرسمي وفواتير التسجيل تلقائياً عبر الواتساب أو البريد الإلكتروني.'
                                    : 'These contact channels are used to dispatch official acceptance letters and invoices via WhatsApp or Email.',
                                style: AppTextStyles.bodySm.copyWith(color: const Color(0xFF1E40AF)),
                              ),
                            ),
                          ],
                        ),
                      ),

                      SizedBox(height: AppDimens.s5),

                      // List of Contacts Header
                      Row(
                        mainAxisAlignment: MainAxisAlignment.spaceBetween,
                        children: [
                          Text(
                            isAr ? 'جهات الاتصال المسجلة (${_contacts.length})' : 'Registered Contacts (${_contacts.length})',
                            style: AppTextStyles.labelLg.copyWith(color: AppColors.navyDeep, fontWeight: FontWeight.bold),
                          ),
                          if (!_isAddingNew)
                            TextButton.icon(
                              onPressed: _openAddForm,
                              icon: const Icon(Icons.add_rounded, size: 18),
                              label: Text(isAr ? 'إضافة جهة تواصل' : 'Add Contact'),
                              style: TextButton.styleFrom(
                                foregroundColor: AppColors.coral,
                              ),
                            ),
                        ],
                      ),

                      SizedBox(height: AppDimens.s3),

                      // Existing Contacts List
                      if (_contacts.isEmpty && !_isAddingNew)
                        Container(
                          padding: EdgeInsets.all(AppDimens.s8),
                          decoration: BoxDecoration(
                            color: AppColors.offWhite,
                            borderRadius: BorderRadius.circular(AppDimens.radiusXl),
                            border: Border.all(color: AppColors.grey200, style: BorderStyle.solid),
                          ),
                          child: Column(
                            children: [
                              Icon(Icons.contact_phone_outlined, size: 48.r, color: AppColors.grey400),
                              SizedBox(height: AppDimens.s3),
                              Text(
                                isAr ? 'لا توجد بيانات تواصل مسجلة لهذا المعهد بعد' : 'No contact channels added yet',
                                style: AppTextStyles.bodyMd.copyWith(color: AppColors.grey600),
                              ),
                              SizedBox(height: AppDimens.s3),
                              ElevatedButton.icon(
                                onPressed: _openAddForm,
                                icon: const Icon(Icons.add_rounded, size: 18),
                                label: Text(isAr ? 'إضافة أول جهة تواصل' : 'Add First Contact'),
                                style: ElevatedButton.styleFrom(
                                  backgroundColor: AppColors.navy,
                                  foregroundColor: Colors.white,
                                  padding: EdgeInsets.symmetric(horizontal: AppDimens.s5, vertical: AppDimens.s3),
                                ),
                              ),
                            ],
                          ),
                        )
                      else
                        ..._contacts.map((contact) => _buildContactCard(contact, isAr)),

                      // Add New Contact Form Card
                      if (_isAddingNew) ...[
                        SizedBox(height: AppDimens.s4),
                        _buildAddContactForm(isAr),
                      ],
                    ],
                  ),
                ),
              ),

              // ── Action Footer ──────────────────────────────────────
              Container(
                padding: EdgeInsets.all(AppDimens.s5),
                decoration: BoxDecoration(
                  color: AppColors.offWhite,
                  borderRadius: BorderRadius.vertical(bottom: Radius.circular(AppDimens.radius2xl)),
                  border: Border(top: BorderSide(color: AppColors.grey200)),
                ),
                child: Row(
                  mainAxisAlignment: MainAxisAlignment.end,
                  children: [
                    TextButton(
                      onPressed: () => Navigator.pop(context),
                      child: Text(isAr ? 'إلغاء' : 'Cancel', style: const TextStyle(color: AppColors.grey600)),
                    ),
                    SizedBox(width: AppDimens.s3),
                    ElevatedButton.icon(
                      onPressed: _isSaving ? null : _saveChanges,
                      icon: _isSaving
                          ? const SizedBox(width: 18, height: 18, child: CircularProgressIndicator(strokeWidth: 2, color: Colors.white))
                          : const Icon(Icons.save_rounded, size: 18),
                      label: Text(
                        isAr ? 'حفظ التعديلات' : 'Save Changes',
                        style: const TextStyle(fontWeight: FontWeight.bold),
                      ),
                      style: ElevatedButton.styleFrom(
                        backgroundColor: AppColors.coral,
                        foregroundColor: Colors.white,
                        padding: EdgeInsets.symmetric(horizontal: AppDimens.s6, vertical: AppDimens.s3),
                        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(AppDimens.radiusLg)),
                      ),
                    ),
                  ],
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }

  Widget _buildContactCard(InstituteContact contact, bool isAr) {
    Color typeColor;
    IconData typeIcon;
    String typeLabel;

    switch (contact.type) {
      case 'whatsapp':
        typeColor = const Color(0xFF25D366);
        typeIcon = Icons.chat_bubble_rounded;
        typeLabel = isAr ? 'واتساب' : 'WhatsApp';
        break;
      case 'email':
        typeColor = const Color(0xFFE8573A);
        typeIcon = Icons.email_rounded;
        typeLabel = isAr ? 'بريد إلكتروني' : 'Email';
        break;
      case 'phone':
      default:
        typeColor = const Color(0xFF2563EB);
        typeIcon = Icons.phone_rounded;
        typeLabel = isAr ? 'هاتف' : 'Phone';
        break;
    }

    return Container(
      margin: EdgeInsets.only(bottom: AppDimens.s3),
      padding: EdgeInsets.symmetric(horizontal: AppDimens.s3_5, vertical: AppDimens.s3),
      decoration: BoxDecoration(
        color: AppColors.white,
        borderRadius: BorderRadius.circular(AppDimens.radiusXl),
        border: Border.all(
          color: contact.isPrimary ? AppColors.coral : AppColors.grey200,
          width: contact.isPrimary ? 1.5 : 1,
        ),
        boxShadow: [
          BoxShadow(
            color: AppColors.navy.withAlpha(5),
            blurRadius: 8,
            offset: const Offset(0, 2),
          ),
        ],
      ),
      child: Row(
        children: [
          // Type Icon Badge
          Container(
            padding: EdgeInsets.all(AppDimens.s2_5),
            decoration: BoxDecoration(
              color: typeColor.withAlpha(20),
              borderRadius: BorderRadius.circular(AppDimens.radiusLg),
            ),
            child: Icon(typeIcon, color: typeColor, size: 20.r),
          ),
          SizedBox(width: AppDimens.s3),
          // Info Details
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              mainAxisSize: MainAxisSize.min,
              children: [
                Row(
                  children: [
                    Flexible(
                      child: Text(
                        contact.title.isNotEmpty ? contact.title : typeLabel,
                        style: AppTextStyles.labelLg.copyWith(color: AppColors.navyDeep, fontWeight: FontWeight.bold),
                        overflow: TextOverflow.ellipsis,
                        maxLines: 1,
                      ),
                    ),
                    if (contact.isPrimary) ...[
                      SizedBox(width: AppDimens.s1_5),
                      Container(
                        padding: EdgeInsets.symmetric(horizontal: AppDimens.s2, vertical: 1.5.r),
                        decoration: BoxDecoration(
                          color: AppColors.coral.withAlpha(25),
                          borderRadius: BorderRadius.circular(AppDimens.radiusSm),
                        ),
                        child: Text(
                          isAr ? 'رئيسي' : 'Primary',
                          style: AppTextStyles.labelSm.copyWith(color: AppColors.coral, fontWeight: FontWeight.bold, fontSize: 10),
                        ),
                      ),
                    ],
                  ],
                ),
                SizedBox(height: 2.r),
                Directionality(
                  textDirection: TextDirection.ltr,
                  child: Text(
                    contact.value,
                    style: AppTextStyles.bodyMd.copyWith(color: AppColors.grey700, fontFamily: 'monospace', fontSize: 12),
                    overflow: TextOverflow.ellipsis,
                    maxLines: 1,
                  ),
                ),
              ],
            ),
          ),
          SizedBox(width: AppDimens.s1),
          // Actions: compact icon buttons to prevent RenderFlex overflow
          IconButton(
            tooltip: isAr ? 'اختبار الرابط' : 'Test Contact',
            visualDensity: VisualDensity.compact,
            padding: EdgeInsets.zero,
            constraints: const BoxConstraints.tightFor(width: 32, height: 32),
            icon: const Icon(Icons.open_in_new_rounded, size: 18, color: AppColors.navy),
            onPressed: () => _testContact(contact),
          ),
          IconButton(
            tooltip: contact.isPrimary ? (isAr ? 'إلغاء التعيين كرئيسي' : 'Unset Primary') : (isAr ? 'تعيين كرئيسي' : 'Set as Primary'),
            visualDensity: VisualDensity.compact,
            padding: EdgeInsets.zero,
            constraints: const BoxConstraints.tightFor(width: 32, height: 32),
            icon: Icon(
              contact.isPrimary ? Icons.star_rounded : Icons.star_border_rounded,
              size: 20,
              color: contact.isPrimary ? Colors.amber : AppColors.grey400,
            ),
            onPressed: () => _togglePrimary(contact),
          ),
          IconButton(
            tooltip: isAr ? 'حذف' : 'Delete',
            visualDensity: VisualDensity.compact,
            padding: EdgeInsets.zero,
            constraints: const BoxConstraints.tightFor(width: 32, height: 32),
            icon: const Icon(Icons.delete_outline_rounded, size: 18, color: AppColors.error),
            onPressed: () => _deleteContact(contact.id),
          ),
        ],
      ),
    );
  }

  Widget _buildAddContactForm(bool isAr) {
    return Container(
      padding: EdgeInsets.all(AppDimens.s5),
      decoration: BoxDecoration(
        color: AppColors.offWhite,
        borderRadius: BorderRadius.circular(AppDimens.radiusXl),
        border: Border.all(color: AppColors.grey300),
      ),
      child: Form(
        key: _formKey,
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Row(
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              children: [
                Text(
                  isAr ? 'إضافة جهة تواصل جديدة' : 'Add New Contact Channel',
                  style: AppTextStyles.labelLg.copyWith(color: AppColors.navyDeep, fontWeight: FontWeight.bold),
                ),
                IconButton(
                  onPressed: () => setState(() => _isAddingNew = false),
                  icon: const Icon(Icons.close_rounded, size: 20),
                ),
              ],
            ),
            SizedBox(height: AppDimens.s3),

            // Type Segment (Only WhatsApp and Email as requested)
            SegmentedButton<String>(
              segments: [
                ButtonSegment(
                  value: 'whatsapp',
                  label: Text(isAr ? 'واتساب' : 'WhatsApp'),
                  icon: const Icon(Icons.chat_bubble_outline_rounded, size: 16),
                ),
                ButtonSegment(
                  value: 'email',
                  label: Text(isAr ? 'إيميل' : 'Email'),
                  icon: const Icon(Icons.mail_outline_rounded, size: 16),
                ),
              ],
              selected: {_selectedType},
              onSelectionChanged: (newVal) => setState(() => _selectedType = newVal.first),
              style: const ButtonStyle(
                visualDensity: VisualDensity.compact,
              ),
            ),
            SizedBox(height: AppDimens.s4),

            // Title / Label
            TextFormField(
              controller: _titleController,
              decoration: InputDecoration(
                labelText: isAr ? 'المسمى / الوصف (اختياري)' : 'Label / Department (Optional)',
                hintText: isAr ? 'مثال: مكتب القبول الدولي، مسؤول الواتساب' : 'e.g. International Admissions, WhatsApp Coordinator',
                border: OutlineInputBorder(borderRadius: BorderRadius.circular(AppDimens.radiusLg)),
                filled: true,
                fillColor: AppColors.white,
                contentPadding: EdgeInsets.symmetric(horizontal: AppDimens.s4, vertical: AppDimens.s3),
              ),
            ),
            SizedBox(height: AppDimens.s3),

            // Value (Phone or Email)
            TextFormField(
              controller: _valueController,
              keyboardType: _selectedType == 'email' ? TextInputType.emailAddress : TextInputType.phone,
              textDirection: TextDirection.ltr,
              validator: (v) {
                if (v == null || v.trim().isEmpty) {
                  return isAr ? 'يرجى إدخال الرقم أو البريد الإلكتروني' : 'Value cannot be empty';
                }
                if (_selectedType == 'email' && !v.contains('@')) {
                  return isAr ? 'يرجى إدخال بريد إلكتروني صحيح' : 'Invalid email format';
                }
                return null;
              },
              decoration: InputDecoration(
                labelText: _selectedType == 'email'
                    ? (isAr ? 'البريد الإلكتروني' : 'Email Address')
                    : (isAr ? 'رقم الهاتف مع رمز الدولة' : 'Phone Number with Country Code'),
                hintText: _selectedType == 'email' ? 'admissions@institute.edu' : '+60 12 345 6789',
                prefixIcon: Icon(
                  _selectedType == 'email' ? Icons.email_outlined : Icons.phone_android_rounded,
                  color: AppColors.navy,
                ),
                border: OutlineInputBorder(borderRadius: BorderRadius.circular(AppDimens.radiusLg)),
                filled: true,
                fillColor: AppColors.white,
                contentPadding: EdgeInsets.symmetric(horizontal: AppDimens.s4, vertical: AppDimens.s3),
              ),
            ),
            SizedBox(height: AppDimens.s3),

            // Primary switch (wrapped in Material to avoid ListTile background warning)
            Material(
              color: Colors.transparent,
              child: CheckboxListTile(
                contentPadding: EdgeInsets.zero,
                title: Text(
                  isAr ? 'تعيين كجهة اتصال رئيسية لهذا المعهد' : 'Set as primary contact channel',
                  style: AppTextStyles.bodySm,
                ),
                value: _setAsPrimary,
                onChanged: (val) => setState(() => _setAsPrimary = val ?? false),
                controlAffinity: ListTileControlAffinity.leading,
              ),
            ),
            SizedBox(height: AppDimens.s3),

            // Form Action Buttons
            Row(
              mainAxisAlignment: MainAxisAlignment.end,
              children: [
                TextButton(
                  onPressed: () {
                    setState(() {
                      _isAddingNew = false;
                      _titleController.clear();
                      _valueController.clear();
                    });
                  },
                  child: Text(isAr ? 'إلغاء' : 'Cancel', style: const TextStyle(color: AppColors.grey600)),
                ),
                SizedBox(width: AppDimens.s2),
                ElevatedButton.icon(
                  onPressed: _addNewContact,
                  icon: const Icon(Icons.add_rounded, size: 18),
                  label: Text(isAr ? 'إضافة إلى القائمة' : 'Add to List'),
                  style: ElevatedButton.styleFrom(
                    backgroundColor: AppColors.navy,
                    foregroundColor: Colors.white,
                    padding: EdgeInsets.symmetric(horizontal: AppDimens.s5, vertical: AppDimens.s3),
                    shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(AppDimens.radiusLg)),
                  ),
                ),
              ],
            ),
          ],
        ),
      ),
    );
  }
}
