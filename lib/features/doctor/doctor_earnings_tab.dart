import 'package:material_ui/material_ui.dart';

import '../../app/app_state.dart';
import '../../app/theme/app_colors.dart';

class DoctorEarningsTab extends StatelessWidget {
  const DoctorEarningsTab({super.key});

  Future<void> _openEditBankSheet(
      BuildContext context,
      HomeCareState state,
      ) async {
    final result = await showModalBottomSheet<({String bank, String title, String iban})>(
      context: context,
      isScrollControlled: true,
      backgroundColor: AppColors.surface,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(20)),
      ),
      builder: (_) => _EditBankSheet(
        bankName: state.doctorBankName,
        accountTitle: state.doctorAccountTitle,
        iban: state.doctorIbanFull,
      ),
    );

    if (result != null && context.mounted) {
      HomeCareScope.read(context).updateDoctorBankAccount(
        bankName: result.bank,
        accountTitle: result.title,
        iban: result.iban,
      );
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text('Payout bank account updated (demo mode).'),
        ),
      );
    }
  }

  @override
  Widget build(BuildContext context) {
    final textTheme = Theme.of(context).textTheme;
    final state = HomeCareScope.of(context);
    final doctor = state.currentDoctor ?? state.doctors.first;
    final summary = state.payoutSummaryForDoctor(doctor.id);

    return SafeArea(
      child: SingleChildScrollView(
        padding: const EdgeInsets.fromLTRB(20, 14, 20, 28),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Text('Earnings & Payouts', style: textTheme.headlineMedium),
            const SizedBox(height: 4),
            Text(summary.nextPayoutDateLabel, style: textTheme.bodySmall),
            const SizedBox(height: 16),

            // Hero payout card
            Container(
              padding: const EdgeInsets.all(18),
              decoration: BoxDecoration(
                borderRadius: BorderRadius.circular(18),
                gradient: const LinearGradient(
                  begin: Alignment.topLeft,
                  end: Alignment.bottomRight,
                  colors: [AppColors.primary, AppColors.ink],
                ),
              ),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Row(
                    children: [
                      const Text(
                        'NEXT WEEKLY NET PAYOUT',
                        style: TextStyle(
                          color: Colors.white70,
                          fontSize: 11,
                          fontWeight: FontWeight.w700,
                          letterSpacing: 0.6,
                        ),
                      ),
                      const Spacer(),
                      Container(
                        padding: const EdgeInsets.symmetric(
                          horizontal: 8,
                          vertical: 3,
                        ),
                        decoration: BoxDecoration(
                          color: Colors.white.withValues(alpha: 0.16),
                          borderRadius: BorderRadius.circular(999),
                        ),
                        child: const Text(
                          'Scheduled',
                          style: TextStyle(
                            color: Colors.white,
                            fontSize: 11,
                            fontWeight: FontWeight.w700,
                          ),
                        ),
                      ),
                    ],
                  ),
                  const SizedBox(height: 6),
                  Text(
                    'PKR ${summary.netPayoutPkr.round()}',
                    style: textTheme.headlineLarge?.copyWith(
                      color: Colors.white,
                      fontWeight: FontWeight.w800,
                    ),
                  ),
                  const SizedBox(height: 4),
                  Text(
                    'Auto-transfer to ${summary.maskedBankAccount}',
                    style: const TextStyle(color: Colors.white, fontSize: 13),
                  ),
                ],
              ),
            ),
            const SizedBox(height: 16),

            // Breakdown card
            Card(
              child: Padding(
                padding: const EdgeInsets.all(16),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text('Current Cycle Breakdown', style: textTheme.titleSmall),
                    const SizedBox(height: 12),
                    _Row(
                      label: 'Gross paid bookings',
                      value: 'PKR ${summary.grossBookingsPkr}',
                    ),
                    _Row(
                      label: 'Platform commission (5%)',
                      value: '-PKR ${summary.platformCommissionPkr.round()}',
                    ),
                    _Row(
                      label: 'Refund adjustments',
                      value: '-PKR ${summary.refundAdjustmentsPkr.round()}',
                    ),
                    const Divider(height: 20),
                    _Row(
                      label: 'Net payout to bank',
                      value: 'PKR ${summary.netPayoutPkr.round()}',
                      bold: true,
                    ),
                  ],
                ),
              ),
            ),
            const SizedBox(height: 18),

            // Linked Bank Account card
            Text('Linked Bank Account', style: textTheme.titleSmall),
            const SizedBox(height: 8),
            Card(
              child: Padding(
                padding: const EdgeInsets.all(15),
                child: Row(
                  children: [
                    Container(
                      width: 44,
                      height: 44,
                      decoration: BoxDecoration(
                        color: AppColors.softTint,
                        borderRadius: BorderRadius.circular(12),
                        border: Border.all(color: AppColors.border),
                      ),
                      child: const Icon(
                        Icons.account_balance_outlined,
                        color: AppColors.primary,
                        size: 22,
                      ),
                    ),
                    const SizedBox(width: 12),
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(
                            state.doctorBankName,
                            style: textTheme.titleSmall?.copyWith(
                              fontWeight: FontWeight.w700,
                            ),
                          ),
                          const SizedBox(height: 2),
                          Text(
                            '${state.doctorAccountTitle} · ${state.doctorMaskedBankAccount}',
                            style: textTheme.bodySmall,
                          ),
                        ],
                      ),
                    ),
                    TextButton(
                      onPressed: () => _openEditBankSheet(context, state),
                      child: const Text(
                        'Edit',
                        style: TextStyle(
                          color: AppColors.primary,
                          fontWeight: FontWeight.w700,
                        ),
                      ),
                    ),
                  ],
                ),
              ),
            ),
            const SizedBox(height: 18),

            // Payout History
            Text('Payout History', style: textTheme.titleSmall),
            const SizedBox(height: 8),
            Card(
              child: Column(
                children: List.generate(state.doctorPayoutHistory.length, (i) {
                  final entry = state.doctorPayoutHistory[i];
                  return Column(
                    children: [
                      Padding(
                        padding: const EdgeInsets.symmetric(
                          horizontal: 15,
                          vertical: 13,
                        ),
                        child: Row(
                          children: [
                            Expanded(
                              child: Column(
                                crossAxisAlignment: CrossAxisAlignment.start,
                                children: [
                                  Text(
                                    entry.period,
                                    style: textTheme.titleSmall?.copyWith(
                                      fontWeight: FontWeight.w700,
                                    ),
                                  ),
                                  const SizedBox(height: 2),
                                  Text(
                                    entry.visits,
                                    style: textTheme.bodySmall,
                                  ),
                                ],
                              ),
                            ),
                            const SizedBox(width: 10),
                            Column(
                              crossAxisAlignment: CrossAxisAlignment.end,
                              children: [
                                Text(
                                  entry.amount,
                                  style: textTheme.titleSmall?.copyWith(
                                    color: AppColors.primary,
                                    fontWeight: FontWeight.w800,
                                  ),
                                ),
                                const SizedBox(height: 3),
                                Container(
                                  padding: const EdgeInsets.symmetric(
                                    horizontal: 8,
                                    vertical: 2,
                                  ),
                                  decoration: BoxDecoration(
                                    color: AppColors.softTint,
                                    borderRadius: BorderRadius.circular(999),
                                  ),
                                  child: Text(
                                    entry.status,
                                    style: const TextStyle(
                                      color: AppColors.primary,
                                      fontSize: 11,
                                      fontWeight: FontWeight.w700,
                                    ),
                                  ),
                                ),
                              ],
                            ),
                          ],
                        ),
                      ),
                      if (i < state.doctorPayoutHistory.length - 1)
                        const Divider(),
                    ],
                  );
                }),
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _EditBankSheet extends StatefulWidget {
  const _EditBankSheet({
    required this.bankName,
    required this.accountTitle,
    required this.iban,
  });

  final String bankName;
  final String accountTitle;
  final String iban;

  @override
  State<_EditBankSheet> createState() => _EditBankSheetState();
}

class _EditBankSheetState extends State<_EditBankSheet> {
  final _formKey = GlobalKey<FormState>();
  late final TextEditingController _bankController;
  late final TextEditingController _titleController;
  late final TextEditingController _ibanController;

  @override
  void initState() {
    super.initState();
    _bankController = TextEditingController(text: widget.bankName);
    _titleController = TextEditingController(text: widget.accountTitle);
    _ibanController = TextEditingController(text: widget.iban);
  }

  @override
  void dispose() {
    _bankController.dispose();
    _titleController.dispose();
    _ibanController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final textTheme = Theme.of(context).textTheme;

    return SafeArea(
      child: Padding(
        padding: EdgeInsets.fromLTRB(
          20,
          18,
          20,
          MediaQuery.of(context).viewInsets.bottom + 20,
        ),
        child: SingleChildScrollView(
          child: Form(
            key: _formKey,
            child: Column(
              mainAxisSize: MainAxisSize.min,
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                Row(
                  children: [
                    Text('Edit Bank Account', style: textTheme.headlineSmall),
                    const Spacer(),
                    IconButton(
                      onPressed: () => Navigator.of(context).pop(),
                      icon: const Icon(Icons.close_rounded),
                    ),
                  ],
                ),
                const SizedBox(height: 10),
                Text('Bank name', style: textTheme.labelLarge),
                const SizedBox(height: 6),
                TextFormField(
                  controller: _bankController,
                  decoration: const InputDecoration(
                    hintText: 'e.g. HBL, Meezan Bank, UBL',
                    prefixIcon: Icon(Icons.account_balance_outlined),
                  ),
                  validator: (v) =>
                  (v == null || v.trim().length < 2)
                      ? 'Enter your bank name.'
                      : null,
                ),
                const SizedBox(height: 12),
                Text('Account title', style: textTheme.labelLarge),
                const SizedBox(height: 6),
                TextFormField(
                  controller: _titleController,
                  decoration: const InputDecoration(
                    hintText: 'Account holder name',
                    prefixIcon: Icon(Icons.person_outline_rounded),
                  ),
                  validator: (v) =>
                  (v == null || v.trim().length < 3)
                      ? 'Enter account title.'
                      : null,
                ),
                const SizedBox(height: 12),
                Text('IBAN (24 characters)', style: textTheme.labelLarge),
                const SizedBox(height: 6),
                TextFormField(
                  controller: _ibanController,
                  textCapitalization: TextCapitalization.characters,
                  decoration: const InputDecoration(
                    hintText: 'PK36HABB0012345678904821',
                    prefixIcon: Icon(Icons.credit_card_outlined),
                  ),
                  validator: (v) {
                    final cleaned = (v ?? '').replaceAll(RegExp(r'\s+'), '');
                    if (cleaned.length < 16) {
                      return 'Enter a valid Pakistani IBAN.';
                    }
                    return null;
                  },
                ),
                const SizedBox(height: 18),
                ElevatedButton(
                  onPressed: () {
                    if (!(_formKey.currentState?.validate() ?? false)) return;
                    Navigator.of(context).pop((
                    bank: _bankController.text.trim(),
                    title: _titleController.text.trim(),
                    iban: _ibanController.text.trim(),
                    ));
                  },
                  child: const Text('Save Bank Account'),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}

class _Row extends StatelessWidget {
  const _Row({
    required this.label,
    required this.value,
    this.bold = false,
  });

  final String label;
  final String value;
  final bool bold;

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.only(bottom: 8),
      child: Row(
        children: [
          Expanded(
            child: Text(
              label,
              style: Theme.of(context).textTheme.bodyMedium?.copyWith(
                fontWeight: bold ? FontWeight.w700 : FontWeight.w400,
              ),
            ),
          ),
          Text(
            value,
            style: Theme.of(context).textTheme.bodyMedium?.copyWith(
              color: bold ? AppColors.primary : AppColors.ink,
              fontWeight: bold ? FontWeight.w800 : FontWeight.w600,
            ),
          ),
        ],
      ),
    );
  }
}