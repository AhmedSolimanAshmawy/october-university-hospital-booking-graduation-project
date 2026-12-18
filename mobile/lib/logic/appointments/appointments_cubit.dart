import 'package:equatable/equatable.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import '../../core/logger.dart';
import '../../data/models/appointment.dart';
import '../../data/repositories/mapss_repository.dart';
import '../load_status.dart';

class AppointmentsState extends Equatable {
  final LoadStatus status;
  final List<Appointment> items;
  final int tab; // 0 upcoming, 1 completed, 2 cancelled
  final String? error;

  const AppointmentsState({
    this.status = LoadStatus.loading,
    this.items = const [],
    this.tab = 0,
    this.error,
  });

  int get upcomingCount => items.where((a) => a.isUpcoming).length;

  List<Appointment> get visible => items.where((a) {
        switch (tab) {
          case 0:
            return a.isUpcoming;
          case 1:
            return a.status == AppointmentStatus.completed;
          default:
            return a.status == AppointmentStatus.cancelled;
        }
      }).toList();

  AppointmentsState copyWith({LoadStatus? status, List<Appointment>? items, int? tab, String? error}) =>
      AppointmentsState(
        status: status ?? this.status,
        items: items ?? this.items,
        tab: tab ?? this.tab,
        error: error,
      );

  @override
  List<Object?> get props => [status, items, tab, error];
}

class AppointmentsCubit extends Cubit<AppointmentsState> {
  AppointmentsCubit(this._repo) : super(const AppointmentsState());
  final MapssRepository _repo;

  /// [silent] refreshes in the background: no spinner, and a failure keeps
  /// the list that is already on screen.
  Future<void> load({bool silent = false}) async {
    if (!silent || state.items.isEmpty) emit(state.copyWith(status: LoadStatus.loading));
    try {
      final items = await _repo.getAppointments();
      emit(state.copyWith(status: LoadStatus.loaded, items: items));
    } on AppException catch (e) {
      _fail(e.message, silent);
    } catch (e, s) {
      AppLog.error(e, s, 'appointments load');
      _fail('Something went wrong', silent);
    }
  }

  void _fail(String message, bool silent) {
    if (silent && state.items.isNotEmpty) {
      emit(state.copyWith(status: LoadStatus.loaded));
    } else {
      emit(state.copyWith(status: LoadStatus.failure, error: message));
    }
  }

  void selectTab(int i) => emit(state.copyWith(tab: i));

  /// Cancels an appointment. Returns null on success or an error message.
  Future<String?> cancel(String id) async {
    try {
      await _repo.cancelAppointment(id);
      emit(state.copyWith(
        items: [
          for (final a in state.items)
            a.id == id ? a.copyWith(status: AppointmentStatus.cancelled) : a
        ],
      ));
      return null;
    } on AppException catch (e) {
      return e.message;
    } catch (e, s) {
      AppLog.error(e, s, 'cancel appointment');
      return 'Something went wrong';
    }
  }

  /// Forget everything (called on sign-out).
  void reset() => emit(const AppointmentsState());
}
