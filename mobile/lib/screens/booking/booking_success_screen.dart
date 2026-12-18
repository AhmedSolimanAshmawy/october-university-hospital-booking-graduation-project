import 'package:flutter/material.dart' hide Text;
import '../../widgets/tr_text.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import '../../core/navigation.dart';
import '../../core/theme.dart';
import '../../logic/booking/booking_bloc.dart';
import '../../widgets/buttons.dart';
import '../../widgets/result_scaffold.dart';
import '../../widgets/texts.dart';

class BookingSuccessScreen extends StatelessWidget {
  const BookingSuccessScreen({super.key});

  Widget _row(String k, String v) => Padding(
        padding: const EdgeInsets.symmetric(vertical: 8),
        child: Row(children: [
          Text(k, style: const TextStyle(color: kGrey)),
          const Spacer(),
          Flexible(
              child: Text(v,
                  textAlign: TextAlign.end,
                  style: const TextStyle(color: kNavy, fontWeight: FontWeight.w800))),
        ]),
      );

  @override
  Widget build(BuildContext context) => BlocBuilder<BookingBloc, BookingState>(
        builder: (context, s) {
          final b = s.booking;
          return ResultScaffold(
            icon: Icons.check_circle_outline,
            color: kGreen,
            eyebrow: 'Confirmed',
            title: s.isRescheduling ? 'Appointment rescheduled' : 'Appointment booked',
            body: [
              if (b != null)
                Container(
                  padding: const EdgeInsets.all(18),
                  decoration: BoxDecoration(
                      color: Colors.white,
                      borderRadius: BorderRadius.circular(24),
                      border: Border.all(color: kBorder)),
                  child: Column(children: [
                    _row('Reference', b.reference),
                    _row('Doctor', b.doctorName),
                    _row('When', b.whenLabel),
                    _row('Where', b.place),
                  ]),
                ),
              const SizedBox(height: 16),
              const SecureNote('You will receive reminders in your notifications.'),
              const SizedBox(height: 24),
              PrimaryButton('View my appointments', onTap: () => goHome(context, tab: 2)),
              const SizedBox(height: 12),
              OutlineBtn('Back to home', onTap: () => goHome(context)),
            ],
          );
        },
      );
}
