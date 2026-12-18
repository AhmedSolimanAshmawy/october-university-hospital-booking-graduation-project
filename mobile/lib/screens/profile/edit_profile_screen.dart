import 'package:flutter/material.dart' hide Text;
import '../../widgets/tr_text.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import '../../core/navigation.dart';
import '../../core/theme.dart';
import '../../core/ui.dart';
import '../../core/validators.dart';
import '../../data/models/patient.dart';
import '../../logic/home/home_cubit.dart';
import '../../logic/profile/profile_cubit.dart';
import '../../widgets/app_field.dart';
import '../../widgets/blood_type_field.dart';
import '../../widgets/buttons.dart';
import '../../widgets/dob_field.dart';
import '../../widgets/gender_picker.dart';

/// Edit every piece of data entered at registration, so a wrong name, e-mail,
/// mobile number, gender, birth date or blood type can be corrected.
class EditProfileScreen extends StatefulWidget {
  final Patient patient;
  const EditProfileScreen({super.key, required this.patient});
  @override
  State<EditProfileScreen> createState() => _EditProfileScreenState();
}

class _EditProfileScreenState extends State<EditProfileScreen> {
  late final _name = TextEditingController(text: widget.patient.name);
  late final _email = TextEditingController(text: widget.patient.email);
  late final _mobile = TextEditingController(text: widget.patient.mobile);
  late String? gender = widget.patient.gender.isEmpty ? null : widget.patient.gender;
  late DateTime? birthDate = widget.patient.birthDate;
  late String bloodType = widget.patient.bloodType;
  bool _saving = false;

  @override
  void dispose() {
    _name.dispose();
    _email.dispose();
    _mobile.dispose();
    super.dispose();
  }

  Future<void> _save() async {
    if (_name.text.trim().isEmpty) return showError(context, 'Enter your full name');
    if (!isValidEmail(_email.text)) {
      return showError(context, 'Enter a valid email address');
    }
    if (!isValidEgyptMobile(_mobile.text)) {
      return showError(context, 'Enter a valid mobile number, e.g. 01012345678');
    }
    if (gender == null) return showError(context, 'Select your gender');
    final dob = birthDate;
    if (dob == null) return showError(context, 'Select your date of birth');
    if (!isValidBirthDate(dob)) return showError(context, 'Enter a valid date of birth');

    setState(() => _saving = true);
    final error = await context.read<ProfileCubit>().update(
          name: _name.text.trim(),
          email: normalizeEmail(_email.text),
          mobile: normalizeEgyptMobile(_mobile.text),
          gender: gender!,
          birthDate: dob,
          bloodType: bloodType,
        );
    if (!mounted) return;
    setState(() => _saving = false);
    if (error != null) return showError(context, error);
    context.read<HomeCubit>().load(silent: true); // greeting shows the new name
    messengerKey.currentState?.showSnackBar(const SnackBar(
        content: Text('Profile updated'), behavior: SnackBarBehavior.floating));
    Navigator.pop(context);
  }

  @override
  Widget build(BuildContext context) => Scaffold(
        backgroundColor: Colors.white,
        appBar: AppBar(
          backgroundColor: Colors.white,
          elevation: 0,
          foregroundColor: kNavy,
          title: const Text('Edit profile',
              style: TextStyle(color: kNavy, fontWeight: FontWeight.w800)),
        ),
        body: SafeArea(
          child: ListView(padding: const EdgeInsets.all(20), children: [
            if (widget.patient.patientId.isNotEmpty) ...[
              Container(
                padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 14),
                decoration: BoxDecoration(
                    color: const Color(0xFFF9FAFB),
                    borderRadius: BorderRadius.circular(18),
                    border: Border.all(color: kBorder)),
                child: Row(children: [
                  const Icon(Icons.badge_outlined, color: kGrey),
                  const SizedBox(width: 12),
                  const Text('Patient ID', style: TextStyle(color: kGrey)),
                  const Spacer(),
                  Text(widget.patient.patientId,
                      style: const TextStyle(color: kNavy, fontWeight: FontWeight.w800)),
                ]),
              ),
              const SizedBox(height: 18),
            ],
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
            GenderPicker(value: gender, onChanged: (v) => setState(() => gender = v)),
            const SizedBox(height: 18),
            DobField(value: birthDate, onChanged: (d) => setState(() => birthDate = d)),
            const SizedBox(height: 18),
            BloodTypeField(value: bloodType, onChanged: (v) => setState(() => bloodType = v)),
            const SizedBox(height: 28),
            PrimaryButton('Save changes', loading: _saving, arrow: false, onTap: _save),
          ]),
        ),
      );
}
