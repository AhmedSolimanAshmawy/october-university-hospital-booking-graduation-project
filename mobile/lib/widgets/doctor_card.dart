import 'package:flutter/material.dart' hide Text;
import 'tr_text.dart';
import '../core/theme.dart';
import '../data/models/doctor.dart';
import 'avatar.dart';

class DoctorCard extends StatelessWidget {
  final Doctor doctor;
  final VoidCallback onTap;
  const DoctorCard(this.doctor, {super.key, required this.onTap});

  @override
  Widget build(BuildContext context) => Semantics(
        button: true,
        label: doctor.name,
        child: GestureDetector(
        onTap: onTap,
        child: Container(
          padding: const EdgeInsets.all(14),
          decoration: BoxDecoration(
              color: Colors.white,
              borderRadius: BorderRadius.circular(28),
              border: Border.all(color: kBorder)),
          child: Row(children: [
            Avatar(doctor.initials, size: 90, color: doctor.color),
            const SizedBox(width: 16),
            Expanded(
              child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                Row(children: [
                  Flexible(
                    child: Text(doctor.name,
                        overflow: TextOverflow.ellipsis,
                        style: const TextStyle(
                            color: kNavy, fontSize: 18, fontWeight: FontWeight.w800)),
                  ),
                  const SizedBox(width: 6),
                  const Icon(Icons.verified, color: kPrimary, size: 22),
                ]),
                const SizedBox(height: 4),
                Text(doctor.title, style: const TextStyle(color: kGrey, fontSize: 15)),
                const SizedBox(height: 8),
                if (doctor.rating > 0 || doctor.yearsExp > 0)
                  Row(children: [
                    if (doctor.rating > 0) ...[
                      const Icon(Icons.star_border, color: kOrange, size: 22),
                      const SizedBox(width: 4),
                      Text(doctor.rating.toStringAsFixed(1),
                          style: const TextStyle(
                              color: kOrange, fontWeight: FontWeight.w800)),
                      const SizedBox(width: 12),
                    ],
                    if (doctor.yearsExp > 0)
                      Text('${doctor.yearsExp} yrs exp.',
                          style: const TextStyle(color: kGrey)),
                  ]),
                const SizedBox(height: 6),
                Row(children: [
                  Icon(Icons.circle,
                      color: doctor.available ? kGreen : kGrey, size: 10),
                  const SizedBox(width: 6),
                  Text(doctor.available ? 'Available' : 'Fully booked',
                      style: TextStyle(color: doctor.available ? kGreen : kGrey)),
                ]),
              ]),
            ),
            const Icon(Icons.chevron_right, color: kGrey),
          ]),
        ),
      ));
}
