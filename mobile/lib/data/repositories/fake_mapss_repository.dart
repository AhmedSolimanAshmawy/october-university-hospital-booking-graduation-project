import '../../core/dates.dart';
import '../../core/health.dart';
import '../../core/validators.dart';
import '../models/app_notification.dart';
import '../models/appointment.dart';
import '../models/booking.dart';
import '../models/doctor.dart';
import '../models/patient.dart';
import '../models/queue_info.dart';
import '../models/specialty.dart';
import '../local/session_storage.dart';
import 'mapss_repository.dart';

/// In-memory backend for development. No network needed.
///
/// Demo triggers on the booking screen (morning slots):
///   • 10:45 → "slot just taken"   (SlotTakenException)
///   • 11:30 → "connection problem" (request reached server, reply lost;
///             the status check then finds the booking)
///   • any other slot → success
///
/// Other demo behaviour:
///   • The seeded "today" appointment opens a Live queue that advances every
///     ~10 seconds until it is your turn.
///   • Dr. Laila Adel is off on Fridays (shown as "Fully booked").
///   • Reset-password (any 6-digit SMS code) / login accept any well-formed input.
///   • Sign-up logs the new patient in directly (the backend has no sign-up OTP).
class FakeMapssRepository implements MapssRepository {
  FakeMapssRepository(this._storage) {
    _appointments.addAll(_seed());
    _notifications.addAll(_seedNotifications());
  }

  final SessionStorage _storage;

  static const _doctors = [
    Doctor(id: 'd1', name: 'Dr. Sara Mahmoud', title: 'Consultant Cardiologist', specialtyId: 'cardiology', rating: 4.9, yearsExp: 15, fee: 400),
    Doctor(id: 'd2', name: 'Dr. Omar Hassan', title: 'Cardiology Specialist', specialtyId: 'cardiology', rating: 4.7, yearsExp: 9, fee: 300),
    Doctor(id: 'd3', name: 'Dr. Laila Adel', title: 'Cardiology Consultant', specialtyId: 'cardiology', rating: 4.8, yearsExp: 18, fee: 450),
    Doctor(id: 'd4', name: 'Dr. Karim Nabil', title: 'Consultant Neurologist', specialtyId: 'neurology', rating: 4.9, yearsExp: 20, fee: 450),
    Doctor(id: 'd5', name: 'Dr. Nour Samir', title: 'Pediatrics Specialist', specialtyId: 'pediatrics', rating: 4.6, yearsExp: 8, fee: 250),
    Doctor(id: 'd6', name: 'Dr. Hana Ibrahim', title: 'Ophthalmology Consultant', specialtyId: 'ophthalmology', rating: 4.8, yearsExp: 12, fee: 350),
  ];

  static const _morning = ['10:00', '10:30', '10:45', '11:00', '11:15', '11:30'];
  static const _evening = ['05:00', '05:30', '06:00', '06:30', '07:00', '07:30'];

  final Set<String> _taken = {};
  final Map<String, Booking> _byRequest = {};
  final List<Appointment> _appointments = [];
  final List<AppNotification> _notifications = [];
  final Map<String, int> _queueTicks = {};
  int _counter = 141;
  int _noteId = 100;

  Patient _patient = Patient(
    name: 'Mariam Ahmed',
    patientId: 'O6U-2025-1842',
    email: 'mariam.ahmed@gmail.com',
    birthDate: DateTime(1998, 3, 14),
    gender: kFemale,
    bloodType: 'A+',
    mobile: '01001234567',
    verified: true,
  );

  Future<void> _wait([int ms = 700]) => Future.delayed(Duration(milliseconds: ms));
  DateTime _day(int offset) {
    final t = nextDays(1).first;
    return DateTime(t.year, t.month, t.day + offset);
  }

  bool _isOff(String doctorId, DateTime date) =>
      doctorId == 'd3' && date.weekday == DateTime.friday;

  String _specName(String id) =>
      id.isEmpty ? '' : '${id[0].toUpperCase()}${id.substring(1)}';

  void _note(String title, String body) => _notifications.insert(
      0,
      AppNotification(
          id: 'n${_noteId++}', title: title, body: body, time: DateTime.now()));

  // ───── Session ─────
  @override
  Stream<void> get onSessionExpired => const Stream<void>.empty();

  // ───── Auth ─────
  @override
  Future<void> login(
      {required String identifier, required String password, bool remember = false}) async {
    await _wait();
    if (password.length < 6) throw const AppException('Wrong mobile/email or password');
    if (remember) await _storage.saveToken('fake-token');
  }

  @override
  Future<void> register({
    required String name,
    required String email,
    required String mobile,
    required String nationalId,
    required String gender,
    required DateTime birthDate,
    String bloodType = '',
    required String password,
  }) async {
    await _wait();
    // The demo keeps what was typed, so the profile screen shows it afterwards.
    _patient = Patient(
      name: name,
      patientId: 'O6U-${DateTime.now().year}-${1000 + _counter}',
      email: email,
      mobile: normalizeEgyptMobile(mobile),
      gender: gender,
      birthDate: birthDate,
      bloodType: bloodType,
      nationalId: nationalId,
      verified: true,
    );
    // No registration OTP (same as the backend): the new patient is signed in.
    try {
      await _storage.saveToken('fake-token');
    } catch (_) {
      // demo repository: a missing secure-storage plugin (unit tests) is fine
    }
  }

  @override
  Future<void> requestPasswordReset(String mobile) => _wait();

  @override
  Future<void> resetPassword(
      {required String mobile, required String code, required String newPassword}) async {
    await _wait();
    if (code.length != 6) throw const AppException('Invalid code');
  }

  @override
  Future<void> logout() async {
    await _wait(200);
    await _storage.clearToken();
  }

  @override
  Future<bool> restoreSession() async {
    await _wait(300);
    return (await _storage.readToken()) != null;
  }

  @override
  void setLanguage(String code) {}

  // ───── Profile ─────
  @override
  Future<Patient> getProfile() async {
    await _wait(400);
    return _patient;
  }

  @override
  Future<Patient> updateProfile({
    required String name,
    required String email,
    required String mobile,
    required String gender,
    required DateTime birthDate,
    String bloodType = '',
  }) async {
    await _wait(500);
    if (name.trim().isEmpty) throw const AppException('Enter your full name');
    _patient = _patient.copyWith(
      name: name.trim(),
      email: email.trim(),
      mobile: mobile.trim(),
      gender: gender,
      birthDate: birthDate,
      bloodType: bloodType,
    );
    return _patient;
  }

  @override
  Future<void> changePassword({required String current, required String newPassword}) async {
    await _wait(600);
    if (current.length < 6) throw const AppException('Current password is incorrect');
  }

  @override
  Future<void> deleteAccount() async {
    await _wait(600);
    await _storage.clearToken();
  }

  // ───── Data ─────
  @override
  Future<List<Specialty>> getSpecialties() async {
    await _wait(400);
    return const [
      Specialty(id: 'cardiology', name: 'Cardiology', description: 'Heart & vascular care', doctorsCount: 12),
      Specialty(id: 'neurology', name: 'Neurology', description: 'Brain & nervous system', doctorsCount: 8),
      Specialty(id: 'pediatrics', name: 'Pediatrics', description: 'Care for children', doctorsCount: 10),
      Specialty(id: 'ophthalmology', name: 'Ophthalmology', description: 'Complete eye care', doctorsCount: 6),
    ];
  }

  @override
  Future<List<Doctor>> getDoctors({String? specialtyId, required DateTime date}) async {
    await _wait(500);
    final list = specialtyId == null
        ? _doctors
        : _doctors.where((d) => d.specialtyId == specialtyId).toList();
    return list.map((d) => _isOff(d.id, date) ? d.copyWith(available: false) : d).toList();
  }

  @override
  Future<List<String>> getSlots(
      {required String doctorId, required DateTime date, required int period}) async {
    await _wait(400);
    if (_isOff(doctorId, date)) return const [];
    final all = period == 0 ? _morning : _evening;
    return all.where((s) => !_taken.contains('$doctorId|$date|$period|$s')).toList();
  }

  List<Appointment> _seed() => [
        Appointment(id: 'a1', doctor: _doctors[0], specialtyName: 'Cardiology', clinic: 'Clinic 4', date: _day(0), time: '10:30', ampm: 'AM', status: AppointmentStatus.confirmed),
        Appointment(id: 'a2', doctor: _doctors[3], specialtyName: 'Neurology', clinic: 'Clinic 7', date: _day(10), time: '02:00', ampm: 'PM', status: AppointmentStatus.followUp),
        Appointment(id: 'a3', doctor: _doctors[1], specialtyName: 'Cardiology', clinic: 'Clinic 2', date: _day(-20), time: '11:00', ampm: 'AM', status: AppointmentStatus.completed),
        Appointment(id: 'a4', doctor: _doctors[2], specialtyName: 'Cardiology', clinic: 'Clinic 5', date: _day(-5), time: '05:30', ampm: 'PM', status: AppointmentStatus.cancelled),
      ];

  List<AppNotification> _seedNotifications() {
    final now = DateTime.now();
    return [
      AppNotification(
          id: 'n1',
          title: 'Appointment reminder',
          body: 'You have an appointment today. Open the live queue when you arrive.',
          time: now.subtract(const Duration(hours: 1))),
      AppNotification(
          id: 'n2',
          title: 'Follow-up confirmed',
          body: 'Your follow-up appointment is confirmed.',
          time: now.subtract(const Duration(days: 1))),
      AppNotification(
          id: 'n3',
          title: 'Welcome to MAPSS',
          body: 'Book appointments and follow your queue from your phone.',
          time: now.subtract(const Duration(days: 3)),
          read: true),
    ];
  }

  @override
  Future<List<Appointment>> getAppointments() async {
    await _wait(500);
    final list = [..._appointments];
    list.sort((a, b) => a.date.compareTo(b.date));
    return list;
  }

  @override
  Future<void> cancelAppointment(String appointmentId) async {
    await _wait(600);
    final i = _appointments.indexWhere((a) => a.id == appointmentId);
    if (i < 0) throw const AppException('Appointment not found');
    final a = _appointments[i];
    if (!a.isUpcoming) throw const AppException('This appointment can no longer be cancelled');
    _appointments[i] = a.copyWith(status: AppointmentStatus.cancelled);
    _note('Appointment cancelled', 'Your appointment was cancelled.');
  }

  @override
  Future<List<AppNotification>> getNotifications() async {
    await _wait(300);
    return List.of(_notifications);
  }

  @override
  Future<void> markNotificationsRead() async {
    await _wait(200);
    for (var i = 0; i < _notifications.length; i++) {
      _notifications[i] = _notifications[i].copyWith(read: true);
    }
  }

  @override
  Future<QueueInfo> getQueue(String appointmentId) async {
    await _wait(400);
    // Advances one step every 2 calls (≈10 s with the 5 s polling).
    final tick = _queueTicks.update(appointmentId, (t) => t + 1, ifAbsent: () => 0);
    final step = (tick ~/ 2).clamp(0, 3);
    const doctor = 'Dr. Sara Mahmoud';
    const clinic = 'Cardiology clinic';
    const room = 'Main Building · Room 204';
    switch (step) {
      case 0:
        return const QueueInfo(
          doctorName: doctor, clinicName: clinic, room: room,
          myTicket: 'Q-028', nowServing: 'Q-025', position: 3,
          estimatedMinutes: 24, waiting: 5, averageVisitMinutes: 8,
          tickets: [
            QueueTicket('Q-025', 'Patient checked in', QueueStatus.inConsultation),
            QueueTicket('Q-026', 'Patient checked in', QueueStatus.waiting),
            QueueTicket('Q-027', 'Patient checked in', QueueStatus.waiting),
          ],
        );
      case 1:
        return const QueueInfo(
          doctorName: doctor, clinicName: clinic, room: room,
          myTicket: 'Q-028', nowServing: 'Q-026', position: 2,
          estimatedMinutes: 16, waiting: 4, averageVisitMinutes: 8,
          tickets: [
            QueueTicket('Q-026', 'Patient checked in', QueueStatus.inConsultation),
            QueueTicket('Q-027', 'Patient checked in', QueueStatus.waiting),
          ],
        );
      case 2:
        return const QueueInfo(
          doctorName: doctor, clinicName: clinic, room: room,
          myTicket: 'Q-028', nowServing: 'Q-027', position: 1,
          estimatedMinutes: 8, waiting: 3, averageVisitMinutes: 8,
          tickets: [
            QueueTicket('Q-027', 'Patient checked in', QueueStatus.inConsultation),
          ],
        );
      default:
        return const QueueInfo(
          doctorName: doctor, clinicName: clinic, room: room,
          myTicket: 'Q-028', nowServing: 'Q-028', position: 1,
          estimatedMinutes: 0, waiting: 2, averageVisitMinutes: 8,
          tickets: [
            QueueTicket('Q-028', 'Patient checked in', QueueStatus.inConsultation),
          ],
        );
    }
  }

  @override
  Future<Booking> book({
    required Doctor doctor,
    required DateTime date,
    required int period,
    required String slot,
    required String requestId,
  }) async {
    await _wait(900);
    final existing = _byRequest[requestId];
    if (existing != null) return existing; // idempotent

    final key = '${doctor.id}|$date|$period|$slot';
    if ((period == 0 && slot == '10:45') || _taken.contains(key)) {
      final all = period == 0 ? _morning : _evening;
      throw SlotTakenException(all.where((s) => s != slot).take(3).toList());
    }

    _taken.add(key);
    _counter++;
    final ampm = period == 0 ? 'AM' : 'PM';
    final yy = (date.year % 100).toString().padLeft(2, '0');
    final mm = date.month.toString().padLeft(2, '0');
    final dd = date.day.toString().padLeft(2, '0');
    final booking = Booking(
      reference: 'MAPSS-$yy$mm$dd-0$_counter',
      doctorName: doctor.name,
      whenLabel: '${summaryDay(date)}, $slot $ampm',
      place: 'Clinic 4',
    );
    _byRequest[requestId] = booking;
    _appointments.add(Appointment(
      id: 'x$_counter',
      doctor: doctor,
      specialtyName: _specName(doctor.specialtyId),
      clinic: 'Clinic 4',
      date: date,
      time: slot,
      ampm: ampm,
      status: AppointmentStatus.confirmed,
    ));
    _note('Booking confirmed', 'Your appointment is confirmed. See My Appointments for details.');

    if (period == 0 && slot == '11:30') throw const NetworkException();
    return booking;
  }

  @override
  Future<Booking> reschedule({
    required String appointmentId,
    required Doctor doctor,
    required DateTime date,
    required int period,
    required String slot,
    required String requestId,
  }) async {
    final done = _byRequest[requestId];
    if (done != null) return done; // idempotent retry
    if (!_appointments.any((a) => a.id == appointmentId)) {
      throw const AppException('Appointment not found');
    }
    try {
      return await book(
          doctor: doctor, date: date, period: period, slot: slot, requestId: requestId);
    } finally {
      // old appointment is released only if the new one was recorded
      if (_byRequest.containsKey(requestId)) {
        _appointments.removeWhere((a) => a.id == appointmentId);
      }
    }
  }

  @override
  Future<Booking?> checkBookingStatus(String requestId) async {
    await _wait(900);
    return _byRequest[requestId];
  }
}
