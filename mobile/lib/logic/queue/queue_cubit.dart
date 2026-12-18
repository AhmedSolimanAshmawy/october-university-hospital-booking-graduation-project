import 'dart:async';
import 'package:equatable/equatable.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import '../../core/config.dart';
import '../../core/logger.dart';
import '../../data/models/queue_info.dart';
import '../../data/repositories/mapss_repository.dart';
import '../load_status.dart';

class QueueState extends Equatable {
  final LoadStatus status;
  final QueueInfo? info;
  final String? error;

  /// true when the last refresh failed and [info] is older data.
  final bool stale;
  const QueueState(
      {this.status = LoadStatus.loading, this.info, this.error, this.stale = false});
  @override
  List<Object?> get props => [status, info, error, stale];
}

/// Polls the queue every [kQueuePollSeconds] while the Queue screen is open
/// and the app is in the foreground. Requests never overlap.
class QueueCubit extends Cubit<QueueState> {
  QueueCubit(this._repo) : super(const QueueState());
  final MapssRepository _repo;
  Timer? _timer;
  String? _id;
  bool _inFlight = false;

  Future<void> start(String appointmentId) async {
    stop();
    _id = appointmentId;
    emit(const QueueState(status: LoadStatus.loading));
    await _fetch(silent: false);
    if (isClosed || _id != appointmentId) return;
    _startTimer();
  }

  void _startTimer() {
    _timer?.cancel();
    _timer = Timer.periodic(
        const Duration(seconds: kQueuePollSeconds), (_) => _fetch(silent: true));
  }

  /// Stops polling (screen closed or app in background).
  void stop() {
    _timer?.cancel();
    _timer = null;
  }

  /// Called when the app returns to the foreground.
  void resume() {
    if (_id != null && _timer == null && !isClosed) {
      _fetch(silent: true);
      _startTimer();
    }
  }

  Future<void> _fetch({required bool silent}) async {
    final id = _id;
    if (id == null || _inFlight || isClosed) return;
    _inFlight = true;
    try {
      final info = await _repo.getQueue(id);
      if (!isClosed && _id == id) emit(QueueState(status: LoadStatus.loaded, info: info));
    } on AppException catch (e) {
      _fail(e.message, silent);
    } catch (e, s) {
      AppLog.error(e, s, 'queue poll');
      _fail('Something went wrong', silent);
    } finally {
      _inFlight = false;
    }
  }

  void _fail(String message, bool silent) {
    if (isClosed) return;
    if (state.info != null) {
      emit(QueueState(status: LoadStatus.loaded, info: state.info, stale: true));
    } else if (!silent) {
      emit(QueueState(status: LoadStatus.failure, error: message));
    }
  }

  void reset() {
    stop();
    _id = null;
    emit(const QueueState());
  }

  @override
  Future<void> close() {
    stop();
    return super.close();
  }
}
