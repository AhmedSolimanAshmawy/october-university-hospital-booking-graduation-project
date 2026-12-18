import 'package:equatable/equatable.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import '../../core/logger.dart';
import '../../data/models/patient.dart';
import '../../data/repositories/mapss_repository.dart';
import '../load_status.dart';

class ProfileState extends Equatable {
  final LoadStatus status;
  final Patient? patient;
  final String? error;
  const ProfileState({this.status = LoadStatus.loading, this.patient, this.error});
  @override
  List<Object?> get props => [status, patient, error];
}

class ProfileCubit extends Cubit<ProfileState> {
  ProfileCubit(this._repo) : super(const ProfileState());
  final MapssRepository _repo;

  Future<void> load({bool silent = false}) async {
    final hasData = state.patient != null;
    if (!silent || !hasData) emit(const ProfileState(status: LoadStatus.loading));
    try {
      emit(ProfileState(status: LoadStatus.loaded, patient: await _repo.getProfile()));
    } on AppException catch (e) {
      _fail(e.message, silent && hasData);
    } catch (e, s) {
      AppLog.error(e, s, 'profile load');
      _fail('Something went wrong', silent && hasData);
    }
  }

  void _fail(String message, bool keepData) => emit(keepData
      ? ProfileState(status: LoadStatus.loaded, patient: state.patient)
      : ProfileState(status: LoadStatus.failure, error: message));

  /// Saves every editable field. Returns null on success or an error message.
  Future<String?> update({
    required String name,
    required String email,
    required String mobile,
    required String gender,
    required DateTime birthDate,
    String bloodType = '',
  }) async {
    try {
      final p = await _repo.updateProfile(
          name: name,
          email: email,
          mobile: mobile,
          gender: gender,
          birthDate: birthDate,
          bloodType: bloodType);
      emit(ProfileState(status: LoadStatus.loaded, patient: p));
      return null;
    } on AppException catch (e) {
      return e.message;
    } catch (e, s) {
      AppLog.error(e, s, 'profile update');
      return 'Something went wrong';
    }
  }

  void reset() => emit(const ProfileState());
}
