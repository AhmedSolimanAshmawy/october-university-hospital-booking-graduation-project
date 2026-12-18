import 'package:flutter/material.dart' hide Text;
import '../../widgets/tr_text.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import '../../core/l10n/tr.dart';
import '../../core/navigation.dart';
import '../../core/theme.dart';
import '../../logic/home/home_cubit.dart';
import '../../logic/load_status.dart';
import '../../widgets/specialty_style.dart';
import '../../widgets/state_views.dart';
import '../../widgets/texts.dart';
import '../booking/doctors_screen.dart';
import '../search/search_screen.dart';

class ClinicsTab extends StatelessWidget {
  const ClinicsTab({super.key});
  @override
  Widget build(BuildContext context) => SafeArea(
        child: BlocBuilder<HomeCubit, HomeState>(
          builder: (context, s) => RefreshIndicator(
            onRefresh: () => context.read<HomeCubit>().load(silent: true),
            child: ListView(
                physics: const AlwaysScrollableScrollPhysics(),
                padding: const EdgeInsets.all(16),
                children: [
            Row(children: [
              Text('MAPSS ',
                  style: TextStyle(
                      color: kNavy, fontSize: 24, fontWeight: FontWeight.w900, letterSpacing: 2)),
              Text('Clinics & Departments',
                  style: TextStyle(color: kNavy, fontSize: 18, fontWeight: FontWeight.w800)),
              const Spacer(),
              IconButton(
                  tooltip: context.tr('Search'),
                  icon: const Icon(Icons.search, color: kNavy),
                  onPressed: () => push(context, const SearchScreen())),
            ]),
            const Divider(height: 32),
            const Eyebrow('O6U Medical Care'),
            const SizedBox(height: 12),
            const Text('Find the right clinic', style: TextStyle(fontSize: 32, color: kNavy)),
            const SizedBox(height: 8),
            const Sub('Specialized care, all in one trusted hospital.'),
            const SizedBox(height: 20),
            if (s.status == LoadStatus.loading) const LoadingView(),
            if (s.status == LoadStatus.failure)
              ErrorView(
                  message: s.error ?? 'Something went wrong',
                  onRetry: () => context.read<HomeCubit>().load()),
            ...s.specialties.map((sp) => GestureDetector(
                  onTap: () => push(context, DoctorsScreen(specialty: sp)),
                  child: Container(
                    margin: const EdgeInsets.only(bottom: 14),
                    padding: const EdgeInsets.all(18),
                    decoration: BoxDecoration(
                        color: Colors.white,
                        borderRadius: BorderRadius.circular(28),
                        border: Border.all(color: kBorder)),
                    child: Row(children: [
                      Container(
                        width: 78,
                        height: 78,
                        decoration: BoxDecoration(
                            color: sp.color.withValues(alpha: .1),
                            borderRadius: BorderRadius.circular(24)),
                        child: Icon(sp.icon, color: sp.color, size: 30),
                      ),
                      const SizedBox(width: 18),
                      Expanded(
                        child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                          Text(sp.name,
                              style: const TextStyle(
                                  color: kNavy, fontSize: 19, fontWeight: FontWeight.w800)),
                          const SizedBox(height: 4),
                          Text(sp.description, style: const TextStyle(color: kGrey)),
                          if (sp.doctorsCount > 0) ...[
                            const SizedBox(height: 8),
                            Text('${sp.doctorsCount} doctors',
                                style: const TextStyle(
                                    color: kPrimary, fontWeight: FontWeight.w800)),
                          ],
                        ]),
                      ),
                      const Icon(Icons.chevron_right, color: kGrey),
                    ]),
                  ),
                )),
          ])),
        ),
      );
}
