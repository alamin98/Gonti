import '../core/format.dart';

enum DebtStatus { due, partial, done }

int _n(Object? v) => (v as num?)?.toInt() ?? 0;

DateTime _today() {
  final n = DateTime.now();
  return DateTime(n.year, n.month, n.day);
}

/// দেনা (kind = 'dena', আমি দেব) অথবা পাওনা (kind = 'pawna', আমি পাব)
class Debt {
  const Debt({
    required this.id,
    required this.kind,
    required this.person,
    required this.purpose,
    required this.totalPaisa,
    required this.date,
    this.dueDate,
    this.interestRate,
    this.paidPaisa = 0,
  });

  final int id;
  final String kind;
  final String person;
  final String purpose;
  final int totalPaisa;
  final DateTime date;
  final DateTime? dueDate;
  final double? interestRate; // বছরে শতকরা (সরল সুদ)
  final int paidPaisa; // এখন পর্যন্ত শোধ / ফেরত

  bool get isDena => kind == 'dena';
  int get outstanding => totalPaisa - paidPaisa < 0 ? 0 : totalPaisa - paidPaisa;
  double get progress => totalPaisa <= 0 ? 0 : (paidPaisa / totalPaisa).clamp(0.0, 1.0);

  DebtStatus get status => paidPaisa <= 0 ? DebtStatus.due : (paidPaisa >= totalPaisa ? DebtStatus.done : DebtStatus.partial);
  bool get overdue => dueDate != null && status != DebtStatus.done && dueDate!.isBefore(_today());

  factory Debt.fromMap(Map<String, Object?> m) => Debt(
        id: _n(m['id']),
        kind: m['kind'] as String,
        person: m['person'] as String,
        purpose: (m['purpose'] as String?) ?? '',
        totalPaisa: _n(m['total_paisa']),
        date: parseKey(m['date'] as String),
        dueDate: m['due_date'] == null ? null : parseKey(m['due_date'] as String),
        interestRate: (m['interest_rate'] as num?)?.toDouble(),
        paidPaisa: _n(m['paid']),
      );
}

class DebtPayment {
  const DebtPayment({required this.id, required this.debtId, required this.amountPaisa, required this.date});
  final int id;
  final int debtId;
  final int amountPaisa;
  final DateTime date;

  factory DebtPayment.fromMap(Map<String, Object?> m) => DebtPayment(
        id: _n(m['id']),
        debtId: _n(m['debt_id']),
        amountPaisa: _n(m['amount_paisa']),
        date: parseKey(m['date'] as String),
      );
}
