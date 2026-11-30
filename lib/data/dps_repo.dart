import '../core/calc.dart';
import '../core/format.dart';
import 'dps_models.dart';
import 'repository.dart';

// ডিপিএস কিস্তি দিলে: খরচ বাড়ে (category: dps — বাজেটে ধরা হয় না), জমা বাড়ে।
// লেনদেনের source = 'dps', source_id = dps.id — তাই Lenden থেকে মোছা যায় না।

const _dpsSelect = '''
  SELECT s.*,
    COALESCE((SELECT COUNT(*) FROM dps_payments p WHERE p.dps_id = s.id), 0) AS paid_count,
    COALESCE((SELECT SUM(p.amount_paisa) FROM dps_payments p WHERE p.dps_id = s.id), 0) AS paid
  FROM dps s''';

extension DpsRepo on Repo {
  /// চলমান আগে (নতুন আগে), সম্পূর্ণ হওয়াগুলো পরে
  Future<List<Dps>> dpsList() async {
    final rows = await db.rawQuery('$_dpsSelect ORDER BY s.id DESC');
    final list = rows.map(Dps.fromMap).toList();
    list.sort((a, b) {
      final ad = a.isComplete ? 1 : 0;
      final bd = b.isComplete ? 1 : 0;
      if (ad != bd) return ad - bd;
      return b.id.compareTo(a.id);
    });
    return list;
  }

  Future<Dps?> dpsById(int id) async {
    final rows = await db.rawQuery('$_dpsSelect WHERE s.id = ?', [id]);
    return rows.isEmpty ? null : Dps.fromMap(rows.first);
  }

  Future<List<DpsPayment>> dpsPayments(int dpsId) async {
    final rows = await db.query('dps_payments', where: 'dps_id = ?', whereArgs: [dpsId], orderBy: 'date DESC, id DESC');
    return rows.map(DpsPayment.fromMap).toList();
  }

  Future<int> addDps({
    required String name,
    required int installmentPaisa,
    required String frequency,
    required DateTime start,
    required DateTime end,
  }) =>
      db.insert('dps', {
        'name': name.trim(),
        'installment_paisa': installmentPaisa,
        'frequency': frequency,
        'start_date': dateKey(start),
        'end_date': dateKey(end),
        'created_at': DateTime.now().millisecondsSinceEpoch,
      });

  Future<void> updateDps({
    required int id,
    required String name,
    required int installmentPaisa,
    required String frequency,
    required DateTime start,
    required DateTime end,
  }) {
    return db.transaction<void>((txn) async {
      await txn.update(
        'dps',
        {
          'name': name.trim(),
          'installment_paisa': installmentPaisa,
          'frequency': frequency,
          'start_date': dateKey(start),
          'end_date': dateKey(end),
        },
        where: 'id = ?',
        whereArgs: [id],
      );
      await txn.update('transactions', {'note': name.trim()}, where: "source = 'dps' AND source_id = ?", whereArgs: [id]);
    });
  }

  /// কিস্তি জমা। সফল হলে null, না হলে কারণ: 'amount' | 'complete' | 'missing'
  Future<String?> addDpsPayment({required int dpsId, required int amountPaisa, required DateTime date}) {
    return db.transaction<String?>((txn) async {
      final rows = await txn.rawQuery('$_dpsSelect WHERE s.id = ?', [dpsId]);
      if (rows.isEmpty) return 'missing';
      final d = Dps.fromMap(rows.first);
      if (amountPaisa <= 0) return 'amount';
      if (d.isComplete) return 'complete';
      final cat = await txn.query('categories', columns: ['id'], where: "system_key = 'dps'", limit: 1);
      if (cat.isEmpty) throw StateError('system category missing: dps');
      final txId = await txn.insert('transactions', {
        'type': 'expense',
        'amount_paisa': amountPaisa,
        'category_id': (cat.first['id'] as num).toInt(),
        'note': d.name,
        'date': dateKey(date),
        'created_at': DateTime.now().millisecondsSinceEpoch,
        'source': 'dps',
        'source_id': dpsId,
      });
      await txn.insert('dps_payments', {'dps_id': dpsId, 'amount_paisa': amountPaisa, 'date': dateKey(date), 'transaction_id': txId});
      return null;
    });
  }

  Future<void> deleteDpsPayment(int paymentId) {
    return db.transaction<void>((txn) async {
      final r = await txn.query('dps_payments', where: 'id = ?', whereArgs: [paymentId], limit: 1);
      if (r.isEmpty) return;
      final txId = r.first['transaction_id'];
      await txn.delete('dps_payments', where: 'id = ?', whereArgs: [paymentId]);
      if (txId != null) await txn.delete('transactions', where: 'id = ?', whereArgs: [txId]);
    });
  }

  Future<void> deleteDps(int id) {
    return db.transaction<void>((txn) async {
      await txn.delete('transactions', where: "source = 'dps' AND source_id = ?", whereArgs: [id]);
      await txn.delete('dps', where: 'id = ?', whereArgs: [id]); // dps_payments নিজে মুছে যায় (CASCADE)
    });
  }
}
