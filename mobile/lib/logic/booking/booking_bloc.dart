import 'package:equatable/equatable.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import '../../core/dates.dart';
import '../../core/logger.dart';
import '../../data/models/appointment.dart';
import '../../data/models/booking.dart';
import '../../data/models/doctor.dart';
import '../../data/repositories/mapss_repository.dart';

// ───── Events ─────
sealed class BookingEvent extends Equatable {
  const BookingEvent();
  @override
  List<Object?> get props => [];
}

class BookingStarted extends BookingEvent {
  final Doctor doctor;
  final DateTime date;

  /// Non-null when the user is moving an existing appointment.
  final Appointment? rescheduling;
  const BookingStarted(this.doctor, this.date, {this.rescheduling});
  @override
  List<Object?> get props => [doctor, date, rescheduling];
}

class BookingDateChanged extends BookingEvent {
  final DateTime date;
  const BookingDateChanged(this.date);
  @override
  List<Object?> get props => [date];
}

class BookingPeriodChanged extends BookingEvent {
  final int period; // 0 morning, 1 evening
  const BookingPeriodChanged(this.period);
  @override
  List<Object?> get props => [period];
}

class BookingSlotSelected extends BookingEvent {
  final String slot;
  const BookingSlotSelected(this.slot);
  @override
  List<Object?> get props => [slot];
}

class BookingConfirmed extends BookingEvent {
  const BookingConfirmed();
}

class BookingStatusChecked extends BookingEvent {
  const BookingStatusChecked();
}

/// Forget the current booking flow (called on sign-out).
class BookingReset extends BookingEvent {
  const BookingReset();
}

// ───── State ─────
enum BookingStatus { idle, submitting, confirmed, slotTaken, unknown, checking, notFound }

const _keep = Object();

class BookingState extends Equatable {
  final Doctor? doctor;
  final DateTime? date;
  final int period;
  final List<String> slots, nearest;
  final bool slotsLoading;
  final String? selectedSlot, requestId, error;
  final BookingStatus status;
  final Booking? booking;
  final Appointment? rescheduling;

  const BookingState({
    this.doctor,
    this.date,
    this.period = 0,
    this.slots = const [],
    this.nearest = const [],
    this.slotsLoading = false,
    this.selectedSlot,
    this.requestId,
    this.error,
    this.status = BookingStatus.idle,
    this.booking,
    this.rescheduling,
  });

  bool get isRescheduling => rescheduling != null;
  String get periodLabel => period == 0 ? 'Morning' : 'Evening';
  String get timeLabel =>
      selectedSlot == null ? '' : '$selectedSlot ${period == 0 ? 'AM' : 'PM'}';

  BookingState copyWith({
    Doctor? doctor,
    DateTime? date,
    int? period,
    List<String>? slots,
    List<String>? nearest,
    bool? slotsLoading,
    Object? selectedSlot = _keep,
    Object? requestId = _keep,
    Object? booking = _keep,
    String? error,
    BookingStatus? status,
  }) =>
      BookingState(
        doctor: doctor ?? this.doctor,
        date: date ?? this.date,
        period: period ?? this.period,
        slots: slots ?? this.slots,
        nearest: nearest ?? this.nearest,
        slotsLoading: slotsLoading ?? this.slotsLoading,
        selectedSlot:
            identical(selectedSlot, _keep) ? this.selectedSlot : selectedSlot as String?,
        requestId: identical(requestId, _keep) ? this.requestId : requestId as String?,
        booking: identical(booking, _keep) ? this.booking : booking as Booking?,
        error: error,
        status: status ?? this.status,
        rescheduling: rescheduling,
      );

  @override
  List<Object?> get props => [
        doctor, date, period, slots, nearest, slotsLoading,
        selectedSlot, requestId, error, status, booking, rescheduling,
      ];
}

// ───── Bloc ─────
class BookingBloc extends Bloc<BookingEvent, BookingState> {
  BookingBloc(this._repo) : super(const BookingState()) {
    on<BookingStarted>((e, emit) async {
      emit(BookingState(doctor: e.doctor, date: e.date, rescheduling: e.rescheduling));
      await _loadSlots(emit);
    });

    on<BookingDateChanged>((e, emit) async {
      emit(state.copyWith(date: e.date, selectedSlot: null, requestId: null, status: BookingStatus.idle));
      await _loadSlots(emit);
    });

    on<BookingPeriodChanged>((e, emit) async {
      emit(state.copyWith(period: e.period, selectedSlot: null, requestId: null, status: BookingStatus.idle));
      await _loadSlots(emit);
    });

    on<BookingSlotSelected>((e, emit) {
      emit(state.copyWith(selectedSlot: e.slot, requestId: null, status: BookingStatus.idle));
    });

    on<BookingReset>((e, emit) => emit(const BookingState()));
    on<BookingConfirmed>(_onConfirm);
    on<BookingStatusChecked>(_onCheck);
  }

  final MapssRepository _repo;

  Future<void> _loadSlots(Emitter<BookingState> emit) async {
    final doctor = state.doctor, date = state.date, period = state.period;
    if (doctor == null || date == null) return;
    emit(state.copyWith(slotsLoading: true, slots: const []));
    try {
      final slots = await _repo.getSlots(doctorId: doctor.id, date: date, period: period);
      if (state.date != date || state.period != period) return; // stale reply
      // today: hide slots whose time has already passed
      final now = DateTime.now();
      final fresh = isSameDay(date, now)
          ? slots.where((t) => slotDateTime(date, t, period).isAfter(now)).toList()
          : slots;
      emit(state.copyWith(slots: fresh, slotsLoading: false));
    } on AppException catch (ex) {
      emit(state.copyWith(slotsLoading: false, error: ex.message));
    } catch (e, s) {
      AppLog.error(e, s, 'slots load');
      emit(state.copyWith(slotsLoading: false, error: 'Something went wrong'));
    }
  }

  Future<void> _onConfirm(BookingConfirmed e, Emitter<BookingState> emit) async {
    final s = state;
    if (s.doctor == null || s.date == null || s.selectedSlot == null) return;
    if (s.status == BookingStatus.submitting) return;

    // Reuse the same key when retrying after "unknown" → never double-books.
    final requestId = s.requestId ?? DateTime.now().microsecondsSinceEpoch.toString();
    emit(s.copyWith(status: BookingStatus.submitting, requestId: requestId));
    try {
      final old = s.rescheduling;
      final b = old == null
          ? await _repo.book(
              doctor: s.doctor!,
              date: s.date!,
              period: s.period,
              slot: s.selectedSlot!,
              requestId: requestId,
            )
          : await _repo.reschedule(
              appointmentId: old.id,
              doctor: s.doctor!,
              date: s.date!,
              period: s.period,
              slot: s.selectedSlot!,
              requestId: requestId,
            );
      emit(state.copyWith(status: BookingStatus.confirmed, booking: b));
    } on SlotTakenException catch (ex) {
      emit(state.copyWith(
        status: BookingStatus.slotTaken,
        nearest: ex.nearest,
        requestId: null,
        slots: state.slots.where((t) => t != s.selectedSlot).toList(),
      ));
    } on NetworkException {
      emit(state.copyWith(status: BookingStatus.unknown));
    } on AppException catch (ex) {
      emit(state.copyWith(status: BookingStatus.idle, requestId: null, error: ex.message));
    } catch (e, st) {
      // Unknown failure AFTER the request was sent: never assume "not booked".
      // Keep the requestId so the status check / retry is idempotent.
      AppLog.error(e, st, 'booking confirm');
      emit(state.copyWith(status: BookingStatus.unknown));
    }
  }

  Future<void> _onCheck(BookingStatusChecked e, Emitter<BookingState> emit) async {
    final id = state.requestId;
    if (id == null || state.status == BookingStatus.checking) return;
    emit(state.copyWith(status: BookingStatus.checking));
    try {
      final b = await _repo.checkBookingStatus(id);
      if (b != null) {
        emit(state.copyWith(status: BookingStatus.confirmed, booking: b));
      } else {
        emit(state.copyWith(status: BookingStatus.notFound, requestId: null));
      }
    } on AppException {
      emit(state.copyWith(status: BookingStatus.unknown));
    } catch (e, s) {
      AppLog.error(e, s, 'booking status check');
      emit(state.copyWith(status: BookingStatus.unknown));
    }
  }
}
