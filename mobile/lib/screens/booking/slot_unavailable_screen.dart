import 'package:flutter/material.dart' hide Text;
import '../../widgets/tr_text.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import '../../core/navigation.dart';
import '../../core/theme.dart';
import '../../logic/booking/booking_bloc.dart';
import '../../widgets/buttons.dart';
import '../../widgets/result_scaffold.dart';
import '../../widgets/texts.dart';

class SlotUnavailableScreen extends StatelessWidget {
  const SlotUnavailableScreen({super.key});

  @override
  Widget build(BuildContext context) => BlocBuilder<BookingBloc, BookingState>(
        builder: (context, s) => ResultScaffold(
          icon: Icons.timer_off_outlined,
          color: kOrange,
          eyebrow: 'Slot unavailable',
          title: 'This time was just taken',
          body: [
            Sub(
                'Another patient booked ${s.timeLabel} with ${s.doctor?.name ?? 'the doctor'} while you were confirming. You were not charged.',
                align: TextAlign.center),
            const SizedBox(height: 24),
            if (s.nearest.isNotEmpty) ...[
              const Center(child: Eyebrow('Nearest times, same day', color: kGrey)),
              const SizedBox(height: 12),
              Row(
                  children: s.nearest
                      .map((t) => Expanded(
                            child: GestureDetector(
                              onTap: () {
                                // pick the new time and go back to the summary
                                context.read<BookingBloc>().add(BookingSlotSelected(t));
                                Navigator.pop(context);
                              },
                              child: Container(
                                margin: const EdgeInsets.symmetric(horizontal: 4),
                                padding: const EdgeInsets.symmetric(vertical: 16),
                                alignment: Alignment.center,
                                decoration: BoxDecoration(
                                    color: Colors.white,
                                    borderRadius: BorderRadius.circular(18),
                                    border: Border.all(color: kBorder)),
                                child: Text(t,
                                    style: const TextStyle(
                                        color: kNavy, fontWeight: FontWeight.w800)),
                              ),
                            ),
                          ))
                      .toList()),
              const SizedBox(height: 28),
            ],
            PrimaryButton('Choose another time', onTap: () {
              // back to the slots screen (pop this + summary)
              Navigator.pop(context);
              Navigator.pop(context);
            }),
            const SizedBox(height: 12),
            OutlineBtn('Back to home', onTap: () => goHome(context)),
          ],
        ),
      );
}
