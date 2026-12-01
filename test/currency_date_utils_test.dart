import 'package:flutter_test/flutter_test.dart';
import 'package:dompetku/core/utils/currency_utils.dart';
import 'package:dompetku/core/utils/date_utils.dart';

void main() {
  group('CurrencyUtils', () {
    test('formatRupiah memformat angka ribuan dengan titik Indonesia', () {
      expect(CurrencyUtils.formatRupiah(0), 'Rp 0');
      expect(CurrencyUtils.formatRupiah(1500), 'Rp 1.500');
      expect(CurrencyUtils.formatRupiah(10000000), 'Rp 10.000.000');
      expect(250000.toRupiah(showSymbol: false), '250.000');
    });

    test('parseRupiah membersihkan karakter non-digit', () {
      expect(CurrencyUtils.parseRupiah('Rp 1.250.000'), 1250000);
      expect(CurrencyUtils.parseRupiah(''), 0);
      expect(CurrencyUtils.parseRupiah('abc'), 0);
    });

    test('ThousandSeparatorInputFormatter memformat ketikan angka', () {
      final formatter = ThousandSeparatorInputFormatter();
      final result = formatter.formatEditUpdate(
        TextEditingValue.empty,
        const TextEditingValue(text: '3500000'),
      );
      expect(result.text, '3.500.000');
    });
  });

  group('AppDateUtils', () {
    test('menghitung key bulan saat ini, sebelumnya, dan berikutnya', () {
      expect(
        AppDateUtils.getCurrentMonthYearKey(DateTime(2026, 11, 27)),
        '2026-11',
      );
      expect(AppDateUtils.getPreviousMonthKey('2026-01'), '2025-12');
      expect(AppDateUtils.getNextMonthKey('2026-12'), '2027-01');
      expect(AppDateUtils.formatMonthYearKey('2026-11'), 'November 2026');
    });

    test('menghitung sisa hari dalam bulan minimal 1 hari', () {
      expect(AppDateUtils.getRemainingDaysInMonth(DateTime(2026, 11, 30)), 1);
      expect(AppDateUtils.getRemainingDaysInMonth(DateTime(2026, 11, 1)), 30);
    });

    test('mengembalikan sapaan natural sesuai jam', () {
      expect(AppDateUtils.getNaturalGreeting(DateTime(2026, 11, 27, 8)), 'pagi');
      expect(AppDateUtils.getNaturalGreeting(DateTime(2026, 11, 27, 13)), 'siang');
      expect(AppDateUtils.getNaturalGreeting(DateTime(2026, 11, 27, 16)), 'sore');
      expect(AppDateUtils.getNaturalGreeting(DateTime(2026, 11, 27, 21)), 'malam');
    });
  });
}
