import 'package:flutter/material.dart' hide Text;
import '../widgets/tr_text.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import '../core/navigation.dart';
import '../core/theme.dart';
import '../logic/auth/auth_bloc.dart';
import '../widgets/logo.dart';
import 'auth/login_screen.dart';

class SplashScreen extends StatefulWidget {
  const SplashScreen({super.key});
  @override
  State<SplashScreen> createState() => _SplashScreenState();
}

class _SplashScreenState extends State<SplashScreen> {
  @override
  void initState() {
    super.initState();
    _boot();
  }

  /// Shows the splash for at least 2s while checking for a saved session.
  Future<void> _boot() async {
    final bloc = context.read<AuthBloc>();
    final result = bloc.stream.firstWhere((s) =>
        s.status == AuthStatus.loggedIn || s.status == AuthStatus.loggedOut);
    bloc.add(const SessionCheckRequested());
    final r = await Future.wait<Object?>(
        [result, Future<void>.delayed(const Duration(seconds: 2))]);
    if (!mounted) return;

    if ((r[0] as AuthState).status == AuthStatus.loggedIn) {
      goHome(context);
    } else {
      pushReplace(context, const LoginScreen());
    }
  }

  @override
  Widget build(BuildContext context) => Scaffold(
        body: Container(
          width: double.infinity,
          decoration: const BoxDecoration(gradient: kHeaderGradient),
          child: SafeArea(
            child: Column(children: [
              const Spacer(flex: 3),
              const Logo(size: 130),
              const SizedBox(height: 36),
              const Text('MAPSS',
                  style: TextStyle(
                      color: kNavy,
                      fontSize: 56,
                      fontWeight: FontWeight.w300,
                      letterSpacing: 14)),
              const SizedBox(height: 20),
              const Text('Medical Appointment &\nPatient Scheduling System',
                  textAlign: TextAlign.center,
                  style: TextStyle(
                      color: kNavy, fontSize: 20, height: 1.5)),
              const SizedBox(height: 36),
              SizedBox(
                width: 260,
                child: Column(children: [
                  const Divider(color: Colors.white54),
                  const SizedBox(height: 16),
                  Row(mainAxisAlignment: MainAxisAlignment.center, children: [
                    const Column(
                        crossAxisAlignment: CrossAxisAlignment.center,
                        children: [
                          Text('HOSPITAL OF',
                              style: TextStyle(
                                  color: kNavy,
                                  fontSize: 11,
                                  letterSpacing: 2)),
                          Text('OCTOBER 6 UNIVERSITY',
                              style: TextStyle(
                                  color: kNavy,
                                  fontSize: 13,
                                  fontWeight: FontWeight.w800,
                                  letterSpacing: 1)),
                        ]),
                  ]),
                ]),
              ),
              const Spacer(flex: 4),
              Container(
                  width: 40,
                  height: 4,
                  decoration: BoxDecoration(
                      color: Colors.white70,
                      borderRadius: BorderRadius.circular(4))),
              const SizedBox(height: 20),
              const Text('Trusted care, made simpler',
                  style: TextStyle(
                      color: kNavy, fontSize: 16, letterSpacing: 1.5)),
              const SizedBox(height: 40),
            ]),
          ),
        ),
      );
}
