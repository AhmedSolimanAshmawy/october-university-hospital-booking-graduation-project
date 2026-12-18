import 'package:equatable/equatable.dart';

class Booking extends Equatable {
  final String reference, doctorName, whenLabel, place;
  const Booking({
    required this.reference,
    required this.doctorName,
    required this.whenLabel,
    required this.place,
  });

  factory Booking.fromJson(Map<String, dynamic> j) => Booking(
        reference: (j['reference'] ?? '').toString(),
        doctorName: (j['doctor_name'] ?? '').toString(),
        whenLabel: (j['when'] ?? '').toString(),
        place: (j['place'] ?? '').toString(),
      );

  @override
  List<Object?> get props => [reference];
}
