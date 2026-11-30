import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import '../../core/calc.dart';
import '../../core/format.dart';
import '../../core/strings.dart';
import '../../core/theme.dart';
import '../../core/tokens.dart';
import '../../data/debt_models.dart';
import '../../data/debt_repo.dart';
import '../../state/app_state.dart';
import '../motion.dart';
import '../phase2_widgets.dart';
import '../widgets.dart';
import 'debt_add.dart';
import 'debt_list.dart';

/// এক জনের দেনা/পাওনার বিস্তারিত: বাকি, শোধের ইতিহাস, "টাকা শোধ/ফেরত" বাটন
class DebtDetailScreen extends StatefulWidget {
  const DebtDetailScreen({super.key, required this.debtId});
  final int debtId;

  @override
  State<DebtDetailScreen> createState() => _DebtDetailScreenState();
}

class _DebtDetailScreenState extends State<DebtDetailScreen> {
  Debt? _debt;
  List<DebtPayment> _payments = [];
  bool _loading = true;

  @override
  void initState() {
    super.initState();
    _load();
  }

  Future<void> _load() async {
    final repo = context.read<AppState>().repo;
    final d = await repo.debtById(widget.debtId);
    final p = d == null ? <DebtPayment>[] : await repo.debtPayments(widget.debtId);
    if (!mounted) return;
    if (d == null) {
      Navigator.of(context).maybePop();
      return;
    }
    setState(() {
      _debt = d;
      _payments = p;
      _loading = false;
    });
  }

  Future<void> _pay() async {
    final d = _debt!;
    final state = context.read<AppState>();
    final messenger = ScaffoldMessenger.of(context);
    final r = await askAmountAndDate(
      context,
      title: d.isDena ? t('pay_title_dena') : t('pay_title_pawna'),
      initialPaisa: d.outstanding,
      note: d.isDena ? t('pay_note_dena') : t('pay_note_pawna'),
      maxPaisa: d.outstanding,
      maxError: t('pay_too_much'),
    );
    if (r == null) return;
    final err = await state.repo.addDebtPayment(debtId: d.id, amountPaisa: r.$1, date: r.$2);
    if (err != null) {
      messenger.showSnackBar(SnackBar(content: Text(err == 'too_much' ? t('pay_too_much') : t('err_amount'))));
      return;
    }
    await state.dataChanged();
    messenger.showSnackBar(SnackBar(content: Text(t('pay_saved'))));
    if (mounted) _load();
  }

  Future<void> _deletePayment(DebtPayment p) async {
    final state = context.read<AppState>();
    final ok = await confirmDialog(context, title: t('del_payment_title'), body: t('del_payment_body'), action: t('delete'));
    if (!ok) return;
    await state.repo.deleteDebtPayment(p.id);
    await state.dataChanged();
    if (mounted) _load();
  }

  Future<void> _deleteDebt() async {
    final d = _debt!;
    final state = context.read<AppState>();
    final nav = Navigator.of(context);
    final ok = await confirmDialog(context, title: t('del_debt_title'), body: t('del_debt_body'), action: t('delete'));
    if (!ok) return;
    await state.repo.deleteDebt(d.id);
    await state.dataChanged();
    nav.pop();
  }

  Future<void> _edit() async {
    await Navigator.of(context).push(fadeRoute(DebtAddScreen(kind: _debt!.kind, edit: _debt)));
    if (mounted) _load();
  }

  @override
  Widget build(BuildContext context) {
    context.watch<AppState>();
    final d = _debt;
    if (_loading || d == null) {
      return const Scaffold(body: SafeArea(child: Center(child: CircularProgressIndicator())));
    }
    final st = debtStatusStyle(d.status);
    final isDena = d.isDena;
    final initial = d.person.trim().isEmpty ? '?' : String.fromCharCodes(d.person.trim().runes.take(1));
    final rate = d.interestRate;
    // সরল সুদের আন্দাজ: মোট টাকা × হার × (তারিখ থেকে আজ পর্যন্ত বছর)
    double? estInterest;
    if (rate != null && rate > 0) {
      final days = DateTime.now().difference(d.date).inDays;
      estInterest = simpleInterest(d.totalPaisa / 100, rate, (days < 0 ? 0 : days) / 365).interest;
    }
    final rows = <(String, String, Color?)>[
      (isDena ? t('d_date_dena') : t('d_date_pawna'), fmtDate(d.date), null),
      (
        isDena ? t('d_due_dena') : t('d_due_pawna'),
        d.dueDate == null ? t('not_set_yet') : (d.overdue ? '${fmtDate(d.dueDate!)} · ${t('overdue')}' : fmtDate(d.dueDate!)),
        d.overdue ? C.expense : null
      ),
      (t('interest_word'), rate == null || rate <= 0 ? t('no_interest') : '${digits(trimNumber(rate))}% (${t('per_year')})', null),
      if (estInterest != null) (t('interest_est'), taka((estInterest * 100).round()), null),
    ];

    return Scaffold(
      body: SafeArea(
        child: Column(children: [
          Expanded(
            child: ListView(
              padding: const EdgeInsets.fromLTRB(16, 12, 16, 16),
              children: [
                ScreenBar(title: d.person, trailing: CircleAction(icon: Icons.edit_outlined, onTap: _edit)),
                const SizedBox(height: 12),
                AppCard(
                  radius: R.xl,
                  padding: const EdgeInsets.all(18),
                  child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                    Row(children: [
                      Container(
                        width: 44,
                        height: 44,
                        alignment: Alignment.center,
                        decoration: BoxDecoration(color: st.bg, shape: BoxShape.circle),
                        child: Text(initial, style: Ty.s(19, FontWeight.w700, color: st.fg)),
                      ),
                      const SizedBox(width: 10),
                      Expanded(
                        child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                          Text(d.person, style: Ty.s(17, FontWeight.w600), maxLines: 1, overflow: TextOverflow.ellipsis),
                          if (d.purpose.isNotEmpty) Text(d.purpose, style: Ty.s(12, FontWeight.w400, color: C.ink600), maxLines: 1, overflow: TextOverflow.ellipsis),
                        ]),
                      ),
                      PillBadge(label: st.label, bg: st.bg, fg: st.fg),
                    ]),
                    const SizedBox(height: 12),
                    Text(t('left_label'), style: Ty.s(13, FontWeight.w400, color: C.ink600)),
                    Text(taka(d.outstanding), style: Ty.s(38, FontWeight.w700, color: d.outstanding == 0 ? C.green700 : (isDena ? C.expense : C.income))),
                    const SizedBox(height: 8),
                    ProgressBar(value: d.progress, color: debtBarColor(d.status)),
                    const SizedBox(height: 8),
                    Row(mainAxisAlignment: MainAxisAlignment.spaceBetween, children: [
                      Text('${t('total_word')} ${taka(d.totalPaisa)}', style: Ty.s(13, FontWeight.w400, color: C.ink600)),
                      Text('${isDena ? t('paid_word_dena') : t('paid_word_pawna')} ${taka(d.paidPaisa)}', style: Ty.s(13, FontWeight.w600, color: C.ink700)),
                    ]),
                  ]),
                ),
                const SizedBox(height: 12),
                AppCard(
                  padding: const EdgeInsets.symmetric(vertical: 2),
                  child: Column(children: [
                    for (var i = 0; i < rows.length; i++)
                      Container(
                        padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 11),
                        decoration: BoxDecoration(border: i == rows.length - 1 ? null : const Border(bottom: BorderSide(color: C.surfaceVariant))),
                        child: Row(mainAxisAlignment: MainAxisAlignment.spaceBetween, crossAxisAlignment: CrossAxisAlignment.start, children: [
                          Expanded(child: Text(rows[i].$1, style: Ty.s(14, FontWeight.w400, color: C.ink600))),
                          const SizedBox(width: 8),
                          Flexible(child: Text(rows[i].$2, textAlign: TextAlign.right, style: Ty.s(14, FontWeight.w600, color: rows[i].$3 ?? C.text))),
                        ]),
                      ),
                  ]),
                ),
                if (estInterest != null) ...[
                  const SizedBox(height: 8),
                  Text(t('interest_est_note'), style: Ty.s(12, FontWeight.w400, color: C.textTertiary)),
                ],
                const SizedBox(height: 16),
                Text(isDena ? t('hist_dena') : t('hist_pawna'), style: Ty.s(15, FontWeight.w600, color: C.ink700)),
                const SizedBox(height: 8),
                AppCard(
                  padding: const EdgeInsets.symmetric(vertical: 2),
                  child: _payments.isEmpty
                      ? EmptyNote(text: isDena ? t('hist_empty_dena') : t('hist_empty_pawna'))
                      : Column(children: [
                          for (var i = 0; i < _payments.length; i++)
                            Container(
                              padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 9),
                              decoration: BoxDecoration(border: i == _payments.length - 1 ? null : const Border(bottom: BorderSide(color: C.surfaceVariant))),
                              child: Row(children: [
                                const IconCircle(svg: 'check', bg: C.green100, fg: C.income, size: 34, iconSize: 15),
                                const SizedBox(width: 12),
                                Expanded(
                                  child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                                    Text(isDena ? t('paid_row_dena') : t('paid_row_pawna'), style: Ty.s(14, FontWeight.w600)),
                                    Text(fmtDate(_payments[i].date), style: Ty.s(12, FontWeight.w400, color: C.ink600)),
                                  ]),
                                ),
                                Text(taka(_payments[i].amountPaisa), style: Ty.s(15, FontWeight.w600)),
                                const SizedBox(width: 4),
                                GestureDetector(
                                  onTap: () => _deletePayment(_payments[i]),
                                  behavior: HitTestBehavior.opaque,
                                  child: const Padding(padding: EdgeInsets.all(6), child: Icon(Icons.delete_outline_rounded, size: 20, color: C.ink400)),
                                ),
                              ]),
                            ),
                        ]),
                ),
                const SizedBox(height: 12),
                InfoBanner(text: isDena ? t('pay_note_dena') : t('pay_note_pawna')),
                const SizedBox(height: 4),
                GhostDanger(label: t('del_debt'), onTap: _deleteDebt),
              ],
            ),
          ),
          Padding(
            padding: const EdgeInsets.fromLTRB(16, 4, 16, 16),
            child: PrimaryButton(
              label: d.status == DebtStatus.done ? t('pay_done') : (isDena ? t('pay_btn_dena') : t('pay_btn_pawna')),
              onPressed: d.status == DebtStatus.done ? null : _pay,
            ),
          ),
        ]),
      ),
    );
  }
}

/// লাল লেখার ছোট বাটন (ধ্বংসাত্মক কাজ — Primary নয়)
class GhostDanger extends StatelessWidget {
  const GhostDanger({super.key, required this.label, required this.onTap});
  final String label;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) => Pressable(
        onTap: onTap,
        child: SizedBox(height: 48, child: Center(child: Text(label, style: Ty.s(14, FontWeight.w600, color: C.expense)))),
      );
}
