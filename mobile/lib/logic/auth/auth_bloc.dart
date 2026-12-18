import 'dart:async';
import 'package:equatable/equatable.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import '../../core/logger.dart';
import '../../data/repositories/mapss_repository.dart';

// ───── Events ─────
sealed class AuthEvent extends Equatable {
  const AuthEvent();
  @override
  List<Object?> get props => [];
}

class LoginSubmitted extends AuthEvent {
  final String identifier, password;
  final bool remember;
  const LoginSubmitted(this.identifier, this.password, {this.remember = false});
  @override
  List<Object?> get props => [identifier, password, remember];
}

/// Fired once from the splash screen: restores a saved session if any.
class SessionCheckRequested extends AuthEvent {
  const SessionCheckRequested();
}

class RegisterSubmitted extends AuthEvent {
  final String name, email, mobile, nationalId, gender, bloodType, password;
  final DateTime birthDate;
  const RegisterSubmitted({
    required this.name,
    required this.email,
    required this.mobile,
    required this.nationalId,
    required this.gender,
    required this.birthDate,
    this.bloodType = '',
    required this.password,
  });
  @override
  List<Object?> get props =>
      [name, email, mobile, nationalId, gender, birthDate, bloodType, password];
}

/// Forgot password: ask the server to send an OTP by SMS to [mobile].
/// (Also used by "Resend code" on the reset screen.)
class ResetCodeRequested extends AuthEvent {
  final String mobile;
  const ResetCodeRequested(this.mobile);
  @override
  List<Object?> get props => [mobile];
}

/// Forgot password step 2 (the last): the SMS [code] and the new password are
/// sent together; the server checks the code.
class PasswordResetSubmitted extends AuthEvent {
  final String mobile, code, password;
  const PasswordResetSubmitted(
      {required this.mobile, required this.code, required this.password});
  @override
  List<Object?> get props => [mobile, code, password];
}

class LogoutRequested extends AuthEvent {
  const LogoutRequested();
}

/// The server rejected the saved token (HTTP 401) while the user was signed in.
class SessionExpiredEvent extends AuthEvent {
  const SessionExpiredEvent();
}

// ───── State ─────
enum AuthStatus {
  idle,
  loading,
  loggedIn,
  resetCodeSent,
  passwordReset,
  loggedOut,
  sessionExpired,
  failure,
}

class AuthState extends Equatable {
  final AuthStatus status;
  final String? error, email, phone;
  const AuthState({this.status = AuthStatus.idle, this.error, this.email, this.phone});

  bool get isLoading => status == AuthStatus.loading;

  AuthState copyWith({AuthStatus? status, String? error, String? email, String? phone}) =>
      AuthState(
        status: status ?? this.status,
        error: error,
        email: email ?? this.email,
        phone: phone ?? this.phone,
      );

  @override
  List<Object?> get props => [status, error, email, phone];
}

// ───── Bloc ─────
class AuthBloc extends Bloc<AuthEvent, AuthState> {
  AuthBloc(this._repo) : super(const AuthState()) {
    _expiredSub = _repo.onSessionExpired.listen((_) => add(const SessionExpiredEvent()));

    on<LoginSubmitted>((e, emit) => _run(emit, () async {
          await _repo.login(
              identifier: e.identifier, password: e.password, remember: e.remember);
          return state.copyWith(status: AuthStatus.loggedIn);
        }));

    on<SessionCheckRequested>((e, emit) async {
      var ok = false;
      try {
        ok = await _repo.restoreSession();
      } catch (_) {}
      emit(AuthState(status: ok ? AuthStatus.loggedIn : AuthStatus.loggedOut));
    });

    on<RegisterSubmitted>((e, emit) => _run(emit, () async {
          // The backend has no registration OTP: register, then the repository
          // signs the new patient in.
          await _repo.register(
              name: e.name,
              email: e.email,
              mobile: e.mobile,
              nationalId: e.nationalId,
              gender: e.gender,
              birthDate: e.birthDate,
              bloodType: e.bloodType,
              password: e.password);
          return state.copyWith(status: AuthStatus.loggedIn);
        }));

    on<ResetCodeRequested>((e, emit) => _run(emit, () async {
          await _repo.requestPasswordReset(e.mobile);
          return state.copyWith(status: AuthStatus.resetCodeSent, phone: e.mobile);
        }));

    on<PasswordResetSubmitted>((e, emit) => _run(emit, () async {
          await _repo.resetPassword(
              mobile: e.mobile, code: e.code, newPassword: e.password);
          return state.copyWith(status: AuthStatus.passwordReset);
        }));

    on<LogoutRequested>((e, emit) async {
      try {
        await _repo.logout();
      } catch (_) {}
      emit(const AuthState(status: AuthStatus.loggedOut));
    });

    on<SessionExpiredEvent>((e, emit) {
      emit(const AuthState(
          status: AuthStatus.sessionExpired,
          error: 'Your session expired. Please sign in again.'));
    });
  }

  final MapssRepository _repo;
  late final StreamSubscription<void> _expiredSub;

  @override
  Future<void> close() {
    _expiredSub.cancel();
    return super.close();
  }

  Future<void> _run(Emitter<AuthState> emit, Future<AuthState> Function() action) async {
    emit(state.copyWith(status: AuthStatus.loading));
    try {
      emit(await action());
    } on AppException catch (ex) {
      emit(state.copyWith(status: AuthStatus.failure, error: ex.message));
    } catch (e, s) {
      AppLog.error(e, s, 'auth');
      emit(state.copyWith(status: AuthStatus.failure, error: 'Something went wrong'));
    }
  }
}
