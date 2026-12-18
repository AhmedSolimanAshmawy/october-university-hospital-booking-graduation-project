import 'package:flutter/material.dart' hide Text;
import '../../widgets/tr_text.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import '../../core/dates.dart';
import '../../core/logger.dart';
import '../../core/navigation.dart';
import '../../core/session.dart';
import '../../core/theme.dart';
import '../../core/ui.dart';
import '../../data/models/patient.dart';
import '../../data/repositories/mapss_repository.dart';
import '../../logic/auth/auth_bloc.dart';
import '../../logic/load_status.dart';
import '../../logic/profile/profile_cubit.dart';
import '../../logic/settings/locale_cubit.dart';
import '../../widgets/avatar.dart';
import '../../widgets/buttons.dart';
import '../../widgets/confirm_dialog.dart';
import '../../widgets/state_views.dart';
import '../auth/login_screen.dart';
import 'change_password_screen.dart';
import 'edit_profile_screen.dart';
import '../../core/config.dart';

class ProfileTab extends StatefulWidget {
  const ProfileTab({super.key});
  @override
  State<ProfileTab> createState() => _ProfileTabState();
}

class _ProfileTabState extends State<ProfileTab> {
  @override
  void initState() {
    super.initState();
    context.read<ProfileCubit>().load();
  }

  bool _deleting = false;

  void _goToLogin() => Navigator.pushAndRemoveUntil(
      context, MaterialPageRoute(builder: (_) => const LoginScreen()), (r) => false);

  void _signOut() {
    context.read<AuthBloc>().add(const LogoutRequested());
    resetSessionState(context); // the next user must never see this user's data
    _goToLogin();
  }

  Future<void> _deleteAccount() async {
    final sure = await confirmDialog(
      context,
      title: 'Delete your account?',
      message:
          'Your account and personal data will be permanently deleted. This cannot be undone.',
      confirmLabel: 'Delete account',
      cancelLabel: 'Keep my account',
      danger: true,
    );
    if (!sure || !mounted) return;
    setState(() => _deleting = true);
    String? error;
    try {
      await context.read<MapssRepository>().deleteAccount();
    } on AppException catch (e) {
      error = e.message;
    } catch (e, st) {
      AppLog.error(e, st, 'delete account');
      error = 'Something went wrong';
    }
    if (!mounted) return;
    setState(() => _deleting = false);
    if (error != null) return showError(context, error);
    _signOut();
    messengerKey.currentState?.showSnackBar(const SnackBar(
        content: Text('Your account was deleted'), behavior: SnackBarBehavior.floating));
  }

  Widget _tapRow(IconData icon, String label, VoidCallback onTap, {Color color = kNavy}) =>
      Semantics(
        button: true,
        child: GestureDetector(
          behavior: HitTestBehavior.opaque,
          onTap: onTap,
          child: Padding(
            padding: const EdgeInsets.symmetric(vertical: 16),
            child: Row(children: [
              Icon(icon, color: color),
              const SizedBox(width: 14),
              Expanded(
                  child: Text(label,
                      style: TextStyle(
                          color: color, fontSize: 16, fontWeight: FontWeight.w700))),
              const Icon(Icons.chevron_right, color: kGrey),
            ]),
          ),
        ),
      );

  Widget _settingsCard(Patient p) {
    final isAr = Localizations.localeOf(context).languageCode == 'ar';
    return _card('Settings', [
      _tapRow(Icons.language, isAr ? 'English' : 'العربية',
          () => context.read<LocaleCubit>().toggle()),
      const Divider(height: 1),
      _tapRow(Icons.lock_outline, 'Change password',
          () => push(context, const ChangePasswordScreen())),
      if (kAccountDeletionSupported) ...[
        const Divider(height: 1),
        _deleting
            ? const Padding(
                padding: EdgeInsets.symmetric(vertical: 16),
                child: Center(child: CircularProgressIndicator()))
            : _tapRow(Icons.delete_outline, 'Delete account', _deleteAccount,
                color: Colors.red),
      ],
    ]);
  }

  String _orDash(String v) => v.isEmpty ? '—' : v;

  Widget _row(String k, Widget v) => Padding(
        padding: const EdgeInsets.symmetric(vertical: 16),
        child: Row(children: [
          Text(k, style: const TextStyle(color: kGrey, fontSize: 16)),
          const SizedBox(width: 16),
          Expanded(child: Align(alignment: AlignmentDirectional.centerEnd, child: v)),
        ]),
      );

  Widget _val(String t) => Text(t,
      textAlign: TextAlign.end,
      style: const TextStyle(color: kNavy, fontWeight: FontWeight.w800, fontSize: 16));

  Widget _card(String title, List<Widget> children) => Container(
        margin: const EdgeInsets.fromLTRB(16, 0, 16, 16),
        padding: const EdgeInsets.fromLTRB(20, 20, 20, 4),
        decoration: BoxDecoration(
            color: Colors.white,
            borderRadius: BorderRadius.circular(28),
            border: Border.all(color: kBorder)),
        child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
          Text(title, style: const TextStyle(fontSize: 20, color: kNavy)),
          const SizedBox(height: 6),
          ...children,
        ]),
      );

  @override
  Widget build(BuildContext context) => SafeArea(
        child: BlocBuilder<ProfileCubit, ProfileState>(
          builder: (context, s) {
            final p = s.patient;
            return RefreshIndicator(
              onRefresh: () => context.read<ProfileCubit>().load(silent: true),
              child: ListView(physics: const AlwaysScrollableScrollPhysics(), children: [
              Padding(
                padding: const EdgeInsets.all(16),
                child: Row(children: [
                  const Text('MAPSS',
                      style: TextStyle(
                          color: kNavy, fontSize: 26, fontWeight: FontWeight.w900, letterSpacing: 2)),
                  const SizedBox(width: 24),
                  const Text('Patient Profile',
                      style: TextStyle(color: kNavy, fontSize: 19, fontWeight: FontWeight.w800)),
                  const Spacer(),
                  if (p != null)
                    Semantics(
                      button: true,
                      child: GestureDetector(
                        behavior: HitTestBehavior.opaque,
                        onTap: () => push(context, EditProfileScreen(patient: p)),
                        child: const Padding(
                          padding: EdgeInsets.all(8),
                          child: Text('Edit',
                              style: TextStyle(
                                  color: kPrimary, fontWeight: FontWeight.w800)),
                        ),
                      ),
                    ),
                ]),
              ),
              if (s.status == LoadStatus.loading) const LoadingView(),
              if (s.status == LoadStatus.failure)
                ErrorView(
                    message: s.error ?? 'Something went wrong',
                    onRetry: () => context.read<ProfileCubit>().load()),
              if (p != null) ...[
                Container(
                  padding: const EdgeInsets.symmetric(vertical: 24),
                  color: const Color(0xFFEEF6FC),
                  child: Column(children: [
                    Stack(clipBehavior: Clip.none, children: [
                      Avatar(p.initials, size: 110),
                      if (p.verified)
                        Positioned(
                          right: -4,
                          bottom: -4,
                          child: Container(
                            padding: const EdgeInsets.all(6),
                            decoration:
                                const BoxDecoration(color: kGreen, shape: BoxShape.circle),
                            child: const Icon(Icons.check, color: Colors.white, size: 18),
                          ),
                        ),
                    ]),
                    const SizedBox(height: 16),
                    Text(p.name, style: const TextStyle(fontSize: 28, color: kNavy)),
                    const SizedBox(height: 6),
                    Text('Patient ID: ${p.patientId}', style: const TextStyle(color: kGrey)),
                    if (p.verified) ...[
                      const SizedBox(height: 12),
                      Container(
                        padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 8),
                        decoration: BoxDecoration(
                            color: const Color(0xFFE8F8EC),
                            borderRadius: BorderRadius.circular(16)),
                        child: const Row(mainAxisSize: MainAxisSize.min, children: [
                          Icon(Icons.verified_user_outlined, color: kGreen, size: 18),
                          SizedBox(width: 6),
                          Text('Identity verified',
                              style: TextStyle(color: kGreen, fontWeight: FontWeight.w800)),
                        ]),
                      ),
                    ],
                  ]),
                ),
                const SizedBox(height: 16),
                _card('Personal information', [
                  _row('Full name', _val(p.name)),
                  const Divider(height: 1),
                  _row('Date of birth',
                      _val(p.birthDate == null ? '—' : longDate(p.birthDate!))),
                  const Divider(height: 1),
                  _row(
                      'Age',
                      _val(p.age == null
                          ? '—'
                          : (p.age == 1 ? '1 year' : '${p.age} years'))),
                  const Divider(height: 1),
                  _row('Gender', _val(p.genderLabel.isEmpty ? '—' : p.genderLabel)),
                  const Divider(height: 1),
                  _row(
                      'Blood type',
                      p.bloodType.isEmpty
                          ? _val('Not specified')
                          : Container(
                              padding:
                                  const EdgeInsets.symmetric(horizontal: 14, vertical: 8),
                              decoration: BoxDecoration(
                                  color: const Color(0xFFFDECEC),
                                  borderRadius: BorderRadius.circular(14)),
                              child: Text(p.bloodType,
                                  style: const TextStyle(
                                      color: Color(0xFFD32F2F),
                                      fontWeight: FontWeight.w900)),
                            )),
                ]),
                _card('Contact details', [
                  _row('Mobile number', _val(_orDash(p.mobile))),
                  const Divider(height: 1),
                  _row('Email', _val(_orDash(p.email))),
                ]),
                _settingsCard(p),
              ],
              Padding(
                padding: const EdgeInsets.symmetric(horizontal: 16),
                child: OutlineBtn('Sign out', onTap: _signOut),
              ),
              const SizedBox(height: 24),
            ]));
          },
        ),
      );
}
