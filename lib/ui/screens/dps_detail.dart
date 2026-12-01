import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import '../../core/format.dart';
import '../../core/strings.dart';
import '../../core/theme.dart';
import '../../core/tokens.dart';
import '../../data/dps_models.dart';
import '../../data/dps_repo.dart';
import '../../state/app_state.dart';
import '../motion.dart';
import '../phase2_widgets.dart';
import '../widgets.dart';
import 'debt_detail.dart' show GhostDanger;
import 'dps_add.dart';
import 'dps_list.dart' show freqPer;

/// এক ডিপিএসের বিস্তারিত: জমা, বাকি, পরের কিস্তি, কিস্তির ইতিহাস, "কিস্তি দিলাম" বাটন
class DpsDetailScreen extends StatefulWidget {
  const DpsDetailScreen({super.key, required this.dpsId});
  final int dpsId;

  @override
  State<DpsDetailScreen> createState() => _DpsDetailScreenState();
}

class _DpsDetailScreenState extends State<DpsDetailScreen> {
  Dps? _dps;
  List<DpsPayment> _payments = [];
  bool _loading = true;

  @override
  void initState() {
    super.initState();
    _load();
  }

  Future<void> _load() async {
    final repo = context.read<AppState>().repo;
    final d = await repo.dpsById(widget.dpsId);
    final p = d == null ? <DpsPayment>[] : await repo.dpsPayments(widget.dpsId);
    if (!mounted) return;
    if (d == null) {
      Navigator.of(context).maybePop();
      return;
    }
    setState(() {
      _dps = d;
      _payments = p;
      _loading = false;
    });
  }

  Future<void> _pay() async {
    final d = _dps!;
    final state = context.read<AppState>();
    final messenger = ScaffoldMessenger.of(context);
    final r = await askAmountAndDate(context, title: t('dps_pay_title'), initialPaisa: d.installmentPaisa, note: t('dps_pay_note'));
    if (r == null) return;
    final err = await state.repo.addDpsPayment(dpsId: d.id, amountPaisa: r.$1, date: r.$2);
    if (err != null) {
      messenger.showSnackBar(SnackBar(content: Text(err == 'complete' ? t('dps_complete') : t('err_amount'))));
      return;
    }
    await state.dataChanged();
    messenger.showSnackBar(SnackBar(content: Text(t('saved'))));
    if (mounted) _load();
  }

  Future<void> _deletePayment(DpsPayment p) async {
    final state = context.read<AppState>();
    final ok = await confirmDialog(context, title: t('del_payment_title'), body: t('del_payment_body'), action: t('delete'));
    if (!ok) return;
    await state.repo.deleteDpsPayment(p.id);
    await state.dataChanged();
    if (mounted) _load();
  }

  Future<void> _deleteDps() async {
    final d = _dps!;
    final state = context.read<AppState>();
    final nav = Navigator.of(context);
    final ok = await confirmDialog(context, title: t('dps_del_title'), body: t('dps_del_body'), action: t('delete'));
    if (!ok) return;
    await state.repo.deleteDps(d.id);
    await state.dataChanged();
    nav.pop();
  }

  Future<void> _edit() async {
    await Navigator.of(context).push(fadeRoute(DpsAddScreen(edit: _dps)));
    if (mounted) _load();
  }

  @override
  Widget build(BuildContext context) {
    context.watch<AppState>();
    final d = _dps;
    if (_loading || d == null) {
      return const Scaffold(body: SafeArea(child: Center(child: CircularProgressIndicator())));
    }
    final next = d.nextDate;
    final pct = (d.progress * 100).round();
    final rows = <(String, String, Color?)>[
      (t('dps_installment_row'), '${freqPer(d.frequency)} ${taka(d.installmentPaisa)}', null),
      (t('dps_start_row'), fmtDate(d.start), null),
      (t('dps_end_row'), fmtDate(d.end), null),
      (t('dps_next_row'), next == null ? t('dps_all_paid') : (d.overdue ? '${fmtDate(next)} · ${t('overdue')}' : fmtDate(next)), d.overdue ? C.expense : null),
    ];
    final recent = _payments.take(5).toList();
    return Scaffold(
      body: SafeArea(
        child: Column(children: [
          Expanded(
            child: ListView(
              padding: const EdgeInsets.fromLTRB(16, 12, 16, 16),
              children: [
                ScreenBar(title: d.name, trailing: CircleAction(icon: Icons.edit_outlined, onTap: _edit)),
                const SizedBox(height: 12),
                AppCard(
                  radius: R.xl,
                  padding: const EdgeInsets.all(18),
                  child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                    Text(t('dps_saved_so_far'), style: Ty.s(13, FontWeight.w400, color: C.ink600)),
                    Text(taka(d.paidPaisa), style: Ty.s(38, FontWeight.w700, color: C.primaryStrong)),
                    const SizedBox(height: 8),
                    ProgressBar(value: d.progress, color: d.isComplete ? C.mint500 : C.primary),
                    const SizedBox(height: 8),
                    Row(mainAxisAlignment: MainAxisAlignment.spaceBetween, children: [
                      Text('${digits('${d.paidCount}')} / ${digits('${d.totalCount}')} ${t('dps_installments_word')} · ${digits('$pct')}%', style: Ty.s(13, FontWeight.w400, color: C.ink600)),
                      Text('${t('dps_left')} ${taka(d.leftPaisa)}', style: Ty.s(13, FontWeight.w600, color: C.ink700)),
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
                const SizedBox(height: 16),
                Text(t('dps_recent'), style: Ty.s(15, FontWeight.w600, color: C.ink700)),
                const SizedBox(height: 8),
                AppCard(
                  padding: const EdgeInsets.symmetric(vertical: 2),
                  child: recent.isEmpty
                      ? EmptyNote(text: t('dps_hist_empty'))
                      : Column(children: [
                          for (var i = 0; i < recent.length; i++)
                            Container(
                              padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 9),
                              decoration: BoxDecoration(border: i == recent.length - 1 ? null : const Border(bottom: BorderSide(color: C.surfaceVariant))),
                              child: Row(children: [
                                const IconCircle(svg: 'check', bg: C.green100, fg: C.income, size: 34, iconSize: 15),
                                const SizedBox(width: 12),
                                Expanded(
                                  child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                                    Text(t('dps_paid_row'), style: Ty.s(14, FontWeight.w600)),
                                    Text(fmtDate(recent[i].date), style: Ty.s(12, FontWeight.w400, color: C.ink600)),
                                  ]),
                                ),
                                Text(taka(recent[i].amountPaisa), style: Ty.s(15, FontWeight.w600)),
                                const SizedBox(width: 4),
                                GestureDetector(
                                  onTap: () => _deletePayment(recent[i]),
                                  behavior: HitTestBehavior.opaque,
                                  child: const Padding(padding: EdgeInsets.all(6), child: Icon(Icons.delete_outline_rounded, size: 20, color: C.ink400)),
                                ),
                              ]),
                            ),
                        ]),
                ),
                const SizedBox(height: 12),
                InfoBanner(text: t('dps_pay_note')),
                const SizedBox(height: 4),
                GhostDanger(label: t('dps_del'), onTap: _deleteDps),
              ],
            ),
          ),
          Padding(
            padding: const EdgeInsets.fromLTRB(16, 4, 16, 16),
            child: PrimaryButton(label: d.isComplete ? t('dps_complete') : t('dps_pay_btn'), onPressed: d.isComplete ? null : _pay),
          ),
        ]),
      ),
    );
  }
}
