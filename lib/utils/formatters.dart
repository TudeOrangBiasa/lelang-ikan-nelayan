String formatAngka(int value) {
  final negative = value < 0;
  final digits = value.abs().toString();
  final buffer = StringBuffer();
  for (var i = 0; i < digits.length; i++) {
    final remaining = digits.length - i;
    if (i > 0 && remaining % 3 == 0) buffer.write('.');
    buffer.write(digits[i]);
  }
  return '${negative ? '-' : ''}$buffer';
}

String formatRupiah(int value) => 'Rp${formatAngka(value)}';

String formatBerat(double value) {
  if (value == value.roundToDouble()) return formatAngka(value.round());
  var text = value.toStringAsFixed(3);
  text = text.replaceFirst(RegExp(r'0+$'), '').replaceFirst(RegExp(r'\.$'), '');
  final parts = text.split('.');
  final intPart = formatAngka(int.parse(parts[0]));
  if (parts.length == 1) return intPart;
  return '$intPart,${parts[1]}';
}

String formatBeratKg(double value) => '${formatBerat(value)} kg';

const _weekdays = ['Senin', 'Selasa', 'Rabu', 'Kamis', 'Jumat', 'Sabtu', 'Minggu'];
const _months = ['Januari', 'Februari', 'Maret', 'April', 'Mei', 'Juni', 'Juli', 'Agustus', 'September', 'Oktober', 'November', 'Desember'];
const _monthsShort = ['Jan', 'Feb', 'Mar', 'Apr', 'Mei', 'Jun', 'Jul', 'Agu', 'Sep', 'Okt', 'Nov', 'Des'];

String formatTanggalPanjang(DateTime d) => '${_weekdays[d.weekday - 1]}, ${d.day} ${_months[d.month - 1]} ${d.year}';
String formatTanggalPendek(DateTime d) => '${d.day} ${_monthsShort[d.month - 1]} ${d.year}';
String formatTanggalField(DateTime d) => formatTanggalPendek(d);
String formatJam(DateTime d) => '${d.hour.toString().padLeft(2, '0')}.${d.minute.toString().padLeft(2, '0')}';
String formatTanggalJam(DateTime d) => '${formatTanggalPendek(d)} pukul ${formatJam(d)}';

/// Format hitung mundur menit:detik yang lebarnya stabil dan tanpa nilai negatif.
String formatSisaWaktu(Duration sisa) {
  final totalDetik = sisa.isNegative ? 0 : sisa.inSeconds;
  final menit = totalDetik ~/ 60;
  final detik = totalDetik % 60;
  return '${menit.toString().padLeft(2, '0')}:${detik.toString().padLeft(2, '0')}';
}

String formatDecimal(double value, {int maxDecimals = 2, bool grouping = true}) {
  var text = value.toStringAsFixed(maxDecimals);
  text = text.replaceFirst(RegExp(r'0+$'), '').replaceFirst(RegExp(r'\.$'), '');
  final parts = text.split('.');
  final intPart = grouping ? formatAngka(int.parse(parts[0])) : parts[0];
  if (parts.length == 1) return intPart;
  return '$intPart,${parts[1]}';
}

double? parseBerat(String raw) {
  final text = raw.trim().replaceAll(',', '.');
  if (text.isEmpty) return null;
  return double.tryParse(text);
}

int? parseHarga(String raw) {
  final digits = raw.replaceAll(RegExp(r'[^0-9]'), '');
  if (digits.isEmpty) return null;
  return int.tryParse(digits);
}

String initialsOf(String nama) {
  final words = nama.trim().split(RegExp(r'\s+')).where((w) => w.isNotEmpty).toList();
  if (words.isEmpty) return '?';
  String first(String w) => String.fromCharCode(w.runes.first).toUpperCase();
  if (words.length == 1) return first(words.first);
  return '${first(words.first)}${first(words.last)}';
}

DateTime dateOnly(DateTime d) => DateTime(d.year, d.month, d.day);
