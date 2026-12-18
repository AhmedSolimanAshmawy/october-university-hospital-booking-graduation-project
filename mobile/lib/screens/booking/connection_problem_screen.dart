import 'dart:async';
import 'package:flutter/material.dart' hide Text;
import '../../widgets/tr_text.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import '../../core/navigation.dart';
import '../../core/theme.dart';
import '../../core/ui.dart';
import '../../logic/booking/booking_bloc.dart';
import '../../widgets/buttons.dart';
import '../../widgets/result_scaffold.dart';
import '../../widgets/texts.dart';
import 'booking_success_screen.dart';

class ConnectionProblemScreen extends StatefulWidget {
  const ConnectionProblemScreen({super.key});
  @override
  State<ConnectionProblemScreen> createState() => _ConnectionProblemScreenState();
}

class _ConnectionProblemScreenState extends State<ConnectionProblemScreen> {
  static const _maxAutoChecks = 6;
  int seconds = 8;
  int _attempts = 1; // the first automatic check is already scheduled
  bool _gaveUp = false;
  Timer? timer;

  @override
  void initState() {
    super.initState();
    _startTimer();
  }

  void _startTimer() {
    timer?.cancel();
    seconds = 8;
    timer = Timer.periodic(const Duration(seconds: 1), (t) {
      if (!mounted) return t.cancel();
      if (seconds > 0) {
        setState(() => seconds--);
        if (seconds == 0) _check(); // automatic check
      }
    });
  }

  void _check() => context.read<BookingBloc>().add(const BookingStatusChecked());

  @override
  void dispose() {
    timer?.cancel();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) => BlocConsumer<BookingBloc, BookingState>(
        listenWhen: (p, c) => p.status != c.status && isTopRoute(context),
        listener: (context, s) {
          if (s.status == BookingStatus.confirmed) {
            pushReplace(context, const BookingSuccessScreen());
          } else if (s.status == BookingStatus.notFound) {
            showInfo(context, 'Not confirmed. You can safely try again.');
            Navigator.pop(context); // back to summary
          } else if (s.status == BookingStatus.unknown && !_gaveUp) {
            // still unknown → keep checking, but not forever
            if (_attempts < _maxAutoChecks) {
              _attempts++;
              _startTimer();
            } else {
              setState(() => _gaveUp = true);
            }
          }
        },
        builder: (context, s) {
          final checking = s.status == BookingStatus.checking;
          return ResultScaffold(
            icon: Icons.wifi_off_rounded,
            color: kPrimary,
            eyebrow: 'Connection problem',
            title: 'We could not confirm your booking',
            body: [
              const Sub(
                  'Please do not book again yet. We are checking whether your request went through, to avoid a duplicate booking.',
                  align: TextAlign.center),
              const SizedBox(height: 20),
              Container(
                padding: const EdgeInsets.all(18),
                decoration: BoxDecoration(
                    color: const Color(0xFFF3F4F6), borderRadius: BorderRadius.circular(20)),
                child: Column(children: [
                  const Text('Status unknown',
                      style: TextStyle(
                          color: kNavy, fontWeight: FontWeight.w800, fontSize: 17)),
                  const SizedBox(height: 6),
                  Text(
                      checking
                          ? 'Checking now…'
                          : (_gaveUp
                              ? 'We still could not confirm. Please check My appointments before trying again.'
                              : 'Checking automatically… 0:${seconds.toString().padLeft(2, '0')}'),
                      textAlign: TextAlign.center,
                      style: const TextStyle(color: kGrey)),
                  const SizedBox(height: 12),
                  const Text('If confirmed: you will see your reference number.',
                      textAlign: TextAlign.center,
                      style: TextStyle(color: kGrey, fontSize: 13)),
                  const Text('If not confirmed: you can safely try again.',
                      textAlign: TextAlign.center,
                      style: TextStyle(color: kGrey, fontSize: 13)),
                ]),
              ),
              const SizedBox(height: 24),
              PrimaryButton('Check booking status', loading: checking, onTap: _check),
              const SizedBox(height: 12),
              if (_gaveUp) ...[
                OutlineBtn('View my appointments', onTap: () => goHome(context, tab: 2)),
                const SizedBox(height: 12),
              ],
              OutlineBtn('Back to home', onTap: () => goHome(context)),
            ],
          );
        },
      );
}
