import 'package:flutter/material.dart' hide Text;
import '../../widgets/tr_text.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import '../../core/dates.dart';
import '../../core/navigation.dart';
import '../../core/theme.dart';
import '../../data/models/specialty.dart';
import '../../logic/home/home_cubit.dart';
import '../../logic/load_status.dart';
import '../../logic/notifications/notifications_cubit.dart';
import '../../widgets/avatar.dart';
import '../../widgets/doctor_card.dart';
import '../../widgets/lang_toggle.dart';
import '../../widgets/logo.dart';
import '../../widgets/specialty_style.dart';
import '../../widgets/state_views.dart';
import '../../widgets/texts.dart';
import '../booking/doctor_slots_screen.dart';
import '../booking/doctors_screen.dart';
import '../appointments/appointment_details_screen.dart';
import '../notifications/notifications_screen.dart';
import '../search/search_screen.dart';
import '../../core/config.dart';

class HomeTab extends StatefulWidget {
  final VoidCallback onSeeClinics;
  const HomeTab({super.key, required this.onSeeClinics});
  @override
  State<HomeTab> createState() => _HomeTabState();
}

class _HomeTabState extends State<HomeTab> {
  @override
  void initState() {
    super.initState();
    context.read<HomeCubit>().load();
    context.read<NotificationsCubit>().load(silent: true);
  }

  Future<void> _refresh() => Future.wait<void>([
        context.read<HomeCubit>().load(silent: true),
        context.read<NotificationsCubit>().load(silent: true),
      ]);

  String get _greeting {
    final h = DateTime.now().hour;
    return h < 12 ? 'Good morning,' : (h < 17 ? 'Good afternoon,' : 'Good evening,');
  }

  void _openSpecialty(Specialty s) => push(context, DoctorsScreen(specialty: s));

  @override
  Widget build(BuildContext context) => SafeArea(
        child: BlocBuilder<HomeCubit, HomeState>(
          builder: (context, s) {
            final patient = s.patient;
            return RefreshIndicator(
              onRefresh: _refresh,
              child: ListView(physics: const AlwaysScrollableScrollPhysics(), children: [
              Padding(
                padding: const EdgeInsets.fromLTRB(20, 12, 20, 0),
                child: Row(children: [
                  const Logo(size: 48),
                  const SizedBox(width: 14),
                  const Text('MAPSS',
                      style: TextStyle(
                          color: kNavy, fontSize: 26, fontWeight: FontWeight.w900, letterSpacing: 2)),
                  const Spacer(),
                  const LangToggle(),
                  const SizedBox(width: 8),
                  if (kPatientNotificationsSupported)
                  BlocBuilder<NotificationsCubit, NotificationsState>(
                    buildWhen: (p, c) => p.unread != c.unread,
                    builder: (context, n) => Semantics(
                      button: true,
                      label: 'Notifications',
                      child: GestureDetector(
                        behavior: HitTestBehavior.opaque,
                        onTap: () => push(context, const NotificationsScreen()),
                        child: Padding(
                          padding: const EdgeInsets.all(8),
                          child: Stack(children: [
                            const Icon(Icons.notifications_none, size: 28, color: kNavy),
                            if (n.unread > 0)
                              Positioned(
                                  right: 2,
                                  top: 2,
                                  child: Container(
                                      width: 9,
                                      height: 9,
                                      decoration: const BoxDecoration(
                                          color: kOrange, shape: BoxShape.circle))),
                          ]),
                        ),
                      ),
                    ),
                  ),
                ]),
              ),
              Padding(
                padding: const EdgeInsets.fromLTRB(20, 20, 20, 0),
                child: Row(children: [
                  Expanded(
                    child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                      Text(_greeting, style: const TextStyle(color: kGrey, fontSize: 17)),
                      const SizedBox(height: 4),
                      Text(patient?.name ?? '…',
                          style: const TextStyle(color: kNavy, fontSize: 30)),
                    ]),
                  ),
                  if (patient != null) Avatar(patient.initials, size: 60, color: kSky),
                ]),
              ),
              Padding(
                padding: const EdgeInsets.all(20),
                child: GestureDetector(
                  behavior: HitTestBehavior.opaque,
                  onTap: () => push(context, const SearchScreen()),
                  child: Container(
                  padding: const EdgeInsets.fromLTRB(20, 8, 8, 8),
                  decoration: BoxDecoration(
                    color: Colors.white,
                    borderRadius: BorderRadius.circular(26),
                    boxShadow: [BoxShadow(color: Colors.black.withValues(alpha: .06), blurRadius: 18)],
                  ),
                  child: Row(children: [
                    const Icon(Icons.search, color: Color(0xFF9CA3AF)),
                    const SizedBox(width: 12),
                    const Expanded(
                        child: Text('Search doctors, clinics...',
                            style: TextStyle(color: Color(0xFF9CA3AF), fontSize: 16))),
                    Container(
                        padding: const EdgeInsets.all(12),
                        decoration: BoxDecoration(
                            color: const Color(0xFFEAF4FC),
                            borderRadius: BorderRadius.circular(16)),
                        child: const Icon(Icons.tune, color: kPrimary)),
                  ]),
                )),
              ),
              if (s.status == LoadStatus.loading) const LoadingView(),
              if (s.status == LoadStatus.failure)
                ErrorView(
                    message: s.error ?? 'Something went wrong',
                    onRetry: () => context.read<HomeCubit>().load()),
              if (s.status == LoadStatus.loaded) ...[
                SectionTitle('Specialties', onSeeAll: widget.onSeeClinics),
                Padding(
                  padding: const EdgeInsets.symmetric(horizontal: 12),
                  child: Row(
                    children: s.specialties
                        .take(4)
                        .map((sp) => Expanded(
                              child: GestureDetector(
                                onTap: () => _openSpecialty(sp),
                                child: Column(children: [
                                  Container(
                                    width: 64,
                                    height: 64,
                                    decoration: BoxDecoration(
                                        color: sp.color.withValues(alpha: .1),
                                        borderRadius: BorderRadius.circular(20)),
                                    child: Icon(sp.icon, color: sp.color),
                                  ),
                                  const SizedBox(height: 10),
                                  Text(sp.shortName,
                                      style: const TextStyle(
                                          color: kNavy, fontWeight: FontWeight.w800, fontSize: 13)),
                                  if (sp.doctorsCount > 0)
                                    Text('${sp.doctorsCount} doctors',
                                        style: const TextStyle(color: kGrey, fontSize: 12)),
                                ]),
                              ),
                            ))
                        .toList(),
                  ),
                ),
                const SectionTitle('Upcoming appointment'),
                Padding(
                  padding: const EdgeInsets.symmetric(horizontal: 20),
                  child: s.next == null
                      ? Container(
                          padding: const EdgeInsets.all(24),
                          alignment: Alignment.center,
                          decoration: BoxDecoration(
                              color: kBg, borderRadius: BorderRadius.circular(24)),
                          child: const Text('No upcoming appointments',
                              style: TextStyle(color: kGrey)))
                      : _UpcomingCard(
                          day: s.next!.date.day.toString(),
                          month: monthShort(s.next!.date),
                          doctor: s.next!.doctor.name,
                          place: '${s.next!.specialtyName} · ${s.next!.clinic}',
                          time: '${s.next!.time} ${s.next!.ampm}',
                          status: s.next!.status.name == 'followUp' ? 'FOLLOW-UP' : 'CONFIRMED',
                          onTap: () => push(
                              context, AppointmentDetailsScreen(appointment: s.next!)),
                        ),
                ),
                SectionTitle('Top doctors',
                    onSeeAll: () => push(context, const SearchScreen())),
                ...s.topDoctors.map((d) => Padding(
                      padding: const EdgeInsets.fromLTRB(20, 0, 20, 12),
                      child: DoctorCard(d,
                          onTap: () => push(
                              context, DoctorSlotsScreen(doctor: d, date: nextDays(1).first))),
                    )),
              ],
              const SizedBox(height: 20),
            ]));
          },
        ),
      );
}

class _UpcomingCard extends StatelessWidget {
  final String day, month, doctor, place, time, status;
  final VoidCallback onTap;
  const _UpcomingCard({
    required this.onTap,
    required this.day,
    required this.month,
    required this.doctor,
    required this.place,
    required this.time,
    required this.status,
  });

  @override
  Widget build(BuildContext context) => GestureDetector(
        onTap: onTap,
        child: Container(
        padding: const EdgeInsets.all(18),
        decoration: BoxDecoration(
          gradient: const LinearGradient(colors: [Color(0xFF0B3A6B), Color(0xFF14548F)]),
          borderRadius: BorderRadius.circular(30),
        ),
        child: Row(children: [
          Container(
            width: 74,
            padding: const EdgeInsets.symmetric(vertical: 14),
            decoration: BoxDecoration(
                color: Colors.white12, borderRadius: BorderRadius.circular(20)),
            child: Column(children: [
              Text(day,
                  style: const TextStyle(
                      color: Colors.white, fontSize: 30, fontWeight: FontWeight.w800)),
              Text(month, style: const TextStyle(color: Colors.white60, letterSpacing: 1)),
            ]),
          ),
          const SizedBox(width: 16),
          Expanded(
            child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
              Text(status,
                  style: const TextStyle(
                      color: Color(0xFF7EE0A5),
                      fontSize: 11,
                      fontWeight: FontWeight.w800,
                      letterSpacing: 1.4)),
              const SizedBox(height: 4),
              Text(doctor,
                  style: const TextStyle(
                      color: Colors.white, fontSize: 19, fontWeight: FontWeight.w800)),
              const SizedBox(height: 4),
              Text(place, style: const TextStyle(color: Colors.white60)),
              const SizedBox(height: 6),
              Row(children: [
                const Icon(Icons.access_time, color: Colors.white, size: 18),
                const SizedBox(width: 6),
                Text(time, style: const TextStyle(color: Colors.white)),
              ]),
            ]),
          ),
          const Icon(Icons.chevron_right, color: Colors.white),
        ]),
      ));
}
