import 'package:flutter/material.dart' hide Text;
import '../../widgets/tr_text.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import '../../core/theme.dart';
import '../../data/models/appointment.dart';
import '../../data/models/queue_info.dart';
import '../../logic/load_status.dart';
import '../../logic/queue/queue_cubit.dart';
import '../../widgets/avatar.dart';
import '../../widgets/state_views.dart';
import '../../widgets/texts.dart';

class QueueScreen extends StatefulWidget {
  final Appointment appointment;
  const QueueScreen({super.key, required this.appointment});
  @override
  State<QueueScreen> createState() => _QueueScreenState();
}

class _QueueScreenState extends State<QueueScreen> with WidgetsBindingObserver {
  late final QueueCubit _cubit;

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addObserver(this);
    _cubit = context.read<QueueCubit>()..start(widget.appointment.id);
  }

  @override
  void dispose() {
    WidgetsBinding.instance.removeObserver(this);
    _cubit.stop(); // stop polling when leaving the screen
    super.dispose();
  }

  /// No polling while the app is in the background.
  @override
  void didChangeAppLifecycleState(AppLifecycleState state) {
    if (state == AppLifecycleState.paused) _cubit.stop();
    if (state == AppLifecycleState.resumed) _cubit.resume();
  }

  Widget _ticket(QueueTicket t, int n) {
    final (label, c) = switch (t.status) {
      QueueStatus.inConsultation => ('In Consultation', kPrimary),
      QueueStatus.waiting => ('Waiting', const Color(0xFFD9611E)),
      QueueStatus.done => ('Done', kGreen),
    };
    return Container(
      padding: const EdgeInsets.all(16),
      decoration: const BoxDecoration(border: Border(bottom: BorderSide(color: kBorder))),
      child: Row(children: [
        Container(
            width: 46,
            height: 46,
            alignment: Alignment.center,
            decoration: BoxDecoration(
                color: const Color(0xFFF3F4F6), borderRadius: BorderRadius.circular(14)),
            child: Text('$n',
                style: const TextStyle(color: kGrey, fontWeight: FontWeight.w800))),
        const SizedBox(width: 14),
        Expanded(
          child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
            Text(t.id,
                style: const TextStyle(
                    color: kNavy, fontSize: 17, fontWeight: FontWeight.w800)),
            Text(t.note, style: const TextStyle(color: kGrey, fontSize: 13)),
          ]),
        ),
        Container(
          padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
          decoration: BoxDecoration(
              color: c.withValues(alpha: .1), borderRadius: BorderRadius.circular(16)),
          child: Row(mainAxisSize: MainAxisSize.min, children: [
            Icon(Icons.circle, size: 9, color: c),
            const SizedBox(width: 6),
            Text(label, style: TextStyle(color: c, fontWeight: FontWeight.w800, fontSize: 13)),
          ]),
        ),
      ]),
    );
  }

  Widget _stat(String l, String v) => Expanded(
        child: Column(children: [
          Text(l, style: const TextStyle(color: Colors.white60, fontSize: 13)),
          const SizedBox(height: 6),
          Text(v,
              style: const TextStyle(
                  color: Colors.white, fontSize: 19, fontWeight: FontWeight.w800)),
        ]),
      );

  Widget _content(QueueInfo q, bool stale) {
    final ahead = q.ahead;
    final room = q.room.split('·').last.trim();
    final progress = (q.isMyTurn || q.waiting == 0)
        ? 1.0
        : (1 - ahead / (q.waiting + 1)).clamp(0.05, 1.0);
    return ListView(padding: const EdgeInsets.all(16), children: [
      Row(children: [
        Avatar(widget.appointment.doctor.initials, size: 80, color: widget.appointment.doctor.color),
        const SizedBox(width: 14),
        Expanded(
          child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
            Eyebrow(q.clinicName),
            const SizedBox(height: 4),
            Text(q.doctorName,
                style: const TextStyle(
                    color: kNavy, fontSize: 21, fontWeight: FontWeight.w800)),
            const SizedBox(height: 4),
            Row(children: [
              const Icon(Icons.location_on_outlined, color: kGrey, size: 18),
              const SizedBox(width: 4),
              Flexible(child: Text(q.room, style: const TextStyle(color: kGrey))),
            ]),
          ]),
        ),
      ]),
      const SizedBox(height: 16),
      Container(
        padding: const EdgeInsets.all(22),
        decoration: BoxDecoration(
            color: const Color(0xFF0B3A6B), borderRadius: BorderRadius.circular(32)),
        child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
          Row(children: [
            const Text('YOUR QUEUE NUMBER',
                style: TextStyle(color: Colors.white60, letterSpacing: 1.5, fontSize: 12)),
            const Spacer(),
            Container(
              padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 6),
              decoration: BoxDecoration(
                  color: Colors.white10, borderRadius: BorderRadius.circular(14)),
              child: Row(children: [
                Icon(Icons.circle,
                    color: q.isMyTurn ? const Color(0xFF7EE0A5) : const Color(0xFFFFD6A5),
                    size: 8),
                const SizedBox(width: 6),
                Text(q.isMyTurn ? 'In Consultation' : 'Waiting',
                    style: TextStyle(
                        color:
                            q.isMyTurn ? const Color(0xFF7EE0A5) : const Color(0xFFFFD6A5),
                        fontWeight: FontWeight.w700)),
              ]),
            ),
          ]),
          const SizedBox(height: 8),
          Text(q.myTicket,
              style: const TextStyle(
                  color: Colors.white, fontSize: 48, fontWeight: FontWeight.w900)),
          const SizedBox(height: 18),
          Row(children: [
            SizedBox(
              width: 90,
              height: 90,
              child: Stack(alignment: Alignment.center, children: [
                SizedBox(
                  width: 90,
                  height: 90,
                  child: CircularProgressIndicator(
                      value: progress,
                      strokeWidth: 7,
                      color: const Color(0xFF5BB8E8),
                      backgroundColor: Colors.white12),
                ),
                Column(mainAxisSize: MainAxisSize.min, children: [
                  Text('${q.position}',
                      style: const TextStyle(
                          color: Colors.white, fontSize: 30, fontWeight: FontWeight.w800)),
                  const Text('position',
                      style: TextStyle(color: Colors.white60, fontSize: 12)),
                ]),
              ]),
            ),
            const SizedBox(width: 18),
            Expanded(
              child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                Text(q.isMyTurn ? "It's your turn" : "You're in the queue",
                    style: const TextStyle(color: Colors.white70, fontSize: 15)),
                const SizedBox(height: 4),
                Text(q.isMyTurn ? 'Please go to the clinic room' : 'About ${q.estimatedMinutes} minutes',
                    style: const TextStyle(
                        color: Colors.white, fontSize: 22, fontWeight: FontWeight.w800)),
                if (!q.isMyTurn) ...[
                  const SizedBox(height: 4),
                  const Text('Estimated wait · updates automatically',
                      style: TextStyle(color: Colors.white54, fontSize: 12)),
                ],
              ]),
            ),
          ]),
          const SizedBox(height: 18),
          ClipRRect(
            borderRadius: BorderRadius.circular(6),
            child: LinearProgressIndicator(
                value: progress,
                minHeight: 6,
                color: const Color(0xFF8ED0F2),
                backgroundColor: Colors.white12),
          ),
          const SizedBox(height: 18),
          Row(children: [
            _stat('Now serving', q.nowServing),
            _stat('Waiting', '${q.waiting}'),
            _stat('Average visit', '${q.averageVisitMinutes} min'),
          ]),
        ]),
      ),
      const SizedBox(height: 16),
      if (q.isMyTurn || ahead <= 2)
        Container(
          padding: const EdgeInsets.all(16),
          decoration: BoxDecoration(
              color: const Color(0xFFFFF3E6),
              borderRadius: BorderRadius.circular(22),
              border: Border.all(color: const Color(0xFFFFE0BD))),
          child: Row(children: [
            const CircleAvatar(
                radius: 28,
                backgroundColor: Colors.white,
                child: Icon(Icons.notifications_none, color: kOrange, size: 28)),
            const SizedBox(width: 14),
            Expanded(
              child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                Text(
                    q.isMyTurn
                        ? "It's your turn"
                        : (ahead == 0 ? 'You are next' : 'Your turn is approaching'),
                    style: const TextStyle(
                        color: kOrange, fontSize: 17, fontWeight: FontWeight.w800)),
                const SizedBox(height: 4),
                Text(
                    q.isMyTurn
                        ? 'Please go to $room.'
                        : (ahead == 0
                            ? 'Please stay near $room.'
                            : 'Please stay near $room. There ${ahead == 1 ? 'is 1 patient' : 'are $ahead patients'} ahead of you.'),
                    style: const TextStyle(color: Color(0xFF8A4B1B))),
              ]),
            ),
          ]),
        ),
      const SizedBox(height: 24),
      const Text('Live queue', style: TextStyle(fontSize: 24, color: kNavy)),
      const SizedBox(height: 6),
      Row(children: [
        Icon(Icons.circle, color: stale ? kOrange : kGreen, size: 9),
        const SizedBox(width: 6),
        Text(stale ? 'Connection lost. Retrying…' : 'Updated just now',
            style: TextStyle(color: stale ? kOrange : kGreen)),
        const Spacer(),
        Text('${q.tickets.length} active tickets', style: const TextStyle(color: kGrey)),
      ]),
      const SizedBox(height: 12),
      Container(
        decoration: BoxDecoration(
            color: Colors.white,
            borderRadius: BorderRadius.circular(24),
            border: Border.all(color: kBorder)),
        clipBehavior: Clip.antiAlias,
        child: Column(
            children: [for (var i = 0; i < q.tickets.length; i++) _ticket(q.tickets[i], i + 1)]),
      ),
    ]);
  }

  @override
  Widget build(BuildContext context) => Scaffold(
        backgroundColor: kBg,
        appBar: AppBar(
          backgroundColor: Colors.white,
          surfaceTintColor: Colors.white,
          centerTitle: true,
          iconTheme: const IconThemeData(color: kNavy),
          title: const Text('Clinic Queue',
              style: TextStyle(color: kNavy, fontWeight: FontWeight.w800)),
          actions: const [
            Icon(Icons.circle, color: kGreen, size: 12),
            SizedBox(width: 6),
            Text('LIVE', style: TextStyle(color: kGreen, fontWeight: FontWeight.w900)),
            SizedBox(width: 16),
          ],
        ),
        body: BlocBuilder<QueueCubit, QueueState>(
          builder: (context, s) {
            if (s.status == LoadStatus.failure) {
              return ErrorView(
                  message: s.error ?? 'Something went wrong',
                  onRetry: () => _cubit.start(widget.appointment.id));
            }
            if (s.info == null) return const LoadingView();
            return _content(s.info!, s.stale);
          },
        ),
      );
}
