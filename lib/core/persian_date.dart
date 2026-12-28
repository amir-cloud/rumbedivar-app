// Gregorian -> Jalali date formatting for order dates.
// Server sends ISO-8601 (`date_created`); demo data already carries
// Jalali strings, which are returned unchanged.

const List<int> _gregorianMonthDays = [
  31, 28, 31, 30, 31, 30, 31, 31, 30, 31, 30, 31,
];
const List<int> _jalaliMonthDays = [
  31, 31, 31, 31, 31, 31, 30, 30, 30, 30, 30, 29,
];

bool _isGregorianLeap(int year) =>
    (year % 4 == 0 && year % 100 != 0) || year % 400 == 0;

/// Returns (jy, jm, jd) for a Gregorian date.
(int, int, int) gregorianToJalali(int gYear, int gMonth, int gDay) {
  final gy = gYear - 1600;
  final gm = gMonth - 1;
  final gd = gDay - 1;

  var gDayNo = 365 * gy +
      (gy + 3) ~/ 4 -
      (gy + 99) ~/ 100 +
      (gy + 399) ~/ 400;
  for (var i = 0; i < gm; i++) {
    gDayNo += _gregorianMonthDays[i];
  }
  if (gm > 1 && _isGregorianLeap(gYear)) gDayNo++;
  gDayNo += gd;

  var jDayNo = gDayNo - 79;
  final jNp = jDayNo ~/ 12053;
  jDayNo %= 12053;

  var jy = 979 + 33 * jNp + 4 * (jDayNo ~/ 1461);
  jDayNo %= 1461;

  if (jDayNo >= 366) {
    jy += (jDayNo - 1) ~/ 365;
    jDayNo = (jDayNo - 1) % 365;
  }

  var jm = 0;
  while (jm < 11 && jDayNo >= _jalaliMonthDays[jm]) {
    jDayNo -= _jalaliMonthDays[jm];
    jm++;
  }
  return (jy, jm + 1, jDayNo + 1);
}

/// Persian (extended Arabic-Indic) digits for an ASCII digit string.
String toPersianDigits(String input) {
  const fa = ['۰', '۱', '۲', '۳', '۴', '۵', '۶', '۷', '۸', '۹'];
  return input.replaceAllMapped(RegExp(r'[0-9]'), (m) {
    return fa[int.parse(m.group(0)!)];
  });
}

/// Formats an order date for display:
/// - ISO-8601 input -> Jalali `yyyy/mm/dd` with Persian digits.
/// - Anything else (already-Jalali demo strings, free text) -> unchanged.
String formatOrderDate(String raw) {
  final trimmed = raw.trim();
  if (trimmed.isEmpty) return '';
  var dt = DateTime.tryParse(trimmed);
  if (dt == null && trimmed.contains('T')) {
    dt = DateTime.tryParse(trimmed.replaceFirst(' ', 'T'));
  }
  if (dt == null) return trimmed;
  final (jy, jm, jd) = gregorianToJalali(dt.year, dt.month, dt.day);
  final y = jy.toString().padLeft(4, '0');
  final m = jm.toString().padLeft(2, '0');
  final d = jd.toString().padLeft(2, '0');
  return toPersianDigits('$y/$m/$d');
}
