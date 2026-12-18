import 'package:flutter/material.dart' hide Text;
import 'tr_text.dart';
import '../core/dates.dart';
import '../core/l10n/tr.dart';
import '../core/theme.dart';
import 'picker_field.dart';

/// Date-of-birth picker. The age is calculated here and shown under the field,
/// so the patient never types it.
class DobField extends StatelessWidget {
  final DateTime? value;
  final ValueChanged<DateTime> onChanged;
  const DobField({super.key, required this.value, required this.onChanged});

  Future<void> _pick(BuildContext context) async {
    final now = DateTime.now();
    final today = DateTime(now.year, now.month, now.day);
    final picked = await showDatePicker(
      context: context,
      initialDate: value ?? DateTime(today.year - 25, today.month, today.day),
      firstDate: DateTime(today.year - 120, 1, 1),
      lastDate: today,
      helpText: context.tr('Select date of birth'),
    );
    if (picked != null) onChanged(DateTime(picked.year, picked.month, picked.day));
  }

  /// "Age: 27 years" / "Age: 1 year" / "Under 1 year"
  static String ageText(int age) {
    if (age < 1) return 'Under 1 year';
    return age == 1 ? 'Age: 1 year' : 'Age: $age years';
  }

  @override
  Widget build(BuildContext context) => Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          PickerField(
            label: 'Date of birth',
            hint: 'Select date of birth',
            icon: Icons.cake_outlined,
            value: value == null ? null : longDate(value!),
            onTap: () => _pick(context),
          ),
          if (value != null)
            Padding(
              padding: const EdgeInsets.only(left: 6, top: 8),
              child: Text(ageText(ageFromBirthDate(value!)),
                  style: const TextStyle(
                      color: kPrimary, fontWeight: FontWeight.w800, fontSize: 14)),
            ),
        ],
      );
}
