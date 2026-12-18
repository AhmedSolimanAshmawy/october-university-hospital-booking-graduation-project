import 'dart:async';
import 'package:flutter/material.dart' hide Text;
import '../../widgets/tr_text.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import '../../core/config.dart';
import '../../core/navigation.dart';
import '../../core/theme.dart';
import '../../core/ui.dart';
import '../../core/validators.dart';
import '../../logic/auth/auth_bloc.dart';
import '../../widgets/app_field.dart';
import '../../widgets/auth_scaffold.dart';
import '../../widgets/avatar.dart';
import '../../widgets/buttons.dart';
import '../../widgets/otp_input.dart';
import '../../widgets/password_checklist.dart';
import '../../widgets/texts.dart';
import 'login_screen.dart';

/// Forgot-password step 2 (the last one): the user types the 6-digit SMS code
/// and chooses a new password. Both go to the server together
/// (POST /auth/reset-password), which checks the code.
class NewPasswordScreen extends StatefulWidget {
  const NewPasswordScreen({super.key});
  @override
  State<NewPasswordScreen> createState() => _NewPasswordScreenState();
}

class _NewPasswordScreenState extends State<NewPasswordScreen> {
  final _code = TextEditingController();
  final _pw = TextEditingController();
  final _confirm = TextEditingController();
  int seconds = kOtpResendSeconds;
  Timer? timer;

  @override
  void initState() {
    super.initState();
    _startTimer();
  }

  void _startTimer() {
    timer?.cancel();
    seconds = kOtpResendSeconds;
    timer = Timer.periodic(const Duration(seconds: 1), (_) {
      if (seconds > 0 && mounted) setState(() => seconds--);
    });
  }

  @override
  void dispose() {
    timer?.cancel();
    _code.dispose();
    _pw.dispose();
    _confirm.dispose();
    super.dispose();
  }

  void _submit() {
    final bloc = context.read<AuthBloc>();
    if (bloc.state.isLoading) return;
    if (_code.text.length != 6) return showError(context, 'Enter the 6-digit code');
    if (!isStrongPassword(_pw.text)) {
      return showError(context, 'Password does not meet all requirements');
    }
    if (_pw.text != _confirm.text) return showError(context, 'Passwords do not match');
    bloc.add(PasswordResetSubmitted(
        mobile: bloc.state.phone ?? '', code: _code.text, password: _pw.text));
  }

  @override
  Widget build(BuildContext context) {
    final mm = '${seconds ~/ 60}:${(seconds % 60).toString().padLeft(2, '0')}';
    return BlocListener<AuthBloc, AuthState>(
      listenWhen: (p, c) => p.status != c.status && isTopRoute(context),
      listener: (context, s) {
        if (s.status == AuthStatus.passwordReset) {
          // Back to a clean login screen.
          Navigator.pushAndRemoveUntil(
              context, MaterialPageRoute(builder: (_) => const LoginScreen()), (r) => false);
          messengerKey.currentState?.showSnackBar(const SnackBar(
              content: Text('Password updated. Please sign in.'),
              behavior: SnackBarBehavior.floating));
        }
        if (s.status == AuthStatus.resetCodeSent) {
          // "Resend code" succeeded.
          _code.clear();
          _startTimer();
          showInfo(context, 'A new code was sent');
        }
        if (s.status == AuthStatus.failure) {
          _code.clear(); // a wrong / expired code: let the user type it again
          showError(context, s.error ?? 'Error');
        }
      },
      child: AuthScaffold(
        back: true,
        child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
          const IconBadge(Icons.verified_user_outlined, color: Color(0xFF2F9E8F)),
          const SizedBox(height: 20),
          const Eyebrow('Secure your account'),
          const SizedBox(height: 12),
          const H1('Create New Password'),
          const SizedBox(height: 10),
          BlocBuilder<AuthBloc, AuthState>(
            buildWhen: (p, c) => p.phone != c.phone,
            builder: (_, s) => Sub('We sent a code by SMS to ${s.phone ?? ''}.'),
          ),
          const SizedBox(height: 22),
          const Eyebrow('Enter the 6-digit code', color: kGrey),
          const SizedBox(height: 10),
          // Supports typing, paste and SMS auto-fill.
          OtpInput(controller: _code),
          const SizedBox(height: 12),
          Center(
            child: seconds > 0
                ? Text('Resend code in $mm', style: const TextStyle(color: kGrey))
                : LinkText('Resend code', () {
                    final bloc = context.read<AuthBloc>();
                    if (!bloc.state.isLoading) {
                      bloc.add(ResetCodeRequested(bloc.state.phone ?? ''));
                    }
                  }),
          ),
          const SizedBox(height: 22),
          AppField(
              controller: _pw,
              onChanged: (_) => setState(() {}),
              label: 'New Password',
              hint: 'Enter your password',
              icon: Icons.lock_outline,
              password: true),
          const SizedBox(height: 10),
          PasswordChecklist(_pw.text),
          const SizedBox(height: 18),
          AppField(
              controller: _confirm,
              label: 'Confirm New Password',
              hint: 'Enter your password',
              icon: Icons.lock_outline,
              password: true),
          const SizedBox(height: 22),
          BlocBuilder<AuthBloc, AuthState>(
            buildWhen: (p, c) => p.isLoading != c.isLoading,
            builder: (context, s) =>
                PrimaryButton('Reset Password', loading: s.isLoading, onTap: _submit),
          ),
          const SizedBox(height: 16),
          Center(
              child: LinkText('Wrong number? Edit mobile', () => Navigator.maybePop(context))),
          const SizedBox(height: 12),
          const Center(child: SecureNote('Secure password recovery · O6U Hospital')),
        ]),
      ),
    );
  }
}
