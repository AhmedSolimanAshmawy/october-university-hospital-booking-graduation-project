import '../models/app_notification.dart';
import '../models/appointment.dart';
import '../models/booking.dart';
import '../models/doctor.dart';
import '../models/patient.dart';
import '../models/queue_info.dart';
import '../models/specialty.dart';

class AppException implements Exception {
  final String message;
  const AppException(this.message);
  @override
  String toString() => message;
}

/// No connection / timeout / unreadable reply. The request MAY have reached the server.
class NetworkException extends AppException {
  const NetworkException([super.message = 'Connection problem. Please check your internet.']);
}

/// The shift is full / already booked (HTTP 409). [nearest] = other times the
/// same day that still have free places.
class SlotTakenException extends AppException {
  final List<String> nearest;
  const SlotTakenException(this.nearest) : super('This time was just taken');
}

abstract class MapssRepository {
  // ───── Session ─────

  /// Emits when the server rejects the saved token (HTTP 401) while the user
  /// is signed in. The app then returns to the login screen.
  Stream<void> get onSessionExpired;

  // ───── Auth ─────
  Future<void> login(
      {required String identifier, required String password, bool remember = false});

  /// Creates the patient account and signs the user in (there is no
  /// registration OTP in the backend spec: POST /auth/register, then login).
  /// [birthDate] is required and the age is derived from it by the app.
  /// [bloodType] is optional ('' = not specified).
  /// [nationalId] is the 14-digit Egyptian national ID (digits only).
  Future<void> register({
    required String name,
    required String email,
    required String mobile,
    required String nationalId,
    required String gender,
    required DateTime birthDate,
    String bloodType = '',
    required String password,
  });

  /// Forgot password step 1: the server sends a 6-digit OTP by SMS to [mobile]
  /// (always the same generic reply, so account existence is not revealed).
  Future<void> requestPasswordReset(String mobile);

  /// Forgot password step 2 (the last one): submits the SMS [code] together
  /// with the new password. All previous sessions are revoked by the server.
  /// Throws [AppException] when the code is wrong or expired.
  Future<void> resetPassword(
      {required String mobile, required String code, required String newPassword});
  Future<void> logout();

  /// true when a saved session exists and is still valid.
  Future<bool> restoreSession();

  /// Sends the UI language to the backend (Accept-Language).
  void setLanguage(String code);

  // ───── Profile ─────
  Future<Patient> getProfile();
  Future<Patient> updateProfile({
    required String name,
    required String email,
    required String mobile,
    required String gender,
    required DateTime birthDate,
    String bloodType = '',
  });
  Future<void> changePassword({required String current, required String newPassword});
  /// Not part of the backend spec v1.0 (see [kAccountDeletionSupported]).
  Future<void> deleteAccount();

  // ───── Data ─────
  Future<List<Specialty>> getSpecialties();
  Future<List<Doctor>> getDoctors({String? specialtyId, required DateTime date});
  Future<List<String>> getSlots(
      {required String doctorId, required DateTime date, required int period});
  Future<List<Appointment>> getAppointments();
  /// Not part of the backend spec v1.0 (see [kLiveQueueSupported]).
  Future<QueueInfo> getQueue(String appointmentId);

  /// Cancels an upcoming appointment. The server answers 400 when a patient
  /// cancels less than 2 hours before the shift starts (its message is shown).
  Future<void> cancelAppointment(String appointmentId);

  /// Not part of the backend spec v1.0 (see [kPatientNotificationsSupported]).
  Future<List<AppNotification>> getNotifications();
  Future<void> markNotificationsRead();

  /// Books the shift that starts at [slot] ([period]: 0 morning, 1 evening).
  /// [requestId] identifies this attempt so an unknown outcome can be checked
  /// (the app looks the booking up in the patient's own appointments).
  Future<Booking> book({
    required Doctor doctor,
    required DateTime date,
    required int period,
    required String slot,
    required String requestId,
  });

  /// Moves an existing appointment to a new slot (same idempotency rules).
  Future<Booking> reschedule({
    required String appointmentId,
    required Doctor doctor,
    required DateTime date,
    required int period,
    required String slot,
    required String requestId,
  });

  /// Returns the booking if the attempt [requestId] reached the server, else null.
  Future<Booking?> checkBookingStatus(String requestId);
}
