const _wd = ['Mon', 'Tue', 'Wed', 'Thu', 'Fri', 'Sat', 'Sun'];
const _wdFull = [
  'Monday', 'Tuesday', 'Wednesday', 'Thursday', 'Friday', 'Saturday', 'Sunday'
];
const _months = [
  'January', 'February', 'March', 'April', 'May', 'June', 'July', 'August',
  'September', 'October', 'November', 'December'
];

/// Today + the next [n]-1 days (time stripped).
List<DateTime> nextDays(int n) {
  final t = DateTime.now();
  return List.generate(n, (i) => DateTime(t.year, t.month, t.day + i));
}

bool isSameDay(DateTime a, DateTime b) =>
    a.year == b.year && a.month == b.month && a.day == b.day;

String weekdayShort(DateTime d) => _wd[d.weekday - 1];
String monthName(DateTime d) => _months[d.month - 1];
String monthShort(DateTime d) => monthName(d).substring(0, 3).toUpperCase();

/// "Thu, 20 June"
String summaryDay(DateTime d) => '${weekdayShort(d)}, ${d.day} ${monthName(d)}';

/// "THURSDAY, 20 JUNE"
String listDay(DateTime d) =>
    '${_wdFull[d.weekday - 1]}, ${d.day} ${monthName(d)}'.toUpperCase();

/// Parses a server date as a LOCAL calendar day (time stripped).
/// A UTC timestamp is converted to local time first so the day never shifts.
DateTime parseDay(String s) {
  var d = DateTime.parse(s);
  if (d.isUtc) d = d.toLocal();
  return DateTime(d.year, d.month, d.day);
}

/// Combines a day with a slot like "05:30" and the period (0 morning, 1 evening).
/// Slots in 12-hour style ("05:30" + evening) become 17:30; 24-hour slots stay as-is.
DateTime slotDateTime(DateTime day, String slot, int period) {
  final parts = slot.split(':');
  var h = int.tryParse(parts.first) ?? 0;
  final m = parts.length > 1 ? (int.tryParse(parts[1]) ?? 0) : 0;
  if (period == 1 && h < 12) h += 12;
  return DateTime(day.year, day.month, day.day, h, m);
}

/// Parses "YYYY-MM-DD" (or a full timestamp) as a local day; null if invalid.
DateTime? tryParseDay(String? s) {
  if (s == null || s.isEmpty) return null;
  final d = DateTime.tryParse(s);
  if (d == null) return null;
  final l = d.isUtc ? d.toLocal() : d;
  return DateTime(l.year, l.month, l.day);
}

/// "2026-03-05" — the format sent to the server for birth dates.
String isoDay(DateTime d) =>
    '${d.year.toString().padLeft(4, '0')}-${d.month.toString().padLeft(2, '0')}-${d.day.toString().padLeft(2, '0')}';

/// "14 March 1998"
String longDate(DateTime d) => '${d.day} ${monthName(d)} ${d.year}';

/// Whole years completed on [now] (default: today). Computed by the app, so the
/// patient never types an age.
int ageFromBirthDate(DateTime birth, [DateTime? now]) {
  final n = now ?? DateTime.now();
  var age = n.year - birth.year;
  if (n.month < birth.month || (n.month == birth.month && n.day < birth.day)) age--;
  return age;
}

/// "14:30" / "14:30:00" / "2026-12-20T12:30:00Z" → "14:30" (24-hour, local time).
String clock24(String s) {
  final v = s.trim();
  if (v.contains('T')) {
    final d = DateTime.tryParse(v);
    if (d != null) {
      final l = d.isUtc ? d.toLocal() : d;
      return '${l.hour.toString().padLeft(2, '0')}:${l.minute.toString().padLeft(2, '0')}';
    }
  }
  final parts = v.split(':');
  final h = int.tryParse(parts.first) ?? 0;
  final m = parts.length > 1 ? (int.tryParse(parts[1]) ?? 0) : 0;
  return '${h.toString().padLeft(2, '0')}:${m.toString().padLeft(2, '0')}';
}

/// "14:30" → (time: "02:30", ampm: "PM"). The app shows 12-hour times.
({String time, String ampm}) clock12(String hhmm) {
  final parts = clock24(hhmm).split(':');
  final h = int.parse(parts[0]);
  final m = parts[1];
  final pm = h >= 12;
  var h12 = h % 12;
  if (h12 == 0) h12 = 12;
  return (time: '${h12.toString().padLeft(2, '0')}:$m', ampm: pm ? 'PM' : 'AM');
}
