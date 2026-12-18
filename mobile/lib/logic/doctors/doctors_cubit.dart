import 'package:equatable/equatable.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import '../../core/logger.dart';
import '../../data/models/doctor.dart';
import '../../data/repositories/mapss_repository.dart';
import '../load_status.dart';

class DoctorsState extends Equatable {
  final LoadStatus status;
  final List<Doctor> doctors;
  final String? error;
  const DoctorsState({this.status = LoadStatus.loading, this.doctors = const [], this.error});
  @override
  List<Object?> get props => [status, doctors, error];
}

class DoctorsCubit extends Cubit<DoctorsState> {
  DoctorsCubit(this._repo) : super(const DoctorsState());
  final MapssRepository _repo;
  int _request = 0;

  Future<void> load({String? specialtyId, required DateTime date}) async {
    final id = ++_request; // ignore replies of older requests (fast day switching)
    emit(const DoctorsState(status: LoadStatus.loading));
    try {
      final list = await _repo.getDoctors(specialtyId: specialtyId, date: date);
      if (id == _request) emit(DoctorsState(status: LoadStatus.loaded, doctors: list));
    } on AppException catch (e) {
      if (id == _request) emit(DoctorsState(status: LoadStatus.failure, error: e.message));
    } catch (e, s) {
      AppLog.error(e, s, 'doctors load');
      if (id == _request) {
        emit(const DoctorsState(status: LoadStatus.failure, error: 'Something went wrong'));
      }
    }
  }

  void reset() {
    _request++;
    emit(const DoctorsState());
  }
}
