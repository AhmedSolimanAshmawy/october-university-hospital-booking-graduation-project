import 'package:equatable/equatable.dart';

class AppNotification extends Equatable {
  final String id, title, body;
  final DateTime time;
  final bool read;

  const AppNotification({
    required this.id,
    required this.title,
    required this.body,
    required this.time,
    this.read = false,
  });

  factory AppNotification.fromJson(Map<String, dynamic> j) => AppNotification(
        id: j['id'].toString(),
        title: (j['title'] ?? '').toString(),
        body: (j['body'] ?? '').toString(),
        time: DateTime.tryParse((j['time'] ?? '').toString())?.toLocal() ?? DateTime.now(),
        read: (j['read'] as bool?) ?? false,
      );

  AppNotification copyWith({bool? read}) =>
      AppNotification(id: id, title: title, body: body, time: time, read: read ?? this.read);

  @override
  List<Object?> get props => [id, read];
}
