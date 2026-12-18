import 'package:flutter_test/flutter_test.dart';
import 'package:mappss2/core/dates.dart';
import 'package:mappss2/data/models/booking.dart';
import 'package:mappss2/data/models/doctor.dart';
import 'package:mappss2/data/repositories/mapss_repository.dart';
import 'package:mappss2/logic/booking/booking_bloc.dart';

const _doctor = Doctor(id: 'd1', name: 'Dr. Test', title: 'Tester', specialtyId: 'x');
const _booking =
    Booking(reference: 'REF-1', doctorName: 'Dr. Test', whenLabel: 'Fri, 10:00 AM', place: 'Clinic 1');

/// Minimal repository: only the methods BookingBloc uses.
class _Repo extends Fake implements MapssRepository {
  Object? bookError;
  Booking? statusResult;
  final ids = <String>[];

  @override
  Future<List<String>> getSlots(
          {required String doctorId, required DateTime date, required int period}) async =>
      ['10:00', '10:30'];

  @override
  Future<Booking> book({
    required Doctor doctor,
    required DateTime date,
    required int period,
    required String slot,
    required String requestId,
  }) async {
    ids.add(requestId);
    final e = bookError;
    if (e != null) throw e;
    return _booking;
  }

  @override
  Future<Booking?> checkBookingStatus(String requestId) async => statusResult;
}

Future<BookingState> _next(BookingBloc b, bool Function(BookingState) test) =>
    b.stream.firstWhere(test).timeout(const Duration(seconds: 2));

Future<BookingBloc> _ready(_Repo repo) async {
  final bloc = BookingBloc(repo);
  // a future day, so "hide slots that already passed today" does not interfere
  final day = nextDays(1).first.add(const Duration(days: 2));
  final loaded = _next(bloc, (s) => s.slots.isNotEmpty && !s.slotsLoading);
  bloc.add(BookingStarted(_doctor, day));
  await loaded;
  final selected = _next(bloc, (s) => s.selectedSlot == '10:00');
  bloc.add(const BookingSlotSelected('10:00'));
  await selected;
  return bloc;
}

void main() {
  test('successful booking is confirmed', () async {
    final bloc = await _ready(_Repo());
    final done = _next(bloc, (s) => s.status == BookingStatus.confirmed);
    bloc.add(const BookingConfirmed());
    expect((await done).booking?.reference, 'REF-1');
    await bloc.close();
  });

  test('a taken slot offers nearest times and a fresh request id', () async {
    final repo = _Repo()..bookError = const SlotTakenException(['10:30']);
    final bloc = await _ready(repo);
    final done = _next(bloc, (s) => s.status == BookingStatus.slotTaken);
    bloc.add(const BookingConfirmed());
    final s = await done;
    expect(s.nearest, ['10:30']);
    expect(s.requestId, isNull);
    await bloc.close();
  });

  test('network failure → unknown, then the status check finds the booking', () async {
    final repo = _Repo()..bookError = const NetworkException();
    final bloc = await _ready(repo);
    final unknown = _next(bloc, (s) => s.status == BookingStatus.unknown);
    bloc.add(const BookingConfirmed());
    expect((await unknown).requestId, isNotNull);

    repo.statusResult = _booking;
    final confirmed = _next(bloc, (s) => s.status == BookingStatus.confirmed);
    bloc.add(const BookingStatusChecked());
    expect((await confirmed).booking?.reference, 'REF-1');
    await bloc.close();
  });

  test('an unexpected exception never leaves the screen stuck on "submitting"', () async {
    final repo = _Repo()..bookError = const FormatException('bad json');
    final bloc = await _ready(repo);
    final unknown = _next(bloc, (s) => s.status == BookingStatus.unknown);
    bloc.add(const BookingConfirmed());
    await unknown;
    await bloc.close();
  });

  test('retry after "unknown" reuses the same request id (no double booking)', () async {
    final repo = _Repo()..bookError = const NetworkException();
    final bloc = await _ready(repo);
    final unknown = _next(bloc, (s) => s.status == BookingStatus.unknown);
    bloc.add(const BookingConfirmed());
    await unknown;

    repo.bookError = null;
    final confirmed = _next(bloc, (s) => s.status == BookingStatus.confirmed);
    bloc.add(const BookingConfirmed());
    await confirmed;
    expect(repo.ids.length, 2);
    expect(repo.ids[0], repo.ids[1]);
    await bloc.close();
  });

  test('status check that finds nothing → notFound (safe to try again)', () async {
    final repo = _Repo()..bookError = const NetworkException();
    final bloc = await _ready(repo);
    final unknown = _next(bloc, (s) => s.status == BookingStatus.unknown);
    bloc.add(const BookingConfirmed());
    await unknown;
    final nf = _next(bloc, (s) => s.status == BookingStatus.notFound);
    bloc.add(const BookingStatusChecked());
    expect((await nf).requestId, isNull);
    await bloc.close();
  });
}
