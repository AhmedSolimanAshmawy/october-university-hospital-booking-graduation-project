import 'package:flutter/material.dart' hide Text;
import 'tr_text.dart';
import '../core/health.dart';
import '../core/theme.dart';

/// Male / Female choice. [value] is [kMale], [kFemale] or null (not chosen).
class GenderPicker extends StatelessWidget {
  final String? value;
  final ValueChanged<String> onChanged;
  const GenderPicker({super.key, required this.value, required this.onChanged});

  Widget _option(String v, String label, IconData icon) {
    final selected = value == v;
    return Expanded(
      child: Semantics(
        button: true,
        selected: selected,
        label: label,
        child: GestureDetector(
          behavior: HitTestBehavior.opaque,
          onTap: () => onChanged(v),
          child: Container(
            padding: const EdgeInsets.symmetric(vertical: 16),
            decoration: BoxDecoration(
              color: selected ? const Color(0xFFEAF4FC) : Colors.white,
              borderRadius: BorderRadius.circular(24),
              border: Border.all(color: selected ? kPrimary : kBorder, width: selected ? 2 : 1),
            ),
            child: Row(mainAxisAlignment: MainAxisAlignment.center, children: [
              Icon(icon, color: selected ? kPrimary : kGrey),
              const SizedBox(width: 8),
              Text(label,
                  style: TextStyle(
                      color: selected ? kPrimary : kNavy,
                      fontWeight: FontWeight.w800,
                      fontSize: 16)),
            ]),
          ),
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) => Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          const Padding(
            padding: EdgeInsets.only(left: 6, bottom: 8),
            child: Text('Gender',
                style: TextStyle(color: kNavy, fontWeight: FontWeight.w700, fontSize: 15)),
          ),
          Row(children: [
            _option(kMale, 'Male', Icons.male),
            const SizedBox(width: 12),
            _option(kFemale, 'Female', Icons.female),
          ]),
        ],
      );
}
