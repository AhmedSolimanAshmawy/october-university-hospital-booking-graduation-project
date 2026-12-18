import 'package:equatable/equatable.dart';
import '../api_json.dart';

class Specialty extends Equatable {
  final String id, name, description;
  final int doctorsCount;
  const Specialty({
    required this.id,
    required this.name,
    required this.description,
    required this.doctorsCount,
  });

  factory Specialty.fromJson(Map<String, dynamic> j) => Specialty(
        id: pickId(j),
        name: pickStr(j, ['name']),
        description: pickStr(j, ['description']),
        doctorsCount: pickNum(j, ['doctorsCount', 'doctors_count'])?.toInt() ?? 0,
      );

  @override
  List<Object?> get props => [id];
}
