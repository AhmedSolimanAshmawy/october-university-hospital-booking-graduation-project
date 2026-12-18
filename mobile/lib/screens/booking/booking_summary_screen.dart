import 'package:flutter/material.dart' hide Text;
import '../../widgets/tr_text.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import '../../core/dates.dart';
import '../../core/navigation.dart';
import '../../core/theme.dart';
import '../../core/ui.dart';
import '../../logic/booking/booking_bloc.dart';
import '../../widgets/buttons.dart';
import '../../widgets/texts.dart';
import 'booking_success_screen.dart';
import 'connection_problem_screen.dart';
import 'slot_unavailable_screen.dart';

class BookingSummaryScreen extends StatelessWidget {
  const BookingSummaryScreen({super.key});

  Widget _row(String k, String v) => Padding(
        padding: const EdgeInsets.symmetric(vertical: 10),
        child: Row(children: [
          Text(k, style: const TextStyle(color: kGrey, fontSize: 15)),
          const Spacer(),
          Flexible(
            child: Text(v,
                textAlign: TextAlign.end,
                style: const TextStyle(
                    color: kNavy, fontWeight: FontWeight.w800, fontSize: 15)),
          ),
        ]),
      );

  @override
  Widget build(BuildContext context) => BlocConsumer<BookingBloc, BookingState>(
        // React only to the result of the request made from THIS screen.
        listenWhen: (p, c) =>
            p.status == BookingStatus.submitting &&
            c.status != BookingStatus.submitting &&
            isTopRoute(context),
        listener: (context, s) {
          switch (s.status) {
            case BookingStatus.confirmed:
              push(context, const BookingSuccessScreen());
            case BookingStatus.slotTaken:
              push(context, const SlotUnavailableScreen());
            case BookingStatus.unknown:
              push(context, const ConnectionProblemScreen());
            default:
              if (s.error != null) showError(context, s.error!);
          }
        },
        builder: (context, s) {
          final doctor = s.doctor;
          if (doctor == null || s.date == null) return const Scaffold();
          return Scaffold(
            appBar: AppBar(
              backgroundColor: Colors.white,
              surfaceTintColor: Colors.white,
              iconTheme: const IconThemeData(color: kNavy),
              title: const Text('Back', style: TextStyle(color: kGrey, fontSize: 16)),
            ),
            body: ListView(padding: const EdgeInsets.all(20), children: [
              const Eyebrow('Step 3 of 3'),
              const SizedBox(height: 10),
              H1(s.isRescheduling ? 'Reschedule summary' : 'Booking summary'),
              const SizedBox(height: 20),
              Container(
                padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 8),
                decoration: BoxDecoration(
                    color: Colors.white,
                    borderRadius: BorderRadius.circular(24),
                    border: Border.all(color: kBorder)),
                child: Column(children: [
                  _row('Specialty', doctor.title),
                  const Divider(height: 1),
                  _row('Doctor', doctor.name),
                  const Divider(height: 1),
                  _row('Day', summaryDay(s.date!)),
                  const Divider(height: 1),
                  _row('Period', s.periodLabel),
                  const Divider(height: 1),
                  _row('Time slot', s.timeLabel),
                ]),
              ),
              const SizedBox(height: 20),
              const Eyebrow('Fee and documents', color: kGrey),
              const SizedBox(height: 10),
              Container(
                padding: const EdgeInsets.all(18),
                decoration: BoxDecoration(
                    color: const Color(0xFFFFF7ED), borderRadius: BorderRadius.circular(20)),
                child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                  Row(children: [
                    const Text('Consultation fee',
                        style: TextStyle(color: kNavy, fontWeight: FontWeight.w700)),
                    const Spacer(),
                    Text(doctor.fee == null ? '—' : '${doctor.fee} EGP',
                        style: const TextStyle(
                            color: kOrange, fontWeight: FontWeight.w800)),
                  ]),
                  const SizedBox(height: 10),
                  const Text('Bring: national ID and previous medical reports.',
                      style: TextStyle(color: kGrey)),
                ]),
              ),
              const SizedBox(height: 24),
              PrimaryButton(s.isRescheduling ? 'Confirm new time' : 'Confirm booking',
                  loading: s.status == BookingStatus.submitting,
                  onTap: () => context.read<BookingBloc>().add(const BookingConfirmed())),
              const SizedBox(height: 12),
              OutlineBtn('Edit selections',
                  onTap: s.status == BookingStatus.submitting
                      ? null
                      : () => Navigator.pop(context)),
              const SizedBox(height: 8),
              Center(
                child: TextButton(
                    onPressed:
                        s.status == BookingStatus.submitting ? null : () => goHome(context),
                    child: const Text('Cancel booking',
                        style: TextStyle(color: Colors.red, fontWeight: FontWeight.w700))),
              ),
            ]),
          );
        },
      );
}
