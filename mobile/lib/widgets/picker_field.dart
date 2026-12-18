import 'package:flutter/material.dart' hide Text;
import 'tr_text.dart';
import '../core/theme.dart';

/// A tappable field that looks like [AppField] (used for date and list pickers).
class PickerField extends StatelessWidget {
  final String label, hint;
  final IconData icon;

  /// null = nothing chosen yet (the hint is shown).
  final String? value;
  final VoidCallback onTap;
  const PickerField({
    super.key,
    required this.label,
    required this.hint,
    required this.icon,
    required this.value,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) => Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Padding(
            padding: const EdgeInsets.only(left: 6, bottom: 8),
            child: Text(label,
                style: const TextStyle(
                    color: kNavy, fontWeight: FontWeight.w700, fontSize: 15)),
          ),
          Semantics(
            button: true,
            child: GestureDetector(
              behavior: HitTestBehavior.opaque,
              onTap: onTap,
              child: Container(
                padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 18),
                decoration: BoxDecoration(
                    borderRadius: BorderRadius.circular(24),
                    border: Border.all(color: kBorder)),
                child: Row(children: [
                  Icon(icon, color: const Color(0xFF9CA3AF)),
                  const SizedBox(width: 12),
                  Expanded(
                    child: Text(value ?? hint,
                        style: TextStyle(
                            fontSize: 16,
                            color: value == null ? const Color(0xFF9CA3AF) : kNavy)),
                  ),
                  const Icon(Icons.arrow_drop_down, color: kGrey),
                ]),
              ),
            ),
          ),
        ],
      );
}
