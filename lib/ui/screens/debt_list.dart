import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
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
import 'debt_detail.dart';

/// অবস্থা অনুযায়ী ব্যাজের রং
({String label, Color bg, Color fg}) debtStatusStyle(DebtStatus s) {
  switch (s) {
    case DebtStatus.partial:
      return (label: t('st_partial'), bg: C.amber100, fg: C.amber800);
    case DebtStatus.due:
      return (label: t('st_due'), bg: C.red100, fg: C.expense);
    case DebtStatus.done:
      return (label: t('st_done'), bg: C.green100, fg: C.green700);
  }
}

Color debtBarColor(DebtStatus s) => s == DebtStatus.done ? C.mint500 : (s == DebtStatus.partial ? C.warningFill : C.red400);

/// দেনা (kind: 'dena') অথবা পাওনা (kind: 'pawna') তালিকা
class DebtListScreen extends StatefulWidget {
  const DebtListScreen({super.key, required this.kind});
  final String kind;

  @override
  State<DebtListScreen> createState() => _DebtListScreenState();
}

class _DebtListScreenState extends State<DebtListScreen> {
  List<Debt> _all = [];
  bool _loading = true;
  int _filter = 0; // 0 সব, 1 বাকি, 2 আংশিক, 3 শেষ

  bool get _isDena => widget.kind == 'dena';

  @override
  void initState() {
    super.initState();
    _load();
  }

  Future<void> _load() async {
    final repo = context.read<AppState>().repo;
    final list = await repo.debts(widget.kind);
    if (!mounted) return;
    setState(() {
      _all = list;
      _loading = false;
    });
  }

  Future<void> _open(Widget page) async {
    await Navigator.of(context).push(fadeRoute(page));
    if (mounted) _load();
  }

  @override
  Widget build(BuildContext context) {
    context.watch<AppState>();
    final shown = _all.where((d) {
      switch (_filter) {
        case 1:
          return d.status == DebtStatus.due;
        case 2:
          return d.status == DebtStatus.partial;
        case 3:
          return d.status == DebtStatus.done;
        default:
          return true;
      }
    }).toList();

    var outstanding = 0, paid = 0, people = 0;
    for (final d in _all) {
      outstanding += d.outstanding;
      paid += d.paidPaisa;
      if (d.outstanding > 0) people++;
    }

    return Scaffold(
      body: SafeArea(
        child: Column(children: [
          Expanded(
            child: ListView(
              padding: const EdgeInsets.fromLTRB(16, 12, 16, 16),
              children: [
                ScreenBar(title: _isDena ? t('dena') : t('pawna')),
                const SizedBox(height: 12),
                HeroCard(
                  child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                    Text(_isDena ? t('dena_total_label') : t('pawna_total_label'), style: Ty.s(13, FontWeight.w500, color: C.white85)),
                    Text(taka(outstanding), style: Ty.s(36, FontWeight.w700, color: C.onHero)),
                    const SizedBox(height: 4),
                    Row(mainAxisAlignment: MainAxisAlignment.spaceBetween, children: [
                      Text('${digits('$people')} ${_isDena ? t('dena_people') : t('pawna_people')}', style: Ty.s(13, FontWeight.w500, color: C.white85)),
                      Text('${_isDena ? t('repaid_label') : t('received_label')} ${taka(paid)}', style: Ty.s(13, FontWeight.w500, color: C.white85)),
                    ]),
                  ]),
                ),
                const SizedBox(height: 12),
                Wrap(spacing: 8, runSpacing: 8, children: [
                  AppChip(label: t('all'), selected: _filter == 0, onTap: () => setState(() => _filter = 0)),
                  AppChip(label: t('st_due'), selected: _filter == 1, onTap: () => setState(() => _filter = 1)),
                  AppChip(label: t('st_partial'), selected: _filter == 2, onTap: () => setState(() => _filter = 2)),
                  AppChip(label: t('st_done'), selected: _filter == 3, onTap: () => setState(() => _filter = 3)),
                ]),
                const SizedBox(height: 12),
                if (_loading)
                  const Padding(padding: EdgeInsets.all(32), child: Center(child: CircularProgressIndicator()))
                else if (shown.isEmpty)
                  EmptyNote(text: _isDena ? t('empty_dena') : t('empty_pawna'))
                else
                  for (var i = 0; i < shown.length; i++)
                    Padding(
                      padding: const EdgeInsets.only(bottom: 12),
                      child: Reveal(index: i, child: _DebtCard(debt: shown[i], onTap: () => _open(DebtDetailScreen(debtId: shown[i].id)))),
                    ),
              ],
            ),
          ),
          Padding(
            padding: const EdgeInsets.fromLTRB(16, 4, 16, 16),
            child: PrimaryButton(label: _isDena ? t('plus_new_dena') : t('plus_new_pawna'), onPressed: () => _open(DebtAddScreen(kind: widget.kind))),
          ),
        ]),
      ),
    );
  }
}

class _DebtCard extends StatelessWidget {
  const _DebtCard({required this.debt, required this.onTap});
  final Debt debt;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final st = debtStatusStyle(debt.status);
    final initial = debt.person.trim().isEmpty ? '?' : String.fromCharCodes(debt.person.trim().runes.take(1));
    final isDena = debt.isDena;
    return AppCard(
      onTap: onTap,
      padding: const EdgeInsets.all(14),
      child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
        Row(children: [
          Container(
            width: 40,
            height: 40,
            alignment: Alignment.center,
            decoration: BoxDecoration(color: st.bg, shape: BoxShape.circle),
            child: Text(initial, style: Ty.s(17, FontWeight.w700, color: st.fg)),
          ),
          const SizedBox(width: 10),
          Expanded(
            child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
              Text(debt.person, style: Ty.s(16, FontWeight.w600), maxLines: 1, overflow: TextOverflow.ellipsis),
              if (debt.purpose.isNotEmpty) Text(debt.purpose, style: Ty.s(12, FontWeight.w400, color: C.ink600), maxLines: 1, overflow: TextOverflow.ellipsis),
            ]),
          ),
          PillBadge(label: st.label, bg: st.bg, fg: st.fg),
        ]),
        const SizedBox(height: 10),
        ProgressBar(value: debt.progress, color: debtBarColor(debt.status), height: 8),
        const SizedBox(height: 8),
        Row(mainAxisAlignment: MainAxisAlignment.spaceBetween, children: [
          Text('${isDena ? t('paid_word_dena') : t('paid_word_pawna')} ${taka(debt.paidPaisa)} / ${taka(debt.totalPaisa)}', style: Ty.s(12, FontWeight.w400, color: C.ink600)),
          Text('${t('st_due')} ${taka(debt.outstanding)}',
              style: Ty.s(13, FontWeight.w600, color: debt.outstanding == 0 ? C.green700 : C.text)),
        ]),
        if (debt.dueDate != null && debt.status != DebtStatus.done) ...[
          const SizedBox(height: 8),
          Row(children: [
            Icon(Icons.calendar_today_rounded, size: 14, color: debt.overdue ? C.expense : C.ink600),
            const SizedBox(width: 6),
            Flexible(
              child: Text(
                debt.overdue
                    ? '${t('overdue')} · ${fmtDate(debt.dueDate!)}'
                    : '${isDena ? t('due_to_return_dena') : t('due_to_return_pawna')}: ${fmtDate(debt.dueDate!)}',
                style: Ty.s(12, debt.overdue ? FontWeight.w600 : FontWeight.w400, color: debt.overdue ? C.expense : C.ink600),
              ),
            ),
          ]),
        ],
      ]),
    );
  }
}
