import 'package:flutter/material.dart' hide Text;
import 'package:flutter/services.dart';
import '../../widgets/tr_text.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import '../../core/navigation.dart';
import '../../core/theme.dart';
import '../../core/ui.dart';
import '../../core/validators.dart';
import '../../logic/auth/auth_bloc.dart';
import '../../widgets/app_field.dart';
import '../../widgets/auth_scaffold.dart';
import '../../widgets/blood_type_field.dart';
import '../../widgets/buttons.dart';
import '../../widgets/dob_field.dart';
import '../../widgets/gender_picker.dart';
import '../../widgets/password_checklist.dart';
import '../../widgets/texts.dart';

class RegisterScreen extends StatefulWidget {
  const RegisterScreen({super.key});
  @override
  State<RegisterScreen> createState() => _RegisterScreenState();
}

class _RegisterScreenState extends State<RegisterScreen> {
  final _name = TextEditingController();
  final _email = TextEditingController();
  final _mobile = TextEditingController();
  final _nationalId = TextEditingController();
  final _pw = TextEditingController();
  final _confirm = TextEditingController();
  String? gender; // required: 'male' | 'female'
  DateTime? birthDate; // required; the age is calculated from it
  String bloodType = ''; // optional
  bool accepted = false;

  @override
  void dispose() {
    _name.dispose();
    _email.dispose();
    _mobile.dispose();
    _nationalId.dispose();
    _pw.dispose();
    _confirm.dispose();
    super.dispose();
  }

  void _submit() {
    if (_name.text.trim().isEmpty) return showError(context, 'Enter your full name');
    if (!isValidEmail(_email.text)) {
      return showError(context, 'Enter a valid email address');
    }
    if (!isValidEgyptMobile(_mobile.text)) {
      return showError(context, 'Enter a valid mobile number, e.g. 01012345678');
    }
    if (!isValidNationalId(_nationalId.text)) {
      return showError(context, 'Enter a valid 14-digit national ID');
    }
    if (gender == null) return showError(context, 'Select your gender');
    final dob = birthDate;
    if (dob == null) return showError(context, 'Select your date of birth');
    if (!isValidBirthDate(dob)) return showError(context, 'Enter a valid date of birth');
    // The national ID itself contains the birth date and the gender.
    if (nationalIdGender(_nationalId.text) != gender) {
      return showError(context, 'National ID does not match the selected gender');
    }
    if (nationalIdBirthDate(_nationalId.text) != DateTime(dob.year, dob.month, dob.day)) {
      return showError(context, 'National ID does not match the date of birth');
    }
    if (!isStrongPassword(_pw.text)) {
      return showError(context, 'Password does not meet all requirements');
    }
    if (_pw.text != _confirm.text) return showError(context, 'Passwords do not match');
    if (!accepted) return showError(context, 'Please accept the Terms and Privacy Policy');
    context.read<AuthBloc>().add(RegisterSubmitted(
          name: _name.text.trim(),
          email: normalizeEmail(_email.text),
          mobile: normalizeEgyptMobile(_mobile.text),
          nationalId: normalizeNationalId(_nationalId.text),
          gender: gender!,
          birthDate: dob,
          bloodType: bloodType,
          password: _pw.text,
        ));
  }

  // TODO(hospital): replace this summary with the hospital's official
  // Terms of Use and Privacy Policy text (or open their web page).
  void _showTerms() => showDialog<void>(
        context: context,
        builder: (ctx) => AlertDialog(
          title: const Text('Terms and Privacy Policy',
              style: TextStyle(color: kNavy, fontWeight: FontWeight.w800)),
          content: const SingleChildScrollView(
            child: Text(
              'By creating an account you agree to the Terms of Use and Privacy Policy of October 6 University Hospital.\n\n'
              'Your personal and medical data is used only to manage your appointments and care, '
              'is protected, and is never sold or shared for advertising.',
              style: TextStyle(color: kGrey, height: 1.5),
            ),
          ),
          actions: [
            TextButton(onPressed: () => Navigator.pop(ctx), child: const Text('Close')),
          ],
        ),
      );

  @override
  Widget build(BuildContext context) => BlocListener<AuthBloc, AuthState>(
        listenWhen: (p, c) => p.status != c.status && isTopRoute(context),
        listener: (context, s) {
          if (s.status == AuthStatus.loggedIn) goHome(context);
          if (s.status == AuthStatus.failure) showError(context, s.error ?? 'Error');
        },
        child: AuthScaffold(
          back: true,
          child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
            const Eyebrow('Welcome to MAPSS'),
            const SizedBox(height: 12),
            const H1('Create your account'),
            const SizedBox(height: 10),
            const Sub('Register once for easier hospital visits.'),
            const SizedBox(height: 24),
            AppField(
                controller: _name,
                label: 'Full name',
                hint: 'Your full name',
                icon: Icons.person_outline),
            const SizedBox(height: 18),
            AppField(
                controller: _email,
                label: 'Email address',
                hint: 'name@example.com',
                icon: Icons.mail_outline,
                keyboardType: TextInputType.emailAddress),
            const SizedBox(height: 18),
            AppField(
                controller: _mobile,
                label: 'Mobile number',
                hint: '01012345678',
                icon: Icons.phone_outlined,
                keyboardType: TextInputType.phone),
            const SizedBox(height: 18),
            AppField(
                controller: _nationalId,
                label: 'National ID',
                hint: '14-digit national ID',
                icon: Icons.badge_outlined,
                keyboardType: TextInputType.number,
                inputFormatters: [
                  FilteringTextInputFormatter.digitsOnly,
                  LengthLimitingTextInputFormatter(14),
                ]),
            const SizedBox(height: 18),
            GenderPicker(value: gender, onChanged: (v) => setState(() => gender = v)),
            const SizedBox(height: 18),
            DobField(value: birthDate, onChanged: (d) => setState(() => birthDate = d)),
            const SizedBox(height: 18),
            BloodTypeField(value: bloodType, onChanged: (v) => setState(() => bloodType = v)),
            const SizedBox(height: 18),
            AppField(
                controller: _pw,
                onChanged: (_) => setState(() {}),
                label: 'Password',
                hint: 'At least 8 characters',
                icon: Icons.lock_outline,
                password: true),
            const SizedBox(height: 10),
            PasswordChecklist(_pw.text),
            const SizedBox(height: 18),
            AppField(
                controller: _confirm,
                label: 'Confirm Password',
                hint: 'Enter your password',
                icon: Icons.lock_outline,
                password: true),
            const SizedBox(height: 12),
            Row(children: [
              Checkbox(value: accepted, onChanged: (v) => setState(() => accepted = v ?? false)),
              const Expanded(child: Text('I agree to the', style: TextStyle(color: kGrey))),
              LinkText('Terms and Privacy Policy', _showTerms),
            ]),
            const SizedBox(height: 12),
            BlocBuilder<AuthBloc, AuthState>(
              buildWhen: (p, c) => p.isLoading != c.isLoading,
              builder: (context, s) =>
                  PrimaryButton('Create account', loading: s.isLoading, onTap: _submit),
            ),
            const SizedBox(height: 16),
            const SecureNote('Your medical data is securely protected'),
          ]),
        ),
      );
}
