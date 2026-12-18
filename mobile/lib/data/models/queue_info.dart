import 'package:equatable/equatable.dart';

enum QueueStatus {
  inConsultation,
  waiting,
  done;

  static QueueStatus parse(String? s) => QueueStatus.values
      .firstWhere((v) => v.name == s, orElse: () => QueueStatus.waiting);
}

class QueueTicket extends Equatable {
  final String id, note;
  final QueueStatus status;
  const QueueTicket(this.id, this.note, this.status);

  factory QueueTicket.fromJson(Map<String, dynamic> j) => QueueTicket(
        j['id'].toString(),
        (j['note'] as String?) ?? '',
        QueueStatus.parse(j['status'] as String?),
      );

  @override
  List<Object?> get props => [id, status];
}

class QueueInfo extends Equatable {
  final String doctorName, clinicName, room, myTicket, nowServing;
  final int position, estimatedMinutes, waiting, averageVisitMinutes;
  final List<QueueTicket> tickets;

  const QueueInfo({
    required this.doctorName,
    required this.clinicName,
    required this.room,
    required this.myTicket,
    required this.nowServing,
    required this.position,
    required this.estimatedMinutes,
    required this.waiting,
    required this.averageVisitMinutes,
    required this.tickets,
  });

  factory QueueInfo.fromJson(Map<String, dynamic> j) => QueueInfo(
        doctorName: (j['doctor_name'] ?? '').toString(),
        clinicName: (j['clinic_name'] ?? '').toString(),
        room: (j['room'] ?? '').toString(),
        myTicket: (j['my_ticket'] ?? '').toString(),
        nowServing: (j['now_serving'] ?? '').toString(),
        position: (j['position'] as num?)?.toInt() ?? 0,
        estimatedMinutes: (j['estimated_minutes'] as num?)?.toInt() ?? 0,
        waiting: (j['waiting'] as num?)?.toInt() ?? 0,
        averageVisitMinutes: (j['average_visit_minutes'] as num?)?.toInt() ?? 0,
        tickets: ((j['tickets'] as List?) ?? const [])
            .map((t) => QueueTicket.fromJson(t as Map<String, dynamic>))
            .toList(),
      );

  /// True when the doctor is currently serving this patient's ticket.
  bool get isMyTurn => myTicket.isNotEmpty && nowServing == myTicket;

  /// Patients in front of the user (never negative).
  int get ahead => position > 1 ? position - 1 : 0;

  @override
  List<Object?> get props => [myTicket, position, nowServing, waiting, tickets];
}
