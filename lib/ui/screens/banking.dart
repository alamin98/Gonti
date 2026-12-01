import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import '../../core/calc.dart';
import '../../core/format.dart';
import '../../core/strings.dart';
import '../../core/theme.dart';
import '../../core/tokens.dart';
import '../phase2_widgets.dart';
import '../widgets.dart';
import 'tools.dart' show ResRow, decFormatters, decKeyboard;

/// ব্যাংকিং হিসাব: সুদ | ডিপিএস | ঋণের কিস্তি — তিনটা আলাদা ট্যাব, এক জায়গায়
class BankingScreen extends StatefulWidget {
  const BankingScreen({super.key});

  @override
  State<BankingScreen> createState() => _BankingScreenState();
}

class _BankingScreenState extends State<BankingScreen> {
  int _tab = 0;

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      body: SafeArea(
        child: ListView(
          padding: const EdgeInsets.all(16),
          children: [
            ScreenBar(title: t('tool_banking')),
            const SizedBox(height: 14),
            SegTabs<int>(items: [(0, t('bk_interest')), (1, t('bk_dps')), (2, t('bk_loan'))], value: _tab, onChanged: (v) => setState(() => _tab = v)),
            const SizedBox(height: 12),
            if (_tab == 0) const _InterestPanel(),
            if (_tab == 1) const _DpsPanel(),
            if (_tab == 2) const _LoanPanel(),
          ],
        ),
      ),
    );
  }
}

/// বছর + মাস দুই ঘর (মেয়াদের জন্য)
class _TermFields extends StatelessWidget {
  const _TermFields({required this.label, required this.years, required this.months});
  final String label;
  final TextEditingController years;
  final TextEditingController months;

  @override
  Widget build(BuildContext context) {
    final digitsOnly = <TextInputFormatter>[FilteringTextInputFormatter.digitsOnly];
    return Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
      Text(label, style: Ty.s(13, FontWeight.w500, color: C.ink600)),
      const SizedBox(height: 6),
      Row(children: [
        Expanded(child: LabeledField(label: t('int_years'), controller: years, hint: '0', keyboardType: TextInputType.number, formatters: digitsOnly)),
        const SizedBox(width: 10),
        Expanded(child: LabeledField(label: t('int_months'), controller: months, hint: '0', keyboardType: TextInputType.number, formatters: digitsOnly)),
      ]),
    ]);
  }
}

int _paisa(double v) => (v * 100).round();

// ───────────────────────── সুদ (সরল / চক্রবৃদ্ধি)
class _InterestPanel extends StatefulWidget {
  const _InterestPanel();

  @override
  State<_InterestPanel> createState() => _InterestPanelState();
}

class _InterestPanelState extends State<_InterestPanel> {
  final _principal = TextEditingController();
  final _rate = TextEditingController();
  final _years = TextEditingController();
  final _months = TextEditingController();
  bool _compound = false;

  @override
  void initState() {
    super.initState();
    for (final c in [_principal, _rate, _years, _months]) {
      c.addListener(() => setState(() {}));
    }
  }

  @override
  void dispose() {
    _principal.dispose();
    _rate.dispose();
    _years.dispose();
    _months.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final p = double.tryParse(_principal.text.trim());
    final r = double.tryParse(_rate.text.trim());
    final time = (double.tryParse(_years.text.trim()) ?? 0) + (double.tryParse(_months.text.trim()) ?? 0) / 12;
    InterestResult? res;
    if (p != null && p > 0 && r != null && r >= 0 && time > 0) {
      res = _compound ? compoundInterest(p, r, time) : simpleInterest(p, r, time);
    }
    return Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
      SegTabs<bool>(items: [(false, t('int_simple')), (true, t('int_compound'))], value: _compound, onChanged: (v) => setState(() => _compound = v)),
      const SizedBox(height: 12),
      LabeledField(label: t('int_principal'), controller: _principal, big: true, prefix: '৳', hint: '0', keyboardType: decKeyboard, formatters: decFormatters),
      const SizedBox(height: 12),
      LabeledField(label: t('int_rate'), controller: _rate, hint: '10', suffix: '%', icon: Icons.percent_rounded, keyboardType: decKeyboard, formatters: decFormatters),
      const SizedBox(height: 12),
      _TermFields(label: t('int_time'), years: _years, months: _months),
      const SizedBox(height: 12),
      if (res != null)
        HeroCard(
          child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
            Text(t('int_total_interest'), style: Ty.s(13, FontWeight.w500, color: C.white85)),
            Text(taka(_paisa(res.interest)), style: Ty.s(36, FontWeight.w700, color: C.onHero)),
            const SizedBox(height: 8),
            const Divider(color: C.white16, height: 1),
            const SizedBox(height: 8),
            ResRow(t('int_principal_row'), taka(_paisa(p!))),
            const SizedBox(height: 4),
            ResRow(t('int_total_return'), taka(_paisa(res.total))),
            const SizedBox(height: 4),
            ResRow(_compound ? t('int_monthly_avg') : t('int_monthly'), taka(_paisa(res.monthly))),
          ]),
        ),
      const SizedBox(height: 12),
      InfoBanner(text: _compound ? t('int_formula_compound') : t('int_formula_simple')),
    ]);
  }
}

// ───────────────────────── ডিপিএস মেয়াদি হিসাব
class _DpsPanel extends StatefulWidget {
  const _DpsPanel();

  @override
  State<_DpsPanel> createState() => _DpsPanelState();
}

class _DpsPanelState extends State<_DpsPanel> {
  final _monthly = TextEditingController();
  final _rate = TextEditingController();
  final _years = TextEditingController();
  final _months = TextEditingController();

  @override
  void initState() {
    super.initState();
    for (final c in [_monthly, _rate, _years, _months]) {
      c.addListener(() => setState(() {}));
    }
  }

  @override
  void dispose() {
    _monthly.dispose();
    _rate.dispose();
    _years.dispose();
    _months.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final m = double.tryParse(_monthly.text.trim());
    final r = double.tryParse(_rate.text.trim());
    final n = (int.tryParse(_years.text.trim()) ?? 0) * 12 + (int.tryParse(_months.text.trim()) ?? 0);
    final ok = m != null && m > 0 && r != null && r >= 0 && n > 0;
    final maturity = ok ? dpsMaturity(m, r, n) : 0.0;
    final deposit = ok ? m * n : 0.0;
    return Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
      LabeledField(label: t('bk_dps_monthly'), controller: _monthly, big: true, prefix: '৳', hint: '0', keyboardType: decKeyboard, formatters: decFormatters),
      const SizedBox(height: 12),
      LabeledField(label: t('bk_dps_rate'), controller: _rate, hint: '8', suffix: '%', icon: Icons.percent_rounded, keyboardType: decKeyboard, formatters: decFormatters),
      const SizedBox(height: 12),
      _TermFields(label: t('bk_dps_term'), years: _years, months: _months),
      const SizedBox(height: 12),
      if (ok)
        HeroCard(
          child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
            Text(t('bk_dps_result'), style: Ty.s(13, FontWeight.w500, color: C.white85)),
            Text(taka(_paisa(maturity)), style: Ty.s(36, FontWeight.w700, color: C.onHero)),
            const SizedBox(height: 8),
            const Divider(color: C.white16, height: 1),
            const SizedBox(height: 8),
            ResRow(t('bk_dps_deposit'), taka(_paisa(deposit))),
            const SizedBox(height: 4),
            ResRow(t('bk_dps_profit'), taka(_paisa(maturity - deposit))),
          ]),
        ),
      const SizedBox(height: 12),
      InfoBanner(text: t('bk_dps_note')),
    ]);
  }
}

// ───────────────────────── ঋণের মাসিক কিস্তি (EMI)
class _LoanPanel extends StatefulWidget {
  const _LoanPanel();

  @override
  State<_LoanPanel> createState() => _LoanPanelState();
}

class _LoanPanelState extends State<_LoanPanel> {
  final _amount = TextEditingController();
  final _rate = TextEditingController();
  final _years = TextEditingController();
  final _months = TextEditingController();

  @override
  void initState() {
    super.initState();
    for (final c in [_amount, _rate, _years, _months]) {
      c.addListener(() => setState(() {}));
    }
  }

  @override
  void dispose() {
    _amount.dispose();
    _rate.dispose();
    _years.dispose();
    _months.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final p = double.tryParse(_amount.text.trim());
    final r = double.tryParse(_rate.text.trim());
    final n = (int.tryParse(_years.text.trim()) ?? 0) * 12 + (int.tryParse(_months.text.trim()) ?? 0);
    final ok = p != null && p > 0 && r != null && r >= 0 && n > 0;
    final emi = ok ? loanEmi(p, r, n) : 0.0;
    final total = emi * n;
    return Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
      LabeledField(label: t('bk_loan_amount'), controller: _amount, big: true, prefix: '৳', hint: '0', keyboardType: decKeyboard, formatters: decFormatters),
      const SizedBox(height: 12),
      LabeledField(label: t('bk_loan_rate'), controller: _rate, hint: '12', suffix: '%', icon: Icons.percent_rounded, keyboardType: decKeyboard, formatters: decFormatters),
      const SizedBox(height: 12),
      _TermFields(label: t('bk_loan_term'), years: _years, months: _months),
      const SizedBox(height: 12),
      if (ok)
        HeroCard(
          child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
            Text(t('bk_loan_result'), style: Ty.s(13, FontWeight.w500, color: C.white85)),
            Text(taka(_paisa(emi)), style: Ty.s(36, FontWeight.w700, color: C.onHero)),
            const SizedBox(height: 8),
            const Divider(color: C.white16, height: 1),
            const SizedBox(height: 8),
            ResRow(t('bk_loan_total'), taka(_paisa(total))),
            const SizedBox(height: 4),
            ResRow(t('bk_loan_interest'), taka(_paisa(total - p))),
            const SizedBox(height: 4),
            ResRow(t('bk_loan_count'), digits('$n')),
          ]),
        ),
      const SizedBox(height: 12),
      InfoBanner(text: t('bk_loan_note')),
    ]);
  }
}
