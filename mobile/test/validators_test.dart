import 'package:flutter_test/flutter_test.dart';
import 'package:mappss2/core/dates.dart';
import 'package:mappss2/core/validators.dart';

void main() {
  group('password rules', () {
    test('accepts a strong password', () => expect(isStrongPassword('Abcdef12'), isTrue));
    test('rejects short / missing classes', () {
      expect(isStrongPassword('Abc1'), isFalse);
      expect(isStrongPassword('abcdefgh1'), isFalse); // no uppercase
      expect(isStrongPassword('ABCDEFGH1'), isFalse); // no lowercase
      expect(isStrongPassword('Abcdefgh'), isFalse); // no digit
    });
  });

  group('Egyptian mobile', () {
    test('accepts local and international formats', () {
      expect(isValidEgyptMobile('01012345678'), isTrue);
      expect(isValidEgyptMobile('+20 100 123 4567'), isTrue);
      expect(isValidEgyptMobile('0020 111 123 4567'), isTrue);
    });
    test('rejects wrong numbers', () {
      expect(isValidEgyptMobile('01312345678'), isFalse);
      expect(isValidEgyptMobile('0101234'), isFalse);
      expect(isValidEgyptMobile('abc'), isFalse);
    });
    test('normalizes to the local format', () {
      expect(normalizeEgyptMobile('+20 100 123 4567'), '01001234567');
    });
  });

  test('email check', () {
    expect(isValidEmail('name@example.com'), isTrue);
    expect(isValidEmail('name@example'), isFalse);
  });

  group('login identifier', () {
    test('accepts mobile numbers and e-mails of any domain', () {
      expect(isValidLoginIdentifier('01012345678'), isTrue);
      expect(isValidLoginIdentifier('+20 101 234 5678'), isTrue);
      expect(isValidLoginIdentifier('mariam@yahoo.com'), isTrue);
      expect(isValidLoginIdentifier('mariam@o6u.edu.eg'), isTrue);
    });
    test('rejects other input', () {
      expect(isValidLoginIdentifier('O6U-2025-1842'), isFalse); // patient ID
      expect(isValidLoginIdentifier('0101234'), isFalse);
      expect(isValidLoginIdentifier('name@example'), isFalse);
    });
    test('normalises before sending', () {
      expect(normalizeLoginIdentifier(' Mariam@Yahoo.com '), 'mariam@yahoo.com');
      expect(normalizeLoginIdentifier('+201012345678'), '01012345678');
    });
  });

  group('age and birth date', () {
    test('age before and after the birthday', () {
      final birth = DateTime(2000, 6, 15);
      expect(ageFromBirthDate(birth, DateTime(2026, 6, 14)), 25);
      expect(ageFromBirthDate(birth, DateTime(2026, 6, 15)), 26);
      expect(ageFromBirthDate(birth, DateTime(2026, 12, 31)), 26);
    });
    test('future and too-old dates are rejected', () {
      final now = DateTime(2026, 11, 13);
      expect(isValidBirthDate(DateTime(2026, 11, 14), now), isFalse);
      expect(isValidBirthDate(DateTime(1890, 1, 1), now), isFalse);
      expect(isValidBirthDate(DateTime(1998, 3, 14), now), isTrue);
    });
    test('birth date helpers', () {
      expect(isoDay(DateTime(2026, 3, 5)), '2026-03-05');
      expect(longDate(DateTime(1998, 3, 14)), '14 March 1998');
    });
  });

  group('dates', () {
    test('parseDay keeps the calendar day of a date-only string', () {
      final d = parseDay('2026-11-20');
      expect((d.year, d.month, d.day), (2026, 11, 20));
    });
    test('slotDateTime converts evening 12-hour slots', () {
      final day = DateTime(2026, 11, 20);
      expect(slotDateTime(day, '05:30', 1).hour, 17);
      expect(slotDateTime(day, '10:00', 0).hour, 10);
      expect(slotDateTime(day, '14:00', 1).hour, 14); // already 24-hour
    });
  });

  group('Egyptian national ID', () {
    // 3 = 2000s, 000615 = 15 Jun 2000, 01 = Cairo, ...13th digit 3 = male
    test('accepts a well-formed ID and reads the birth date / gender', () {
      expect(isValidNationalId('30006150101234'), isTrue);
      expect(nationalIdBirthDate('30006150101234'), DateTime(2000, 6, 15));
      expect(nationalIdGender('30006150101234'), 'male');
      expect(nationalIdGender('29901010100024'), 'female');
    });
    test('accepts Arabic-Indic digits and spaces', () {
      expect(isValidNationalId('٣٠٠٠٦١٥٠١٠١٢٣٤'), isTrue);
      expect(normalizeNationalId('3000 6150 1012 34'), '30006150101234');
    });
    test('rejects bad IDs', () {
      expect(isValidNationalId('3000615010123'), isFalse); // 13 digits
      expect(isValidNationalId('40006150101234'), isFalse); // century digit
      expect(isValidNationalId('30002300101234'), isFalse); // 30 Feb
      expect(isValidNationalId('30006159901234'), isFalse); // governorate 99
      expect(isValidNationalId('abcdefghijklmn'), isFalse);
      expect(isValidNationalId('39912310101234', DateTime(2026, 1, 1)), isFalse); // future
    });
  });
}
