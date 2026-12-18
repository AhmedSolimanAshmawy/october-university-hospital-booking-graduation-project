import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import '../logic/appointments/appointments_cubit.dart';
import '../core/l10n/tr.dart';
import '../core/theme.dart';
import 'appointments/appointments_tab.dart';
import 'clinics/clinics_tab.dart';
import 'home/home_tab.dart';
import 'profile/profile_tab.dart';

class MainShell extends StatefulWidget {
  final int initialIndex;
  const MainShell({super.key, this.initialIndex = 0});
  @override
  State<MainShell> createState() => _MainShellState();
}

class _MainShellState extends State<MainShell> {
  late int index = widget.initialIndex;

  void _select(int i) {
    setState(() => index = i);
    // Appointments change from other screens (booking, cancel): refresh quietly.
    if (i == 2) context.read<AppointmentsCubit>().load(silent: true);
  }

  @override
  Widget build(BuildContext context) {
    final pages = [
      HomeTab(onSeeClinics: () => _select(1)),
      const ClinicsTab(),
      AppointmentsTab(onBookNew: () => _select(1)),
      const ProfileTab(),
    ];
    return Scaffold(
      body: IndexedStack(index: index, children: pages),
      bottomNavigationBar: NavigationBar(
        selectedIndex: index,
        onDestinationSelected: _select,
        backgroundColor: Colors.white,
        indicatorColor: kPrimary.withValues(alpha: .1),
        destinations: [
          NavigationDestination(
              icon: Icon(Icons.home_outlined),
              selectedIcon: Icon(Icons.home, color: kPrimary),
              label: context.tr('Home')),
          NavigationDestination(
              icon: Icon(Icons.medical_services_outlined),
              selectedIcon: Icon(Icons.medical_services, color: kPrimary),
              label: context.tr('Clinics')),
          NavigationDestination(
              icon: Icon(Icons.calendar_month_outlined),
              selectedIcon: Icon(Icons.calendar_month, color: kPrimary),
              label: context.tr('Appointments')),
          NavigationDestination(
              icon: Icon(Icons.person_outline),
              selectedIcon: Icon(Icons.person, color: kPrimary),
              label: context.tr('Profile')),
        ],
      ),
    );
  }
}
