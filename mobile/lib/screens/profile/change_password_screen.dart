import 'package:flutter/material.dart' hide Text;
import '../../widgets/tr_text.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import '../../core/logger.dart';
import '../../core/navigation.dart';
import '../../core/theme.dart';
import '../../core/ui.dart';
import '../../core/validators.dart';
import '../../data/repositories/mapss_repository.dart';
import '../../widgets/app_field.dart';
import '../../widgets/buttons.dart';
import '../../widgets/password_checklist.dart';

class ChangePasswordScreen extends StatefulWidget {
  const ChangePasswordScreen({super.key});
  @override
  State<ChangePasswordScreen> createState() => _ChangePasswordScreenState();
}

class _ChangePasswordScreenState extends State<ChangePasswordScreen> {
  final _current = TextEditingController();
  final _new = TextEditingController();
  final _confirm = TextEditingController();
  bool _saving = false;

  @override
  void dispose() {
    _current.dispose();
    _new.dispose();
    _confirm.dispose();
    super.dispose();
  }

  Future<void> _save() async {
    if (_current.text.isEmpty) return showError(context, 'Enter your current password');
    if (!isStrongPassword(_new.text)) {
      return showError(context, 'Password does not meet all requirements');
    }
    if (_new.text != _confirm.text) return showError(context, 'Passwords do not match');
    if (_new.text == _current.text) {
      return showError(context, 'The new password must be different from the current one');
    }
    setState(() => _saving = true);
    String? error;
    try {
      await context
          .read<MapssRepository>()
          .changePassword(current: _current.text, newPassword: _new.text);
    } on AppException catch (e) {
      error = e.message;
    } catch (e, s) {
      AppLog.error(e, s, 'change password');
      error = 'Something went wrong';
    }
    if (!mounted) return;
    setState(() => _saving = false);
    if (error != null) return showError(context, error);
    messengerKey.currentState?.showSnackBar(const SnackBar(
        content: Text('Password changed'), behavior: SnackBarBehavior.floating));
    Navigator.pop(context);
  }

  @override
  Widget build(BuildContext context) => Scaffold(
        backgroundColor: Colors.white,
        appBar: AppBar(
          backgroundColor: Colors.white,
          elevation: 0,
          foregroundColor: kNavy,
          title: const Text('Change password',
              style: TextStyle(color: kNavy, fontWeight: FontWeight.w800)),
        ),
        body: SafeArea(
          child: ListView(padding: const EdgeInsets.all(20), children: [
            AppField(
                controller: _current,
                label: 'Current password',
                hint: 'Enter your password',
                icon: Icons.lock_outline,
                password: true),
            const SizedBox(height: 18),
            AppField(
                controller: _new,
                onChanged: (_) => setState(() {}),
                label: 'New Password',
                hint: 'Enter your password',
                icon: Icons.lock_outline,
                password: true),
            const SizedBox(height: 10),
            PasswordChecklist(_new.text),
            const SizedBox(height: 18),
            AppField(
                controller: _confirm,
                label: 'Confirm New Password',
                hint: 'Enter your password',
                icon: Icons.lock_outline,
                password: true),
            const SizedBox(height: 28),
            PrimaryButton('Update password', loading: _saving, arrow: false, onTap: _save),
          ]),
        ),
      );
}
