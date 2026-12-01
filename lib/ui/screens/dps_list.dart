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
import 'dps_add.dart';
import 'dps_detail.dart';

String freqName(String f) => f == 'weekly' ? t('weekly') : (f == 'yearly' ? t('yearly') : t('monthly'));
String freqPer(String f) => f == 'weekly' ? t('per_week') : (f == 'yearly' ? t('per_year2') : t('per_month'));

/// ডিপিএস ও সঞ্চয়ের তালিকা
class DpsListScreen extends StatefulWidget {
  const DpsListScreen({super.key});

  @override
  State<DpsListScreen> createState() => _DpsListScreenState();
}

class _DpsListScreenState extends State<DpsListScreen> {
  List<Dps> _all = [];
  bool _loading = true;

  @override
  void initState() {
    super.initState();
    _load();
  }

  Future<void> _load() async {
    final repo = context.read<AppState>().repo;
    final list = await repo.dpsList();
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
    var saved = 0, active = 0;
    DateTime? next;
    for (final d in _all) {
      saved += d.paidPaisa;
      if (!d.isComplete) {
        active++;
        final n = d.nextDate;
        if (n != null && (next == null || n.isBefore(next))) next = n;
      }
    }
    return Scaffold(
      body: SafeArea(
        child: Column(children: [
          Expanded(
            child: ListView(
              padding: const EdgeInsets.fromLTRB(16, 12, 16, 16),
              children: [
                ScreenBar(title: t('dps_title')),
                const SizedBox(height: 12),
                HeroCard(
                  child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                    Text(t('dps_total_saved'), style: Ty.s(13, FontWeight.w500, color: C.white85)),
                    Text(taka(saved), style: Ty.s(36, FontWeight.w700, color: C.onHero)),
                    const SizedBox(height: 4),
                    Row(mainAxisAlignment: MainAxisAlignment.spaceBetween, children: [
                      Text('${t('dps_active')} ${digits('$active')}', style: Ty.s(13, FontWeight.w500, color: C.white85)),
                      if (next != null) Text('${t('dps_next_short')} ${fmtDate(next)}', style: Ty.s(13, FontWeight.w500, color: C.white85)),
                    ]),
                  ]),
                ),
                const SizedBox(height: 12),
                if (_loading)
                  const Padding(padding: EdgeInsets.all(32), child: Center(child: CircularProgressIndicator()))
                else if (_all.isEmpty)
                  EmptyNote(text: t('dps_empty'))
                else
                  for (var i = 0; i < _all.length; i++)
                    Padding(
                      padding: const EdgeInsets.only(bottom: 12),
                      child: Reveal(index: i, child: _DpsCard(dps: _all[i], onTap: () => _open(DpsDetailScreen(dpsId: _all[i].id)))),
                    ),
              ],
            ),
          ),
          Padding(padding: const EdgeInsets.fromLTRB(16, 4, 16, 16), child: PrimaryButton(label: t('plus_new_dps'), onPressed: () => _open(const DpsAddScreen()))),
        ]),
      ),
    );
  }
}

class _DpsCard extends StatelessWidget {
  const _DpsCard({required this.dps, required this.onTap});
  final Dps dps;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final next = dps.nextDate;
    return AppCard(
      onTap: onTap,
      padding: const EdgeInsets.all(14),
      child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
        Row(children: [
          const IconCircle(svg: 'bank', bg: C.primaryContainer, fg: C.primaryStrong, size: 42, iconSize: 22),
          const SizedBox(width: 10),
          Expanded(
            child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
              Text(dps.name, style: Ty.s(16, FontWeight.w600), maxLines: 1, overflow: TextOverflow.ellipsis),
              Text('${freqPer(dps.frequency)} ${taka(dps.installmentPaisa)}', style: Ty.s(12, FontWeight.w400, color: C.ink600)),
            ]),
          ),
          PillBadge(label: freqName(dps.frequency), bg: C.primaryContainer, fg: C.primaryStrong),
        ]),
        const SizedBox(height: 10),
        ProgressBar(value: dps.progress, color: dps.isComplete ? C.mint500 : C.primary, height: 8),
        const SizedBox(height: 8),
        Row(mainAxisAlignment: MainAxisAlignment.spaceBetween, children: [
          Text('${digits('${dps.paidCount}')} / ${digits('${dps.totalCount}')} ${t('dps_installments_word')}', style: Ty.s(12, FontWeight.w400, color: C.ink600)),
          Text('${t('dps_saved_so_far')} ${taka(dps.paidPaisa)}', style: Ty.s(13, FontWeight.w600)),
        ]),
        const SizedBox(height: 8),
        Row(children: [
          Icon(dps.isComplete ? Icons.check_circle_outline_rounded : Icons.calendar_today_rounded, size: 14, color: dps.isComplete ? C.green700 : (dps.overdue ? C.expense : C.ink600)),
          const SizedBox(width: 6),
          Flexible(
            child: Text(
              next == null ? t('dps_all_paid') : '${t('dps_next_short')}: ${fmtDate(next)} · ${taka(dps.installmentPaisa)}${dps.overdue ? ' · ${t('overdue')}' : ''}',
              style: Ty.s(12, dps.overdue ? FontWeight.w600 : FontWeight.w400, color: dps.isComplete ? C.green700 : (dps.overdue ? C.expense : C.ink600)),
            ),
          ),
        ]),
      ]),
    );
  }
}
