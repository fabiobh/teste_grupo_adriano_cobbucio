import 'package:extrato_financeiro/domain/entities/money.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  group('Money', () {
    test(
      'tryParse parses integer, decimal, and string values into exact cents',
      () {
        expect(Money.tryParse(100), const Money(10000));
        expect(Money.tryParse(123.45), const Money(12345));
        expect(Money.tryParse('9281.09'), const Money(928109));
        expect(Money.tryParse('0.00'), Money.zero);
        expect(Money.tryParse('-45.67'), const Money(-4567));
      },
    );

    test(
      'tryParse handles scientific notation and round-half-up correctly',
      () {
        expect(Money.tryParse('1.5e-2'), const Money(2));
        expect(Money.tryParse('1.4e-2'), const Money(1));
        expect(Money.tryParse('10.005'), const Money(1001));
        expect(Money.tryParse('10.004'), const Money(1000));
        expect(Money.tryParse('3.31e5'), const Money(33100000));
      },
    );

    test('tryParse rejects NaN, Infinity, malformed strings, and overflow', () {
      expect(Money.tryParse(null), isNull);
      expect(Money.tryParse(double.nan), isNull);
      expect(Money.tryParse(double.infinity), isNull);
      expect(Money.tryParse('abc'), isNull);
      expect(Money.tryParse('12.34.56'), isNull);
      expect(Money.tryParse(''), isNull);
      expect(Money.tryParse(99999999999999999), isNull);
    });

    test(
      'arithmetic operators and comparisons work without precision loss',
      () {
        const a = Money(125050);
        const b = Money(25025);
        expect(a + b, const Money(150075));
        expect(a - b, const Money(100025));
        expect(-b, const Money(-25025));
        expect((-b).abs, b);
        expect(a.compareTo(b), greaterThan(0));
        expect(Money.zero.isZero, isTrue);
        expect(a.isPositive, isTrue);
        expect((-b).isNegative, isTrue);
      },
    );

    test(
      'tryParseBasisPoints parses percentage variations into integer bps',
      () {
        expect(Money.tryParseBasisPoints(-2.36714), -237);
        expect(Money.tryParseBasisPoints(1.854), 185);
        expect(Money.tryParseBasisPoints('0.00'), 0);
        expect(Money.tryParseBasisPoints(double.nan), isNull);
      },
    );
  });
}
