import 'package:flutter/services.dart';

import 'formatters.dart';

/// Memformat ketikan angka rupiah menjadi ribuan bertitik, misalnya 22000 -> 22.000.
class RibuanInputFormatter extends TextInputFormatter {
  const RibuanInputFormatter({this.maksDigit = 15});

  final int maksDigit;

  @override
  TextEditingValue formatEditUpdate(TextEditingValue oldValue, TextEditingValue newValue) {
    final digits = newValue.text.replaceAll(RegExp(r'[^0-9]'), '');
    if (digits.isEmpty) {
      return const TextEditingValue(text: '', selection: TextSelection.collapsed(offset: 0));
    }
    final terbatas = digits.length > maksDigit ? digits.substring(0, maksDigit) : digits;
    final angka = int.tryParse(terbatas) ?? 0;
    final formatted = formatAngka(angka);
    return TextEditingValue(
      text: formatted,
      selection: TextSelection.collapsed(offset: formatted.length),
    );
  }
}

/// Memformat ketikan berat: hanya angka dan satu pemisah desimal koma.
class BeratInputFormatter extends TextInputFormatter {
  const BeratInputFormatter();

  @override
  TextEditingValue formatEditUpdate(TextEditingValue oldValue, TextEditingValue newValue) {
    final source = newValue.text.replaceAll('.', ',');
    final buffer = StringBuffer();
    var sawComma = false;
    for (final ch in source.split('')) {
      if (ch == ',') {
        if (sawComma) continue;
        sawComma = true;
        buffer.write(ch);
      } else if (RegExp(r'[0-9]').hasMatch(ch)) {
        buffer.write(ch);
      }
    }
    final result = buffer.toString();
    if (result == newValue.text) return newValue;
    return TextEditingValue(
      text: result,
      selection: TextSelection.collapsed(offset: result.length),
    );
  }
}

/// Membatasi input tanpa menampilkan penghitung bawaan TextField.
class BatasKarakterFormatter extends TextInputFormatter {
  const BatasKarakterFormatter(this.maks);
  final int maks;

  @override
  TextEditingValue formatEditUpdate(TextEditingValue oldValue, TextEditingValue newValue) {
    if (newValue.text.length <= maks) return newValue;
    final cut = newValue.text.substring(0, maks);
    return TextEditingValue(
      text: cut,
      selection: TextSelection.collapsed(offset: cut.length),
    );
  }
}
