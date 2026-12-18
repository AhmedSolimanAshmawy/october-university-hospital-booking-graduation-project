/// Shared input validation so every screen enforces the same rules.

/// [at least 8 chars, uppercase, lowercase, digit]
List<bool> passwordRules(String p) => [
      p.length >= 8,
      RegExp(r'[A-Z]').hasMatch(p),
      RegExp(r'[a-z]').hasMatch(p),
      RegExp(r'[0-9]').hasMatch(p),
    ];

bool isStrongPassword(String p) => passwordRules(p).every((r) => r);

bool isValidEmail(String s) => RegExp(r'^[^@\s]+@[^@\s]+\.[^@\s]+$').hasMatch(s.trim());

/// "+20 100 123 4567" / "0020100..." / "20100..." → "0100 123 4567" without spaces.
String normalizeEgyptMobile(String s) {
  var d = s.replaceAll(RegExp(r'[\s\-()]'), '');
  if (d.startsWith('+20')) {
    d = '0${d.substring(3)}';
  } else if (d.startsWith('0020')) {
    d = '0${d.substring(4)}';
  } else if (d.startsWith('20') && d.length == 12) {
    d = '0${d.substring(2)}';
  }
  return d;
}

/// Egyptian mobile: 010 / 011 / 012 / 015 + 8 digits.
bool isValidEgyptMobile(String s) =>
    RegExp(r'^01[0125]\d{8}$').hasMatch(normalizeEgyptMobile(s));

String normalizeEmail(String s) => s.trim().toLowerCase();

/// Login identifier: an e-mail (contains "@") or an Egyptian mobile number.
bool isValidLoginIdentifier(String s) =>
    s.contains('@') ? isValidEmail(s) : isValidEgyptMobile(s);

/// What is sent to the backend as `identifier`: lower-cased e-mail, or the
/// mobile number normalised to 01XXXXXXXXX.
String normalizeLoginIdentifier(String s) =>
    s.contains('@') ? normalizeEmail(s) : normalizeEgyptMobile(s);

/// Valid birth date: not in the future and not older than 120 years.
bool isValidBirthDate(DateTime d, [DateTime? now]) {
  final n = now ?? DateTime.now();
  final today = DateTime(n.year, n.month, n.day);
  if (d.isAfter(today)) return false;
  final years = today.year - d.year;
  return years <= 120;
}

// ───── Egyptian national ID (الرقم القومي) ─────
// 14 digits: C YYMMDD GG SSSS K
//   C    = century (2 → 1900s, 3 → 2000s)
//   YYMMDD = date of birth
//   GG   = governorate code
//   SSSS = serial; the 13th digit is odd for males, even for females
//   K    = check digit (not verified here — only the server can do that)

const Set<String> _kGovernorateCodes = {
  '01', '02', '03', '04', '11', '12', '13', '14', '15', '16', '17', '18', '19',
  '21', '22', '23', '24', '25', '26', '27', '28', '29', '31', '32', '33', '34',
  '35', '88', // 88 = born outside Egypt
};

/// Removes spaces and converts Arabic-Indic digits (٠-٩) to 0-9.
String normalizeNationalId(String s) {
  const arabic = '٠١٢٣٤٥٦٧٨٩';
  final b = StringBuffer();
  for (final ch in s.replaceAll(RegExp(r'\s'), '').split('')) {
    final i = arabic.indexOf(ch);
    b.write(i >= 0 ? '$i' : ch);
  }
  return b.toString();
}

/// The birth date encoded in a national ID, or null if the ID is malformed.
DateTime? nationalIdBirthDate(String s) {
  final id = normalizeNationalId(s);
  if (!RegExp(r'^[23]\d{13}$').hasMatch(id)) return null;
  final year = (id[0] == '2' ? 1900 : 2000) + int.parse(id.substring(1, 3));
  final month = int.parse(id.substring(3, 5));
  final day = int.parse(id.substring(5, 7));
  final d = DateTime(year, month, day);
  // DateTime rolls over invalid dates (e.g. 31 Feb) — reject those.
  if (d.year != year || d.month != month || d.day != day) return null;
  return d;
}

/// 'male' / 'female' from the 13th digit, or null if the ID is malformed.
String? nationalIdGender(String s) {
  final id = normalizeNationalId(s);
  if (nationalIdBirthDate(id) == null) return null;
  return int.parse(id[12]).isOdd ? 'male' : 'female';
}

/// Format check: 14 digits, valid century, real birth date (not in the
/// future) and a known governorate code.
bool isValidNationalId(String s, [DateTime? now]) {
  final id = normalizeNationalId(s);
  final birth = nationalIdBirthDate(id);
  if (birth == null) return false;
  final n = now ?? DateTime.now();
  if (birth.isAfter(DateTime(n.year, n.month, n.day))) return false;
  return _kGovernorateCodes.contains(id.substring(7, 9));
}
