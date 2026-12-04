import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_directly_dash/core/theme/theme.dart';
import 'package:go_directly_dash/core/localization/app_localizations.dart';
import '../../data/models/institute_model.dart';
import '../../../countries/data/repositories/countries_repository.dart';
import '../../../countries/data/models/country_model.dart';

/// Elite form section for managing Institute Bank Details & Payment Methods
/// Contains 15 fields with UX enhancements (quick currency selection, chips, autofill)
class BankDetailsFormSection extends ConsumerStatefulWidget {
  final InstituteBankDetails? initialDetails;
  final ValueChanged<InstituteBankDetails> onChanged;
  final String? defaultInstituteName;
  final String? defaultCountry;

  const BankDetailsFormSection({
    super.key,
    this.initialDetails,
    required this.onChanged,
    this.defaultInstituteName,
    this.defaultCountry,
  });

  @override
  ConsumerState<BankDetailsFormSection> createState() => _BankDetailsFormSectionState();
}

class _BankDetailsFormSectionState extends ConsumerState<BankDetailsFormSection> {
  late final TextEditingController _instNameCtrl;
  late final TextEditingController _countryCtrl;
  late final TextEditingController _onlineLinkCtrl;
  late final TextEditingController _beneficiaryCtrl;
  late final TextEditingController _accountNoCtrl;
  late final TextEditingController _ibanCtrl;
  late final TextEditingController _bankNameCtrl;
  late final TextEditingController _swiftCtrl;
  late final TextEditingController _intermediaryCtrl;
  late final TextEditingController _branchCtrl;
  late final TextEditingController _branchCodeCtrl;
  late final TextEditingController _bankAddressCtrl;
  late final TextEditingController _otherMethodsCtrl;
  late final TextEditingController _notesCtrl;

  String? _selectedCountryId;
  String _currency = 'USD';
  bool _isExpanded = true;

  static const List<String> _commonCurrencies = [
    'RM',
    'USD',
    'SAR',
    'EUR',
    'GBP',
    'JPY',
    'PHP',
    'ZAR',
    'AED',
    'AUD',
    'CAD',
    'QAR',
    'KWD',
    'BHD',
    'OMR',
    'EGP',
    'TRY',
  ];

  static const List<String> _quickPaymentChips = [
    'Flywire',
    'Western Union',
    'Credit / Debit Card',
    'Cash on Arrival',
    'Direct Wire Transfer',
    'University Online Portal',
    'Stripe Gateway',
    'PayPal',
  ];

  final Set<String> _selectedChips = {};
  final List<String> _customChips = [];
  final Map<String, TextEditingController> _additionalControllers = {};

  String _canonicalChipName(String key) {
    for (final chip in _quickPaymentChips) {
      if (chip.toLowerCase() == key.toLowerCase() ||
          (chip == 'PayPal' && key.toLowerCase().startsWith('paypal')) ||
          (chip == 'Stripe Gateway' && key.toLowerCase().startsWith('stripe')) ||
          (chip == 'Western Union' && key.toLowerCase().contains('western')) ||
          (chip == 'Cash on Arrival' && key.toLowerCase().contains('cash')) ||
          (chip == 'Flywire' && key.toLowerCase().contains('flywire'))) {
        return chip;
      }
    }
    return key;
  }

  @override
  void initState() {
    super.initState();
    final d = widget.initialDetails;

    _instNameCtrl = TextEditingController(text: d?.instituteName.isNotEmpty == true ? d!.instituteName : (widget.defaultInstituteName ?? ''));
    _countryCtrl = TextEditingController(text: d?.country.isNotEmpty == true ? d!.country : (widget.defaultCountry ?? ''));
    _currency = (d != null && d.currency.isNotEmpty) ? d.currency : 'USD';
    _onlineLinkCtrl = TextEditingController(text: d?.onlinePaymentLink ?? '');
    _beneficiaryCtrl = TextEditingController(text: d?.beneficiaryName ?? '');
    _accountNoCtrl = TextEditingController(text: d?.accountNumber ?? '');
    _ibanCtrl = TextEditingController(text: d?.iban ?? '');
    _bankNameCtrl = TextEditingController(text: d?.bankName ?? '');
    _swiftCtrl = TextEditingController(text: d?.swiftCode ?? '');
    _intermediaryCtrl = TextEditingController(text: d?.intermediaryBank ?? '');
    _branchCtrl = TextEditingController(text: d?.branch ?? '');
    _branchCodeCtrl = TextEditingController(text: d?.branchCode ?? '');
    _bankAddressCtrl = TextEditingController(text: d?.bankAddress ?? '');
    _otherMethodsCtrl = TextEditingController(text: d?.otherPaymentMethods ?? '');
    _notesCtrl = TextEditingController(text: d?.notes ?? '');

    // Parse existing additional payment methods
    if (d != null) {
      d.additionalPaymentMethods.forEach((rawKey, rawVal) {
        final canonicalKey = _canonicalChipName(rawKey);
        _selectedChips.add(canonicalKey);
        if (!_quickPaymentChips.contains(canonicalKey) && !_customChips.contains(canonicalKey)) {
          _customChips.add(canonicalKey);
        }
        final ctrl = TextEditingController(text: rawVal);
        ctrl.addListener(_notifyChange);
        _additionalControllers[canonicalKey] = ctrl;
      });

      // Backward fallback: if no additionalPaymentMethods were present but otherPaymentMethods has content
      if (_additionalControllers.isEmpty && d.otherPaymentMethods.isNotEmpty) {
        for (final chip in _quickPaymentChips) {
          if (d.otherPaymentMethods.toLowerCase().contains(chip.toLowerCase())) {
            _selectedChips.add(chip);
            final ctrl = TextEditingController();
            ctrl.addListener(_notifyChange);
            _additionalControllers[chip] = ctrl;
          }
        }
      }
    }

    _instNameCtrl.addListener(_notifyChange);
    _countryCtrl.addListener(_notifyChange);
    _onlineLinkCtrl.addListener(_notifyChange);
    _beneficiaryCtrl.addListener(_notifyChange);
    _accountNoCtrl.addListener(_notifyChange);
    _ibanCtrl.addListener(_notifyChange);
    _bankNameCtrl.addListener(_notifyChange);
    _swiftCtrl.addListener(_notifyChange);
    _intermediaryCtrl.addListener(_notifyChange);
    _branchCtrl.addListener(_notifyChange);
    _branchCodeCtrl.addListener(_notifyChange);
    _bankAddressCtrl.addListener(_notifyChange);
    _otherMethodsCtrl.addListener(_notifyChange);
    _notesCtrl.addListener(_notifyChange);
  }

  @override
  void dispose() {
    _instNameCtrl.dispose();
    _countryCtrl.dispose();
    _onlineLinkCtrl.dispose();
    _beneficiaryCtrl.dispose();
    _accountNoCtrl.dispose();
    _ibanCtrl.dispose();
    _bankNameCtrl.dispose();
    _swiftCtrl.dispose();
    _intermediaryCtrl.dispose();
    _branchCtrl.dispose();
    _branchCodeCtrl.dispose();
    _bankAddressCtrl.dispose();
    _otherMethodsCtrl.dispose();
    _notesCtrl.dispose();
    for (final ctrl in _additionalControllers.values) {
      ctrl.dispose();
    }
    super.dispose();
  }

  void _notifyChange() {
    final Map<String, String> additionalMap = {};
    for (final entry in _additionalControllers.entries) {
      final val = entry.value.text.trim();
      if (val.isNotEmpty) {
        additionalMap[entry.key] = val;
      }
    }

    final formattedOther = additionalMap.entries
        .map((e) => '${e.key}: ${e.value}')
        .join(', ');

    final details = InstituteBankDetails(
      instituteName: _instNameCtrl.text.trim(),
      country: _countryCtrl.text.trim(),
      currency: _currency,
      onlinePaymentLink: _onlineLinkCtrl.text.trim(),
      beneficiaryName: _beneficiaryCtrl.text.trim(),
      accountNumber: _accountNoCtrl.text.trim(),
      iban: _ibanCtrl.text.trim(),
      bankName: _bankNameCtrl.text.trim(),
      swiftCode: _swiftCtrl.text.trim(),
      intermediaryBank: _intermediaryCtrl.text.trim(),
      branch: _branchCtrl.text.trim(),
      branchCode: _branchCodeCtrl.text.trim(),
      bankAddress: _bankAddressCtrl.text.trim(),
      otherPaymentMethods: formattedOther.isNotEmpty ? formattedOther : _otherMethodsCtrl.text.trim(),
      additionalPaymentMethods: additionalMap,
      notes: _notesCtrl.text.trim(),
    );
    widget.onChanged(details);
  }

  void _toggleChip(String chip) {
    setState(() {
      if (_selectedChips.contains(chip)) {
        _selectedChips.remove(chip);
        _additionalControllers[chip]?.dispose();
        _additionalControllers.remove(chip);
      } else {
        _selectedChips.add(chip);
        final ctrl = TextEditingController();
        ctrl.addListener(_notifyChange);
        _additionalControllers[chip] = ctrl;
      }
    });
    _notifyChange();
  }

  void _autofillDefaults() {
    if (widget.defaultInstituteName != null && widget.defaultInstituteName!.isNotEmpty) {
      if (_instNameCtrl.text.isEmpty) {
        _instNameCtrl.text = widget.defaultInstituteName!;
      }
      if (_beneficiaryCtrl.text.isEmpty) {
        _beneficiaryCtrl.text = widget.defaultInstituteName!;
      }
    }
    final countries = ref.read(countriesStreamProvider).value;
    if (widget.defaultCountry != null && widget.defaultCountry!.isNotEmpty) {
      final matched = countries?.where((c) =>
          c.id == widget.defaultCountry ||
          c.nameAr == widget.defaultCountry ||
          c.nameEn == widget.defaultCountry).firstOrNull;
      if (matched != null) {
        setState(() {
          _selectedCountryId = matched.id;
          _countryCtrl.text = matched.localizedName(context.isArabic ? 'ar' : 'en');
          if (matched.currency.isNotEmpty) {
            _currency = matched.currency;
          }
        });
      } else if (_countryCtrl.text.isEmpty) {
        _countryCtrl.text = widget.defaultCountry!;
      }
    }
    _notifyChange();
  }

  @override
  Widget build(BuildContext context) {
    final isAr = context.isArabic;
    final countriesAsync = ref.watch(countriesStreamProvider);
    final countriesList = countriesAsync.value;

    // Auto-resolve country id if currently unset
    if (_selectedCountryId == null && countriesList != null && countriesList.isNotEmpty) {
      final candidate = _countryCtrl.text.isNotEmpty ? _countryCtrl.text : widget.defaultCountry;
      if (candidate != null && candidate.isNotEmpty) {
        final matched = countriesList.where((c) =>
            c.id == candidate ||
            c.nameAr.toLowerCase() == candidate.toLowerCase() ||
            c.nameEn.toLowerCase() == candidate.toLowerCase()).firstOrNull;
        if (matched != null) {
          _selectedCountryId = matched.id;
          if (_countryCtrl.text.isEmpty || _countryCtrl.text == matched.id) {
            _countryCtrl.text = matched.localizedName(isAr ? 'ar' : 'en');
          }
          if (_currency == 'USD' && matched.currency.isNotEmpty) {
            _currency = matched.currency;
          }
        }
      }
    }

    return Container(
      decoration: BoxDecoration(
        color: AppColors.white,
        borderRadius: AppDimens.bRadiusLg,
        border: Border.all(color: AppColors.navy.withValues(alpha: 0.15), width: 1.2),
        boxShadow: [
          BoxShadow(
            color: AppColors.navy.withValues(alpha: 0.04),
            blurRadius: 12,
            offset: const Offset(0, 4),
          ),
        ],
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          // Header Card
          InkWell(
            onTap: () => setState(() => _isExpanded = !_isExpanded),
            borderRadius: BorderRadius.vertical(top: Radius.circular(AppDimens.radiusLg)),
            child: Container(
              padding: EdgeInsets.symmetric(horizontal: AppDimens.s4, vertical: AppDimens.s3),
              decoration: BoxDecoration(
                color: AppColors.navy.withValues(alpha: 0.05),
                borderRadius: _isExpanded
                    ? BorderRadius.vertical(top: Radius.circular(AppDimens.radiusLg))
                    : AppDimens.bRadiusLg,
              ),
              child: Row(
                children: [
                  Container(
                    padding: const EdgeInsets.all(8),
                    decoration: BoxDecoration(
                      color: AppColors.navy,
                      borderRadius: BorderRadius.circular(8),
                    ),
                    child: const Icon(Icons.account_balance_rounded, color: AppColors.white, size: 20),
                  ),
                  SizedBox(width: AppDimens.s3),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Wrap(
                          crossAxisAlignment: WrapCrossAlignment.center,
                          spacing: 8,
                          runSpacing: 4,
                          children: [
                            Text(
                              isAr ? 'بيانات الحساب البنكي وطرق الدفع' : 'Bank Details & Payment Methods',
                              style: AppTextStyles.h3.copyWith(fontSize: 15, color: AppColors.navy),
                            ),
                            Container(
                              padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 2),
                              decoration: BoxDecoration(
                                color: AppColors.coral.withValues(alpha: 0.15),
                                borderRadius: BorderRadius.circular(4),
                              ),
                              child: const Text(
                                '15 حقل',
                                style: TextStyle(
                                  color: AppColors.coral,
                                  fontSize: 10,
                                  fontWeight: FontWeight.bold,
                                ),
                              ),
                            ),
                          ],
                        ),
                        const SizedBox(height: 2),
                        Text(
                          isAr
                              ? 'معلومات التحويل البنكي ورابط الدفع الإلكتروني المعتمد للمعهد'
                              : 'Official institute bank transfer & electronic payment methods',
                          style: TextStyle(color: AppColors.grey600, fontSize: 12),
                        ),
                      ],
                    ),
                  ),
                  if ((widget.defaultInstituteName != null && widget.defaultInstituteName!.isNotEmpty) ||
                      (widget.defaultCountry != null && widget.defaultCountry!.isNotEmpty))
                    IconButton(
                      tooltip: isAr ? 'استيراد من بيانات المعهد' : 'Autofill from Institute Info',
                      icon: const Icon(Icons.auto_fix_high_rounded, color: AppColors.coral),
                      onPressed: _autofillDefaults,
                    ),
                  Icon(
                    _isExpanded ? Icons.keyboard_arrow_up_rounded : Icons.keyboard_arrow_down_rounded,
                    color: AppColors.navy,
                  ),
                ],
              ),
            ),
          ),

          if (_isExpanded) ...[
            Padding(
              padding: EdgeInsets.all(AppDimens.s4),
              child: LayoutBuilder(
                builder: (context, constraints) {
                  final isWide = constraints.maxWidth > 650;

                  return Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      // Sub-header Banner
                      Container(
                        padding: const EdgeInsets.all(10),
                        decoration: BoxDecoration(
                          color: const Color(0xFFF1F5F9),
                          borderRadius: BorderRadius.circular(8),
                          border: Border.all(color: const Color(0xFFCBD5E1), width: 0.6),
                        ),
                        child: Row(
                          children: [
                            const Icon(Icons.info_outline_rounded, color: AppColors.navy, size: 18),
                            const SizedBox(width: 8),
                            Expanded(
                              child: Text(
                                isAr
                                    ? 'هذه البيانات تظهر في الفواتير الرسمية للطلاب ونماذج التسجيل والمطالبات المالية.'
                                    : 'These details are displayed on official invoices, registration dossiers, and settlement notices.',
                                style: const TextStyle(fontSize: 12, color: Color(0xFF334155)),
                              ),
                            ),
                          ],
                        ),
                      ),
                      SizedBox(height: AppDimens.s4),

                      // Fields 1 & 2: Institute Name & Country (with Flag & Real Name)
                      if (isWide)
                        Row(
                          children: [
                            Expanded(child: _buildTextField(_instNameCtrl, isAr ? '1. المعهد / الجامعة' : '1. Institute / University', 'e.g. Oxford Language Centre', Icons.school_outlined)),
                            SizedBox(width: AppDimens.s4),
                            Expanded(child: _buildCountryField(countriesList, isAr)),
                          ],
                        )
                      else ...[
                        _buildTextField(_instNameCtrl, isAr ? '1. المعهد / الجامعة' : '1. Institute / University', 'e.g. Oxford Language Centre', Icons.school_outlined),
                        SizedBox(height: AppDimens.s3),
                        _buildCountryField(countriesList, isAr),
                      ],
                      SizedBox(height: AppDimens.s3),

                      // Fields 3 & 4: Currency & Online Payment Link
                      if (isWide)
                        Row(
                          children: [
                            Expanded(
                              flex: 4,
                              child: _buildCurrencyDropdown(isAr),
                            ),
                            SizedBox(width: AppDimens.s4),
                            Expanded(
                              flex: 6,
                              child: _buildTextField(_onlineLinkCtrl, isAr ? '4. رابط الدفع الإلكتروني' : '4. Online Payment Link', 'https://flywire.com/pay/...', Icons.link_rounded),
                            ),
                          ],
                        )
                      else ...[
                        _buildCurrencyDropdown(isAr),
                        SizedBox(height: AppDimens.s3),
                        _buildTextField(_onlineLinkCtrl, isAr ? '4. رابط الدفع الإلكتروني' : '4. Online Payment Link', 'https://flywire.com/pay/...', Icons.link_rounded),
                      ],
                      SizedBox(height: AppDimens.s3),

                      // Fields 5 & 6: Beneficiary Name & Account Number
                      if (isWide)
                        Row(
                          children: [
                            Expanded(child: _buildTextField(_beneficiaryCtrl, isAr ? '5. اسم المستفيد' : '5. Beneficiary Name', 'e.g. EMS Academy Sdn Bhd', Icons.person_outline_rounded)),
                            SizedBox(width: AppDimens.s4),
                            Expanded(child: _buildTextField(_accountNoCtrl, isAr ? '6. رقم الحساب' : '6. Account Number', 'e.g. 800912345678', Icons.numbers_rounded)),
                          ],
                        )
                      else ...[
                        _buildTextField(_beneficiaryCtrl, isAr ? '5. اسم المستفيد' : '5. Beneficiary Name', 'e.g. EMS Academy Sdn Bhd', Icons.person_outline_rounded),
                        SizedBox(height: AppDimens.s3),
                        _buildTextField(_accountNoCtrl, isAr ? '6. رقم الحساب' : '6. Account Number', 'e.g. 800912345678', Icons.numbers_rounded),
                      ],
                      SizedBox(height: AppDimens.s3),

                      // Fields 7 & 8: IBAN & Bank Name
                      if (isWide)
                        Row(
                          children: [
                            Expanded(child: _buildTextField(_ibanCtrl, isAr ? '7. رقم الآيبان (IBAN)' : '7. IBAN', 'e.g. MY64CIMB800912345678', Icons.credit_card_rounded)),
                            SizedBox(width: AppDimens.s4),
                            Expanded(child: _buildTextField(_bankNameCtrl, isAr ? '8. اسم البنك' : '8. Bank Name', 'e.g. CIMB Bank / Maybank', Icons.account_balance_outlined)),
                          ],
                        )
                      else ...[
                        _buildTextField(_ibanCtrl, isAr ? '7. رقم الآيبان (IBAN)' : '7. IBAN', 'e.g. MY64CIMB800912345678', Icons.credit_card_rounded),
                        SizedBox(height: AppDimens.s3),
                        _buildTextField(_bankNameCtrl, isAr ? '8. اسم البنك' : '8. Bank Name', 'e.g. CIMB Bank / Maybank', Icons.account_balance_outlined),
                      ],
                      SizedBox(height: AppDimens.s3),

                      // Fields 9 & 10: SWIFT/BIC & Intermediary Bank / Routing
                      if (isWide)
                        Row(
                          children: [
                            Expanded(child: _buildTextField(_swiftCtrl, isAr ? '9. رمز السويفت (SWIFT / BIC)' : '9. SWIFT / BIC Code', 'e.g. CIBBMYKL', Icons.domain_verification_rounded)),
                            SizedBox(width: AppDimens.s4),
                            Expanded(child: _buildTextField(_intermediaryCtrl, isAr ? '10. البنك الوسيط / رقم التوجيه' : '10. Intermediary Bank / Routing Number', 'e.g. Chase Bank NY / Routing 021000021', Icons.alt_route_rounded)),
                          ],
                        )
                      else ...[
                        _buildTextField(_swiftCtrl, isAr ? '9. رمز السويفت (SWIFT / BIC)' : '9. SWIFT / BIC Code', 'e.g. CIBBMYKL', Icons.domain_verification_rounded),
                        SizedBox(height: AppDimens.s3),
                        _buildTextField(_intermediaryCtrl, isAr ? '10. البنك الوسيط / رقم التوجيه' : '10. Intermediary Bank / Routing Number', 'e.g. Chase Bank NY / Routing 021000021', Icons.alt_route_rounded),
                      ],
                      SizedBox(height: AppDimens.s3),

                      // Fields 11 & 12: Branch & Branch Code
                      if (isWide)
                        Row(
                          children: [
                            Expanded(child: _buildTextField(_branchCtrl, isAr ? '11. الفرع' : '11. Branch', 'e.g. Kuala Lumpur Main Branch', Icons.location_city_rounded)),
                            SizedBox(width: AppDimens.s4),
                            Expanded(child: _buildTextField(_branchCodeCtrl, isAr ? '12. رمز الفرع / رمز التوجيه' : '12. Branch Code / Routing Code', 'e.g. 14001', Icons.pin_drop_outlined)),
                          ],
                        )
                      else ...[
                        _buildTextField(_branchCtrl, isAr ? '11. الفرع' : '11. Branch', 'e.g. Kuala Lumpur Main Branch', Icons.location_city_rounded),
                        SizedBox(height: AppDimens.s3),
                        _buildTextField(_branchCodeCtrl, isAr ? '12. رمز الفرع / رمز التوجيه' : '12. Branch Code / Routing Code', 'e.g. 14001', Icons.pin_drop_outlined),
                      ],
                      SizedBox(height: AppDimens.s3),

                      // Field 13: Bank Address
                      _buildTextField(_bankAddressCtrl, isAr ? '13. عنوان البنك' : '13. Bank Address', 'e.g. Jalan Raja Laut, 50350 Kuala Lumpur, Malaysia', Icons.map_outlined),
                      SizedBox(height: AppDimens.s4),

                      // Field 14: Other Payment Methods (Dedicated field per selected method)
                      Row(
                        mainAxisAlignment: MainAxisAlignment.spaceBetween,
                        children: [
                          Text(
                            isAr ? '14. قنوات دفع أخرى:' : '14. Other Payment Methods:',
                            style: AppTextStyles.labelLg.copyWith(color: AppColors.navy, fontWeight: FontWeight.bold),
                          ),
                          TextButton.icon(
                            onPressed: () => _showAddCustomChannelDialog(isAr),
                            icon: const Icon(Icons.add_rounded, size: 16),
                            label: Text(
                              isAr ? 'قناة مخصصة' : 'Custom Channel',
                              style: const TextStyle(fontSize: 12, fontWeight: FontWeight.bold),
                            ),
                            style: TextButton.styleFrom(
                              foregroundColor: AppColors.coral,
                              padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
                              minimumSize: Size.zero,
                              tapTargetSize: MaterialTapTargetSize.shrinkWrap,
                            ),
                          ),
                        ],
                      ),
                      const SizedBox(height: 6),
                      Wrap(
                        spacing: 8,
                        runSpacing: 6,
                        children: [
                          ..._quickPaymentChips,
                          ..._customChips,
                        ].map((chip) {
                          final isSelected = _selectedChips.contains(chip);
                          return FilterChip(
                            selected: isSelected,
                            label: Text(chip),
                            labelStyle: TextStyle(
                              color: isSelected ? AppColors.white : AppColors.navy,
                              fontWeight: isSelected ? FontWeight.bold : FontWeight.normal,
                              fontSize: 12,
                            ),
                            selectedColor: AppColors.navy,
                            backgroundColor: const Color(0xFFF1F5F9),
                            checkmarkColor: AppColors.white,
                            onSelected: (_) => _toggleChip(chip),
                          );
                        }).toList(),
                      ),
                      const SizedBox(height: 10),

                      // Dedicated text fields for each selected payment method
                      if (_selectedChips.isEmpty)
                        Container(
                          padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 10),
                          decoration: BoxDecoration(
                            color: const Color(0xFFF8FAFC),
                            borderRadius: BorderRadius.circular(8),
                            border: Border.all(color: AppColors.grey200),
                          ),
                          child: Row(
                            children: [
                              const Icon(Icons.info_outline_rounded, size: 16, color: AppColors.grey500),
                              const SizedBox(width: 8),
                              Expanded(
                                child: Text(
                                  isAr
                                      ? 'اختر من القنوات أعلاه (مثل PayPal أو Flywire أو Western Union) لفتح حقل مخصص لإدخال تفاصيله.'
                                      : 'Select any payment method above (e.g. PayPal, Flywire, Western Union) to open its dedicated details field.',
                                  style: const TextStyle(fontSize: 12, color: AppColors.grey600),
                                ),
                              ),
                            ],
                          ),
                        )
                      else
                        Column(
                          crossAxisAlignment: CrossAxisAlignment.stretch,
                          children: _selectedChips.map((chip) {
                            final ctrl = _additionalControllers.putIfAbsent(chip, () {
                              final c = TextEditingController();
                              c.addListener(_notifyChange);
                              return c;
                            });
                            return Padding(
                              padding: const EdgeInsets.only(bottom: 10),
                              child: _buildDedicatedPaymentMethodField(chip, ctrl, isAr),
                            );
                          }).toList(),
                        ),

                      SizedBox(height: AppDimens.s3),

                      // Field 15: Notes
                      _buildTextField(
                        _notesCtrl,
                        isAr ? '15. ملاحظات بنكية وشروط التحويل' : '15. Banking Notes & Wire Transfer Terms',
                        isAr ? 'مثال: يرجى كتابة اسم الطالب ورقم الجواز في وصف الحوالة' : 'e.g. Please state student full name & reference in transfer description',
                        Icons.notes_rounded,
                        maxLines: 2,
                      ),
                    ],
                  );
                },
              ),
            ),
          ],
        ],
      ),
    );
  }

  IconData _iconForChip(String chip) {
    final lower = chip.toLowerCase();
    if (lower.contains('paypal')) return Icons.account_balance_wallet_rounded;
    if (lower.contains('flywire')) return Icons.send_to_mobile_rounded;
    if (lower.contains('western')) return Icons.public_rounded;
    if (lower.contains('stripe')) return Icons.credit_card_rounded;
    if (lower.contains('card')) return Icons.payment_rounded;
    if (lower.contains('cash')) return Icons.payments_rounded;
    if (lower.contains('portal')) return Icons.language_rounded;
    if (lower.contains('wire') || lower.contains('transfer')) return Icons.account_balance_rounded;
    return Icons.payment_rounded;
  }

  String _hintForChip(String chip, bool isAr) {
    final lower = chip.toLowerCase();
    if (lower.contains('paypal')) {
      return isAr ? 'أدخل بريد حساب PayPal أو رابط الدفع (e.g. billing@institute.edu)' : 'e.g. billing@institute.edu or paypal.me/institute';
    } else if (lower.contains('flywire')) {
      return isAr ? 'رابط بوابة Flywire أو كود الدفع (e.g. https://payment.flywire.com/pay/...)' : 'e.g. https://payment.flywire.com/pay/institute';
    } else if (lower.contains('western')) {
      return isAr ? 'بيانات المستلم: الاسم الكامل، المدينة، الدولة' : 'e.g. Full Beneficiary Name, City, Country';
    } else if (lower.contains('stripe')) {
      return isAr ? 'رابط صفحة الدفع عبر Stripe' : 'e.g. https://buy.stripe.com/...';
    } else if (lower.contains('cash')) {
      return isAr ? 'شروط السداد نقداً عند الوصول للمعهد' : 'e.g. Payable in cash at campus registrar upon arrival';
    } else if (lower.contains('card')) {
      return isAr ? 'قنوات وشروط الدفع بالبطاقة' : 'e.g. Visa/Mastercard accepted at finance counter';
    } else if (lower.contains('portal')) {
      return isAr ? 'رابط بوابة الدفع الإلكتروني المباشر' : 'e.g. https://portal.institute.edu/pay';
    } else if (lower.contains('wire') || lower.contains('transfer')) {
      return isAr ? 'تعليمات وبيانات التحويل المباشر' : 'e.g. Direct wire transfer guidelines';
    }
    return isAr ? 'أدخل تفاصيل وبيانات وسيلة الدفع' : 'Enter payment channel details';
  }

  Widget _buildDedicatedPaymentMethodField(String chip, TextEditingController controller, bool isAr) {
    final icon = _iconForChip(chip);
    final hint = _hintForChip(chip, isAr);

    return Container(
      decoration: BoxDecoration(
        color: const Color(0xFFF8FAFC),
        borderRadius: BorderRadius.circular(10),
        border: Border.all(color: const Color(0xFFCBD5E1), width: 1.2),
      ),
      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 8),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Container(
                padding: const EdgeInsets.all(5),
                decoration: BoxDecoration(
                  color: AppColors.navy.withValues(alpha: 0.1),
                  borderRadius: BorderRadius.circular(6),
                ),
                child: Icon(icon, size: 16, color: AppColors.navy),
              ),
              const SizedBox(width: 8),
              Expanded(
                child: Text(
                  chip,
                  style: const TextStyle(
                    fontSize: 13,
                    fontWeight: FontWeight.bold,
                    color: AppColors.navyDeep,
                  ),
                ),
              ),
              IconButton(
                icon: const Icon(Icons.close_rounded, size: 18, color: AppColors.grey500),
                tooltip: isAr ? 'إزالة وسيلة الدفع' : 'Remove method',
                onPressed: () => _toggleChip(chip),
                splashRadius: 18,
                padding: EdgeInsets.zero,
                constraints: const BoxConstraints(minWidth: 28, minHeight: 28),
              ),
            ],
          ),
          const SizedBox(height: 6),
          TextFormField(
            controller: controller,
            style: const TextStyle(fontSize: 13),
            decoration: InputDecoration(
              hintText: hint,
              hintStyle: const TextStyle(color: AppColors.grey400, fontSize: 11.5),
              contentPadding: const EdgeInsets.symmetric(horizontal: 10, vertical: 10),
              border: OutlineInputBorder(
                borderRadius: BorderRadius.circular(7),
                borderSide: const BorderSide(color: Color(0xFFE2E8F0)),
              ),
              enabledBorder: OutlineInputBorder(
                borderRadius: BorderRadius.circular(7),
                borderSide: const BorderSide(color: Color(0xFFE2E8F0)),
              ),
              focusedBorder: OutlineInputBorder(
                borderRadius: BorderRadius.circular(7),
                borderSide: const BorderSide(color: AppColors.navy, width: 1.5),
              ),
              filled: true,
              fillColor: Colors.white,
            ),
          ),
        ],
      ),
    );
  }

  void _showAddCustomChannelDialog(bool isAr) {
    final customNameCtrl = TextEditingController();
    showDialog(
      context: context,
      builder: (ctx) => AlertDialog(
        title: Text(isAr ? 'إضافة قناة دفع إضافية' : 'Add Custom Payment Channel'),
        content: TextField(
          controller: customNameCtrl,
          autofocus: true,
          decoration: InputDecoration(
            hintText: isAr ? 'اسم القناة (مثل: WeChat Pay أو STC Pay)' : 'e.g. WeChat Pay, Apple Pay',
          ),
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(ctx),
            child: Text(isAr ? 'إلغاء' : 'Cancel'),
          ),
          ElevatedButton(
            onPressed: () {
              final name = customNameCtrl.text.trim();
              if (name.isNotEmpty) {
                Navigator.pop(ctx);
                setState(() {
                  if (!_customChips.contains(name) && !_quickPaymentChips.contains(name)) {
                    _customChips.add(name);
                  }
                  if (!_selectedChips.contains(name)) {
                    _selectedChips.add(name);
                    final ctrl = TextEditingController();
                    ctrl.addListener(_notifyChange);
                    _additionalControllers[name] = ctrl;
                  }
                });
                _notifyChange();
              }
            },
            child: Text(isAr ? 'إضافة' : 'Add'),
          ),
        ],
      ),
    );
  }

  Widget _buildTextField(
    TextEditingController controller,
    String label,
    String hint,
    IconData icon, {
    int maxLines = 1,
  }) {
    return TextFormField(
      controller: controller,
      maxLines: maxLines,
      style: const TextStyle(fontSize: 13.5),
      decoration: InputDecoration(
        labelText: label,
        hintText: hint,
        hintStyle: TextStyle(color: AppColors.grey400, fontSize: 12),
        prefixIcon: Icon(icon, size: 18, color: AppColors.navy.withValues(alpha: 0.7)),
        contentPadding: const EdgeInsets.symmetric(horizontal: 12, vertical: 12),
        border: OutlineInputBorder(
          borderRadius: BorderRadius.circular(8),
          borderSide: BorderSide(color: AppColors.grey300),
        ),
        enabledBorder: OutlineInputBorder(
          borderRadius: BorderRadius.circular(8),
          borderSide: BorderSide(color: AppColors.grey300),
        ),
        focusedBorder: OutlineInputBorder(
          borderRadius: BorderRadius.circular(8),
          borderSide: const BorderSide(color: AppColors.navy, width: 1.5),
        ),
        filled: true,
        fillColor: const Color(0xFFFBFDFF),
      ),
    );
  }

  Widget _buildCountryField(List<CountryModel>? countries, bool isAr) {
    if (countries == null || countries.isEmpty) {
      return _buildTextField(
        _countryCtrl,
        isAr ? '2. الدولة' : '2. Country',
        'e.g. Malaysia / Philippines',
        Icons.public_rounded,
      );
    }

    final hasMatchingCountry = countries.any((c) => c.id == _selectedCountryId);

    return DropdownButtonFormField<String>(
      initialValue: hasMatchingCountry ? _selectedCountryId : null,
      isExpanded: true,
      decoration: InputDecoration(
        labelText: isAr ? '2. الدولة المعتمدة' : '2. Operating Country',
        prefixIcon: const Icon(Icons.public_rounded, size: 18, color: AppColors.navy),
        contentPadding: const EdgeInsets.symmetric(horizontal: 12, vertical: 12),
        border: OutlineInputBorder(
          borderRadius: BorderRadius.circular(8),
          borderSide: BorderSide(color: AppColors.grey300),
        ),
        enabledBorder: OutlineInputBorder(
          borderRadius: BorderRadius.circular(8),
          borderSide: BorderSide(color: AppColors.grey300),
        ),
        focusedBorder: OutlineInputBorder(
          borderRadius: BorderRadius.circular(8),
          borderSide: const BorderSide(color: AppColors.navy, width: 1.5),
        ),
        filled: true,
        fillColor: const Color(0xFFFBFDFF),
      ),
      hint: Text(
        _countryCtrl.text.isNotEmpty ? _countryCtrl.text : (isAr ? 'اختر الدولة' : 'Select Country'),
        style: TextStyle(fontSize: 13, color: _countryCtrl.text.isNotEmpty ? AppColors.navyDeep : AppColors.grey500),
        overflow: TextOverflow.ellipsis,
      ),
      items: countries.map((c) {
        return DropdownMenuItem<String>(
          value: c.id,
          child: Row(
            children: [
              Text(c.flag, style: const TextStyle(fontSize: 18)),
              const SizedBox(width: 8),
              Expanded(
                child: Text(
                  '${c.localizedName(isAr ? 'ar' : 'en')} (${c.nameEn != c.nameAr ? (isAr ? c.nameEn : c.nameAr) : ""})'.trim(),
                  style: const TextStyle(fontSize: 13, fontWeight: FontWeight.w600, color: AppColors.navyDeep),
                  overflow: TextOverflow.ellipsis,
                ),
              ),
              Container(
                padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 2),
                decoration: BoxDecoration(
                  color: AppColors.coral.withValues(alpha: 0.12),
                  borderRadius: BorderRadius.circular(4),
                ),
                child: Text(
                  c.currency,
                  style: const TextStyle(fontSize: 10, fontWeight: FontWeight.bold, color: AppColors.coral),
                ),
              ),
            ],
          ),
        );
      }).toList(),
      onChanged: (id) {
        if (id == null) return;
        final selected = countries.where((c) => c.id == id).firstOrNull;
        if (selected != null) {
          setState(() {
            _selectedCountryId = selected.id;
            _countryCtrl.text = selected.localizedName(isAr ? 'ar' : 'en');
            if (selected.currency.isNotEmpty) {
              _currency = selected.currency;
            }
          });
          _notifyChange();
        }
      },
    );
  }

  Widget _buildCurrencyDropdown(bool isAr) {
    final normCur = _currency == 'Peso' ? 'PHP' : (_currency == 'R' ? 'ZAR' : (_currency == 'MYR' ? 'RM' : _currency));
    final currencyList = <String>[];
    for (final c in _commonCurrencies) {
      if (!currencyList.contains(c)) currencyList.add(c);
    }
    if (normCur.isNotEmpty && !currencyList.contains(normCur)) {
      currencyList.insert(0, normCur);
    }
    final effectiveValue = currencyList.contains(normCur) ? normCur : (currencyList.isNotEmpty ? currencyList.first : 'USD');

    return DropdownButtonFormField<String>(
      initialValue: effectiveValue,
      decoration: InputDecoration(
        labelText: isAr ? '3. العملة' : '3. Currency',
        prefixIcon: const Icon(Icons.currency_exchange_rounded, size: 18, color: AppColors.navy),
        contentPadding: const EdgeInsets.symmetric(horizontal: 12, vertical: 12),
        border: OutlineInputBorder(
          borderRadius: BorderRadius.circular(8),
          borderSide: BorderSide(color: AppColors.grey300),
        ),
        filled: true,
        fillColor: const Color(0xFFFBFDFF),
      ),
      items: currencyList.map((c) {
        return DropdownMenuItem<String>(
          value: c,
          child: Text(
            c,
            style: const TextStyle(fontWeight: FontWeight.bold, fontSize: 13.5),
          ),
        );
      }).toList(),
      onChanged: (val) {
        if (val != null) {
          setState(() => _currency = val);
          _notifyChange();
        }
      },
    );
  }
}
