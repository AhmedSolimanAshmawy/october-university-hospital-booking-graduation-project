import 'dart:async';
import 'package:dio/dio.dart';
import 'package:flutter/foundation.dart';
import '../../core/config.dart';
import '../../core/dates.dart';
import '../../core/logger.dart';
import '../api_json.dart';
import '../local/session_storage.dart';
import '../models/app_notification.dart';
import '../models/appointment.dart';
import '../models/booking.dart';
import '../models/doctor.dart';
import '../models/patient.dart';
import '../models/queue_info.dart';
import '../models/specialty.dart';
import 'mapss_repository.dart';

/// Real REST implementation, aligned with "API Endpoints Specification v1.0"
/// (Node / Express / MongoDB, base path `/api/v1`, Bearer access token).
///
/// Endpoints used (patient role):
///   POST /auth/register | /auth/login | /auth/refresh | /auth/logout
///   POST /auth/forgot-password {phone}            → SMS OTP (generic reply)
///   POST /auth/reset-password {phone, otp, newPassword}
///   POST /auth/change-password   GET /auth/me
///   GET|PATCH /patients/me
///   GET /specialties | /doctors | /availability?doctorId=&date=
///   POST /appointments {shiftId}      GET /appointments/me
///   POST /appointments/{id}/cancel    POST /appointments/{id}/reschedule (staff)
///
/// Booking model: the backend books a SHIFT that has a capacity (not a free
/// time). The app shows each bookable shift as one "slot" labelled with the
/// shift start time and keeps the shift id behind it.
///
/// NOT in the spec (the UI is hidden for the real API, see core/config.dart):
/// live queue, patient notifications, account deletion, registration OTP,
/// `Idempotency-Key` / `by-request` lookups.
///
/// The request/response schemas are still "next deliverable" (API Contract):
/// every JSON field name this file sends is in the [_F] block below so it is
/// a one-line change when the contract is final. Replies are read leniently
/// (see api_json.dart).
class _F {
  static const identifier = 'identifier';
  static const fullName = 'fullName';
  static const nationalId = 'nationalId';
  static const phone = 'phone';
  static const email = 'email';
  static const password = 'password';
  static const gender = 'gender';
  static const dateOfBirth = 'dateOfBirth';
  static const bloodType = 'bloodType';
  static const refreshToken = 'refreshToken';
  static const otp = 'otp';
  static const newPassword = 'newPassword';
  static const currentPassword = 'currentPassword';
  static const shiftId = 'shiftId';
}

/// One bookable shift returned by GET /availability.
class _Shift {
  final String id;

  /// 24-hour "HH:mm" (local).
  final String start;

  /// Free places left, or null when the server did not say.
  final int? remaining;
  const _Shift(this.id, this.start, this.remaining);

  int get period => (int.tryParse(start.split(':').first) ?? 0) < 12 ? 0 : 1;

  /// "05:30" for 17:30 — the 12-hour text the app shows as a slot.
  String get label => clock12(start).time;

  static _Shift? tryParse(Object? raw) {
    if (raw is! Map) return null;
    final j = Map<String, dynamic>.from(raw);
    final id = pickId(j, ['shiftId']);
    final startRaw = pickStr(j, ['startTime', 'start', 'from']);
    if (id.isEmpty || startRaw.isEmpty) return null;

    final status = pickStr(j, ['status']).toLowerCase();
    if (status.contains('closed') || status.contains('full') || status.contains('cancel')) {
      return null;
    }
    var left = pickNum(j, [
      'remaining',
      'remainingPlaces',
      'remainingCapacity',
      'availablePlaces',
      'availableSlots',
    ])?.toInt();
    if (left == null) {
      final cap = pickNum(j, ['capacity'])?.toInt();
      final booked = pickNum(j, ['booked', 'bookedCount', 'bookings'])?.toInt();
      if (cap != null && booked != null) left = cap - booked;
    }
    if (left != null && left <= 0) return null;
    return _Shift(id, clock24(startRaw), left);
  }
}

class ApiMapssRepository implements MapssRepository {
  ApiMapssRepository({required SessionStorage storage, Dio? dio})
      : _storage = storage,
        _dio = dio ??
            Dio(BaseOptions(
              baseUrl: kBaseUrl,
              connectTimeout: const Duration(seconds: 10),
              sendTimeout: const Duration(seconds: 10),
              receiveTimeout: const Duration(seconds: 10),
              headers: {'Accept': 'application/json'},
            )) {
    // Used only to renew the access token (no interceptors → no loops).
    _plain = Dio(_dio.options)..httpClientAdapter = _dio.httpClientAdapter;

    _dio.interceptors.add(InterceptorsWrapper(
      onResponse: (r, h) {
        if (kDebugMode) {
          AppLog.info('${r.requestOptions.method} ${r.requestOptions.path} → ${r.statusCode}');
        }
        h.next(r);
      },
      onError: (e, h) async {
        if (kDebugMode) {
          AppLog.info(
              '${e.requestOptions.method} ${e.requestOptions.path} ✗ ${e.response?.statusCode ?? e.type.name}');
        }
        final signedIn = _dio.options.headers.containsKey('Authorization');
        final isAuthCall = e.requestOptions.path.startsWith('/auth/');
        if (e.response?.statusCode == 401 && signedIn && !isAuthCall) {
          // 1) expired access token → renew it once and replay the request
          if (e.requestOptions.extra['retried'] != true && await _tryRefresh()) {
            final req = e.requestOptions;
            req.extra['retried'] = true;
            req.headers['Authorization'] = _dio.options.headers['Authorization'];
            try {
              h.resolve(await _dio.fetch<dynamic>(req));
            } on DioException catch (e2) {
              h.next(e2);
            }
            return;
          }
          // 2) cannot renew → the session is over
          if (e.requestOptions.extra['skipExpiry'] != true) _expireSession();
        }
        h.next(e);
      },
    ));
  }

  final Dio _dio;
  late final Dio _plain;
  final SessionStorage _storage;
  final StreamController<void> _expired = StreamController<void>.broadcast();

  String? _refreshToken;
  bool _persist = false; // "Remember me": keep the tokens on the device
  Future<bool>? _refreshing;

  /// shift ids behind the slots the app displayed: "doctor|day|period|label".
  final Map<String, String> _shiftIds = {};

  /// booking attempt (requestId) → shift id, used to look the booking up when
  /// the reply was lost.
  final Map<String, String> _pending = {};

  @override
  Stream<void> get onSessionExpired => _expired.stream;

  // ───── Tokens ─────
  void _expireSession() {
    if (!_dio.options.headers.containsKey('Authorization')) return;
    _dio.options.headers.remove('Authorization'); // later parallel 401s are ignored
    _refreshToken = null;
    unawaited(_storage.clearToken().catchError((_) {}));
    _expired.add(null);
  }

  void _setToken(String token) {
    _dio.options.headers['Authorization'] = 'Bearer $token';
  }

  /// Reads `accessToken` / `refreshToken` from a login / refresh / register
  /// reply and starts using them. false when the reply has no access token.
  Future<bool> _applyTokens(Object? body) async {
    final Map<String, dynamic> j;
    try {
      j = unwrapObj(body);
    } catch (_) {
      return false;
    }
    final t = pickMap(j, ['tokens']) ?? j;
    final access = pickStr(t, ['accessToken', 'access_token', 'token']);
    final refresh = pickStr(t, ['refreshToken', 'refresh_token']);
    if (access.isEmpty) return false;
    _setToken(access);
    if (refresh.isNotEmpty) _refreshToken = refresh;
    if (_persist) {
      try {
        await _storage.saveToken(access);
        if (refresh.isNotEmpty) await _storage.saveRefreshToken(refresh);
      } catch (e, s) {
        AppLog.error(e, s, 'saving tokens');
      }
    }
    return true;
  }

  /// POST /auth/refresh. Parallel callers share one request.
  Future<bool> _tryRefresh() =>
      _refreshing ??= _doRefresh().whenComplete(() => _refreshing = null);

  Future<bool> _doRefresh() async {
    final rt = _refreshToken ?? await _storage.readRefreshToken();
    if (rt == null || rt.isEmpty) return false;
    try {
      final r = await _plain.post('/auth/refresh', data: {_F.refreshToken: rt});
      return await _applyTokens(r.data);
    } catch (_) {
      return false;
    }
  }

  // ───── Errors ─────
  AppException _map(DioException e) {
    switch (e.type) {
      case DioExceptionType.connectionTimeout:
      case DioExceptionType.sendTimeout:
      case DioExceptionType.receiveTimeout:
      case DioExceptionType.connectionError:
        return const NetworkException();
      default:
        final data = e.response?.data;
        String? msg;
        if (data is Map) {
          final m = data['message'] ?? data['error'];
          if (m is String) {
            msg = m;
          } else if (m is Map && m['message'] is String) {
            msg = m['message'] as String;
          }
        }
        return AppException(msg ?? 'Something went wrong');
    }
  }

  /// Runs [f] and turns EVERY failure (network, bad JSON, wrong types) into an
  /// [AppException], so no screen is ever stuck on a spinner.
  Future<T> _guard<T>(Future<T> Function() f) async {
    try {
      return await f();
    } on DioException catch (e) {
      throw _map(e);
    } on AppException {
      rethrow;
    } catch (e, s) {
      AppLog.error(e, s, 'unexpected server response');
      throw const AppException('Unexpected response from the server');
    }
  }

  Map<String, dynamic> _obj(Response r) => unwrapObj(r.data);
  List _list(Response r) => unwrapList(r.data);
  Map<String, dynamic> _asMap(Object? e) => Map<String, dynamic>.from(e as Map);

  // ───── Session / language ─────
  @override
  void setLanguage(String code) => _dio.options.headers['Accept-Language'] = code;

  @override
  Future<bool> restoreSession() async {
    final access = await _storage.readToken();
    _refreshToken = await _storage.readRefreshToken();
    if (access == null && _refreshToken == null) return false;
    _persist = true;
    if (access != null) {
      _setToken(access);
    } else if (!await _tryRefresh()) {
      return false;
    }
    try {
      // Validates the saved session. An expired access token is renewed by
      // the interceptor; a 401 here must not trigger "session expired".
      await _dio.get('/auth/me', options: Options(extra: {'skipExpiry': true}));
      return true;
    } on DioException catch (e) {
      final code = e.response?.statusCode;
      if (code == 401 || code == 403) {
        await _storage.clearToken();
        _dio.options.headers.remove('Authorization');
        _refreshToken = null;
        return false;
      }
      return _map(e) is NetworkException; // offline → let the user in
    }
  }

  // ───── Auth ─────
  @override
  Future<void> login(
          {required String identifier, required String password, bool remember = false}) =>
      _guard(() async {
        _persist = remember;
        final r = await _dio.post('/auth/login',
            data: {_F.identifier: identifier, _F.password: password});
        if (!await _applyTokens(r.data)) {
          throw const AppException('Unexpected response from the server');
        }
      });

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
  }) =>
      _guard(() async {
        // The spec's registration takes: full name, national ID, phone, password.
        final r = await _dio.post('/auth/register', data: {
          _F.fullName: name,
          _F.nationalId: nationalId,
          _F.phone: mobile,
          _F.password: password,
        });

        // No OTP step in the backend → sign the new patient straight in.
        _persist = true;
        if (!await _applyTokens(r.data)) {
          try {
            final l = await _dio.post('/auth/login',
                data: {_F.identifier: mobile, _F.password: password});
            if (!await _applyTokens(l.data)) {
              throw const AppException('Your account was created. Please sign in.');
            }
          } on DioException {
            throw const AppException('Your account was created. Please sign in.');
          }
        }

        // The remaining form fields are saved on the profile (best effort: the
        // account already exists, so a failure here must not fail sign-up).
        try {
          await _dio.patch('/patients/me', data: {
            if (email.isNotEmpty) _F.email: email,
            _F.gender: gender,
            _F.dateOfBirth: isoDay(birthDate),
            if (bloodType.isNotEmpty) _F.bloodType: bloodType,
          });
        } on DioException catch (e) {
          AppLog.info('profile extras not saved: ${e.response?.statusCode ?? e.type.name}');
        }
      });

  @override
  Future<void> requestPasswordReset(String mobile) =>
      _guard(() => _dio.post('/auth/forgot-password', data: {_F.phone: mobile}));

  @override
  Future<void> resetPassword(
          {required String mobile, required String code, required String newPassword}) =>
      _guard(() => _dio.post('/auth/reset-password',
          data: {_F.phone: mobile, _F.otp: code, _F.newPassword: newPassword}));

  @override
  Future<void> logout() async {
    try {
      await _dio.post('/auth/logout',
          data: _refreshToken == null ? null : {_F.refreshToken: _refreshToken});
    } on DioException catch (_) {
      // ignore: the local session is cleared below anyway
    } finally {
      _dio.options.headers.remove('Authorization');
      _refreshToken = null;
      await _storage.clearToken();
    }
  }

  // ───── Profile ─────
  @override
  Future<Patient> getProfile() =>
      _guard(() async => Patient.fromJson(_obj(await _dio.get('/patients/me'))));

  @override
  Future<Patient> updateProfile({
    required String name,
    required String email,
    required String mobile,
    required String gender,
    required DateTime birthDate,
    String bloodType = '',
  }) =>
      _guard(() async {
        await _dio.patch('/patients/me', data: {
          _F.fullName: name,
          _F.email: email,
          _F.phone: mobile,
          _F.gender: gender,
          _F.dateOfBirth: isoDay(birthDate),
          _F.bloodType: bloodType.isEmpty ? null : bloodType,
        });
        // Read it back: the PATCH reply shape is not fixed yet.
        return Patient.fromJson(_obj(await _dio.get('/patients/me')));
      });

  @override
  Future<void> changePassword({required String current, required String newPassword}) =>
      _guard(() => _dio.post('/auth/change-password',
          data: {_F.currentPassword: current, _F.newPassword: newPassword}));

  @override
  Future<void> deleteAccount() async =>
      throw const AppException('Account deletion is not available yet');

  // ───── Data ─────
  @override
  Future<List<Specialty>> getSpecialties() => _guard(() async {
        final r = await _dio.get('/specialties', queryParameters: {'limit': 100});
        return _list(r).map((e) => Specialty.fromJson(_asMap(e))).toList();
      });

  /// Above this many doctors the per-day availability check is skipped.
  static const _maxAvailabilityLookups = 40;

  @override
  Future<List<Doctor>> getDoctors({String? specialtyId, required DateTime date}) =>
      _guard(() async {
        final r = await _dio.get('/doctors', queryParameters: {
          if (specialtyId != null) 'specialtyId': specialtyId,
          'limit': 100,
        });
        final doctors = _list(r).map((e) {
          final d = Doctor.fromJson(_asMap(e));
          return d.specialtyId.isEmpty && specialtyId != null
              ? d.copyWith(specialtyId: specialtyId)
              : d;
        }).toList();
        if (doctors.length > _maxAvailabilityLookups) return doctors;

        // "Fully booked" = no shift with free places on that day.
        return Future.wait(doctors.map((d) async {
          try {
            final shifts = await _fetchShifts(d.id, date);
            return d.copyWith(available: shifts.isNotEmpty);
          } catch (_) {
            return d; // keep it selectable; the slots screen will explain
          }
        }));
      });

  /// GET /availability?doctorId=&date= → the shifts that can still be booked.
  /// (Patient requests already apply the 30-day window / 1-hour cutoff.)
  Future<List<_Shift>> _fetchShifts(String doctorId, DateTime date) async {
    final r = await _dio.get('/availability',
        queryParameters: {'doctorId': doctorId, 'date': isoDay(date)});
    final body = r.data;
    List raw;
    if (body is Map && body['shifts'] is List) {
      raw = body['shifts'] as List;
    } else if (body is Map && body['data'] is Map && (body['data'] as Map)['shifts'] is List) {
      raw = (body['data'] as Map)['shifts'] as List;
    } else {
      raw = unwrapList(body);
    }
    final shifts = raw.map(_Shift.tryParse).whereType<_Shift>().toList()
      ..sort((a, b) => a.start.compareTo(b.start));
    return shifts;
  }

  String _key(String doctorId, DateTime date, int period, String label) =>
      '$doctorId|${isoDay(date)}|$period|$label';

  @override
  Future<List<String>> getSlots(
          {required String doctorId, required DateTime date, required int period}) =>
      _guard(() async {
        final shifts = await _fetchShifts(doctorId, date);
        final out = <String>[];
        for (final s in shifts) {
          if (s.period != period) continue;
          _shiftIds[_key(doctorId, date, period, s.label)] = s.id;
          out.add(s.label);
        }
        return out;
      });

  @override
  Future<List<Appointment>> getAppointments() => _guard(() async {
        final r = await _dio.get('/appointments/me', queryParameters: {'limit': 100});
        final out = <Appointment>[];
        for (final e in _list(r)) {
          try {
            out.add(Appointment.fromJson(_asMap(e)));
          } catch (err, s) {
            AppLog.error(err, s, 'skipping an unreadable appointment');
          }
        }
        return out;
      });

  @override
  Future<QueueInfo> getQueue(String appointmentId) async =>
      throw const AppException('Live queue is not available yet');

  @override
  Future<void> cancelAppointment(String appointmentId) =>
      _guard(() => _dio.post('/appointments/$appointmentId/cancel'));

  @override
  Future<List<AppNotification>> getNotifications() async => const [];

  @override
  Future<void> markNotificationsRead() async {}

  // ───── Booking / reschedule ─────
  /// The shift behind the slot the user picked. Falls back to a fresh
  /// availability lookup; null when that shift is gone.
  Future<String?> _resolveShiftId(
      String doctorId, DateTime date, int period, String slot) async {
    final k = _key(doctorId, date, period, slot);
    final known = _shiftIds[k];
    if (known != null) return known;
    for (final s in await _fetchShifts(doctorId, date)) {
      _shiftIds[_key(doctorId, date, s.period, s.label)] = s.id;
    }
    return _shiftIds[k];
  }

  Future<List<String>> _otherSlots(
      String doctorId, DateTime date, int period, String taken) async {
    try {
      final shifts = await _fetchShifts(doctorId, date);
      return shifts
          .where((s) => s.period == period && s.label != taken)
          .map((s) => s.label)
          .take(3)
          .toList();
    } catch (_) {
      return const [];
    }
  }

  Future<Booking> _submitBooking({
    String? appointmentId, // null = new booking, otherwise reschedule (staff)
    required Doctor doctor,
    required DateTime date,
    required int period,
    required String slot,
    required String requestId,
  }) async {
    // Looking the shift up is not the booking yet: if this fails nothing was sent.
    final String? shiftId;
    try {
      shiftId = await _resolveShiftId(doctor.id, date, period, slot);
    } on DioException catch (e) {
      throw _map(e);
    }
    if (shiftId == null) {
      throw SlotTakenException(await _otherSlots(doctor.id, date, period, slot));
    }

    _pending[requestId] = shiftId;
    final Response r;
    try {
      final body = {_F.shiftId: shiftId};
      r = appointmentId == null
          ? await _dio.post('/appointments', data: body)
          : await _dio.post('/appointments/$appointmentId/reschedule', data: body);
    } on DioException catch (e) {
      final code = e.response?.statusCode;
      if (code == 409) {
        // duplicate booking / full shift
        _shiftIds.remove(_key(doctor.id, date, period, slot));
        throw SlotTakenException(await _otherSlots(doctor.id, date, period, slot));
      }
      // A 5xx (or a lost reply) may have been processed before failing → status
      // unknown, so the UI looks the booking up instead of letting the user
      // book twice.
      if (code != null && code >= 500) throw const NetworkException();
      throw _map(e);
    }

    // 2xx = booked, whatever the body looks like.
    Map<String, dynamic>? j;
    try {
      j = _obj(r);
    } catch (_) {}
    final appt = pickMap(j, ['appointment']) ?? j;
    final clinic = pickMap(appt, ['clinic']);
    return Booking(
      reference: _reference(appt),
      doctorName: doctor.name,
      whenLabel: '${summaryDay(date)}, $slot ${period == 0 ? 'AM' : 'PM'}',
      place: clinic != null
          ? pickStr(clinic, ['name'])
          : pickStr(appt, ['clinicName', 'clinic']),
    );
  }

  /// A short reference to show: a code from the server, or the tail of the id.
  String _reference(Map<String, dynamic>? appt) {
    final code = pickStr(appt, ['reference', 'bookingReference', 'code', 'appointmentNumber']);
    if (code.isNotEmpty) return code;
    final id = pickId(appt);
    if (id.isEmpty) return '';
    return 'MAPSS-${(id.length > 8 ? id.substring(id.length - 8) : id).toUpperCase()}';
  }

  @override
  Future<Booking> book({
    required Doctor doctor,
    required DateTime date,
    required int period,
    required String slot,
    required String requestId,
  }) =>
      _submitBooking(
          doctor: doctor, date: date, period: period, slot: slot, requestId: requestId);

  @override
  Future<Booking> reschedule({
    required String appointmentId,
    required Doctor doctor,
    required DateTime date,
    required int period,
    required String slot,
    required String requestId,
  }) =>
      _submitBooking(
          appointmentId: appointmentId,
          doctor: doctor,
          date: date,
          period: period,
          slot: slot,
          requestId: requestId);

  /// There is no `by-request` endpoint: the attempt is found in the patient's
  /// own appointments (an active one on the shift that was being booked).
  @override
  Future<Booking?> checkBookingStatus(String requestId) => _guard(() async {
        final shiftId = _pending[requestId];
        if (shiftId == null) return null; // the request was never sent
        final r = await _dio.get('/appointments/me', queryParameters: {'limit': 100});
        for (final e in _list(r)) {
          final j = _asMap(e);
          final shift = j['shift'];
          final sid = shift is Map ? pickId(shift) : pickStr(j, ['shiftId', 'shift']);
          if (sid != shiftId) continue;
          final a = Appointment.fromJson(j);
          if (a.status == AppointmentStatus.cancelled) continue;
          return Booking(
            reference: _reference(j),
            doctorName: a.doctor.name,
            whenLabel: '${summaryDay(a.date)}, ${a.time} ${a.ampm}',
            place: a.clinic,
          );
        }
        return null;
      });
}
