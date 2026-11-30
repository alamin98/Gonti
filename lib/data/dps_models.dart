import '../core/calc.dart';
import '../core/format.dart';

int _n(Object? v) => (v as num?)?.toInt() ?? 0;

DateTime _today() {
  final n = DateTime.now();
  return DateTime(n.year, n.month, n.day);
}

/// ডিপিএস / সঞ্চয়: frequency = weekly | monthly | yearly
class Dps {
  Dps({
    required this.id,
    required this.name,
    required this.installmentPaisa,
    required this.frequency,
    required this.start,
    required this.end,
    this.paidCount = 0,
    this.paidPaisa = 0,
  });

  final int id;
  final String name;
  final int installmentPaisa;
  final String frequency;
  final DateTime start;
  final DateTime end;
  final int paidCount;
  final int paidPaisa;

  late final List<DateTime> schedule = installmentDates(start, end, frequency);

  int get totalCount => schedule.length;
  int get targetPaisa => totalCount * installmentPaisa;
  int get leftPaisa => targetPaisa - paidPaisa < 0 ? 0 : targetPaisa - paidPaisa;
  double get progress => totalCount == 0 ? 0 : (paidCount / totalCount).clamp(0.0, 1.0);
  bool get isComplete => totalCount > 0 && paidCount >= totalCount;
  DateTime? get nextDate => paidCount < schedule.length ? schedule[paidCount] : null;
  bool get overdue => nextDate != null && nextDate!.isBefore(_today());

  factory Dps.fromMap(Map<String, Object?> m) => Dps(
        id: _n(m['id']),
        name: m['name'] as String,
        installmentPaisa: _n(m['installment_paisa']),
        frequency: m['frequency'] as String,
        start: parseKey(m['start_date'] as String),
        end: parseKey(m['end_date'] as String),
        paidCount: _n(m['paid_count']),
        paidPaisa: _n(m['paid']),
      );
}

class DpsPayment {
  const DpsPayment({required this.id, required this.dpsId, required this.amountPaisa, required this.date});
  final int id;
  final int dpsId;
  final int amountPaisa;
  final DateTime date;

  factory DpsPayment.fromMap(Map<String, Object?> m) => DpsPayment(
        id: _n(m['id']),
        dpsId: _n(m['dps_id']),
        amountPaisa: _n(m['amount_paisa']),
        date: parseKey(m['date'] as String),
      );
}
