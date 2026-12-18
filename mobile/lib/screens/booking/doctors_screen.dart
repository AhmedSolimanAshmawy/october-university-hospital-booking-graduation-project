import 'package:flutter/material.dart' hide Text;
import '../../widgets/tr_text.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import '../../core/dates.dart';
import '../../core/l10n/tr.dart';
import '../../core/navigation.dart';
import '../../core/theme.dart';
import '../../data/models/doctor.dart';
import '../../data/models/specialty.dart';
import '../../logic/doctors/doctors_cubit.dart';
import '../../logic/load_status.dart';
import '../../widgets/day_chip.dart';
import '../../widgets/doctor_card.dart';
import '../../widgets/state_views.dart';
import '../search/search_screen.dart';
import 'doctor_slots_screen.dart';

enum DoctorSort {
  recommended('Recommended'),
  topRated('Top rated'),
  lowestFee('Lowest fee'),
  mostExperienced('Most experienced');

  final String label;
  const DoctorSort(this.label);
}

class DoctorsScreen extends StatefulWidget {
  final Specialty specialty;
  const DoctorsScreen({super.key, required this.specialty});
  @override
  State<DoctorsScreen> createState() => _DoctorsScreenState();
}

class _DoctorsScreenState extends State<DoctorsScreen> {
  // a getter, so the day chips stay correct if the app is open past midnight
  List<DateTime> get days => nextDays(5);
  int selected = 0;
  DoctorSort sort = DoctorSort.recommended;
  bool onlyAvailable = false;

  @override
  void initState() {
    super.initState();
    _load();
  }

  Future<void> _load() => context
      .read<DoctorsCubit>()
      .load(specialtyId: widget.specialty.id, date: days[selected]);

  List<Doctor> _apply(List<Doctor> list) {
    final out = onlyAvailable ? list.where((d) => d.available).toList() : [...list];
    switch (sort) {
      case DoctorSort.recommended:
        break;
      case DoctorSort.topRated:
        out.sort((a, b) => b.rating.compareTo(a.rating));
      case DoctorSort.lowestFee:
        // doctors without a known fee go last
        out.sort((a, b) => (a.fee ?? 1 << 30).compareTo(b.fee ?? 1 << 30));
      case DoctorSort.mostExperienced:
        out.sort((a, b) => b.yearsExp.compareTo(a.yearsExp));
    }
    return out;
  }

  void _openFilter() => showModalBottomSheet<void>(
        context: context,
        backgroundColor: Colors.white,
        shape: const RoundedRectangleBorder(
            borderRadius: BorderRadius.vertical(top: Radius.circular(28))),
        builder: (ctx) => StatefulBuilder(
          builder: (ctx, setSheet) => SafeArea(
            child: Padding(
              padding: const EdgeInsets.fromLTRB(20, 20, 20, 12),
              child: Column(mainAxisSize: MainAxisSize.min, children: [
                const Align(
                    alignment: AlignmentDirectional.centerStart,
                    child: Text('Sort by',
                        style: TextStyle(
                            color: kNavy, fontSize: 20, fontWeight: FontWeight.w800))),
                const SizedBox(height: 8),
                ...DoctorSort.values.map((o) => ListTile(
                      contentPadding: EdgeInsets.zero,
                      leading: Icon(
                          o == sort ? Icons.radio_button_checked : Icons.radio_button_off,
                          color: o == sort ? kPrimary : kGrey),
                      title: Text(o.label),
                      onTap: () {
                        setState(() => sort = o);
                        setSheet(() {});
                      },
                    )),
                SwitchListTile(
                  contentPadding: EdgeInsets.zero,
                  title: const Text('Available only'),
                  value: onlyAvailable,
                  onChanged: (v) {
                    setState(() => onlyAvailable = v);
                    setSheet(() {});
                  },
                ),
                const SizedBox(height: 8),
                SizedBox(
                  width: double.infinity,
                  child: ElevatedButton(
                    onPressed: () => Navigator.pop(ctx),
                    style: ElevatedButton.styleFrom(
                        backgroundColor: kPrimary,
                        foregroundColor: Colors.white,
                        padding: const EdgeInsets.symmetric(vertical: 16),
                        shape: RoundedRectangleBorder(
                            borderRadius: BorderRadius.circular(18))),
                    child: const Text('Done'),
                  ),
                ),
              ]),
            ),
          ),
        ),
      );

  @override
  Widget build(BuildContext context) => Scaffold(
        appBar: AppBar(
          backgroundColor: Colors.white,
          surfaceTintColor: Colors.white,
          centerTitle: true,
          title: Text('${widget.specialty.name} Doctors',
              style: const TextStyle(color: kNavy, fontWeight: FontWeight.w800)),
          iconTheme: const IconThemeData(color: kNavy),
          actions: [
            IconButton(
                tooltip: context.tr('Search'),
                icon: const Icon(Icons.search, color: kNavy),
                onPressed: () => push(context, const SearchScreen())),
            const SizedBox(width: 8),
          ],
        ),
        body: BlocBuilder<DoctorsCubit, DoctorsState>(
          builder: (context, s) {
            final shown = _apply(s.doctors);
            return RefreshIndicator(
              onRefresh: _load,
              child: ListView(
                  physics: const AlwaysScrollableScrollPhysics(),
                  padding: const EdgeInsets.all(16),
                  children: [
            Row(children: [
              Expanded(
                child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                  const Text('Choose your doctor',
                      style: TextStyle(fontSize: 30, color: kNavy)),
                  const SizedBox(height: 6),
                  Text(
                      s.status == LoadStatus.loaded
                          ? '${shown.length} specialists available'
                          : ' ',
                      style: const TextStyle(color: kGrey, fontSize: 16)),
                ]),
              ),
              Semantics(
                button: true,
                child: GestureDetector(
                  onTap: _openFilter,
                  child: Container(
                    padding: const EdgeInsets.symmetric(horizontal: 18, vertical: 14),
                    decoration: BoxDecoration(
                        color: const Color(0xFFEAF4FC),
                        borderRadius: BorderRadius.circular(20)),
                    child: const Row(children: [
                      Icon(Icons.tune, color: kPrimary),
                      SizedBox(width: 8),
                      Text('Filter',
                          style: TextStyle(color: kPrimary, fontWeight: FontWeight.w800)),
                    ]),
                  ),
                ),
              ),
            ]),
            const SizedBox(height: 20),
            Row(
                children: List.generate(
                    days.length,
                    (i) => DayChip(i == 0 ? 'Today' : weekdayShort(days[i]), '${days[i].day}',
                        selected == i, () {
                      setState(() => selected = i);
                      _load();
                    }))),
            const SizedBox(height: 20),
            Row(children: [
              Text(selected == 0 ? 'Available today' : 'Available ${weekdayShort(days[selected])}',
                  style: const TextStyle(
                      color: kNavy, fontWeight: FontWeight.w800, fontSize: 16)),
              const Spacer(),
              GestureDetector(
                behavior: HitTestBehavior.opaque,
                onTap: _openFilter,
                child: Text('${sort.label} ›', style: const TextStyle(color: kGrey)),
              ),
            ]),
            const SizedBox(height: 14),
            if (s.status == LoadStatus.loading) const LoadingView(),
            if (s.status == LoadStatus.failure)
              ErrorView(message: s.error ?? 'Something went wrong', onRetry: _load),
            if (s.status == LoadStatus.loaded && shown.isEmpty)
              const EmptyView('No doctors available'),
            ...shown.map((d) => Padding(
                  padding: const EdgeInsets.only(bottom: 14),
                  child: DoctorCard(d,
                      onTap: () => push(
                          context, DoctorSlotsScreen(doctor: d, date: days[selected]))),
                )),
          ]));
          },
        ),
      );
}
