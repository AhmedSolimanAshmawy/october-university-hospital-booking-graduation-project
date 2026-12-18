import 'dart:convert';
import 'dart:typed_data';
import 'package:dio/dio.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:mappss2/core/dates.dart';
import 'package:mappss2/data/local/session_storage.dart';
import 'package:mappss2/data/models/appointment.dart';
import 'package:mappss2/data/models/doctor.dart';
import 'package:mappss2/data/repositories/api_mapss_repository.dart';
import 'package:mappss2/data/repositories/mapss_repository.dart';
import 'package:shared_preferences/shared_preferences.dart';

/// Answers every request with whatever [handler] returns (no network).
class _Adapter implements HttpClientAdapter {
  _Adapter(this.handler);
  final ResponseBody Function(RequestOptions) handler;
  final calls = <RequestOptions>[];

  @override
  Future<ResponseBody> fetch(RequestOptions options, Stream<Uint8List>? requestStream,
      Future<void>? cancelFuture) async {
    calls.add(options);
    return handler(options);
  }

  @override
  void close({bool force = false}) {}
}

ResponseBody _json(Object body, [int status = 200]) => ResponseBody.fromString(
      jsonEncode(body),
      status,
      headers: {
        Headers.contentTypeHeader: [Headers.jsonContentType],
      },
    );

const _doctor = Doctor(id: 'd1', name: 'Dr. Test', title: 'T', specialtyId: 's');
final _day = DateTime(2026, 12, 20);

final _availability = [
  {'_id': 'sh1', 'startTime': '10:00', 'remaining': 3},
  {'_id': 'sh2', 'startTime': '17:30', 'remaining': 2},
  {'_id': 'sh3', 'startTime': '11:00', 'remaining': 0}, // full → not offered
  {'_id': 'sh4', 'startTime': '18:00', 'remaining': 4},
];

Future<(ApiMapssRepository, _Adapter)> _make(
    ResponseBody Function(RequestOptions) handler) async {
  SharedPreferences.setMockInitialValues({});
  final adapter = _Adapter(handler);
  final dio = Dio(BaseOptions(baseUrl: 'https://test/api/v1'))..httpClientAdapter = adapter;
  final repo = ApiMapssRepository(storage: await SessionStorage.create(), dio: dio);
  return (repo, adapter);
}

ResponseBody _basic(RequestOptions o) {
  if (o.path == '/auth/login') return _json({'accessToken': 'a1', 'refreshToken': 'r1'});
  if (o.path == '/availability') return _json(_availability);
  return _json({'message': 'not found'}, 404);
}

void main() {
  test('shifts with free places become slots, split into morning / evening', () async {
    final (repo, _) = await _make(_basic);
    await repo.login(identifier: '01012345678', password: 'Abcdef12');
    expect(await repo.getSlots(doctorId: 'd1', date: _day, period: 0), ['10:00']);
    expect(await repo.getSlots(doctorId: 'd1', date: _day, period: 1), ['05:30', '06:00']);
  });

  test('booking sends the shift id and builds the confirmation', () async {
    final (repo, adapter) = await _make((o) {
      if (o.path == '/appointments' && o.method == 'POST') {
        return _json({
          '_id': 'abcdef1234567890',
          'clinic': {'name': 'Clinic 3'}
        }, 201);
      }
      return _basic(o);
    });
    await repo.login(identifier: '01012345678', password: 'Abcdef12');
    await repo.getSlots(doctorId: 'd1', date: _day, period: 1);
    final b = await repo.book(
        doctor: _doctor, date: _day, period: 1, slot: '05:30', requestId: 'r1');

    expect(b.reference, 'MAPSS-34567890');
    expect(b.place, 'Clinic 3');
    expect(b.whenLabel.endsWith('05:30 PM'), isTrue);
    final post = adapter.calls.firstWhere((c) => c.path == '/appointments');
    expect(post.data, {'shiftId': 'sh2'});
  });

  test('409 (full / duplicate) → slot taken with the other times of that period', () async {
    final (repo, _) = await _make((o) {
      if (o.path == '/appointments') return _json({'message': 'Shift is full'}, 409);
      return _basic(o);
    });
    await repo.login(identifier: '01012345678', password: 'Abcdef12');
    await repo.getSlots(doctorId: 'd1', date: _day, period: 1);
    try {
      await repo.book(doctor: _doctor, date: _day, period: 1, slot: '05:30', requestId: 'r1');
      fail('expected SlotTakenException');
    } on SlotTakenException catch (e) {
      expect(e.nearest, ['06:00']);
    }
  });

  test('a 5xx on booking is an unknown outcome (NetworkException)', () async {
    final (repo, _) = await _make((o) {
      if (o.path == '/appointments') return _json({'message': 'boom'}, 500);
      return _basic(o);
    });
    await repo.login(identifier: '01012345678', password: 'Abcdef12');
    await repo.getSlots(doctorId: 'd1', date: _day, period: 0);
    expect(
      repo.book(doctor: _doctor, date: _day, period: 0, slot: '10:00', requestId: 'r1'),
      throwsA(isA<NetworkException>()),
    );
  });

  test('after an unknown outcome the booking is found in my appointments', () async {
    final (repo, _) = await _make((o) {
      if (o.path == '/appointments' && o.method == 'POST') {
        return _json({'message': 'boom'}, 500);
      }
      if (o.path == '/appointments/me') {
        return _json([
          {
            '_id': 'ap1',
            'status': 'Scheduled',
            'doctor': {'_id': 'd1', 'fullName': 'Dr. Test'},
            'clinic': {'name': 'Clinic 3'},
            'shift': {'_id': 'sh1', 'date': '2026-12-20', 'startTime': '10:00'},
          }
        ]);
      }
      return _basic(o);
    });
    await repo.login(identifier: '01012345678', password: 'Abcdef12');
    await repo.getSlots(doctorId: 'd1', date: _day, period: 0);
    try {
      await repo.book(doctor: _doctor, date: _day, period: 0, slot: '10:00', requestId: 'r9');
    } on NetworkException {
      // expected
    }
    final found = await repo.checkBookingStatus('r9');
    expect(found, isNotNull);
    expect(found!.doctorName, 'Dr. Test');
    expect(found.place, 'Clinic 3');
    expect(await repo.checkBookingStatus('never-sent'), isNull);
  });

  test('an expired access token is renewed with the refresh token and replayed', () async {
    final (repo, adapter) = await _make((o) {
      if (o.path == '/auth/refresh') return _json({'accessToken': 'a2', 'refreshToken': 'r2'});
      if (o.path == '/patients/me') {
        if (o.headers['Authorization'] == 'Bearer a1') {
          return _json({'message': 'jwt expired'}, 401);
        }
        return _json({'fullName': 'Mariam Ahmed', 'phone': '01001234567'});
      }
      return _basic(o);
    });
    await repo.login(identifier: '01012345678', password: 'Abcdef12');
    final p = await repo.getProfile();
    expect(p.name, 'Mariam Ahmed');
    expect(p.mobile, '01001234567');
    expect(adapter.calls.where((c) => c.path == '/auth/refresh').length, 1);
  });

  test('when the refresh also fails the session is expired', () async {
    final (repo, _) = await _make((o) {
      if (o.path == '/auth/refresh') return _json({'message': 'invalid'}, 401);
      if (o.path == '/patients/me') return _json({'message': 'jwt expired'}, 401);
      return _basic(o);
    });
    await repo.login(identifier: '01012345678', password: 'Abcdef12');
    final expired = repo.onSessionExpired.first;
    await expectLater(repo.getProfile(), throwsA(isA<AppException>()));
    await expired.timeout(const Duration(seconds: 2));
  });

  test('backend appointment JSON is read (shift date/time, status names)', () {
    Appointment parse(String status) => Appointment.fromJson({
          '_id': 'a1',
          'status': status,
          'doctor': {'_id': 'd1', 'fullName': 'Dr. Test'},
          'clinic': {'name': 'Cardiology'},
          'shift': {'_id': 'sh2', 'date': '2026-12-20', 'startTime': '17:30'},
        });
    final a = parse('Scheduled');
    expect(a.time, '05:30');
    expect(a.ampm, 'PM');
    expect(a.date, DateTime(2026, 12, 20));
    expect(a.clinic, 'Cardiology');
    expect(a.status, AppointmentStatus.confirmed);
    expect(parse('Completed').status, AppointmentStatus.completed);
    expect(parse('Cancelled').status, AppointmentStatus.cancelled);
    expect(parse('No-Show').status, AppointmentStatus.cancelled);
    expect(parse('late_cancel').status, AppointmentStatus.cancelled);
  });

  test('12-hour clock helper', () {
    expect(clock12('00:15'), (time: '12:15', ampm: 'AM'));
    expect(clock12('12:00'), (time: '12:00', ampm: 'PM'));
    expect(clock12('17:30'), (time: '05:30', ampm: 'PM'));
    expect(clock24('9:05'), '09:05');
  });
}
