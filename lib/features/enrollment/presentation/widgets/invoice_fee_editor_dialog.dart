import 'package:flutter/material.dart';
import 'package:go_directly_dash/core/theme/theme.dart';
import 'package:go_directly_dash/core/localization/app_localizations.dart';
import 'package:go_directly_dash/features/enrollment/data/models/invoice_data.dart';
import 'package:go_directly_dash/features/institutes/data/models/institute_model.dart';

/// Shows the interactive Fee, Discount, and Commission Editor Dialog
void showInvoiceFeeEditorDialog({
  required BuildContext context,
  required InvoiceData invoiceData,
  InstituteModel? institute,
  required ValueChanged<InvoiceData> onSave,
}) {
  showDialog(
    context: context,
    barrierDismissible: false,
    builder: (ctx) => _InvoiceFeeEditorDialog(
      invoiceData: invoiceData,
      institute: institute,
      onSave: onSave,
    ),
  );
}

class _InvoiceFeeEditorDialog extends StatefulWidget {
  final InvoiceData invoiceData;
  final InstituteModel? institute;
  final ValueChanged<InvoiceData> onSave;

  const _InvoiceFeeEditorDialog({
    required this.invoiceData,
    this.institute,
    required this.onSave,
  });

  @override
  State<_InvoiceFeeEditorDialog> createState() => _InvoiceFeeEditorDialogState();
}

class _InvoiceFeeEditorDialogState extends State<_InvoiceFeeEditorDialog> with SingleTickerProviderStateMixin {
  late TabController _tabController;
  late List<InvoiceFeeItem> _feeItems;
  late List<InvoiceFeeItem> _discountItems;
  late List<InvoiceLocalFeeItem> _localFeeItems;

  late TextEditingController _commDescCtrl;
  late TextEditingController _commRateCtrl;
  late TextEditingController _commAmountCtrl;
  late TextEditingController _commBankCtrl;
  late TextEditingController _commBeneficiaryCtrl;
  late TextEditingController _commAccountCtrl;
  late TextEditingController _commSwiftCtrl;
  late TextEditingController _commBranchCtrl;
  late TextEditingController _exchangeRateCtrl;

  @override
  void initState() {
    super.initState();
    _tabController = TabController(length: 4, vsync: this);
    final inv = widget.invoiceData;
    _feeItems = inv.feeItems.map((e) => e.copyWith()).toList();
    _discountItems = inv.discountItems.map((e) => e.copyWith()).toList();
    _localFeeItems = inv.localFeeItems.map((e) => e.copyWith()).toList();

    _commDescCtrl = TextEditingController(text: inv.commissionDescription);
    _commRateCtrl = TextEditingController(text: inv.commissionRate.toStringAsFixed(0));
    _commAmountCtrl = TextEditingController(text: inv.commissionAmount.toStringAsFixed(2));
    _commBankCtrl = TextEditingController(text: inv.commissionBankName);
    _commBeneficiaryCtrl = TextEditingController(text: inv.commissionBeneficiary);
    _commAccountCtrl = TextEditingController(text: inv.commissionAccountNo);
    _commSwiftCtrl = TextEditingController(text: inv.commissionSwift);
    _commBranchCtrl = TextEditingController(text: inv.commissionBranch);
    _exchangeRateCtrl = TextEditingController(text: inv.exchangeRate.toString());
  }

  @override
  void dispose() {
    _tabController.dispose();
    _commDescCtrl.dispose();
    _commRateCtrl.dispose();
    _commAmountCtrl.dispose();
    _commBankCtrl.dispose();
    _commBeneficiaryCtrl.dispose();
    _commAccountCtrl.dispose();
    _commSwiftCtrl.dispose();
    _commBranchCtrl.dispose();
    _exchangeRateCtrl.dispose();
    super.dispose();
  }

  double get _subtotal => _feeItems.fold(0.0, (sum, i) => sum + i.amount);
  double get _discounts => _discountItems.fold(0.0, (sum, i) => sum + i.amount);
  double get _totalPayable => (_subtotal - _discounts).clamp(0.0, double.infinity);

  void _recalcCommission() {
    final rate = double.tryParse(_commRateCtrl.text) ?? 20.0;
    final tuition = _feeItems.where((i) => i.name.toLowerCase().contains('tuition')).firstOrNull?.amount ?? 0.0;
    final accom = _feeItems.where((i) => i.name.toLowerCase().contains('accom')).firstOrNull?.amount ?? 0.0;
    final instDisc = _discountItems.where((i) => i.name.toLowerCase().contains('institute') || i.name.toLowerCase().contains('promo')).firstOrNull?.amount ?? 0.0;

    double base;
    if (_commDescCtrl.text.toLowerCase().contains('tuition + accommodation') || _commDescCtrl.text.toLowerCase().contains('accommodation')) {
      base = (tuition + accom - instDisc).clamp(0.0, double.infinity);
    } else {
      base = (tuition - instDisc).clamp(0.0, double.infinity);
    }

    final comm = base * (rate / 100.0);
    setState(() {
      _commAmountCtrl.text = comm.toStringAsFixed(2);
    });
  }

  void _addNewFeeItem() {
    final nameCtrl = TextEditingController();
    final amountCtrl = TextEditingController();
    final paidToCtrl = TextEditingController(text: 'Go Directly - now');

    showDialog(
      context: context,
      builder: (ctx) => AlertDialog(
        title: Text(context.isArabic ? 'إضافة بند رسوم جديد' : 'Add Fee Item'),
        content: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            TextField(controller: nameCtrl, decoration: InputDecoration(labelText: context.isArabic ? 'اسم البند' : 'Item Name')),
            const SizedBox(height: 10),
            TextField(controller: paidToCtrl, decoration: InputDecoration(labelText: context.isArabic ? 'جهة / توقيت الدفع' : 'Paid To / When')),
            const SizedBox(height: 10),
            TextField(controller: amountCtrl, keyboardType: TextInputType.number, decoration: InputDecoration(labelText: context.isArabic ? 'المبلغ' : 'Amount')),
          ],
        ),
        actions: [
          TextButton(onPressed: () => Navigator.pop(ctx), child: Text(context.isArabic ? 'إلغاء' : 'Cancel')),
          ElevatedButton(
            onPressed: () {
              final amount = double.tryParse(amountCtrl.text) ?? 0.0;
              if (nameCtrl.text.isNotEmpty && amount > 0) {
                setState(() {
                  _feeItems.add(InvoiceFeeItem(
                    id: 'f_${DateTime.now().millisecondsSinceEpoch}',
                    name: nameCtrl.text.trim(),
                    paidTo: paidToCtrl.text.trim(),
                    amount: amount,
                  ));
                });
                _recalcCommission();
              }
              Navigator.pop(ctx);
            },
            child: Text(context.isArabic ? 'إضافة' : 'Add'),
          ),
        ],
      ),
    );
  }

  void _addNewDiscount() {
    final nameCtrl = TextEditingController();
    final valueCtrl = TextEditingController();
    bool isPercentage = false;
    String targetBase = 'subtotal';
    final currency = widget.invoiceData.currency;
    final isAr = context.isArabic;

    showDialog(
      context: context,
      builder: (ctx) => StatefulBuilder(
        builder: (dialogCtx, setDlgState) {
          final inputVal = double.tryParse(valueCtrl.text.trim()) ?? 0.0;
          final tuitionAmount = _feeItems.where((i) => i.name.toLowerCase().contains('tuition') || i.name.toLowerCase().contains('دراسة') || i.name.toLowerCase().contains('دورة')).firstOrNull?.amount ?? _subtotal;
          final baseForPct = targetBase == 'tuition' ? tuitionAmount : _subtotal;
          final calculatedAmount = isPercentage ? (baseForPct * (inputVal / 100.0)) : inputVal;

          return AlertDialog(
            title: Text(isAr ? 'إضافة خصم جديد' : 'Add New Discount'),
            content: SingleChildScrollView(
              child: Column(
                mainAxisSize: MainAxisSize.min,
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  TextField(
                    controller: nameCtrl,
                    decoration: InputDecoration(
                      labelText: isAr ? 'وصف الخصم (مثال: خصم خاص أو منحة)' : 'Discount Name / Reason',
                      hintText: isAr ? 'خصم خاص' : 'Special Discount',
                      border: const OutlineInputBorder(),
                    ),
                  ),
                  const SizedBox(height: 14),
                  Text(
                    isAr ? 'نوع الخصم:' : 'Discount Type:',
                    style: const TextStyle(fontWeight: FontWeight.bold, fontSize: 13),
                  ),
                  const SizedBox(height: 6),
                  Row(
                    children: [
                      Expanded(
                        child: ChoiceChip(
                          label: Center(child: Text(isAr ? 'مبلغ ثابت ($currency)' : 'Fixed Amount ($currency)')),
                          selected: !isPercentage,
                          onSelected: (val) {
                            if (val) setDlgState(() => isPercentage = false);
                          },
                        ),
                      ),
                      const SizedBox(width: 8),
                      Expanded(
                        child: ChoiceChip(
                          label: Center(child: Text(isAr ? 'نسبة مئوية (%)' : 'Percentage (%)')),
                          selected: isPercentage,
                          onSelected: (val) {
                            if (val) setDlgState(() => isPercentage = true);
                          },
                        ),
                      ),
                    ],
                  ),
                  const SizedBox(height: 12),
                  if (isPercentage) ...[
                    DropdownButtonFormField<String>(
                      value: targetBase,
                      decoration: InputDecoration(
                        labelText: isAr ? 'تطبيق النسبة على:' : 'Apply Percentage to:',
                        isDense: true,
                        border: const OutlineInputBorder(),
                      ),
                      items: [
                        DropdownMenuItem(
                          value: 'subtotal',
                          child: Text(isAr ? 'إجمالي الرسوم (${_subtotal.toStringAsFixed(2)} $currency)' : 'Subtotal (${_subtotal.toStringAsFixed(2)} $currency)'),
                        ),
                        DropdownMenuItem(
                          value: 'tuition',
                          child: Text(isAr ? 'رسوم الدراسة فقط (${tuitionAmount.toStringAsFixed(2)} $currency)' : 'Tuition Only (${tuitionAmount.toStringAsFixed(2)} $currency)'),
                        ),
                      ],
                      onChanged: (v) {
                        if (v != null) setDlgState(() => targetBase = v);
                      },
                    ),
                    const SizedBox(height: 12),
                  ],
                  TextField(
                    controller: valueCtrl,
                    keyboardType: const TextInputType.numberWithOptions(decimal: true),
                    onChanged: (_) => setDlgState(() {}),
                    decoration: InputDecoration(
                      labelText: isPercentage
                          ? (isAr ? 'النسبة المئوية (%) مثال: 10' : 'Percentage (%) e.g. 10')
                          : (isAr ? 'المبلغ المخصوم ($currency)' : 'Discount Amount ($currency)'),
                      suffixText: isPercentage ? '%' : currency,
                      border: const OutlineInputBorder(),
                    ),
                  ),
                  if (isPercentage && inputVal > 0) ...[
                    const SizedBox(height: 10),
                    Container(
                      padding: const EdgeInsets.all(10),
                      decoration: BoxDecoration(
                        color: Colors.green.shade50,
                        borderRadius: BorderRadius.circular(8),
                        border: Border.all(color: Colors.green.shade300),
                      ),
                      child: Row(
                        children: [
                          Icon(Icons.check_circle_outline, color: Colors.green.shade800, size: 18),
                          const SizedBox(width: 8),
                          Expanded(
                            child: Text(
                              isAr
                                  ? 'قيمة الخصم المحسوبة: ${calculatedAmount.toStringAsFixed(2)} $currency (${inputVal.toStringAsFixed(1)}% من ${baseForPct.toStringAsFixed(2)} $currency)'
                                  : 'Calculated Discount: ${calculatedAmount.toStringAsFixed(2)} $currency (${inputVal.toStringAsFixed(1)}% of ${baseForPct.toStringAsFixed(2)} $currency)',
                              style: TextStyle(color: Colors.green.shade900, fontWeight: FontWeight.bold, fontSize: 12),
                            ),
                          ),
                        ],
                      ),
                    ),
                  ],
                ],
              ),
            ),
            actions: [
              TextButton(onPressed: () => Navigator.pop(ctx), child: Text(isAr ? 'إلغاء' : 'Cancel')),
              ElevatedButton(
                onPressed: () {
                  final finalAmount = calculatedAmount;
                  var discName = nameCtrl.text.trim();
                  if (discName.isEmpty) {
                    discName = isPercentage 
                        ? (isAr ? 'خصم ${inputVal.toStringAsFixed(0)}%' : 'Discount ${inputVal.toStringAsFixed(0)}%')
                        : (isAr ? 'خصم خاص' : 'Special Discount');
                  } else if (isPercentage && !discName.contains('%')) {
                    discName = '$discName (${inputVal.toStringAsFixed(0)}%)';
                  }

                  if (finalAmount > 0) {
                    setState(() {
                      _discountItems.add(InvoiceFeeItem(
                        id: 'd_${DateTime.now().millisecondsSinceEpoch}',
                        name: discName,
                        paidTo: 'Deducted',
                        amount: finalAmount,
                        isDiscount: true,
                      ));
                    });
                    _recalcCommission();
                  }
                  Navigator.pop(ctx);
                },
                child: Text(isAr ? 'إضافة الخصم' : 'Add Discount'),
              ),
            ],
          );
        },
      ),
    );
  }

  void _addNewLocalFee() {
    final nameCtrl = TextEditingController();
    final localAmountCtrl = TextEditingController();
    final usdAmountCtrl = TextEditingController();
    final paidToCtrl = TextEditingController(text: 'Institute - on arrival');
    bool isRef = false;

    showDialog(
      context: context,
      builder: (ctx) => StatefulBuilder(
        builder: (context, setDlgState) => AlertDialog(
          title: Text(context.isArabic ? 'إضافة رسوم تدفع عند الوصول' : 'Add Local Fee (Paid on Arrival)'),
          content: SingleChildScrollView(
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                TextField(controller: nameCtrl, decoration: InputDecoration(labelText: context.isArabic ? 'اسم الرسم' : 'Fee Name')),
                const SizedBox(height: 10),
                TextField(controller: paidToCtrl, decoration: InputDecoration(labelText: context.isArabic ? 'جهة الدفع' : 'Paid To')),
                const SizedBox(height: 10),
                TextField(controller: localAmountCtrl, keyboardType: TextInputType.number, decoration: InputDecoration(labelText: '${context.isArabic ? 'المبلغ بالعملة المحلية' : 'Amount in Local'} (${widget.invoiceData.localCurrencyCode})')),
                const SizedBox(height: 10),
                TextField(controller: usdAmountCtrl, keyboardType: TextInputType.number, decoration: InputDecoration(labelText: context.isArabic ? 'المبلغ التقريبي بالدولار (اختياري)' : 'Approx. USD (Optional)')),
                const SizedBox(height: 10),
                CheckboxListTile(
                  title: Text(context.isArabic ? 'تأمين مسترد (Refundable)' : 'Refundable Deposit'),
                  value: isRef,
                  onChanged: (v) => setDlgState(() => isRef = v ?? false),
                ),
              ],
            ),
          ),
          actions: [
            TextButton(onPressed: () => Navigator.pop(ctx), child: Text(context.isArabic ? 'إلغاء' : 'Cancel')),
            ElevatedButton(
              onPressed: () {
                final localAmt = double.tryParse(localAmountCtrl.text) ?? 0.0;
                final usdAmt = double.tryParse(usdAmountCtrl.text) ?? 0.0;
                if (nameCtrl.text.isNotEmpty && localAmt > 0) {
                  setState(() {
                    _localFeeItems.add(InvoiceLocalFeeItem(
                      id: 'l_${DateTime.now().millisecondsSinceEpoch}',
                      name: nameCtrl.text.trim(),
                      paidTo: paidToCtrl.text.trim(),
                      localAmount: localAmt,
                      approxUsd: usdAmt,
                      isRefundable: isRef,
                    ));
                  });
                }
                Navigator.pop(ctx);
              },
              child: Text(context.isArabic ? 'إضافة' : 'Add'),
            ),
          ],
        ),
      ),
    );
  }

  void _saveAll() {
    final updated = widget.invoiceData.copyWith(
      feeItems: _feeItems,
      discountItems: _discountItems,
      localFeeItems: _localFeeItems,
      commissionDescription: _commDescCtrl.text.trim(),
      commissionRate: double.tryParse(_commRateCtrl.text) ?? widget.invoiceData.commissionRate,
      commissionAmount: double.tryParse(_commAmountCtrl.text) ?? widget.invoiceData.commissionAmount,
      commissionBankName: _commBankCtrl.text.trim(),
      commissionBeneficiary: _commBeneficiaryCtrl.text.trim(),
      commissionAccountNo: _commAccountCtrl.text.trim(),
      commissionSwift: _commSwiftCtrl.text.trim(),
      commissionBranch: _commBranchCtrl.text.trim(),
      exchangeRate: double.tryParse(_exchangeRateCtrl.text) ?? widget.invoiceData.exchangeRate,
    );

    widget.onSave(updated);
    Navigator.pop(context);
  }

  @override
  Widget build(BuildContext context) {
    final isAr = context.isArabic;
    final currency = widget.invoiceData.currency;

    return Dialog(
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
      insetPadding: const EdgeInsets.symmetric(horizontal: 16, vertical: 24),
      child: Container(
        width: 850,
        height: 650,
        decoration: BoxDecoration(
          color: AppColors.white,
          borderRadius: BorderRadius.circular(16),
        ),
        child: Column(
          children: [
            // Top Bar
            Container(
              padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 14),
              decoration: const BoxDecoration(
                color: AppColors.navy,
                borderRadius: BorderRadius.vertical(top: Radius.circular(16)),
              ),
              child: Row(
                children: [
                  const Icon(Icons.edit_note_rounded, color: AppColors.white, size: 24),
                  const SizedBox(width: 10),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          isAr ? 'تعديل بنود الفاتورة والعمولة (مرونة 100%)' : 'Dynamic Fee & Commission Editor (100% Flexible)',
                          style: AppTextStyles.h3.copyWith(color: AppColors.white, fontSize: 16),
                        ),
                        Text(
                          '${widget.invoiceData.instituteName} • #${widget.invoiceData.invoiceNo}',
                          style: TextStyle(color: AppColors.white.withValues(alpha: 0.8), fontSize: 12),
                        ),
                      ],
                    ),
                  ),
                  IconButton(
                    icon: const Icon(Icons.close_rounded, color: AppColors.white),
                    onPressed: () => Navigator.pop(context),
                  ),
                ],
              ),
            ),

            // Tab Bar
            Container(
              color: const Color(0xFFF1F5F9),
              child: TabBar(
                controller: _tabController,
                labelColor: AppColors.navy,
                unselectedLabelColor: AppColors.grey600,
                indicatorColor: AppColors.coral,
                indicatorWeight: 3,
                tabs: [
                  Tab(icon: const Icon(Icons.receipt_long_rounded, size: 18), text: isAr ? 'رسوم الدورة (الجدول 1)' : 'Course Fees (Table 1)'),
                  Tab(icon: const Icon(Icons.discount_rounded, size: 18), text: isAr ? 'الخصومات' : 'Discounts'),
                  Tab(icon: const Icon(Icons.percent_rounded, size: 18), text: isAr ? 'العمولة للمعهد' : 'Institute Commission'),
                  Tab(icon: const Icon(Icons.flight_land_rounded, size: 18), text: isAr ? 'رسوم الوصول' : 'Local Fees'),
                ],
              ),
            ),

            // Tab Views
            Expanded(
              child: TabBarView(
                controller: _tabController,
                children: [
                  _buildTable1Tab(isAr, currency),
                  _buildDiscountsTab(isAr, currency),
                  _buildCommissionTab(isAr, currency),
                  _buildLocalFeesTab(isAr),
                ],
              ),
            ),

            // Summary Bar & Action Buttons
            Container(
              padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
              decoration: BoxDecoration(
                color: const Color(0xFFF8FAFC),
                border: Border(top: BorderSide(color: AppColors.grey300)),
                borderRadius: const BorderRadius.vertical(bottom: Radius.circular(16)),
              ),
              child: LayoutBuilder(
                builder: (context, constraints) {
                  final isCompact = constraints.maxWidth < 620;

                  final summaryContent = Wrap(
                    spacing: 14,
                    runSpacing: 4,
                    children: [
                      Text(
                        '${isAr ? "المجموع الفرعي:" : "Subtotal:"} $currency ${_subtotal.toStringAsFixed(2)}',
                        style: const TextStyle(fontWeight: FontWeight.bold, fontSize: 12),
                      ),
                      Text(
                        '${isAr ? "الخصومات:" : "Discounts:"} - $currency ${_discounts.toStringAsFixed(2)}',
                        style: const TextStyle(fontWeight: FontWeight.bold, color: AppColors.coral, fontSize: 12),
                      ),
                      Text(
                        '${isAr ? "المستحق من الطالب:" : "Payable by Student:"} $currency ${_totalPayable.toStringAsFixed(2)}',
                        style: const TextStyle(fontWeight: FontWeight.bold, color: AppColors.navy, fontSize: 12.5),
                      ),
                    ],
                  );

                  final buttonsContent = Row(
                    mainAxisSize: isCompact ? MainAxisSize.max : MainAxisSize.min,
                    mainAxisAlignment: MainAxisAlignment.end,
                    children: [
                      TextButton(
                        onPressed: () => Navigator.pop(context),
                        child: Text(isAr ? 'إلغاء' : 'Cancel'),
                      ),
                      const SizedBox(width: 8),
                      ElevatedButton.icon(
                        style: ElevatedButton.styleFrom(
                          backgroundColor: AppColors.navy,
                          foregroundColor: AppColors.white,
                          padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 10),
                          shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(8)),
                        ),
                        icon: const Icon(Icons.check_circle_outline_rounded, size: 18),
                        label: Text(isAr ? 'حفظ وتحديث الفاتورة' : 'Save & Update Invoice'),
                        onPressed: _saveAll,
                      ),
                    ],
                  );

                  if (isCompact) {
                    return Column(
                      crossAxisAlignment: CrossAxisAlignment.stretch,
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        summaryContent,
                        const SizedBox(height: 10),
                        buttonsContent,
                      ],
                    );
                  }

                  return Row(
                    children: [
                      Expanded(child: summaryContent),
                      const SizedBox(width: 12),
                      buttonsContent,
                    ],
                  );
                },
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildTabHeader({
    required String title,
    required String buttonLabel,
    required VoidCallback onPressed,
  }) {
    return LayoutBuilder(
      builder: (context, constraints) {
        if (constraints.maxWidth < 450) {
          return Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              Text(
                title,
                style: AppTextStyles.labelLg.copyWith(color: AppColors.navy, fontWeight: FontWeight.bold),
              ),
              const SizedBox(height: 8),
              Align(
                alignment: AlignmentDirectional.centerStart,
                child: ElevatedButton.icon(
                  style: ElevatedButton.styleFrom(backgroundColor: AppColors.coral, foregroundColor: AppColors.white),
                  icon: const Icon(Icons.add, size: 16),
                  label: Text(buttonLabel),
                  onPressed: onPressed,
                ),
              ),
            ],
          );
        }
        return Row(
          mainAxisAlignment: MainAxisAlignment.spaceBetween,
          children: [
            Expanded(
              child: Text(
                title,
                style: AppTextStyles.labelLg.copyWith(color: AppColors.navy, fontWeight: FontWeight.bold),
              ),
            ),
            const SizedBox(width: 8),
            ElevatedButton.icon(
              style: ElevatedButton.styleFrom(backgroundColor: AppColors.coral, foregroundColor: AppColors.white),
              icon: const Icon(Icons.add, size: 16),
              label: Text(buttonLabel),
              onPressed: onPressed,
            ),
          ],
        );
      },
    );
  }

  Widget _buildTable1Tab(bool isAr, String currency) {
    return Padding(
      padding: const EdgeInsets.all(16),
      child: Column(
        children: [
          _buildTabHeader(
            title: isAr ? 'بنود التكاليف ورسوم البرنامج الدراسي' : 'Course & Service Fee Items',
            buttonLabel: isAr ? 'إضافة بند رسوم' : 'Add Fee Item',
            onPressed: _addNewFeeItem,
          ),
          const SizedBox(height: 12),
          Expanded(
            child: ListView.separated(
              itemCount: _feeItems.length,
              separatorBuilder: (_, __) => const Divider(height: 1),
              itemBuilder: (ctx, i) {
                final item = _feeItems[i];
                return Padding(
                  padding: const EdgeInsets.symmetric(vertical: 4),
                  child: Row(
                    children: [
                      Expanded(
                        flex: 5,
                        child: TextFormField(
                          initialValue: item.name,
                          decoration: InputDecoration(
                            isDense: true,
                            labelText: isAr ? 'اسم البند' : 'Item Name',
                            border: const OutlineInputBorder(),
                          ),
                          onChanged: (v) => item.name = v,
                        ),
                      ),
                      const SizedBox(width: 8),
                      Expanded(
                        flex: 3,
                        child: TextFormField(
                          initialValue: item.paidTo,
                          decoration: InputDecoration(
                            isDense: true,
                            labelText: isAr ? 'جهة الدفع' : 'Paid To',
                            border: const OutlineInputBorder(),
                          ),
                          onChanged: (v) => item.paidTo = v,
                        ),
                      ),
                      const SizedBox(width: 8),
                      Expanded(
                        flex: 3,
                        child: TextFormField(
                          initialValue: item.amount.toStringAsFixed(2),
                          keyboardType: TextInputType.number,
                          decoration: InputDecoration(
                            isDense: true,
                            labelText: '$currency ${isAr ? "المبلغ" : "Amount"}',
                            border: const OutlineInputBorder(),
                          ),
                          onChanged: (v) {
                            final val = double.tryParse(v) ?? 0.0;
                            setState(() {
                              item.amount = val;
                            });
                            _recalcCommission();
                          },
                        ),
                      ),
                      IconButton(
                        icon: const Icon(Icons.delete_outline_rounded, color: AppColors.coral),
                        onPressed: () {
                          setState(() {
                            _feeItems.removeAt(i);
                          });
                          _recalcCommission();
                        },
                      ),
                    ],
                  ),
                );
              },
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildDiscountsTab(bool isAr, String currency) {
    return Padding(
      padding: const EdgeInsets.all(16),
      child: Column(
        children: [
          _buildTabHeader(
            title: isAr ? 'الخصومات والعروض الترويجية المقتطعة' : 'Deducted Discounts & Agency Promotions',
            buttonLabel: isAr ? 'إضافة خصم' : 'Add Discount',
            onPressed: _addNewDiscount,
          ),
          const SizedBox(height: 12),
          if (_discountItems.isEmpty)
            Center(
              child: Padding(
                padding: const EdgeInsets.all(32),
                child: Text(isAr ? 'لا توجد خصومات مضافة حالياً' : 'No discounts currently applied'),
              ),
            )
          else
            Expanded(
              child: ListView.separated(
                itemCount: _discountItems.length,
                separatorBuilder: (_, __) => const Divider(height: 1),
                itemBuilder: (ctx, i) {
                  final item = _discountItems[i];
                  return Padding(
                    padding: const EdgeInsets.symmetric(vertical: 4),
                    child: Row(
                      children: [
                        Expanded(
                          flex: 7,
                          child: TextFormField(
                            initialValue: item.name,
                            decoration: InputDecoration(
                              isDense: true,
                              labelText: isAr ? 'وصف الخصم' : 'Discount Name',
                              border: const OutlineInputBorder(),
                            ),
                            onChanged: (v) => item.name = v,
                          ),
                        ),
                        const SizedBox(width: 8),
                        Expanded(
                          flex: 3,
                          child: TextFormField(
                            initialValue: item.amount.toStringAsFixed(2),
                            keyboardType: TextInputType.number,
                            decoration: InputDecoration(
                              isDense: true,
                              labelText: '- $currency ${isAr ? "الخصم" : "Discount"}',
                              border: const OutlineInputBorder(),
                            ),
                            onChanged: (v) {
                              final val = double.tryParse(v) ?? 0.0;
                              setState(() {
                                item.amount = val;
                              });
                              _recalcCommission();
                            },
                          ),
                        ),
                        IconButton(
                          icon: const Icon(Icons.delete_outline_rounded, color: AppColors.coral),
                          onPressed: () {
                            setState(() {
                              _discountItems.removeAt(i);
                            });
                            _recalcCommission();
                          },
                        ),
                      ],
                    ),
                  );
                },
              ),
            ),
        ],
      ),
    );
  }

  Widget _buildCommissionTab(bool isAr, String currency) {
    return SingleChildScrollView(
      padding: const EdgeInsets.all(16),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Container(
            padding: const EdgeInsets.all(10),
            decoration: BoxDecoration(
              color: const Color(0xFFFEF2F2),
              borderRadius: BorderRadius.circular(8),
              border: Border.all(color: const Color(0xFFFCA5A5)),
            ),
            child: Row(
              children: [
                const Icon(Icons.verified_user_outlined, color: Color(0xFFDC2626), size: 20),
                const SizedBox(width: 8),
                Expanded(
                  child: Text(
                    isAr
                        ? 'العمولة المستحقة لصالح Go Directly تحسب طبقاً لاتفاقية الوكالة وتظهر فقط في نموذج المعهد (INSTITUTE COPY).'
                        : 'Commission due to Go Directly is calculated according to the agency agreement and only appears on the INSTITUTE COPY.',
                    style: const TextStyle(fontSize: 12, color: Color(0xFF991B1B)),
                  ),
                ),
              ],
            ),
          ),
          const SizedBox(height: 16),

          Row(
            children: [
              Expanded(
                flex: 6,
                child: TextFormField(
                  controller: _commDescCtrl,
                  decoration: InputDecoration(
                    labelText: isAr ? 'وصف العمولة' : 'Commission Description',
                    border: const OutlineInputBorder(),
                  ),
                ),
              ),
              const SizedBox(width: 12),
              Expanded(
                flex: 2,
                child: TextFormField(
                  controller: _commRateCtrl,
                  keyboardType: TextInputType.number,
                  decoration: const InputDecoration(
                    labelText: 'نسبة %',
                    border: OutlineInputBorder(),
                  ),
                  onChanged: (_) => _recalcCommission(),
                ),
              ),
              const SizedBox(width: 12),
              Expanded(
                flex: 3,
                child: TextFormField(
                  controller: _commAmountCtrl,
                  keyboardType: TextInputType.number,
                  decoration: InputDecoration(
                    labelText: '$currency ${isAr ? "مبلغ العمولة" : "Commission Amount"}',
                    border: const OutlineInputBorder(),
                  ),
                ),
              ),
            ],
          ),
          const SizedBox(height: 12),
          OutlinedButton.icon(
            icon: const Icon(Icons.calculate_outlined),
            label: Text(isAr ? 'إعادة احتساب العمولة تلقائياً' : 'Recalculate Commission Automatically'),
            onPressed: _recalcCommission,
          ),

          const SizedBox(height: 20),
          Text(
            isAr ? 'بيانات الحساب البنكي لاستلام العمولة من المعهد (خلال 14 يوم):' : 'Go Directly Bank Account for Commission Transfer (within 14 days):',
            style: AppTextStyles.labelLg.copyWith(color: AppColors.navy, fontWeight: FontWeight.bold),
          ),
          const SizedBox(height: 10),

          Row(
            children: [
              Expanded(
                child: TextFormField(
                  controller: _commBankCtrl,
                  decoration: InputDecoration(
                    labelText: isAr ? 'اسم البنك' : 'Bank Name',
                    border: const OutlineInputBorder(),
                  ),
                ),
              ),
              const SizedBox(width: 10),
              Expanded(
                child: TextFormField(
                  controller: _commBeneficiaryCtrl,
                  decoration: InputDecoration(
                    labelText: isAr ? 'اسم المستفيد' : 'Beneficiary Name',
                    border: const OutlineInputBorder(),
                  ),
                ),
              ),
            ],
          ),
          const SizedBox(height: 10),
          Row(
            children: [
              Expanded(
                child: TextFormField(
                  controller: _commAccountCtrl,
                  decoration: InputDecoration(
                    labelText: isAr ? 'رقم الحساب' : 'Account Number',
                    border: const OutlineInputBorder(),
                  ),
                ),
              ),
              const SizedBox(width: 10),
              Expanded(
                child: TextFormField(
                  controller: _commSwiftCtrl,
                  decoration: InputDecoration(
                    labelText: isAr ? 'رمز السويفت' : 'SWIFT Code',
                    border: const OutlineInputBorder(),
                  ),
                ),
              ),
              const SizedBox(width: 10),
              Expanded(
                child: TextFormField(
                  controller: _commBranchCtrl,
                  decoration: InputDecoration(
                    labelText: isAr ? 'الفرع' : 'Branch',
                    border: const OutlineInputBorder(),
                  ),
                ),
              ),
            ],
          ),
        ],
      ),
    );
  }

  Widget _buildLocalFeesTab(bool isAr) {
    final localCode = widget.invoiceData.localCurrencyCode;

    return Padding(
      padding: const EdgeInsets.all(16),
      child: Column(
        children: [
          _buildTabHeader(
            title: '${isAr ? "رسوم تدفع عند الوصول بالمعهد" : "Local Fees Paid on Arrival"} ($localCode)',
            buttonLabel: isAr ? 'إضافة رسم محلي' : 'Add Local Fee',
            onPressed: _addNewLocalFee,
          ),
          const SizedBox(height: 12),
          Expanded(
            child: ListView.separated(
              itemCount: _localFeeItems.length,
              separatorBuilder: (_, __) => const Divider(height: 1),
              itemBuilder: (ctx, i) {
                final item = _localFeeItems[i];
                return Padding(
                  padding: const EdgeInsets.symmetric(vertical: 4),
                  child: Row(
                    children: [
                      Expanded(
                        flex: 4,
                        child: TextFormField(
                          initialValue: item.name,
                          decoration: InputDecoration(
                            isDense: true,
                            labelText: isAr ? 'اسم الرسم' : 'Fee Name',
                            border: const OutlineInputBorder(),
                          ),
                          onChanged: (v) => item.name = v,
                        ),
                      ),
                      const SizedBox(width: 6),
                      Expanded(
                        flex: 3,
                        child: TextFormField(
                          initialValue: item.paidTo,
                          decoration: InputDecoration(
                            isDense: true,
                            labelText: isAr ? 'جهة الدفع' : 'Paid To',
                            border: const OutlineInputBorder(),
                          ),
                          onChanged: (v) => item.paidTo = v,
                        ),
                      ),
                      const SizedBox(width: 6),
                      Expanded(
                        flex: 2,
                        child: TextFormField(
                          initialValue: item.localAmount.toStringAsFixed(0),
                          keyboardType: TextInputType.number,
                          decoration: InputDecoration(
                            isDense: true,
                            labelText: localCode,
                            border: const OutlineInputBorder(),
                          ),
                          onChanged: (v) {
                            final val = double.tryParse(v) ?? 0.0;
                            setState(() => item.localAmount = val);
                          },
                        ),
                      ),
                      const SizedBox(width: 6),
                      Expanded(
                        flex: 2,
                        child: TextFormField(
                          initialValue: item.approxUsd > 0 ? item.approxUsd.toStringAsFixed(0) : '',
                          keyboardType: TextInputType.number,
                          decoration: InputDecoration(
                            isDense: true,
                            labelText: 'USD ~',
                            border: const OutlineInputBorder(),
                          ),
                          onChanged: (v) {
                            final val = double.tryParse(v) ?? 0.0;
                            setState(() => item.approxUsd = val);
                          },
                        ),
                      ),
                      IconButton(
                        icon: const Icon(Icons.delete_outline_rounded, color: AppColors.coral),
                        onPressed: () {
                          setState(() {
                            _localFeeItems.removeAt(i);
                          });
                        },
                      ),
                    ],
                  ),
                );
              },
            ),
          ),
        ],
      ),
    );
  }
}
