// গণনার সব হিসাব — Flutter ছাড়া (pure Dart), তাই সহজে test করা যায়।
// ব্যবহার: ক্যালকুলেটর, বয়স, সুদ, শতকরা, ডিপিএসের কিস্তির তারিখ।
import 'dart:math' as math;

// ───────────────────────── ক্যালকুলেটর
class _N {
  const _N(this.v, this.pct);
  final double v;
  final bool pct;
  double get value => pct ? v / 100 : v;
}

class _Parser {
  _Parser(this.s);
  final String s;
  int i = 0;
  bool error = false;

  bool get done => i >= s.length;
  String? get cur => done ? null : s[i];
  static bool _digit(String c) => c.codeUnitAt(0) >= 48 && c.codeUnitAt(0) <= 57;

  _N? factor() {
    var neg = false;
    if (cur == '-') {
      neg = true;
      i++;
    }
    final start = i;
    var dots = 0;
    while (!done && (_digit(s[i]) || s[i] == '.')) {
      if (s[i] == '.') dots++;
      i++;
    }
    if (i == start || dots > 1) {
      error = true;
      return null;
    }
    var raw = s.substring(start, i);
    if (raw.endsWith('.')) raw = '${raw}0';
    var v = double.tryParse(raw);
    if (v == null) {
      error = true;
      return null;
    }
    if (neg) v = -v;
    var pct = false;
    if (cur == '%') {
      pct = true;
      i++;
    }
    return _N(v, pct);
  }

  _N? term() {
    final first = factor();
    if (first == null) return null;
    if (cur != '*' && cur != '/') return first;
    var acc = first.value;
    while (cur == '*' || cur == '/') {
      final op = cur;
      i++;
      final r = factor();
      if (r == null) return null;
      if (op == '*') {
        acc *= r.value;
      } else {
        if (r.value == 0) {
          error = true;
          return null;
        }
        acc /= r.value;
      }
    }
    return _N(acc, false);
  }

  double? expr() {
    final first = term();
    if (first == null) return null;
    var acc = first.value;
    while (cur == '+' || cur == '-') {
      final op = cur;
      i++;
      final r = term();
      if (r == null) return null;
      // ২০০ + ১০% = ২২০ (শতকরা বাঁ পাশের সংখ্যার)
      final delta = r.pct ? acc * r.v / 100 : r.v;
      acc = op == '+' ? acc + delta : acc - delta;
    }
    return acc;
  }
}

/// "12+3*4" (ভেতরে: + - * / %) → 24। অসম্পূর্ণ বা ভুল হলে null।
double? evalExpression(String src) {
  final s = src.replaceAll(' ', '');
  if (s.isEmpty) return null;
  final p = _Parser(s);
  final v = p.expr();
  if (v == null || p.error || !p.done || v.isNaN || v.isInfinite) return null;
  return v;
}

/// ৮ দশমিক পর্যন্ত, শেষের ০ বাদ: 0.1 → "0.1", 25.0 → "25"
String trimNumber(double v) {
  if (v.isNaN || v.isInfinite) return 'Error';
  var s = v.toStringAsFixed(8);
  if (s.contains('.')) {
    s = s.replaceFirst(RegExp(r'0+$'), '');
    s = s.replaceFirst(RegExp(r'\.$'), '');
  }
  if (s == '-0') s = '0';
  return s;
}

/// টেক্সট → পয়সা। ভুল বা ০ হলে null। "12.5" → 1250
int? parsePaisa(String s) {
  final v = double.tryParse(s.trim());
  if (v == null || v <= 0 || v.isNaN || v.isInfinite) return null;
  return (v * 100).round();
}

// ───────────────────────── বয়স
class AgeResult {
  const AgeResult({
    required this.years,
    required this.months,
    required this.days,
    required this.totalMonths,
    required this.totalWeeks,
    required this.totalDays,
    required this.nextBirthdayDays,
  });
  final int years;
  final int months;
  final int days;
  final int totalMonths;
  final int totalWeeks;
  final int totalDays;
  final int nextBirthdayDays;
}

int _dim(int y, int m) => DateTime(y, m + 1, 0).day;
int _utcDays(DateTime d) => DateTime.utc(d.year, d.month, d.day).millisecondsSinceEpoch ~/ 86400000;

/// dob তে k মাস যোগ (মাসে ওই তারিখ না থাকলে মাসের শেষ তারিখ)
DateTime addMonthsClamped(DateTime d, int k) {
  final base = DateTime(d.year, d.month + k, 1);
  final day = math.min(d.day, _dim(base.year, base.month));
  return DateTime(base.year, base.month, day);
}

/// জন্ম তারিখ [dob] থেকে [on] তারিখ পর্যন্ত বয়স। dob পরে হলে null।
AgeResult? ageBetween(DateTime dob, DateTime on) {
  final b = DateTime(dob.year, dob.month, dob.day);
  final o = DateTime(on.year, on.month, on.day);
  if (b.isAfter(o)) return null;
  var tm = (o.year - b.year) * 12 + (o.month - b.month);
  if (addMonthsClamped(b, tm).isAfter(o)) tm--;
  final days = _utcDays(o) - _utcDays(addMonthsClamped(b, tm));
  var next = DateTime(o.year, b.month, math.min(b.day, _dim(o.year, b.month)));
  if (next.isBefore(o)) next = DateTime(o.year + 1, b.month, math.min(b.day, _dim(o.year + 1, b.month)));
  final totalDays = _utcDays(o) - _utcDays(b);
  return AgeResult(
    years: tm ~/ 12,
    months: tm % 12,
    days: days,
    totalMonths: tm,
    totalWeeks: totalDays ~/ 7,
    totalDays: totalDays,
    nextBirthdayDays: _utcDays(next) - _utcDays(o),
  );
}

// ───────────────────────── সুদ ও শতকরা
class InterestResult {
  const InterestResult({required this.interest, required this.total, required this.monthly});
  final double interest;
  final double total;
  final double monthly;
}

/// সরল সুদ = আসল × হার × সময়(বছর) / ১০০
InterestResult simpleInterest(double principal, double ratePct, double years) {
  final i = principal * ratePct / 100 * years;
  return InterestResult(interest: i, total: principal + i, monthly: principal * ratePct / 100 / 12);
}

/// চক্রবৃদ্ধি সুদ (বছরে একবার যোগ হয়): আসল × (১ + হার/১০০)^বছর
InterestResult compoundInterest(double principal, double ratePct, double years) {
  final total = principal * math.pow(1 + ratePct / 100, years);
  final i = total - principal;
  return InterestResult(interest: i, total: total, monthly: years > 0 ? i / (years * 12) : 0);
}

double percentOf(double pct, double base) => base * pct / 100;

/// part, whole এর শতকরা কত। whole = 0 হলে null।
double? whatPercent(double part, double whole) => whole == 0 ? null : part / whole * 100;

// ───────────────────────── ডিপিএস কিস্তির তারিখ
/// frequency: weekly | monthly | yearly। start ও end দুটোই ধরে (inclusive)।
List<DateTime> installmentDates(DateTime start, DateTime end, String frequency, {int cap = 1200}) {
  final s = DateTime(start.year, start.month, start.day);
  final e = DateTime(end.year, end.month, end.day);
  final out = <DateTime>[];
  if (e.isBefore(s)) return out;
  for (var i = 0; i < cap; i++) {
    DateTime d;
    if (frequency == 'weekly') {
      d = DateTime(s.year, s.month, s.day + 7 * i);
    } else if (frequency == 'yearly') {
      final y = s.year + i;
      d = DateTime(y, s.month, math.min(s.day, _dim(y, s.month)));
    } else {
      d = addMonthsClamped(s, i);
    }
    if (d.isAfter(e)) break;
    out.add(d);
  }
  return out;
}

// ───────────────────────── ব্যাংকিং: ডিপিএস ও ঋণ
/// ডিপিএস (প্রতি মাসের শুরুতে [monthly] জমা) মেয়াদ শেষে মোট প্রাপ্য — মাসিক চক্রবৃদ্ধি (আনুমানিক)।
/// ব্যাংকভেদে নিয়ম সামান্য আলাদা হতে পারে।
double dpsMaturity(double monthly, double ratePct, int months) {
  if (months <= 0 || monthly <= 0) return 0;
  final i = ratePct / 12 / 100;
  if (i == 0) return monthly * months;
  final g = math.pow(1 + i, months).toDouble();
  return monthly * ((g - 1) / i) * (1 + i);
}

/// ঋণের মাসিক কিস্তি (EMI) = P × i × (1+i)^n / ((1+i)^n − 1), i = বছরের হার / ১২
double loanEmi(double principal, double ratePct, int months) {
  if (months <= 0 || principal <= 0) return 0;
  final i = ratePct / 12 / 100;
  if (i == 0) return principal / months;
  final g = math.pow(1 + i, months).toDouble();
  return principal * i * g / (g - 1);
}
