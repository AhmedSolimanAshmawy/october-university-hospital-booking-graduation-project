import 'package:equatable/equatable.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import '../../core/logger.dart';
import '../../data/models/app_notification.dart';
import '../../data/repositories/mapss_repository.dart';
import '../load_status.dart';

class NotificationsState extends Equatable {
  final LoadStatus status;
  final List<AppNotification> items;
  final String? error;
  const NotificationsState(
      {this.status = LoadStatus.loading, this.items = const [], this.error});

  int get unread => items.where((n) => !n.read).length;

  @override
  List<Object?> get props => [status, items, error];
}

class NotificationsCubit extends Cubit<NotificationsState> {
  NotificationsCubit(this._repo) : super(const NotificationsState());
  final MapssRepository _repo;

  Future<void> load({bool silent = false}) async {
    if (!silent || state.items.isEmpty) emit(const NotificationsState());
    try {
      final items = [...await _repo.getNotifications()]
        ..sort((a, b) => b.time.compareTo(a.time));
      emit(NotificationsState(status: LoadStatus.loaded, items: items));
    } on AppException catch (e) {
      _fail(e.message, silent);
    } catch (e, s) {
      AppLog.error(e, s, 'notifications load');
      _fail('Something went wrong', silent);
    }
  }

  void _fail(String message, bool silent) => emit(silent && state.items.isNotEmpty
      ? NotificationsState(status: LoadStatus.loaded, items: state.items)
      : NotificationsState(status: LoadStatus.failure, error: message));

  Future<void> markAllRead() async {
    if (state.unread == 0) return;
    emit(NotificationsState(
      status: LoadStatus.loaded,
      items: [for (final n in state.items) n.copyWith(read: true)],
    ));
    try {
      await _repo.markNotificationsRead();
    } catch (_) {
      load(silent: true); // resync with the server
    }
  }

  void reset() => emit(const NotificationsState());
}
