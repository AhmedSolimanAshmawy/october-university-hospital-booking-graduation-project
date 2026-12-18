import 'package:flutter/material.dart' hide Text;
import '../../widgets/tr_text.dart';
import '../../core/dates.dart';
import '../../core/theme.dart';
import '../../data/models/appointment.dart';
import '../../widgets/avatar.dart';
import 'appointment_actions.dart';

class AppointmentDetailsScreen extends StatelessWidget {
  final Appointment appointment;
  const AppointmentDetailsScreen({super.key, required this.appointment});

  Widget _row(IconData icon, String label, String value) => Padding(
        padding: const EdgeInsets.symmetric(vertical: 10),
        child: Row(children: [
          Container(
            width: 42,
            height: 42,
            decoration: BoxDecoration(
                color: const Color(0xFFEAF4FC), borderRadius: BorderRadius.circular(14)),
            child: Icon(icon, color: kPrimary, size: 22),
          ),
          const SizedBox(width: 14),
          Expanded(
            child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
              Text(label, style: const TextStyle(color: kGrey, fontSize: 13)),
              Text(value,
                  style: const TextStyle(
                      color: kNavy, fontSize: 16, fontWeight: FontWeight.w800)),
            ]),
          ),
        ]),
      );

  @override
  Widget build(BuildContext context) {
    final a = appointment;
    final (label, color) = switch (a.status) {
      AppointmentStatus.followUp => ('FOLLOW-UP', kSky),
      AppointmentStatus.cancelled => ('CANCELLED', Colors.red),
      AppointmentStatus.completed => ('COMPLETED', kGrey),
      _ => ('CONFIRMED', kGreen),
    };
    return Scaffold(
      backgroundColor: Colors.white,
      appBar: AppBar(
        backgroundColor: Colors.white,
        elevation: 0,
        foregroundColor: kNavy,
        title: const Text('Appointment details',
            style: TextStyle(color: kNavy, fontWeight: FontWeight.w800)),
      ),
      body: SafeArea(
        child: ListView(padding: const EdgeInsets.all(20), children: [
          Row(children: [
            Avatar(a.doctor.initials, size: 72, color: a.doctor.color),
            const SizedBox(width: 16),
            Expanded(
              child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                Text(label,
                    style: TextStyle(
                        color: color,
                        fontSize: 12,
                        fontWeight: FontWeight.w800,
                        letterSpacing: 1.4)),
                const SizedBox(height: 2),
                Text(a.doctor.name,
                    style: const TextStyle(
                        color: kNavy, fontSize: 21, fontWeight: FontWeight.w800)),
                if (a.doctor.title.isNotEmpty)
                  Text(a.doctor.title, style: const TextStyle(color: kGrey)),
              ]),
            ),
          ]),
          const SizedBox(height: 18),
          Container(
            padding: const EdgeInsets.symmetric(horizontal: 18, vertical: 8),
            decoration: BoxDecoration(
                color: const Color(0xFFF9FAFB),
                borderRadius: BorderRadius.circular(24),
                border: Border.all(color: kBorder)),
            child: Column(children: [
              _row(Icons.calendar_today_outlined, 'Day', summaryDay(a.date)),
              _row(Icons.access_time, 'Time slot', '${a.time} ${a.ampm}'),
              _row(Icons.medical_services_outlined, 'Specialty', a.specialtyName),
              _row(Icons.location_on_outlined, 'Where', a.clinic),
              if (a.doctor.fee != null)
                _row(Icons.payments_outlined, 'Consultation fee', '${a.doctor.fee} EGP'),
            ]),
          ),
          const SizedBox(height: 22),
          if (a.isUpcoming)
            AppointmentActions(a, showCancel: true, onCancelled: () => Navigator.pop(context)),
        ]),
      ),
    );
  }
}
