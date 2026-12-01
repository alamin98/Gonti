import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:provider/provider.dart';
import '../../core/calc.dart';
import '../../core/format.dart';
import '../../core/strings.dart';
import '../../core/theme.dart';
import '../../core/tokens.dart';
import '../../data/dps_models.dart';
import '../../data/dps_repo.dart';
import '../../state/app_state.dart';
import '../phase2_widgets.dart';
import '../widgets.dart';

/// নতুন ডিপিএস/সঞ্চয় অথবা আগেরটা বদলানো ([edit] দিলে)
class DpsAddScreen extends StatefulWidget {
  const DpsAddScreen({super.key, this.edit});
  final Dps? edit;

  @override
  State<DpsAddScreen> createState() => _DpsAddScreenState();
}

class _DpsAddScreenState extends State<DpsAddScreen> {
  final _name = TextEditingController();
  final _amount = TextEditingController();
  String _freq = 'monthly';
  late DateTime _start;
  late DateTime _end;
  bool _saving = false;

  bool get _editing => widget.edit != null;

  @override
  void initState() {
    super.initState();
    final n = DateTime.now();
    _start = DateTime(n.year, n.month, n.day);
    _end = DateTime(n.year + 1, n.month, n.day - 1); // ১২ মাসিক কিস্তি
    final e = widget.edit;
    if (e != null) {
      _name.text = e.name;
      _amount.text = e.installmentPaisa % 100 == 0 ? '${e.installmentPaisa ~/ 100}' : (e.installmentPaisa / 100).toStringAsFixed(2);
      _freq = e.frequency;
      _start = e.start;
      _end = e.end;
    }
    _amount.addListener(() => setState(() {}));
  }

  @override
  void dispose() {
    _name.dispose();
    _amount.dispose();
    super.dispose();
  }

  int get _count => installmentDates(_start, _end, _freq).length;

  Future<void> _save() async {
    final messenger = ScaffoldMessenger.of(context);
    final paisa = parsePaisa(_amount.text);
    if (_name.text.trim().isEmpty) {
      messenger.showSnackBar(SnackBar(content: Text(t('dps_err_name'))));
      return;
    }
    if (paisa == null) {
      messenger.showSnackBar(SnackBar(content: Text(t('dps_err_amount'))));
      return;
    }
    final count = _count;
    if (count == 0) {
      messenger.showSnackBar(SnackBar(content: Text(t('dps_err_dates'))));
      return;
    }
    if (count >= 1200) {
      messenger.showSnackBar(SnackBar(content: Text(t('dps_err_many'))));
      return;
    }
    final state = context.read<AppState>();
    final nav = Navigator.of(context);
    setState(() => _saving = true);
    try {
      if (_editing) {
        await state.repo.updateDps(id: widget.edit!.id, name: _name.text, installmentPaisa: paisa, frequency: _freq, start: _start, end: _end);
      } else {
        await state.repo.addDps(name: _name.text, installmentPaisa: paisa, frequency: _freq, start: _start, end: _end);
      }
      await state.dataChanged();
      nav.pop(true);
      messenger.showSnackBar(SnackBar(content: Text(_editing ? t('updated') : t('saved'))));
    } catch (_) {
      if (mounted) setState(() => _saving = false);
      rethrow;
    }
  }

  @override
  Widget build(BuildContext context) {
    context.watch<AppState>();
    final paisa = parsePaisa(_amount.text) ?? 0;
    final count = _count;
    return Scaffold(
      body: SafeArea(
        child: Column(children: [
          Expanded(
            child: ListView(
              padding: const EdgeInsets.fromLTRB(16, 12, 16, 16),
              children: [
                ScreenBar(title: _editing ? t('edit_dps') : t('new_dps')),
                const SizedBox(height: 14),
                LabeledField(label: t('dps_name'), controller: _name, hint: t('dps_name_hint'), icon: Icons.account_balance_rounded),
                const SizedBox(height: 12),
                LabeledField(
                  label: t('dps_amount'),
                  controller: _amount,
                  big: true,
                  prefix: '৳',
                  hint: '0',
                  autofocus: !_editing,
                  keyboardType: const TextInputType.numberWithOptions(decimal: true),
                  formatters: <TextInputFormatter>[FilteringTextInputFormatter.allow(RegExp(r'[0-9.]'))],
                ),
                const SizedBox(height: 12),
                Text(t('dps_freq_q'), style: Ty.s(13, FontWeight.w500, color: C.ink600)),
                const SizedBox(height: 6),
                SegTabs<String>(
                  items: [('weekly', t('weekly')), ('monthly', t('monthly')), ('yearly', t('yearly'))],
                  value: _freq,
                  onChanged: (v) => setState(() => _freq = v),
                ),
                const SizedBox(height: 12),
                Row(crossAxisAlignment: CrossAxisAlignment.start, children: [
                  Expanded(child: DateField(label: t('dps_start'), value: _start, onChanged: (d) => setState(() => _start = d ?? _start))),
                  const SizedBox(width: 10),
                  Expanded(child: DateField(label: t('dps_end'), value: _end, onChanged: (d) => setState(() => _end = d ?? _end))),
                ]),
                const SizedBox(height: 12),
                Container(
                  padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 14),
                  decoration: BoxDecoration(color: C.primary50, borderRadius: BorderRadius.circular(R.md), border: Border.all(color: C.primary200)),
                  child: Row(mainAxisAlignment: MainAxisAlignment.spaceBetween, children: [
                    Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                      Text(t('dps_total_count'), style: Ty.s(12, FontWeight.w400, color: C.ink600)),
                      Text('${digits('$count')} ${t('dps_installments_word')}', style: Ty.s(18, FontWeight.w700, color: C.primaryStrong)),
                    ]),
                    Column(crossAxisAlignment: CrossAxisAlignment.end, children: [
                      Text(t('dps_final_total'), style: Ty.s(12, FontWeight.w400, color: C.ink600)),
                      Text(taka(count * paisa), style: Ty.s(18, FontWeight.w700, color: C.primaryStrong)),
                    ]),
                  ]),
                ),
                const SizedBox(height: 12),
                InfoBanner(text: t('dps_info')),
              ],
            ),
          ),
          Padding(padding: const EdgeInsets.fromLTRB(16, 4, 16, 16), child: PrimaryButton(label: t('save'), onPressed: _saving ? null : _save)),
        ]),
      ),
    );
  }
}
