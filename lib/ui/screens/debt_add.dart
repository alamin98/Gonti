import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:provider/provider.dart';
import '../../core/calc.dart';
import '../../core/strings.dart';
import '../../core/theme.dart';
import '../../core/tokens.dart';
import '../../data/debt_models.dart';
import '../../data/debt_repo.dart';
import '../../state/app_state.dart';
import '../phase2_widgets.dart';
import '../widgets.dart';

/// নতুন দেনা/পাওনা লেখা অথবা আগেরটা বদলানো ([edit] দিলে)
class DebtAddScreen extends StatefulWidget {
  const DebtAddScreen({super.key, required this.kind, this.edit});
  final String kind;
  final Debt? edit;

  @override
  State<DebtAddScreen> createState() => _DebtAddScreenState();
}

class _DebtAddScreenState extends State<DebtAddScreen> {
  final _amount = TextEditingController();
  final _person = TextEditingController();
  final _purpose = TextEditingController();
  final _rate = TextEditingController();
  DateTime _date = DateTime.now();
  DateTime? _due;
  bool _hasInterest = false;
  bool _recordTx = true;
  bool _saving = false;

  bool get _isDena => widget.kind == 'dena';
  bool get _editing => widget.edit != null;

  @override
  void initState() {
    super.initState();
    final e = widget.edit;
    if (e != null) {
      _amount.text = e.totalPaisa % 100 == 0 ? '${e.totalPaisa ~/ 100}' : (e.totalPaisa / 100).toStringAsFixed(2);
      _person.text = e.person;
      _purpose.text = e.purpose;
      _date = e.date;
      _due = e.dueDate;
      if (e.interestRate != null && e.interestRate! > 0) {
        _hasInterest = true;
        _rate.text = trimNumber(e.interestRate!);
      }
    }
  }

  @override
  void dispose() {
    _amount.dispose();
    _person.dispose();
    _purpose.dispose();
    _rate.dispose();
    super.dispose();
  }

  Future<void> _save() async {
    final messenger = ScaffoldMessenger.of(context);
    final paisa = parsePaisa(_amount.text);
    if (paisa == null) {
      messenger.showSnackBar(SnackBar(content: Text(t('err_amount'))));
      return;
    }
    if (_person.text.trim().isEmpty) {
      messenger.showSnackBar(SnackBar(content: Text(t('person_name_err'))));
      return;
    }
    if (_due != null && _due!.isBefore(DateTime(_date.year, _date.month, _date.day))) {
      messenger.showSnackBar(SnackBar(content: Text(t('due_before_err'))));
      return;
    }
    final rate = _hasInterest ? double.tryParse(_rate.text.trim()) : null;
    final state = context.read<AppState>();
    final nav = Navigator.of(context);
    setState(() => _saving = true);
    try {
      if (_editing) {
        final ok = await state.repo.updateDebt(
          id: widget.edit!.id,
          person: _person.text,
          purpose: _purpose.text,
          totalPaisa: paisa,
          date: _date,
          dueDate: _due,
          interestRate: rate,
        );
        if (!ok) {
          messenger.showSnackBar(SnackBar(content: Text(t('err_total_paid'))));
          if (mounted) setState(() => _saving = false);
          return;
        }
      } else {
        await state.repo.addDebt(
          kind: widget.kind,
          person: _person.text,
          purpose: _purpose.text,
          totalPaisa: paisa,
          date: _date,
          dueDate: _due,
          interestRate: rate,
          recordTx: _recordTx,
        );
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
    final title = _editing ? (_isDena ? t('edit_dena') : t('edit_pawna')) : (_isDena ? t('new_dena') : t('new_pawna'));
    final infoText = (!_editing && !_recordTx) ? t('info_off') : (_isDena ? t('info_dena_on') : t('info_pawna_on'));
    final dec = const TextInputType.numberWithOptions(decimal: true);
    final decFmt = <TextInputFormatter>[FilteringTextInputFormatter.allow(RegExp(r'[0-9.]'))];
    return Scaffold(
      body: SafeArea(
        child: Column(children: [
          Expanded(
            child: ListView(
              padding: const EdgeInsets.fromLTRB(16, 12, 16, 16),
              children: [
                ScreenBar(title: title),
                const SizedBox(height: 14),
                LabeledField(
                  label: _isDena ? t('f_amount_dena') : t('f_amount_pawna'),
                  controller: _amount,
                  big: true,
                  prefix: '৳',
                  hint: '0',
                  autofocus: !_editing,
                  keyboardType: dec,
                  formatters: decFmt,
                ),
                const SizedBox(height: 12),
                LabeledField(
                  label: _isDena ? t('f_person_dena') : t('f_person_pawna'),
                  controller: _person,
                  hint: t('f_person_hint'),
                  icon: Icons.person_outline_rounded,
                ),
                const SizedBox(height: 12),
                LabeledField(label: t('f_purpose'), controller: _purpose, hint: t('f_purpose_hint'), icon: Icons.edit_outlined),
                const SizedBox(height: 12),
                Row(crossAxisAlignment: CrossAxisAlignment.start, children: [
                  Expanded(
                    child: DateField(
                      label: _isDena ? t('f_date_dena') : t('f_date_pawna'),
                      value: _date,
                      onChanged: (d) => setState(() => _date = d ?? _date),
                    ),
                  ),
                  const SizedBox(width: 10),
                  Expanded(
                    child: DateField(
                      label: _isDena ? t('f_due_dena') : t('f_due_pawna'),
                      value: _due,
                      optional: true,
                      onChanged: (d) => setState(() => _due = d),
                    ),
                  ),
                ]),
                const SizedBox(height: 12),
                SwitchCard(title: t('has_interest'), subtitle: t('has_interest_sub'), value: _hasInterest, onChanged: (v) => setState(() => _hasInterest = v)),
                if (_hasInterest) ...[
                  const SizedBox(height: 12),
                  LabeledField(label: t('interest_rate'), controller: _rate, hint: '10', suffix: '%', icon: Icons.percent_rounded, keyboardType: dec, formatters: decFmt),
                ],
                if (!_editing) ...[
                  const SizedBox(height: 12),
                  SwitchCard(
                    title: _isDena ? t('record_dena') : t('record_pawna'),
                    subtitle: t('record_sub'),
                    value: _recordTx,
                    onChanged: (v) => setState(() => _recordTx = v),
                  ),
                ],
                const SizedBox(height: 12),
                InfoBanner(text: infoText),
              ],
            ),
          ),
          Padding(padding: const EdgeInsets.fromLTRB(16, 4, 16, 16), child: PrimaryButton(label: t('save'), onPressed: _saving ? null : _save)),
        ]),
      ),
    );
  }
}
