import 'package:sqflite/sqflite.dart';
import '../core/format.dart';
import 'debt_models.dart';
import 'repository.dart';

// দেনা/পাওনার নিয়ম (ডাবল গোনা ঠেকাতে সব লেনদেন এখান থেকেই তৈরি হয়):
//   ধার নিলাম      → আয় বাড়ে     (category: dena_taken)     → দেনা বাড়ে
//   ধার শোধ দিলাম  → খরচ বাড়ে     (category: dena_payment)   → দেনা কমে
//   ধার দিলাম      → খরচ বাড়ে     (category: pawna_given)    → পাওনা বাড়ে
//   ধার ফেরত পেলাম → আয় বাড়ে     (category: pawna_received) → পাওনা কমে
// প্রতিটা লেনদেনের source = 'dena'/'pawna', source_id = debt.id — তাই Lenden থেকে মোছা যায় না।

const _debtSelect = '''
  SELECT d.*, COALESCE((SELECT SUM(p.amount_paisa) FROM debt_payments p WHERE p.debt_id = d.id), 0) AS paid
  FROM debts d''';

String debtNote(String person, String purpose) => purpose.trim().isEmpty ? person.trim() : '${person.trim()} · ${purpose.trim()}';

Future<int> _insertDebtTx(
  DatabaseExecutor ex, {
  required String kind,
  required int debtId,
  required bool initial,
  required int amountPaisa,
  required DateTime date,
  required String note,
}) async {
  final isDena = kind == 'dena';
  final key = initial ? (isDena ? 'dena_taken' : 'pawna_given') : (isDena ? 'dena_payment' : 'pawna_received');
  final income = initial ? isDena : !isDena;
  final cat = await ex.query('categories', columns: ['id'], where: 'system_key = ?', whereArgs: [key], limit: 1);
  if (cat.isEmpty) throw StateError('system category missing: $key');
  return ex.insert('transactions', {
    'type': income ? 'income' : 'expense',
    'amount_paisa': amountPaisa,
    'category_id': (cat.first['id'] as num).toInt(),
    'note': note,
    'date': dateKey(date),
    'created_at': DateTime.now().millisecondsSinceEpoch,
    'source': kind,
    'source_id': debtId,
  });
}

extension DebtRepo on Repo {
  /// বাকি আছে এমনগুলো আগে, শেষ হওয়াগুলো পরে; প্রতিটার ভেতরে নতুন আগে।
  Future<List<Debt>> debts(String kind) async {
    final rows = await db.rawQuery('$_debtSelect WHERE d.kind = ? ORDER BY d.id DESC', [kind]);
    final list = rows.map(Debt.fromMap).toList();
    list.sort((a, b) {
      final ad = a.status == DebtStatus.done ? 1 : 0;
      final bd = b.status == DebtStatus.done ? 1 : 0;
      if (ad != bd) return ad - bd;
      return b.id.compareTo(a.id);
    });
    return list;
  }

  Future<Debt?> debtById(int id) async {
    final rows = await db.rawQuery('$_debtSelect WHERE d.id = ?', [id]);
    return rows.isEmpty ? null : Debt.fromMap(rows.first);
  }

  Future<List<DebtPayment>> debtPayments(int debtId) async {
    final rows = await db.query('debt_payments', where: 'debt_id = ?', whereArgs: [debtId], orderBy: 'date DESC, id DESC');
    return rows.map(DebtPayment.fromMap).toList();
  }

  /// নতুন দেনা/পাওনা। [recordTx] = false হলে (পুরনো ধার) আয়-খরচে কিছু যোগ হয় না।
  Future<int> addDebt({
    required String kind,
    required String person,
    String purpose = '',
    required int totalPaisa,
    required DateTime date,
    DateTime? dueDate,
    double? interestRate,
    bool recordTx = true,
  }) {
    return db.transaction<int>((txn) async {
      final id = await txn.insert('debts', {
        'kind': kind,
        'person': person.trim(),
        'purpose': purpose.trim(),
        'total_paisa': totalPaisa,
        'date': dateKey(date),
        'due_date': dueDate == null ? null : dateKey(dueDate),
        'interest_rate': interestRate,
        'created_at': DateTime.now().millisecondsSinceEpoch,
      });
      if (recordTx) {
        await _insertDebtTx(txn, kind: kind, debtId: id, initial: true, amountPaisa: totalPaisa, date: date, note: debtNote(person, purpose));
      }
      return id;
    });
  }

  /// false = মোট টাকা শোধ হওয়া টাকার চেয়ে কম দেওয়া হয়েছে (বদলানো হয়নি)
  Future<bool> updateDebt({
    required int id,
    required String person,
    String purpose = '',
    required int totalPaisa,
    required DateTime date,
    DateTime? dueDate,
    double? interestRate,
  }) {
    return db.transaction<bool>((txn) async {
      final d = await txn.query('debts', where: 'id = ?', whereArgs: [id], limit: 1);
      if (d.isEmpty) return false;
      final paid = Sqflite.firstIntValue(await txn.rawQuery('SELECT COALESCE(SUM(amount_paisa), 0) FROM debt_payments WHERE debt_id = ?', [id])) ?? 0;
      if (totalPaisa < paid) return false;
      final kind = d.first['kind'] as String;
      await txn.update(
        'debts',
        {
          'person': person.trim(),
          'purpose': purpose.trim(),
          'total_paisa': totalPaisa,
          'date': dateKey(date),
          'due_date': dueDate == null ? null : dateKey(dueDate),
          'interest_rate': interestRate,
        },
        where: 'id = ?',
        whereArgs: [id],
      );
      // প্রথম লেনদেন (ধার নেওয়া/দেওয়া) থাকলে তার টাকা, তারিখ, নোট মিলিয়ে দিই
      final key = kind == 'dena' ? 'dena_taken' : 'pawna_given';
      await txn.rawUpdate(
        'UPDATE transactions SET amount_paisa = ?, date = ?, note = ? '
        'WHERE source = ? AND source_id = ? AND category_id = (SELECT id FROM categories WHERE system_key = ?)',
        [totalPaisa, dateKey(date), debtNote(person, purpose), kind, id, key],
      );
      // শোধের লেনদেনে ব্যক্তির নাম
      final payKey = kind == 'dena' ? 'dena_payment' : 'pawna_received';
      await txn.rawUpdate(
        'UPDATE transactions SET note = ? WHERE source = ? AND source_id = ? AND category_id = (SELECT id FROM categories WHERE system_key = ?)',
        [person.trim(), kind, id, payKey],
      );
      return true;
    });
  }

  /// শোধ / ফেরত লেখা। সফল হলে null, না হলে কারণ: 'amount' | 'too_much' | 'missing'
  Future<String?> addDebtPayment({required int debtId, required int amountPaisa, required DateTime date}) {
    return db.transaction<String?>((txn) async {
      final rows = await txn.rawQuery('$_debtSelect WHERE d.id = ?', [debtId]);
      if (rows.isEmpty) return 'missing';
      final d = Debt.fromMap(rows.first);
      if (amountPaisa <= 0) return 'amount';
      if (amountPaisa > d.outstanding) return 'too_much';
      final txId = await _insertDebtTx(txn, kind: d.kind, debtId: debtId, initial: false, amountPaisa: amountPaisa, date: date, note: d.person);
      await txn.insert('debt_payments', {'debt_id': debtId, 'amount_paisa': amountPaisa, 'date': dateKey(date), 'transaction_id': txId});
      return null;
    });
  }

  Future<void> deleteDebtPayment(int paymentId) {
    return db.transaction<void>((txn) async {
      final r = await txn.query('debt_payments', where: 'id = ?', whereArgs: [paymentId], limit: 1);
      if (r.isEmpty) return;
      final txId = r.first['transaction_id'];
      await txn.delete('debt_payments', where: 'id = ?', whereArgs: [paymentId]);
      if (txId != null) await txn.delete('transactions', where: 'id = ?', whereArgs: [txId]);
    });
  }

  /// পুরো খাতা + তার সব আয়-খরচের লেনদেন মুছে যায়
  Future<void> deleteDebt(int id) {
    return db.transaction<void>((txn) async {
      final d = await txn.query('debts', where: 'id = ?', whereArgs: [id], limit: 1);
      if (d.isEmpty) return;
      final kind = d.first['kind'] as String;
      await txn.delete('transactions', where: 'source = ? AND source_id = ?', whereArgs: [kind, id]);
      await txn.delete('debts', where: 'id = ?', whereArgs: [id]); // debt_payments নিজে মুছে যায় (CASCADE)
    });
  }
}
