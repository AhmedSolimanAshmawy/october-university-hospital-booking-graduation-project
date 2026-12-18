import 'package:flutter/material.dart' hide Text;
import 'tr_text.dart';
import '../core/theme.dart';

class DayChip extends StatelessWidget {
  final String label, num;
  final bool selected;
  final VoidCallback onTap;
  const DayChip(this.label, this.num, this.selected, this.onTap, {super.key});
  @override
  Widget build(BuildContext context) => Expanded(
        child: Semantics(
          button: true,
          selected: selected,
          label: '$label $num',
          child: GestureDetector(
          onTap: onTap,
          child: Container(
            margin: const EdgeInsets.symmetric(horizontal: 4),
            padding: const EdgeInsets.symmetric(vertical: 14),
            decoration: BoxDecoration(
              color: selected ? kPrimary : Colors.white,
              borderRadius: BorderRadius.circular(22),
              border: Border.all(color: selected ? kPrimary : kBorder),
            ),
            child: Column(children: [
              Text(label,
                  style: TextStyle(
                      color: selected ? Colors.white : kGrey, fontSize: 13)),
              const SizedBox(height: 6),
              Text(num,
                  style: TextStyle(
                      color: selected ? Colors.white : kNavy,
                      fontSize: 20,
                      fontWeight: FontWeight.w800)),
            ]),
          ),
        )),
      );
}
