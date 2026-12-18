import 'package:equatable/equatable.dart';
import 'package:flutter/material.dart';
import '../../core/theme.dart';
import '../api_json.dart';

class Doctor extends Equatable {
  final String id, name, title, specialtyId;

  /// 0 = unknown (the card hides rating / experience instead of inventing values).
  final double rating;
  final int yearsExp;
  final int? fee;

  /// false when the doctor has no free slot on the requested day.
  final bool available;

  const Doctor({
    required this.id,
    required this.name,
    required this.title,
    required this.specialtyId,
    this.rating = 0,
    this.yearsExp = 0,
    this.fee,
    this.available = true,
  });

  /// Reads the backend doctor (Mongo style: `_id`, camelCase) and also the
  /// older snake_case shape.
  factory Doctor.fromJson(Map<String, dynamic> j) {
    var spec = pickStr(j, ['specialtyId', 'specialty_id', 'specialty']);
    if (spec.isEmpty && j['specialties'] is List && (j['specialties'] as List).isNotEmpty) {
      final first = (j['specialties'] as List).first;
      spec = first is Map ? pickId(first) : first.toString();
    }
    return Doctor(
      id: pickId(j, ['doctorId']),
      name: pickStr(j, ['fullName', 'name']),
      title: pickStr(j, ['title', 'position', 'degree']),
      specialtyId: spec,
      rating: pickNum(j, ['rating'])?.toDouble() ?? 0,
      yearsExp: pickNum(j, ['yearsOfExperience', 'years_experience', 'experienceYears'])
              ?.toInt() ??
          0,
      fee: pickNum(j, ['fee', 'consultationFee', 'price'])?.toInt(),
      available: (j['available'] as bool?) ?? true,
    );
  }

  Doctor copyWith({bool? available, String? specialtyId}) => Doctor(
        id: id,
        name: name,
        title: title,
        specialtyId: specialtyId ?? this.specialtyId,
        rating: rating,
        yearsExp: yearsExp,
        fee: fee,
        available: available ?? this.available,
      );

  /// "Dr. Sara Mahmoud" / "د. سارة محمود" → "SM" / "سم".
  String get initials {
    final clean = name.replaceFirst(RegExp(r'^(Dr\.?|د\.?)\s*'), '').trim();
    final parts = clean.isEmpty ? <String>[] : clean.split(RegExp(r'\s+'));
    final a = parts.isNotEmpty && parts.first.isNotEmpty ? parts.first[0] : '';
    final b = parts.length > 1 && parts[1].isNotEmpty ? parts[1][0] : '';
    return (a + b).toUpperCase();
  }

  static const _palette = [kPrimary, kSky, kOrange, kGreen];

  /// Stable between app launches (String.hashCode is not guaranteed to be).
  Color get color => _palette[id.codeUnits.fold<int>(0, (a, b) => a + b) % _palette.length];

  @override
  List<Object?> get props => [id, available];
}
