import 'package:equatable/equatable.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import '../../core/dates.dart';
import '../../core/logger.dart';
import '../../data/models/appointment.dart';
import '../../data/models/doctor.dart';
import '../../data/models/patient.dart';
import '../../data/models/specialty.dart';
import '../../data/repositories/mapss_repository.dart';
import '../load_status.dart';

class HomeState extends Equatable {
  final LoadStatus status;
  final Patient? patient;
  final List<Specialty> specialties;
  final List<Doctor> topDoctors;
  final Appointment? next;
  final String? error;

  const HomeState({
    this.status = LoadStatus.loading,
    this.patient,
    this.specialties = const [],
    this.topDoctors = const [],
    this.next,
    this.error,
  });

  @override
  List<Object?> get props => [status, patient, specialties, topDoctors, next, error];
}

class HomeCubit extends Cubit<HomeState> {
  HomeCubit(this._repo) : super(const HomeState());
  final MapssRepository _repo;

  /// Optional pieces must not break the whole home screen.
  Future<T> _opt<T>(Future<T> f, T fallback) async {
    try {
      return await f;
    } catch (_) {
      return fallback;
    }
  }

  /// [silent] = refresh in the background (no spinner; failure keeps old data).
  Future<void> load({bool silent = false}) async {
    final hasData = state.status == LoadStatus.loaded;
    if (!silent || !hasData) emit(const HomeState(status: LoadStatus.loading));
    try {
      final today = nextDays(1).first;
      final r = await Future.wait<Object?>([
        _repo.getProfile(), // required
        _repo.getSpecialties(), // required
        _opt<List<Doctor>>(_repo.getDoctors(date: today), const []),
        _opt<List<Appointment>>(_repo.getAppointments(), const []),
      ]);
      final upcoming = (r[3] as List<Appointment>)
          .where((a) => a.isUpcoming && !a.date.isBefore(today))
          .toList()
        ..sort((a, b) => a.start.compareTo(b.start));
      final doctors = [...(r[2] as List<Doctor>)]
        ..sort((a, b) => b.rating.compareTo(a.rating));
      emit(HomeState(
        status: LoadStatus.loaded,
        patient: r[0] as Patient,
        specialties: r[1] as List<Specialty>,
        topDoctors: doctors.take(2).toList(),
        next: upcoming.isEmpty ? null : upcoming.first,
      ));
    } on AppException catch (e) {
      _fail(e.message, silent && hasData);
    } catch (e, s) {
      AppLog.error(e, s, 'home load');
      _fail('Something went wrong', silent && hasData);
    }
  }

  void _fail(String message, bool keepData) {
    if (keepData) {
      emit(HomeState(
        status: LoadStatus.loaded,
        patient: state.patient,
        specialties: state.specialties,
        topDoctors: state.topDoctors,
        next: state.next,
      ));
    } else {
      emit(HomeState(status: LoadStatus.failure, error: message));
    }
  }

  void reset() => emit(const HomeState());
}
