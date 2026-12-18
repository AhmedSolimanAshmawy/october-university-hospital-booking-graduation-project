import 'package:flutter/material.dart' hide Text;
import '../../widgets/tr_text.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import '../../core/dates.dart';
import '../../core/l10n/tr.dart';
import '../../core/navigation.dart';
import '../../core/theme.dart';
import '../../data/models/appointment.dart';
import '../../logic/appointments/appointments_cubit.dart';
import '../../logic/load_status.dart';
import '../../widgets/avatar.dart';
import '../../widgets/state_views.dart';
import 'appointment_actions.dart';
import 'appointment_details_screen.dart';

class AppointmentsTab extends StatefulWidget {
  /// Opens the Clinics tab so the user can pick a specialty to book.
  final VoidCallback onBookNew;
  const AppointmentsTab({super.key, required this.onBookNew});
  @override
  State<AppointmentsTab> createState() => _AppointmentsTabState();
}

class _AppointmentsTabState extends State<AppointmentsTab> {
  @override
  void initState() {
    super.initState();
    context.read<AppointmentsCubit>().load();
  }

  Widget _tabBtn(AppointmentsState s, int i, String t, {int? badge}) => Expanded(
        child: GestureDetector(
          onTap: () => context.read<AppointmentsCubit>().selectTab(i),
          child: Container(
            padding: const EdgeInsets.symmetric(vertical: 14),
            decoration: BoxDecoration(
                color: s.tab == i ? Colors.white : Colors.transparent,
                borderRadius: BorderRadius.circular(20)),
            child: Row(mainAxisAlignment: MainAxisAlignment.center, children: [
              Text(t,
                  style: TextStyle(
                      color: s.tab == i ? kPrimary : kGrey, fontWeight: FontWeight.w800)),
              if (badge != null && badge > 0) ...[
                const SizedBox(width: 6),
                Container(
                    padding: const EdgeInsets.symmetric(horizontal: 7, vertical: 2),
                    decoration: BoxDecoration(
                        color: kPrimary, borderRadius: BorderRadius.circular(10)),
                    child: Text('$badge',
                        style: const TextStyle(color: Colors.white, fontSize: 12))),
              ]
            ]),
          ),
        ),
      );

  Widget _card(Appointment a) {
    final isFollowUp = a.status == AppointmentStatus.followUp;
    final accent = switch (a.status) {
      AppointmentStatus.followUp => kSky,
      AppointmentStatus.cancelled => Colors.red,
      AppointmentStatus.completed => kGrey,
      _ => kPrimary,
    };
    final label = switch (a.status) {
      AppointmentStatus.followUp => 'FOLLOW-UP',
      AppointmentStatus.cancelled => 'CANCELLED',
      AppointmentStatus.completed => 'COMPLETED',
      _ => 'CONFIRMED',
    };
    final statusColor = isFollowUp ? kSky : (a.status == AppointmentStatus.confirmed ? kGreen : accent);
    final showActions = a.isUpcoming;

    return GestureDetector(
      onTap: () => _openDetails(a),
      child: Container(
      margin: const EdgeInsets.only(bottom: 16),
      decoration: BoxDecoration(
          color: Colors.white,
          borderRadius: BorderRadius.circular(26),
          border: Border.all(color: kBorder)),
      clipBehavior: Clip.antiAlias,
      child: IntrinsicHeight(
        child: Row(children: [
          Container(width: 6, color: accent),
          Expanded(
            child: Padding(
              padding: const EdgeInsets.all(16),
              child: Column(children: [
                Row(children: [
                  Column(children: [
                    Text(a.time,
                        style: const TextStyle(
                            color: kNavy, fontSize: 22, fontWeight: FontWeight.w900)),
                    Text(a.ampm, style: const TextStyle(color: kGrey)),
                  ]),
                  const SizedBox(width: 14),
                  Avatar(a.doctor.initials, size: 62, color: a.doctor.color),
                  const SizedBox(width: 12),
                  Expanded(
                    child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                      Text(label,
                          style: TextStyle(
                              color: statusColor,
                              fontSize: 11,
                              fontWeight: FontWeight.w800,
                              letterSpacing: 1.3)),
                      Text(a.doctor.name,
                          style: const TextStyle(
                              color: kNavy, fontSize: 17, fontWeight: FontWeight.w800)),
                      Text('${a.specialtyName} · ${a.clinic}',
                          style: const TextStyle(color: kGrey)),
                    ]),
                  ),
                  PopupMenuButton<String>(
                    tooltip: context.tr('More'),
                    icon: const Icon(Icons.more_vert, color: kGrey),
                    onSelected: (v) {
                      if (v == 'details') _openDetails(a);
                      if (v == 'cancel') cancelAppointmentFlow(context, a);
                    },
                    itemBuilder: (_) => [
                      const PopupMenuItem(value: 'details', child: Text('View details')),
                      if (a.isUpcoming)
                        const PopupMenuItem(
                            value: 'cancel',
                            child: Text('Cancel appointment',
                                style: TextStyle(color: Colors.red))),
                    ],
                  ),
                ]),
                if (showActions) ...[
                  const SizedBox(height: 14),
                  AppointmentActions(a),
                ],
              ]),
            ),
          ),
        ]),
      ),
    ));
  }

  void _openDetails(Appointment a) =>
      push(context, AppointmentDetailsScreen(appointment: a));

  List<Widget> _grouped(List<Appointment> items) {
    final out = <Widget>[];
    DateTime? last;
    for (final a in items) {
      if (last == null || !isSameDay(last, a.date)) {
        out.add(Padding(
          padding: const EdgeInsets.only(bottom: 12),
          child: Text(listDay(a.date),
              style: const TextStyle(
                  color: kGrey, fontWeight: FontWeight.w800, letterSpacing: 1.2)),
        ));
        last = a.date;
      }
      out.add(_card(a));
    }
    return out;
  }

  @override
  Widget build(BuildContext context) => Scaffold(
        backgroundColor: Colors.white,
        floatingActionButton: FloatingActionButton.extended(
          backgroundColor: kOrange,
          foregroundColor: Colors.white,
          onPressed: widget.onBookNew,
          icon: const Icon(Icons.calendar_month_outlined),
          label: const Text('Book new appointment',
              style: TextStyle(fontWeight: FontWeight.w800)),
        ),
        body: SafeArea(
          child: BlocBuilder<AppointmentsCubit, AppointmentsState>(
            builder: (context, s) => RefreshIndicator(
              onRefresh: () => context.read<AppointmentsCubit>().load(silent: true),
              child: ListView(
                  physics: const AlwaysScrollableScrollPhysics(),
                  padding: const EdgeInsets.all(16),
                  children: [
              const Row(children: [
                Text('MAPSS',
                    style: TextStyle(
                        color: kNavy, fontSize: 26, fontWeight: FontWeight.w900, letterSpacing: 2)),
                SizedBox(width: 20),
                Text('My Appointments',
                    style: TextStyle(color: kNavy, fontSize: 19, fontWeight: FontWeight.w800)),
                Spacer(),
                Icon(Icons.calendar_today_outlined, color: kNavy),
              ]),
              const SizedBox(height: 24),
              Container(
                padding: const EdgeInsets.all(6),
                decoration: BoxDecoration(
                    color: const Color(0xFFF1F3F5), borderRadius: BorderRadius.circular(24)),
                child: Row(children: [
                  _tabBtn(s, 0, 'Upcoming', badge: s.upcomingCount),
                  _tabBtn(s, 1, 'Completed'),
                  _tabBtn(s, 2, 'Cancelled'),
                ]),
              ),
              const SizedBox(height: 22),
              if (s.status == LoadStatus.loading) const LoadingView(),
              if (s.status == LoadStatus.failure)
                ErrorView(
                    message: s.error ?? 'Something went wrong',
                    onRetry: () => context.read<AppointmentsCubit>().load()),
              if (s.status == LoadStatus.loaded && s.visible.isEmpty)
                const EmptyView('No appointments here yet'),
              if (s.status == LoadStatus.loaded) ..._grouped(s.visible),
              const SizedBox(height: 80),
            ])),
          ),
        ),
      );
}
