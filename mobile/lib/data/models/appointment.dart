import 'package:equatable/equatable.dart';
import '../../core/dates.dart';
import '../api_json.dart';
import 'doctor.dart';

enum AppointmentStatus {
  confirmed,
  followUp,
  completed,
  cancelled;

  static AppointmentStatus parse(String? s) {
    // accept "followUp" / "follow_up" / "No-Show" / "late_cancel" ... from the backend
    final key = (s ?? '').replaceAll(RegExp(r'[_\-\s]'), '').toLowerCase();
    if (key.contains('cancel') || key.contains('noshow')) return AppointmentStatus.cancelled;
    if (key.contains('complete')) return AppointmentStatus.completed;
    if (key.contains('followup')) return AppointmentStatus.followUp;
    return AppointmentStatus.confirmed; // scheduled / booked / checked-in ...
  }
}

class Appointment extends Equatable {
  final String id, specialtyName, clinic, time, ampm;
  final Doctor doctor;
  final DateTime date;
  final AppointmentStatus status;

  const Appointment({
    required this.id,
    required this.doctor,
    required this.specialtyName,
    required this.clinic,
    required this.date,
    required this.time,
    required this.ampm,
    required this.status,
  });

  /// Reads a backend appointment. The visit date/time lives on the shift:
  /// `{ shift: { date, startTime } }` (or flat `date` / `startTime`).
  factory Appointment.fromJson(Map<String, dynamic> j) {
    final shift = pickMap(j, ['shift']);
    final Map<String, dynamic> doctorJson = pickMap(j, ['doctor']) ??
        <String, dynamic>{
          'id': pickStr(j, ['doctorId']),
          'fullName': pickStr(j, ['doctorName']),
        };
    final clinicJson = pickMap(j, ['clinic']);
    final specJson = pickMap(j, ['specialty']) ?? pickMap(doctorJson, ['specialty']);

    final rawStart = pickStr(shift, ['startTime', 'start', 'from'],
        pickStr(j, ['startTime', 'start', 'time']));
    final c12 = rawStart.isEmpty ? (time: '', ampm: '') : clock12(rawStart);
    final dateStr = pickStr(shift, ['date', 'day'], pickStr(j, ['date', 'day']));

    return Appointment(
      id: pickId(j),
      doctor: Doctor.fromJson(doctorJson),
      specialtyName: specJson != null
          ? pickStr(specJson, ['name'])
          : pickStr(j, ['specialtyName', 'specialty']),
      clinic: clinicJson != null
          ? pickStr(clinicJson, ['name'])
          : pickStr(j, ['clinicName', 'clinic']),
      date: dateStr.isEmpty ? DateTime.now() : parseDay(dateStr),
      time: c12.time,
      ampm: c12.ampm,
      status: AppointmentStatus.parse(pickStr(j, ['status'])),
    );
  }

  Appointment copyWith({AppointmentStatus? status}) => Appointment(
        id: id,
        doctor: doctor,
        specialtyName: specialtyName,
        clinic: clinic,
        date: date,
        time: time,
        ampm: ampm,
        status: status ?? this.status,
      );

  bool get isUpcoming =>
      status == AppointmentStatus.confirmed || status == AppointmentStatus.followUp;

  /// Start of the visit as a DateTime (uses the AM/PM label).
  DateTime get start => slotDateTime(date, time, ampm.toUpperCase() == 'PM' ? 1 : 0);

  bool get isToday => isSameDay(date, DateTime.now());

  @override
  List<Object?> get props => [id, status, date, time];
}
