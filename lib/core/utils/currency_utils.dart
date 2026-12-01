import 'package:flutter/services.dart';

/// Utilitas pemformatan & parsing mata uang Rupiah Indonesia.
class CurrencyUtils {
  CurrencyUtils._();

  static String formatRupiah(int amount, {bool showSymbol = true}) {
    final isNegative = amount < 0;
    final digits = amount.abs().toString();
    final buffer = StringBuffer();

    for (var i = 0; i < digits.length; i++) {
      if (i > 0 && (digits.length - i) % 3 == 0) {
        buffer.write('.');
      }
      buffer.write(digits[i]);
    }

    final prefix = isNegative ? '-' : '';
    final formatted = '$prefix$buffer';
    return showSymbol ? 'Rp $formatted' : formatted;
  }

  static int parseRupiah(String input) {
    final clean = input.replaceAll(RegExp(r'[^0-9]'), '');
    if (clean.isEmpty) return 0;
    return int.tryParse(clean) ?? 0;
  }
}

extension RupiahIntExtension on int {
  String toRupiah({bool showSymbol = true}) =>
      CurrencyUtils.formatRupiah(this, showSymbol: showSymbol);
}

/// TextInputFormatter untuk pemisah ribuan otomatis (contoh: 1000000 -> 1.000.000).
class ThousandSeparatorInputFormatter extends TextInputFormatter {
  @override
  TextEditingValue formatEditUpdate(
    TextEditingValue oldValue,
    TextEditingValue newValue,
  ) {
    final digits = newValue.text.replaceAll(RegExp(r'[^0-9]'), '');
    if (digits.isEmpty) {
      return const TextEditingValue(
        text: '',
        selection: TextSelection.collapsed(offset: 0),
      );
    }

    final formatted = CurrencyUtils.formatRupiah(
      int.tryParse(digits) ?? 0,
      showSymbol: false,
    );

    return TextEditingValue(
      text: formatted,
      selection: TextSelection.collapsed(offset: formatted.length),
    );
  }
}
