import 'package:flutter/widgets.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import '../logic/appointments/appointments_cubit.dart';
import '../logic/booking/booking_bloc.dart';
import '../logic/doctors/doctors_cubit.dart';
import '../logic/home/home_cubit.dart';
import '../logic/notifications/notifications_cubit.dart';
import '../logic/profile/profile_cubit.dart';
import '../logic/queue/queue_cubit.dart';

/// Clears every piece of in-memory user data. Call on sign-out, account
/// deletion and session expiry so the next user never sees old data.
void resetSessionState(BuildContext c) {
  c.read<HomeCubit>().reset();
  c.read<DoctorsCubit>().reset();
  c.read<AppointmentsCubit>().reset();
  c.read<ProfileCubit>().reset();
  c.read<QueueCubit>().reset();
  c.read<NotificationsCubit>().reset();
  c.read<BookingBloc>().add(const BookingReset());
}
