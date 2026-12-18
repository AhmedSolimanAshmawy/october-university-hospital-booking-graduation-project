import 'package:flutter/material.dart' hide Text;
import '../../widgets/tr_text.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import '../../core/navigation.dart';
import '../../core/theme.dart';
import '../../core/ui.dart';
import '../../core/validators.dart';
import '../../logic/auth/auth_bloc.dart';
import '../../widgets/app_field.dart';
import '../../widgets/auth_scaffold.dart';
import '../../widgets/buttons.dart';
import '../../widgets/texts.dart';
import 'forgot_screen.dart';
import 'register_screen.dart';

class LoginScreen extends StatefulWidget {
  const LoginScreen({super.key});
  @override
  State<LoginScreen> createState() => _LoginScreenState();
}

class _LoginScreenState extends State<LoginScreen> {
  final _id = TextEditingController();
  final _pw = TextEditingController();
  bool remember = false;

  @override
  void dispose() {
    _id.dispose();
    _pw.dispose();
    super.dispose();
  }

  void _submit() {
    final id = _id.text.trim();
    if (id.isEmpty) return showError(context, 'Enter your mobile number or email');
    if (!isValidLoginIdentifier(id)) {
      return showError(context, 'Enter a valid mobile number or email');
    }
    if (_pw.text.isEmpty) return showError(context, 'Enter your password');
    context.read<AuthBloc>().add(
        LoginSubmitted(normalizeLoginIdentifier(id), _pw.text, remember: remember));
  }

  @override
  Widget build(BuildContext context) => BlocListener<AuthBloc, AuthState>(
        listenWhen: (p, c) => p.status != c.status && isTopRoute(context),
        listener: (context, s) {
          if (s.status == AuthStatus.loggedIn) goHome(context);
          if (s.status == AuthStatus.failure) showError(context, s.error ?? 'Error');
        },
        child: AuthScaffold(
          child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
            const Eyebrow('Welcome to MAPSS'),
            const SizedBox(height: 12),
            const H1('Your care starts here'),
            const SizedBox(height: 10),
            const Sub('Sign in to manage your appointments and care.'),
            const SizedBox(height: 24),
            AppField(
                controller: _id,
                label: 'Mobile number or email',
                hint: '01012345678 or name@example.com',
                icon: Icons.person_outline,
                keyboardType: TextInputType.emailAddress),
            const SizedBox(height: 18),
            AppField(
                controller: _pw,
                label: 'Password',
                hint: 'Enter your password',
                icon: Icons.lock_outline,
                password: true),
            const SizedBox(height: 12),
            Row(children: [
              Checkbox(
                  value: remember,
                  onChanged: (v) => setState(() => remember = v ?? false)),
              const Text('Remember me', style: TextStyle(color: kGrey)),
              const Spacer(),
              LinkText('Forgot password?', () => push(context, const ForgotScreen())),
            ]),
            const SizedBox(height: 12),
            BlocBuilder<AuthBloc, AuthState>(
              buildWhen: (p, c) => p.isLoading != c.isLoading,
              builder: (context, s) =>
                  PrimaryButton('Sign in securely', loading: s.isLoading, onTap: _submit),
            ),
            const SizedBox(height: 16),
            const SecureNote('Your medical data is securely protected'),
            const Divider(height: 36),
            Center(
              child: Row(mainAxisSize: MainAxisSize.min, children: [
                const Text('New to MAPSS? ', style: TextStyle(color: kGrey)),
                LinkText('Create account', () => push(context, const RegisterScreen())),
              ]),
            ),
          ]),
        ),
      );
}
