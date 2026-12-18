import 'package:equatable/equatable.dart';
import '../../core/dates.dart';
import '../../core/health.dart';
import '../api_json.dart';

class Patient extends Equatable {
  /// [bloodType] '' = not specified (it is optional).
  final String name, patientId, email, mobile, bloodType;

  /// Egyptian national ID (14 digits). '' when the server did not send it.
  final String nationalId;

  /// [kMale], [kFemale] or '' when the server did not send it.
  final String gender;
  final DateTime? birthDate;

  final bool verified;

  const Patient({
    required this.name,
    required this.patientId,
    this.email = '',
    required this.mobile,
    this.gender = '',
    this.birthDate,
    this.bloodType = '',
    this.nationalId = '',
    this.verified = false,
  });

  factory Patient.fromJson(Map<String, dynamic> j) => Patient(
        name: pickStr(j, ['fullName', 'name']),
        patientId: pickStr(j, ['patientId', 'patient_id', 'code', 'id', '_id']),
        email: pickStr(j, ['email']),
        mobile: pickStr(j, ['phone', 'mobile']),
        gender: _gender(pickStr(j, ['gender'])),
        birthDate: tryParseDay(pickStr(j, ['dateOfBirth', 'date_of_birth', 'birthDate'])),
        bloodType: pickStr(j, ['bloodType', 'blood_type']),
        nationalId: pickStr(j, ['nationalId', 'national_id']),
        verified: (j['verified'] as bool?) ?? false,
      );

  /// Accepts "male", "Male", "M", "ذكر" / "female", "F", "أنثى".
  static String _gender(String g) {
    final v = g.trim().toLowerCase();
    if (v.isEmpty) return '';
    if (v.startsWith('f') || v == 'أنثى' || v == 'انثى') return kFemale;
    if (v.startsWith('m') || v == 'ذكر') return kMale;
    return '';
  }

  /// Calculated from the birth date, never typed by the user.
  int? get age => birthDate == null ? null : ageFromBirthDate(birthDate!);

  /// "Male" / "Female" / '' (translated by the UI).
  String get genderLabel => gender == kMale ? 'Male' : (gender == kFemale ? 'Female' : '');

  Patient copyWith({
    String? name,
    String? email,
    String? mobile,
    String? gender,
    DateTime? birthDate,
    String? bloodType,
  }) =>
      Patient(
        name: name ?? this.name,
        patientId: patientId,
        email: email ?? this.email,
        mobile: mobile ?? this.mobile,
        gender: gender ?? this.gender,
        birthDate: birthDate ?? this.birthDate,
        bloodType: bloodType ?? this.bloodType,
        nationalId: nationalId,
        verified: verified,
      );

  String get initials {
    final p = name.trim().split(RegExp(r'\s+'));
    final a = p.first.isNotEmpty ? p.first[0] : '';
    final b = p.length > 1 && p[1].isNotEmpty ? p[1][0] : '';
    return (a + b).toUpperCase();
  }

  @override
  List<Object?> get props =>
      [patientId, name, email, mobile, gender, birthDate, bloodType, nationalId];
}
