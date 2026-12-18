import 'package:flutter/material.dart' hide Text;
import '../../widgets/tr_text.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import '../../core/dates.dart';
import '../../core/l10n/tr.dart';
import '../../core/navigation.dart';
import '../../core/theme.dart';
import '../../data/models/doctor.dart';
import '../../data/models/specialty.dart';
import '../../data/repositories/mapss_repository.dart';
import '../../logic/load_status.dart';
import '../../widgets/doctor_card.dart';
import '../../widgets/specialty_style.dart';
import '../../widgets/state_views.dart';
import '../../widgets/texts.dart';
import '../booking/doctor_slots_screen.dart';
import '../booking/doctors_screen.dart';

/// Search over doctors and clinics. With an empty box it lists all doctors.
class SearchScreen extends StatefulWidget {
  const SearchScreen({super.key});
  @override
  State<SearchScreen> createState() => _SearchScreenState();
}

class _SearchScreenState extends State<SearchScreen> {
  final _q = TextEditingController();
  LoadStatus status = LoadStatus.loading;
  String? error;
  List<Doctor> doctors = const [];
  List<Specialty> specialties = const [];

  @override
  void initState() {
    super.initState();
    _load();
  }

  @override
  void dispose() {
    _q.dispose();
    super.dispose();
  }

  Future<void> _load() async {
    setState(() => status = LoadStatus.loading);
    final repo = context.read<MapssRepository>();
    try {
      final r = await Future.wait<Object?>([
        repo.getDoctors(date: nextDays(1).first),
        repo.getSpecialties(),
      ]);
      if (!mounted) return;
      setState(() {
        doctors = r[0] as List<Doctor>;
        specialties = r[1] as List<Specialty>;
        status = LoadStatus.loaded;
      });
    } on AppException catch (e) {
      _fail(e.message);
    } catch (_) {
      _fail('Something went wrong');
    }
  }

  void _fail(String message) {
    if (!mounted) return;
    setState(() {
      status = LoadStatus.failure;
      error = message;
    });
  }

  /// Matches the English text and the Arabic UI text.
  bool _match(String q, List<String> fields) => fields.any((f) =>
      f.toLowerCase().contains(q) || context.tr(f).toLowerCase().contains(q));

  @override
  Widget build(BuildContext context) {
    final q = _q.text.trim().toLowerCase();
    final specName = {for (final s in specialties) s.id: s.name};
    final foundSpecs = q.isEmpty
        ? <Specialty>[]
        : specialties.where((s) => _match(q, [s.name, s.description])).toList();
    final foundDocs = doctors
        .where((d) =>
            q.isEmpty || _match(q, [d.name, d.title, specName[d.specialtyId] ?? '']))
        .toList();

    return Scaffold(
      backgroundColor: Colors.white,
      appBar: AppBar(
        backgroundColor: Colors.white,
        elevation: 0,
        foregroundColor: kNavy,
        title: TextField(
          controller: _q,
          autofocus: true,
          onChanged: (_) => setState(() {}),
          textInputAction: TextInputAction.search,
          decoration: InputDecoration(
            hintText: context.tr('Search doctors, clinics...'),
            border: InputBorder.none,
          ),
        ),
        actions: [
          if (q.isNotEmpty)
            IconButton(
                tooltip: context.tr('Clear'),
                icon: const Icon(Icons.close),
                onPressed: () => setState(_q.clear)),
        ],
      ),
      body: SafeArea(
        child: ListView(padding: const EdgeInsets.fromLTRB(20, 8, 20, 24), children: [
          if (status == LoadStatus.loading) const LoadingView(),
          if (status == LoadStatus.failure)
            ErrorView(message: error ?? 'Something went wrong', onRetry: _load),
          if (status == LoadStatus.loaded) ...[
            if (foundSpecs.isNotEmpty) ...[
              const SectionTitle('Specialties'),
              ...foundSpecs.map((sp) => ListTile(
                    contentPadding: EdgeInsets.zero,
                    leading: Container(
                      width: 48,
                      height: 48,
                      decoration: BoxDecoration(
                          color: sp.color.withValues(alpha: .1),
                          borderRadius: BorderRadius.circular(16)),
                      child: Icon(sp.icon, color: sp.color),
                    ),
                    title: Text(sp.name,
                        style: const TextStyle(color: kNavy, fontWeight: FontWeight.w800)),
                    subtitle: Text(sp.description),
                    trailing: const Icon(Icons.chevron_right, color: kGrey),
                    onTap: () => push(context, DoctorsScreen(specialty: sp)),
                  )),
            ],
            if (foundDocs.isNotEmpty) ...[
              const SectionTitle('Doctors'),
              ...foundDocs.map((d) => Padding(
                    padding: const EdgeInsets.only(bottom: 12),
                    child: DoctorCard(d,
                        onTap: () => push(
                            context, DoctorSlotsScreen(doctor: d, date: nextDays(1).first))),
                  )),
            ],
            if (foundSpecs.isEmpty && foundDocs.isEmpty) const EmptyView('No results found'),
          ],
        ]),
      ),
    );
  }
}
