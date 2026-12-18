import 'package:flutter/material.dart' hide Text;
import '../../widgets/tr_text.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import '../../core/theme.dart';
import '../../data/models/app_notification.dart';
import '../../logic/load_status.dart';
import '../../logic/notifications/notifications_cubit.dart';
import '../../widgets/state_views.dart';

String _ago(DateTime t) {
  final d = DateTime.now().difference(t);
  if (d.inMinutes < 1) return 'Just now';
  if (d.inMinutes < 60) return '${d.inMinutes} min ago';
  if (d.inHours < 24) return '${d.inHours} h ago';
  return '${d.inDays} d ago';
}

class NotificationsScreen extends StatefulWidget {
  const NotificationsScreen({super.key});
  @override
  State<NotificationsScreen> createState() => _NotificationsScreenState();
}

class _NotificationsScreenState extends State<NotificationsScreen> {
  late final NotificationsCubit _cubit = context.read<NotificationsCubit>();

  @override
  void initState() {
    super.initState();
    _cubit.load(silent: true);
  }

  @override
  void dispose() {
    // New items stay highlighted while the screen is open, and are marked
    // as read when the user leaves it.
    _cubit.markAllRead();
    super.dispose();
  }

  Widget _tile(AppNotification n) => Container(
        margin: const EdgeInsets.only(bottom: 12),
        padding: const EdgeInsets.all(16),
        decoration: BoxDecoration(
          color: n.read ? Colors.white : const Color(0xFFEAF4FC),
          borderRadius: BorderRadius.circular(20),
          border: Border.all(color: n.read ? kBorder : const Color(0xFFCFE6F7)),
        ),
        child: Row(crossAxisAlignment: CrossAxisAlignment.start, children: [
          Container(
            width: 42,
            height: 42,
            decoration: BoxDecoration(
                color: kPrimary.withValues(alpha: .1), borderRadius: BorderRadius.circular(14)),
            child: const Icon(Icons.notifications_none, color: kPrimary),
          ),
          const SizedBox(width: 14),
          Expanded(
            child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
              Text(n.title,
                  style: TextStyle(
                      color: kNavy,
                      fontSize: 16,
                      fontWeight: n.read ? FontWeight.w700 : FontWeight.w900)),
              const SizedBox(height: 4),
              Text(n.body, style: const TextStyle(color: kGrey, height: 1.4)),
              const SizedBox(height: 6),
              Text(_ago(n.time), style: const TextStyle(color: kGrey, fontSize: 12)),
            ]),
          ),
          if (!n.read)
            Container(
                margin: const EdgeInsets.only(top: 6),
                width: 9,
                height: 9,
                decoration: const BoxDecoration(color: kOrange, shape: BoxShape.circle)),
        ]),
      );

  @override
  Widget build(BuildContext context) => Scaffold(
        backgroundColor: Colors.white,
        appBar: AppBar(
          backgroundColor: Colors.white,
          elevation: 0,
          foregroundColor: kNavy,
          title: const Text('Notifications',
              style: TextStyle(color: kNavy, fontWeight: FontWeight.w800)),
        ),
        body: SafeArea(
          child: BlocBuilder<NotificationsCubit, NotificationsState>(
            builder: (context, s) => RefreshIndicator(
              onRefresh: () => _cubit.load(silent: true),
              child: ListView(
                physics: const AlwaysScrollableScrollPhysics(),
                padding: const EdgeInsets.all(16),
                children: [
                  if (s.status == LoadStatus.loading) const LoadingView(),
                  if (s.status == LoadStatus.failure)
                    ErrorView(
                        message: s.error ?? 'Something went wrong',
                        onRetry: () => _cubit.load()),
                  if (s.status == LoadStatus.loaded && s.items.isEmpty)
                    const EmptyView('No notifications yet'),
                  if (s.status == LoadStatus.loaded) ...s.items.map(_tile),
                ],
              ),
            ),
          ),
        ),
      );
}
