import 'package:flutter/material.dart' hide Text;
import '../../widgets/tr_text.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import '../../core/dates.dart';
import '../../core/navigation.dart';
import '../../core/theme.dart';
import '../../core/ui.dart';
import '../../data/models/appointment.dart';
import '../../data/models/doctor.dart';
import '../../logic/booking/booking_bloc.dart';
import '../../widgets/avatar.dart';
import '../../widgets/buttons.dart';
import '../../widgets/day_chip.dart';
import '../../widgets/state_views.dart';
import '../../widgets/texts.dart';
import 'booking_summary_screen.dart';

class DoctorSlotsScreen extends StatefulWidget {
  final Doctor doctor;
  final DateTime date;

  /// Set when the user is moving an existing appointment.
  final Appointment? rescheduling;
  const DoctorSlotsScreen(
      {super.key, required this.doctor, required this.date, this.rescheduling});
  @override
  State<DoctorSlotsScreen> createState() => _DoctorSlotsScreenState();
}

class _DoctorSlotsScreenState extends State<DoctorSlotsScreen> {
  // a getter, so the day chips stay correct if the app is open past midnight
  List<DateTime> get days => nextDays(5);

  @override
  void initState() {
    super.initState();
    context.read<BookingBloc>().add(
        BookingStarted(widget.doctor, widget.date, rescheduling: widget.rescheduling));
  }

  @override
  Widget build(BuildContext context) {
    final bloc = context.read<BookingBloc>();
    return Scaffold(
      appBar: AppBar(
        backgroundColor: Colors.white,
        surfaceTintColor: Colors.white,
        iconTheme: const IconThemeData(color: kNavy),
        title: Text(widget.doctor.name,
            style: const TextStyle(color: kNavy, fontWeight: FontWeight.w800)),
      ),
      body: BlocConsumer<BookingBloc, BookingState>(
        listenWhen: (p, c) => c.error != null && p.error != c.error && isTopRoute(context),
        listener: (context, s) => showError(context, s.error!),
        builder: (context, s) => ListView(padding: const EdgeInsets.all(20), children: [
          Row(children: [
            Avatar(widget.doctor.initials, size: 64, color: widget.doctor.color),
            const SizedBox(width: 14),
            Expanded(
              child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                Text(widget.doctor.name,
                    style: const TextStyle(
                        color: kNavy, fontSize: 20, fontWeight: FontWeight.w800)),
                const SizedBox(height: 4),
                Text(widget.doctor.title, style: const TextStyle(color: kGrey)),
              ]),
            ),
          ]),
          if (widget.rescheduling != null) ...[
            const SizedBox(height: 16),
            Container(
              padding: const EdgeInsets.all(14),
              decoration: BoxDecoration(
                  color: const Color(0xFFFFF7ED), borderRadius: BorderRadius.circular(16)),
              child: Row(children: [
                const Icon(Icons.event_repeat, color: kOrange),
                const SizedBox(width: 10),
                Expanded(
                  child: Text(
                      'Rescheduling from ${summaryDay(widget.rescheduling!.date)}, ${widget.rescheduling!.time} ${widget.rescheduling!.ampm}',
                      style: const TextStyle(color: kNavy, fontWeight: FontWeight.w700)),
                ),
              ]),
            ),
          ],
          const SizedBox(height: 28),
          const Eyebrow('Choose day', color: kGrey),
          const SizedBox(height: 12),
          Row(
              children: days
                  .map((d) => DayChip(
                      isSameDay(d, DateTime.now()) ? 'Today' : weekdayShort(d),
                      '${d.day}',
                      s.date != null && isSameDay(s.date!, d),
                      () => bloc.add(BookingDateChanged(d))))
                  .toList()),
          const SizedBox(height: 24),
          const Eyebrow('Period', color: kGrey),
          const SizedBox(height: 12),
          Row(children: [
            for (final e in ['Morning', 'Evening'].asMap().entries)
              Expanded(
                child: GestureDetector(
                  onTap: () => bloc.add(BookingPeriodChanged(e.key)),
                  child: Container(
                    margin: const EdgeInsets.only(right: 8),
                    padding: const EdgeInsets.symmetric(vertical: 14),
                    alignment: Alignment.center,
                    decoration: BoxDecoration(
                        color: s.period == e.key ? const Color(0xFFEAF4FC) : Colors.white,
                        borderRadius: BorderRadius.circular(18),
                        border: Border.all(color: s.period == e.key ? kPrimary : kBorder)),
                    child: Text(e.value,
                        style: TextStyle(
                            color: s.period == e.key ? kPrimary : kGrey,
                            fontWeight: FontWeight.w800)),
                  ),
                ),
              ),
          ]),
          const SizedBox(height: 24),
          const Eyebrow('Available time slots', color: kGrey),
          const SizedBox(height: 12),
          if (s.slotsLoading)
            const LoadingView()
          else if (s.slots.isEmpty)
            const EmptyView('No free slots for this period')
          else
            Wrap(
              spacing: 12,
              runSpacing: 12,
              children: s.slots
                  .map((t) => GestureDetector(
                        onTap: () => bloc.add(BookingSlotSelected(t)),
                        child: Container(
                          width: (MediaQuery.of(context).size.width - 40 - 24) / 3,
                          padding: const EdgeInsets.symmetric(vertical: 16),
                          alignment: Alignment.center,
                          decoration: BoxDecoration(
                              color: s.selectedSlot == t ? kPrimary : Colors.white,
                              borderRadius: BorderRadius.circular(18),
                              border: Border.all(
                                  color: s.selectedSlot == t ? kPrimary : kBorder)),
                          child: Text(t,
                              style: TextStyle(
                                  color: s.selectedSlot == t ? Colors.white : kNavy,
                                  fontWeight: FontWeight.w800)),
                        ),
                      ))
                  .toList(),
            ),
          const SizedBox(height: 32),
          PrimaryButton('Continue',
              onTap: s.selectedSlot == null
                  ? null
                  : () => push(context, const BookingSummaryScreen())),
        ]),
      ),
    );
  }
}
