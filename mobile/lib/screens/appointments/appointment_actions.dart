import 'package:flutter/material.dart' hide Text;
import '../../widgets/tr_text.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import '../../core/config.dart';
import '../../core/dates.dart';
import '../../core/maps.dart';
import '../../core/navigation.dart';
import '../../core/theme.dart';
import '../../core/ui.dart';
import '../../data/models/appointment.dart';
import '../../logic/appointments/appointments_cubit.dart';
import '../../logic/home/home_cubit.dart';
import '../../logic/notifications/notifications_cubit.dart';
import '../../widgets/buttons.dart';
import '../../widgets/confirm_dialog.dart';
import '../booking/doctor_slots_screen.dart';
import '../queue/queue_screen.dart';

/// Asks for confirmation, cancels the appointment and refreshes the other
/// screens. Returns true if the appointment was cancelled.
Future<bool> cancelAppointmentFlow(BuildContext context, Appointment a) async {
  final sure = await confirmDialog(
    context,
    title: 'Cancel this appointment?',
    message: 'The time slot will be released. You can book a new appointment at any time.',
    confirmLabel: 'Yes, cancel',
    cancelLabel: 'Keep appointment',
    danger: true,
  );
  if (!sure || !context.mounted) return false;
  final error = await context.read<AppointmentsCubit>().cancel(a.id);
  if (!context.mounted) return error == null;
  if (error != null) {
    showError(context, error);
    return false;
  }
  context.read<HomeCubit>().load(silent: true);
  context.read<NotificationsCubit>().load(silent: true);
  showInfo(context, 'Appointment cancelled');
  return true;
}

void rescheduleAppointment(BuildContext context, Appointment a) {
  final today = nextDays(1).first;
  push(
      context,
      DoctorSlotsScreen(
          doctor: a.doctor, date: a.date.isBefore(today) ? today : a.date, rescheduling: a));
}

/// Live queue / Directions (+ Reschedule only if [kPatientCanReschedule],
/// + optional Cancel) for an upcoming
/// appointment. The live queue only opens on the day of the visit.
class AppointmentActions extends StatelessWidget {
  final Appointment appointment;
  final bool showCancel;

  /// Called after the appointment was cancelled from this widget.
  final VoidCallback? onCancelled;
  const AppointmentActions(this.appointment, {super.key, this.showCancel = false, this.onCancelled});

  @override
  Widget build(BuildContext context) {
    final a = appointment;
    return Column(children: [
      if (kLiveQueueSupported) ...[
        if (a.isToday)
          PrimaryButton('Live queue',
              color: kOrange, arrow: false, onTap: () => push(context, QueueScreen(appointment: a)))
        else
          const OutlineBtn('Live queue opens on the day of your visit'),
        const SizedBox(height: 10),
      ],
      Row(children: [
        Expanded(
          child: ElevatedButton.icon(
            onPressed: () => openDirections(context),
            icon: const Icon(Icons.location_on_outlined, color: kPrimary),
            label: const Text('Directions',
                style: TextStyle(color: kPrimary, fontWeight: FontWeight.w800)),
            style: ElevatedButton.styleFrom(
                backgroundColor: const Color(0xFFEAF4FC),
                elevation: 0,
                padding: const EdgeInsets.symmetric(vertical: 16),
                shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(18))),
          ),
        ),
        if (kPatientCanReschedule) ...[
        const SizedBox(width: 10),
        Expanded(
          child: OutlinedButton(
            onPressed: () => rescheduleAppointment(context, a),
            style: OutlinedButton.styleFrom(
                padding: const EdgeInsets.symmetric(vertical: 16),
                side: const BorderSide(color: kBorder),
                shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(18))),
            child: const Text('Reschedule',
                style: TextStyle(color: kNavy, fontWeight: FontWeight.w800)),
          ),
        ),
        ],
      ]),
      if (showCancel) ...[
        const SizedBox(height: 10),
        SizedBox(
          width: double.infinity,
          child: TextButton.icon(
            onPressed: () async {
              if (await cancelAppointmentFlow(context, a)) onCancelled?.call();
            },
            icon: const Icon(Icons.close, color: Colors.red),
            label: const Text('Cancel appointment',
                style: TextStyle(color: Colors.red, fontWeight: FontWeight.w800)),
          ),
        ),
      ],
    ]);
  }
}
