import 'package:flutter_test/flutter_test.dart';
import 'package:gonti/core/calc.dart';

void main() {
  group('evalExpression (ক্যালকুলেটর)', () {
    void check(String e, double? want) {
      final v = evalExpression(e);
      if (want == null) {
        expect(v, isNull, reason: e);
      } else {
        expect(v, isNotNull, reason: e);
        expect(v!, closeTo(want, 1e-9), reason: e);
      }
    }

    test('চার প্রক্রিয়া ও অগ্রাধিকার', () {
      check('12+3*4', 24);
      check('100/4', 25);
      check('2*3+4*5', 26);
      check('10/4', 2.5);
      check('1.5*2', 3);
    });

    test('শতকরা: ২০০+১০% = ২২০', () {
      check('200+10%', 220);
      check('200-10%', 180);
      check('200*10%', 20);
      check('50%', 0.5);
    });

    test('ঋণাত্মক সংখ্যা', () {
      check('-5+2', -3);
      check('5--3', 8);
    });

    test('ভুল বা অসম্পূর্ণ হলে null', () {
      check('7/0', null);
      check('12+', null);
      check('', null);
      check('1..2', null);
    });

    test('trimNumber', () {
      expect(trimNumber(25), '25');
      expect(trimNumber(0.1 + 0.2), '0.3');
      expect(trimNumber(2.5), '2.5');
      expect(trimNumber(-0.0), '0');
    });

    test('parsePaisa', () {
      expect(parsePaisa('12.5'), 1250);
      expect(parsePaisa('0'), isNull);
      expect(parsePaisa('abc'), isNull);
      expect(parsePaisa(' 500 '), 50000);
    });
  });

  group('ageBetween (বয়স)', () {
    test('২০০১-০৮-১২ → ২০২৬-১১-২৪ = ২৫ বছর ৩ মাস ১২ দিন', () {
      final a = ageBetween(DateTime(2001, 8, 12), DateTime(2026, 11, 24))!;
      expect([a.years, a.months, a.days], [25, 3, 12]);
      expect(a.totalMonths, 303);
      expect(a.totalWeeks, 1319);
      expect(a.totalDays, 9235);
      expect(a.nextBirthdayDays, 261);
    });

    test('আজই জন্মদিন হলে ০ দিন বাকি', () {
      final a = ageBetween(DateTime(2000, 11, 24), DateTime(2026, 11, 24))!;
      expect(a.years, 26);
      expect(a.nextBirthdayDays, 0);
    });

    test('জন্ম তারিখ ভবিষ্যতের হলে null', () {
      expect(ageBetween(DateTime(2027, 1, 1), DateTime(2026, 1, 1)), isNull);
    });

    test('৩১ জানুয়ারি → ১ মার্চ = ১ মাস ১ দিন', () {
      final a = ageBetween(DateTime(2001, 1, 31), DateTime(2001, 3, 1))!;
      expect([a.years, a.months, a.days], [0, 1, 1]);
    });
  });

  group('interest / percent', () {
    test('সরল সুদ ৫০,০০০ × ১০% × ১.৫ বছর = ৭,৫০০', () {
      final r = simpleInterest(50000, 10, 1.5);
      expect(r.interest, closeTo(7500, 1e-9));
      expect(r.total, closeTo(57500, 1e-9));
      expect(r.monthly, closeTo(416.6667, 1e-3));
    });

    test('চক্রবৃদ্ধি ৫০,০০০ × ১০% × ২ বছর = ১০,৫০০ সুদ', () {
      expect(compoundInterest(50000, 10, 2).interest, closeTo(10500, 1e-6));
    });

    test('শতকরা', () {
      expect(percentOf(15, 5000), 750);
      expect(whatPercent(30, 200), 15);
      expect(whatPercent(1, 0), isNull);
    });
  });

  group('installmentDates (ডিপিএস)', () {
    test('মাসিক জুন ২০২৫ → মে ২০৩০ = ৬০ কিস্তি', () {
      expect(installmentDates(DateTime(2025, 6, 20), DateTime(2030, 5, 20), 'monthly').length, 60);
    });

    test('সাপ্তাহিক ২০২৬ সালে ৫৩টি', () {
      expect(installmentDates(DateTime(2026, 1, 1), DateTime(2026, 12, 31), 'weekly').length, 53);
    });

    test('মাসের শেষ তারিখ ঠিক থাকে (৩১ তারিখ)', () {
      final d = installmentDates(DateTime(2026, 1, 31), DateTime(2026, 6, 30), 'monthly');
      expect(d, [DateTime(2026, 1, 31), DateTime(2026, 2, 28), DateTime(2026, 3, 31), DateTime(2026, 4, 30), DateTime(2026, 5, 31), DateTime(2026, 6, 30)]);
    });

    test('বার্ষিক, লিপ ইয়ার ২৯ ফেব্রুয়ারি', () {
      final d = installmentDates(DateTime(2024, 2, 29), DateTime(2027, 3, 1), 'yearly');
      expect(d, [DateTime(2024, 2, 29), DateTime(2025, 2, 28), DateTime(2026, 2, 28), DateTime(2027, 2, 28)]);
    });

    test('শেষ তারিখ শুরুর আগে হলে খালি', () {
      expect(installmentDates(DateTime(2026, 5, 1), DateTime(2026, 1, 1), 'monthly'), isEmpty);
    });
  });

  group('banking (ডিপিএস / ঋণ)', () {
    test('ডিপিএস সুদ ০% হলে শুধু জমার যোগফল', () {
      expect(dpsMaturity(1000, 0, 12), 12000);
    });

    test('ডিপিএস ১২% ১২ মাস ১০০০ টাকা ≈ ১২,৮০৯.৩৩', () {
      expect(dpsMaturity(1000, 12, 12), closeTo(12809.33, 0.01));
    });

    test('ঋণ ১,০০,০০০ টাকা ১২% ১২ মাস কিস্তি ≈ ৮,৮৮৪.৮৮', () {
      expect(loanEmi(100000, 12, 12), closeTo(8884.88, 0.01));
    });

    test('ঋণ সুদ ০% হলে আসল ÷ মাস', () {
      expect(loanEmi(12000, 0, 12), 1000);
    });

    test('অসম্পূর্ণ ইনপুটে ০', () {
      expect(dpsMaturity(0, 10, 12), 0);
      expect(loanEmi(1000, 10, 0), 0);
    });
  });
}
