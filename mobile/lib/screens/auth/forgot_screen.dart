import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import '../../core/navigation.dart';
import '../../core/ui.dart';
import '../../core/validators.dart';
import '../../logic/auth/auth_bloc.dart';
import '../../widgets/app_field.dart';
import '../../widgets/auth_scaffold.dart';
import '../../widgets/avatar.dart';
import '../../widgets/buttons.dart';
import '../../widgets/texts.dart';
import 'new_password_screen.dart';

class ForgotScreen extends StatefulWidget {
  const ForgotScreen({super.key});
  @override
  State<ForgotScreen> createState() => _ForgotScreenState();
}

class _ForgotScreenState extends State<ForgotScreen> {
  final _mobile = TextEditingController();

  @override
  void dispose() {
    _mobile.dispose();
    super.dispose();
  }

  void _submit() {
    if (!isValidEgyptMobile(_mobile.text)) {
      return showError(context, 'Enter a valid mobile number, e.g. 01012345678');
    }
    context.read<AuthBloc>().add(ResetCodeRequested(normalizeEgyptMobile(_mobile.text)));
  }

  @override
  Widget build(BuildContext context) => BlocListener<AuthBloc, AuthState>(
        listenWhen: (p, c) => p.status != c.status && isTopRoute(context),
        listener: (context, s) {
          if (s.status == AuthStatus.resetCodeSent) push(context, const NewPasswordScreen());
          if (s.status == AuthStatus.failure) showError(context, s.error ?? 'Error');
        },
        child: AuthScaffold(
          back: true,
          child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
            const IconBadge(Icons.lock_outline),
            const SizedBox(height: 20),
            const Eyebrow('Account recovery'),
            const SizedBox(height: 12),
            const H1('Forgot Password?'),
            const SizedBox(height: 10),
            const Sub(
                'Enter your registered mobile number and we will send you a verification code by SMS to reset your password.'),
            const SizedBox(height: 24),
            AppField(
                controller: _mobile,
                label: 'Registered mobile number',
                hint: '01012345678',
                icon: Icons.phone_outlined,
                keyboardType: TextInputType.phone),
            const SizedBox(height: 24),
            BlocBuilder<AuthBloc, AuthState>(
              buildWhen: (p, c) => p.isLoading != c.isLoading,
              builder: (context, s) =>
                  PrimaryButton('Send Code', loading: s.isLoading, onTap: _submit),
            ),
            const SizedBox(height: 16),
            Center(child: LinkText('← Back to Login', () => Navigator.maybePop(context))),
            const SizedBox(height: 20),
            const Center(child: SecureNote('Secure password recovery · O6U Hospital')),
          ]),
        ),
      );
}
