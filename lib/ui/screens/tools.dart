import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import '../../core/calc.dart';
import '../../core/format.dart';
import '../../core/strings.dart';
import '../../core/theme.dart';
import '../../core/tokens.dart';
import '../motion.dart';
import '../phase2_widgets.dart';
import '../widgets.dart';

final _decFormatters = <TextInputFormatter>[FilteringTextInputFormatter.allow(RegExp(r'[0-9.]'))];
const _decKeyboard = TextInputType.numberWithOptions(decimal: true);

/// সংখ্যা সুন্দর করে: ১২৩৪৫.৬ → "১২,৩৪৫.৬" (বাংলাদেশি গ্রুপিং, ভাষা অনুযায়ী অঙ্ক)
String fmtNum(double v) {
  final s = trimNumber(v);
  if (s == 'Error') return s;
  final neg = s.startsWith('-');
  final body = neg ? s.substring(1) : s;
  final parts = body.split('.');
  if (!RegExp(r'^\d+$').hasMatch(parts[0])) return s; // অতি বড় সংখ্যা (e+21)
  final whole = parts[0].length > 15 ? parts[0] : groupBd(int.parse(parts[0]));
  return '${neg ? '−' : ''}${digits(whole)}${parts.length > 1 ? '.${digits(parts[1])}' : ''}';
}

// ───────────────────────── টুলস হোম
class ToolsScreen extends StatelessWidget {
  const ToolsScreen({super.key});

  @override
  Widget build(BuildContext context) {
    final items = <(String, Color, Color, String, String, Widget)>[
      ('calc', C.primaryContainer, C.primaryStrong, t('tool_calc'), t('tool_calc_sub'), const CalculatorScreen()),
      ('chart', C.amber100, C.amber700, t('tool_age'), t('tool_age_sub'), const AgeScreen()),
      ('arrow', C.green100, C.green700, t('tool_interest'), t('tool_interest_sub'), const InterestScreen()),
      ('info', C.red100, C.expense, t('tool_percent'), t('tool_percent_sub'), const PercentScreen()),
    ];
    return Scaffold(
      body: SafeArea(
        child: ListView(
          padding: const EdgeInsets.all(16),
          children: [
            ScreenBar(title: t('tools_title')),
            const SizedBox(height: 16),
            for (var r = 0; r < 2; r++)
              Padding(
                padding: const EdgeInsets.only(bottom: 12),
                child: Row(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
                  for (var c = 0; c < 2; c++) ...[
                    if (c > 0) const SizedBox(width: 12),
                    Expanded(
                      child: Reveal(
                        index: r * 2 + c,
                        child: AppCard(
                          radius: 22,
                          padding: const EdgeInsets.all(16),
                          onTap: () => Navigator.of(context).push(fadeRoute(items[r * 2 + c].$6)),
                          child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                            IconCircle(svg: items[r * 2 + c].$1, bg: items[r * 2 + c].$2, fg: items[r * 2 + c].$3, size: 54, iconSize: 26),
                            const SizedBox(height: 10),
                            Text(items[r * 2 + c].$4, style: Ty.s(16, FontWeight.w600)),
                            Text(items[r * 2 + c].$5, style: Ty.s(12, FontWeight.w400, color: C.ink600)),
                          ]),
                        ),
                      ),
                    ),
                  ],
                ]),
              ),
          ],
        ),
      ),
    );
  }
}

// ───────────────────────── ক্যালকুলেটর
class CalculatorScreen extends StatefulWidget {
  const CalculatorScreen({super.key});

  @override
  State<CalculatorScreen> createState() => _CalculatorScreenState();
}

class _CalculatorScreenState extends State<CalculatorScreen> {
  String _expr = ''; // ভেতরে ইংরেজি অঙ্ক ও + - * / %
  bool _justEval = false;

  static bool _isOp(String c) => c == '+' || c == '-' || c == '*' || c == '/';

  void _digit(String d) {
    HapticFeedback.selectionClick();
    setState(() {
      if (_justEval) {
        _expr = '';
        _justEval = false;
      }
      final seg = RegExp(r'[0-9.]*$').firstMatch(_expr)!.group(0)!;
      if (d == '00') {
        if (seg.isEmpty) {
          _expr += '0';
        } else if (seg != '0') {
          _expr += '00';
        }
        return;
      }
      if (seg == '0') {
        _expr = _expr.substring(0, _expr.length - 1) + d;
      } else {
        _expr += d;
      }
    });
  }

  void _dot() {
    HapticFeedback.selectionClick();
    setState(() {
      if (_justEval) {
        _expr = '';
        _justEval = false;
      }
      final seg = RegExp(r'[0-9.]*$').firstMatch(_expr)!.group(0)!;
      if (seg.contains('.')) return;
      _expr += seg.isEmpty ? '0.' : '.';
    });
  }

  void _op(String o) {
    HapticFeedback.selectionClick();
    setState(() {
      _justEval = false;
      if (_expr.isEmpty) {
        if (o == '-') _expr = '-';
        return;
      }
      final last = _expr[_expr.length - 1];
      if (last == '-' && _expr.length == 1) return;
      if (_isOp(last)) {
        _expr = _expr.substring(0, _expr.length - 1) + o;
      } else {
        _expr += o;
      }
    });
  }

  void _percent() {
    HapticFeedback.selectionClick();
    setState(() {
      _justEval = false;
      if (_expr.isNotEmpty && RegExp(r'[0-9]$').hasMatch(_expr)) _expr += '%';
    });
  }

  void _back() {
    HapticFeedback.selectionClick();
    setState(() {
      _justEval = false;
      if (_expr.isNotEmpty) _expr = _expr.substring(0, _expr.length - 1);
    });
  }

  void _clear() {
    HapticFeedback.lightImpact();
    setState(() {
      _expr = '';
      _justEval = false;
    });
  }

  void _equals() {
    final v = evalExpression(_expr);
    if (v == null) return;
    HapticFeedback.mediumImpact();
    setState(() {
      _expr = trimNumber(v);
      _justEval = true;
    });
  }

  String get _pretty => digits(_expr.replaceAll('*', '×').replaceAll('/', '÷').replaceAll('-', '−'));

  @override
  Widget build(BuildContext context) {
    final v = evalExpression(_expr);
    final hasOp = RegExp(r'[+*/%]|(?<=.)-').hasMatch(_expr);
    final main = _expr.isEmpty ? digits('0') : (hasOp && v != null ? fmtNum(v) : _pretty);
    // কি-প্যাড: (দেখানো লেখা, কাজ, ধরন) — ধরন: n সংখ্যা, f ফাংশন, o অপারেটর, e সমান
    final keys = <List<(String, VoidCallback, String)>>[
      [('AC', _clear, 'f'), ('⌫', _back, 'f'), ('%', _percent, 'f'), ('÷', () => _op('/'), 'o')],
      [(digits('7'), () => _digit('7'), 'n'), (digits('8'), () => _digit('8'), 'n'), (digits('9'), () => _digit('9'), 'n'), ('×', () => _op('*'), 'o')],
      [(digits('4'), () => _digit('4'), 'n'), (digits('5'), () => _digit('5'), 'n'), (digits('6'), () => _digit('6'), 'n'), ('−', () => _op('-'), 'o')],
      [(digits('1'), () => _digit('1'), 'n'), (digits('2'), () => _digit('2'), 'n'), (digits('3'), () => _digit('3'), 'n'), ('+', () => _op('+'), 'o')],
      [(digits('00'), () => _digit('00'), 'n'), (digits('0'), () => _digit('0'), 'n'), ('.', _dot, 'n'), ('=', _equals, 'e')],
    ];
    return Scaffold(
      body: SafeArea(
        child: Padding(
          padding: const EdgeInsets.all(16),
          child: Column(children: [
            ScreenBar(title: t('tool_calc')),
            const SizedBox(height: 12),
            AppCard(
              radius: R.xl,
              padding: const EdgeInsets.fromLTRB(20, 16, 20, 16),
              child: SizedBox(
                width: double.infinity,
                child: Column(crossAxisAlignment: CrossAxisAlignment.end, children: [
                  SizedBox(
                    height: 30,
                    child: FittedBox(
                      fit: BoxFit.scaleDown,
                      alignment: Alignment.centerRight,
                      child: Text(hasOp ? _pretty : '', style: Ty.s(22, FontWeight.w400, color: C.ink500), maxLines: 1),
                    ),
                  ),
                  FittedBox(fit: BoxFit.scaleDown, alignment: Alignment.centerRight, child: Text(main, style: Ty.s(54, FontWeight.w700), maxLines: 1)),
                ]),
              ),
            ),
            const Spacer(),
            for (final row in keys)
              Padding(
                padding: const EdgeInsets.only(bottom: 10),
                child: Row(children: [
                  for (var i = 0; i < row.length; i++) ...[
                    if (i > 0) const SizedBox(width: 10),
                    Expanded(child: _Key(label: row[i].$1, kind: row[i].$3, onTap: row[i].$2)),
                  ],
                ]),
              ),
          ]),
        ),
      ),
    );
  }
}

class _Key extends StatelessWidget {
  const _Key({required this.label, required this.kind, required this.onTap});
  final String label;
  final String kind;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final isEq = kind == 'e', isOp = kind == 'o', isFn = kind == 'f';
    final bg = isEq ? C.primary : (isOp ? C.primaryContainer : (isFn ? C.ink100 : C.surface));
    final fg = isEq ? C.onPrimary : (isOp ? C.primaryStrong : C.text);
    return Pressable(
      onTap: onTap,
      scale: 0.93,
      haptic: false,
      child: Container(
        height: 64,
        alignment: Alignment.center,
        decoration: BoxDecoration(color: bg, borderRadius: BorderRadius.circular(R.lg), boxShadow: isEq ? Shadows.action : (kind == 'n' ? Shadows.card : null)),
        child: label == '⌫'
            ? Icon(Icons.backspace_outlined, size: 24, color: fg)
            : Text(label, style: Ty.s(isOp || isEq ? 28 : 24, FontWeight.w600, color: fg)),
      ),
    );
  }
}

// ───────────────────────── বয়স
class AgeScreen extends StatefulWidget {
  const AgeScreen({super.key});

  @override
  State<AgeScreen> createState() => _AgeScreenState();
}

class _AgeScreenState extends State<AgeScreen> {
  DateTime? _dob;
  DateTime _on = DateTime.now();

  @override
  Widget build(BuildContext context) {
    final r = _dob == null ? null : ageBetween(_dob!, _on);
    final future = _dob != null && r == null;
    return Scaffold(
      body: SafeArea(
        child: ListView(
          padding: const EdgeInsets.all(16),
          children: [
            ScreenBar(title: t('tool_age')),
            const SizedBox(height: 14),
            Row(crossAxisAlignment: CrossAxisAlignment.start, children: [
              Expanded(child: DateField(label: t('age_dob'), value: _dob, last: DateTime.now(), onChanged: (d) => setState(() => _dob = d))),
              const SizedBox(width: 10),
              Expanded(child: DateField(label: t('age_on'), value: _on, onChanged: (d) => setState(() => _on = d ?? _on))),
            ]),
            const SizedBox(height: 12),
            if (_dob == null) InfoBanner(text: t('age_pick_dob')),
            if (future) InfoBanner(text: t('age_future'), warning: true),
            if (r != null) ...[
              HeroCard(
                child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                  Text(t('age_your'), style: Ty.s(13, FontWeight.w500, color: C.white85)),
                  const SizedBox(height: 2),
                  Text(
                    '${digits('${r.years}')} ${t('age_years')} ${digits('${r.months}')} ${t('age_months')} ${digits('${r.days}')} ${t('age_days')}',
                    style: Ty.s(28, FontWeight.w700, color: C.onHero),
                  ),
                ]),
              ),
              const SizedBox(height: 12),
              Row(children: [
                Expanded(child: _Tile(label: t('age_total_months'), value: '${digits(groupBd(r.totalMonths))} ${t('age_months')}')),
                const SizedBox(width: 12),
                Expanded(child: _Tile(label: t('age_total_weeks'), value: digits(groupBd(r.totalWeeks)))),
              ]),
              const SizedBox(height: 12),
              Row(children: [
                Expanded(child: _Tile(label: t('age_total_days'), value: '${digits(groupBd(r.totalDays))} ${t('age_days')}')),
                const SizedBox(width: 12),
                Expanded(
                  child: _Tile(
                    label: t('age_next_bd'),
                    value: r.nextBirthdayDays == 0 ? t('age_today_bd') : '${digits(groupBd(r.nextBirthdayDays))} ${t('age_days_later')}',
                  ),
                ),
              ]),
            ],
          ],
        ),
      ),
    );
  }
}

class _Tile extends StatelessWidget {
  const _Tile({required this.label, required this.value});
  final String label;
  final String value;

  @override
  Widget build(BuildContext context) => AppCard(
        radius: 18,
        padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 14),
        child: SizedBox(
          width: double.infinity,
          child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
            Text(label, style: Ty.s(12, FontWeight.w400, color: C.ink600)),
            Text(value, style: Ty.s(17, FontWeight.w700, color: C.primaryStrong), maxLines: 1, overflow: TextOverflow.ellipsis),
          ]),
        ),
      );
}

// ───────────────────────── সুদ
class InterestScreen extends StatefulWidget {
  const InterestScreen({super.key});

  @override
  State<InterestScreen> createState() => _InterestScreenState();
}

class _InterestScreenState extends State<InterestScreen> {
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
    final y = double.tryParse(_years.text.trim()) ?? 0;
    final m = double.tryParse(_months.text.trim()) ?? 0;
    final time = y + m / 12;
    InterestResult? res;
    if (p != null && p > 0 && r != null && r >= 0 && time > 0) {
      res = _compound ? compoundInterest(p, r, time) : simpleInterest(p, r, time);
    }
    int paisa(double v) => (v * 100).round();
    return Scaffold(
      body: SafeArea(
        child: ListView(
          padding: const EdgeInsets.all(16),
          children: [
            ScreenBar(title: t('tool_interest')),
            const SizedBox(height: 14),
            SegTabs<bool>(items: [(false, t('int_simple')), (true, t('int_compound'))], value: _compound, onChanged: (v) => setState(() => _compound = v)),
            const SizedBox(height: 12),
            LabeledField(label: t('int_principal'), controller: _principal, big: true, prefix: '৳', hint: '0', keyboardType: _decKeyboard, formatters: _decFormatters),
            const SizedBox(height: 12),
            LabeledField(label: t('int_rate'), controller: _rate, hint: '10', suffix: '%', icon: Icons.percent_rounded, keyboardType: _decKeyboard, formatters: _decFormatters),
            const SizedBox(height: 12),
            Text(t('int_time'), style: Ty.s(13, FontWeight.w500, color: C.ink600)),
            const SizedBox(height: 6),
            Row(children: [
              Expanded(child: LabeledField(label: t('int_years'), controller: _years, hint: '0', keyboardType: TextInputType.number, formatters: <TextInputFormatter>[FilteringTextInputFormatter.digitsOnly])),
              const SizedBox(width: 10),
              Expanded(child: LabeledField(label: t('int_months'), controller: _months, hint: '0', keyboardType: TextInputType.number, formatters: <TextInputFormatter>[FilteringTextInputFormatter.digitsOnly])),
            ]),
            const SizedBox(height: 12),
            if (res != null)
              HeroCard(
                child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                  Text(t('int_total_interest'), style: Ty.s(13, FontWeight.w500, color: C.white85)),
                  Text(taka(paisa(res.interest)), style: Ty.s(36, FontWeight.w700, color: C.onHero)),
                  const SizedBox(height: 8),
                  const Divider(color: C.white16, height: 1),
                  const SizedBox(height: 8),
                  _ResRow(t('int_principal_row'), taka(paisa(p!))),
                  const SizedBox(height: 4),
                  _ResRow(t('int_total_return'), taka(paisa(res.total))),
                  const SizedBox(height: 4),
                  _ResRow(_compound ? t('int_monthly_avg') : t('int_monthly'), taka(paisa(res.monthly))),
                ]),
              ),
            const SizedBox(height: 12),
            InfoBanner(text: _compound ? t('int_formula_compound') : t('int_formula_simple')),
          ],
        ),
      ),
    );
  }
}

class _ResRow extends StatelessWidget {
  const _ResRow(this.label, this.value);
  final String label;
  final String value;

  @override
  Widget build(BuildContext context) => Row(mainAxisAlignment: MainAxisAlignment.spaceBetween, children: [
        Flexible(child: Text(label, style: Ty.s(14, FontWeight.w400, color: C.white85))),
        const SizedBox(width: 8),
        Text(value, style: Ty.s(15, FontWeight.w600, color: C.onHero)),
      ]);
}

// ───────────────────────── শতকরা
class PercentScreen extends StatefulWidget {
  const PercentScreen({super.key});

  @override
  State<PercentScreen> createState() => _PercentScreenState();
}

class _PercentScreenState extends State<PercentScreen> {
  final _a = TextEditingController();
  final _b = TextEditingController();
  int _mode = 0; // 0 শতাংশের মান, 1 কত শতাংশ

  @override
  void initState() {
    super.initState();
    _a.addListener(() => setState(() {}));
    _b.addListener(() => setState(() {}));
  }

  @override
  void dispose() {
    _a.dispose();
    _b.dispose();
    super.dispose();
  }

  void _setMode(int m) {
    setState(() => _mode = m);
    _a.clear();
    _b.clear();
  }

  @override
  Widget build(BuildContext context) {
    final a = double.tryParse(_a.text.trim());
    final b = double.tryParse(_b.text.trim());
    Widget? result;
    if (_mode == 0 && a != null && b != null) {
      // a = মোট সংখ্যা, b = শতকরা
      final v = percentOf(b, a);
      result = HeroCard(
        child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
          Text('${fmtNum(a)} ${useBangla ? 'এর' : 'of'} ${fmtNum(b)}%', style: Ty.s(13, FontWeight.w500, color: C.white85)),
          Text(fmtNum(v), style: Ty.s(36, FontWeight.w700, color: C.onHero)),
          const SizedBox(height: 8),
          const Divider(color: C.white16, height: 1),
          const SizedBox(height: 8),
          _ResRow('${t('pct_increase')} (${fmtNum(a)} + ${fmtNum(b)}%)', fmtNum(a + v)),
          const SizedBox(height: 4),
          _ResRow('${t('pct_decrease')} (${fmtNum(a)} − ${fmtNum(b)}%)', fmtNum(a - v)),
        ]),
      );
    } else if (_mode == 1 && a != null && b != null) {
      // a = কত অংশ, b = মোট
      final p = whatPercent(a, b);
      if (p != null) {
        result = HeroCard(
          child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
            Text('${fmtNum(a)} / ${fmtNum(b)}', style: Ty.s(13, FontWeight.w500, color: C.white85)),
            Text('${fmtNum(p)}%', style: Ty.s(36, FontWeight.w700, color: C.onHero)),
            Text(t('pct_result_label'), style: Ty.s(13, FontWeight.w500, color: C.white85)),
          ]),
        );
      }
    }
    return Scaffold(
      body: SafeArea(
        child: ListView(
          padding: const EdgeInsets.all(16),
          children: [
            ScreenBar(title: t('tool_percent')),
            const SizedBox(height: 14),
            SegTabs<int>(items: [(0, t('pct_of')), (1, t('pct_what'))], value: _mode, onChanged: _setMode),
            const SizedBox(height: 12),
            if (_mode == 0) ...[
              LabeledField(label: t('pct_total'), controller: _a, big: true, hint: '0', keyboardType: _decKeyboard, formatters: _decFormatters),
              const SizedBox(height: 12),
              LabeledField(label: t('pct_rate'), controller: _b, hint: '15', suffix: '%', icon: Icons.percent_rounded, keyboardType: _decKeyboard, formatters: _decFormatters),
            ] else ...[
              LabeledField(label: t('pct_part'), controller: _a, big: true, hint: '0', keyboardType: _decKeyboard, formatters: _decFormatters),
              const SizedBox(height: 12),
              LabeledField(label: t('pct_whole'), controller: _b, hint: '0', keyboardType: _decKeyboard, formatters: _decFormatters),
            ],
            const SizedBox(height: 12),
            if (result != null) result,
          ],
        ),
      ),
    );
  }
}
