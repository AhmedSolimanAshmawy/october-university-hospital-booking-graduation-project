import 'package:flutter/material.dart' hide Text;
import 'tr_text.dart';
import '../core/theme.dart';

class Avatar extends StatelessWidget {
  final String initials;
  final double size;
  final Color color;
  const Avatar(this.initials,
      {super.key, this.size = 72, this.color = kPrimary});
  @override
  Widget build(BuildContext context) => Container(
        width: size,
        height: size,
        alignment: Alignment.center,
        decoration: BoxDecoration(
            color: color.withValues(alpha: .12),
            borderRadius: BorderRadius.circular(size * .28)),
        child: Text(initials,
            style: TextStyle(
                color: color,
                fontWeight: FontWeight.w800,
                fontSize: size * .32)),
      );
}

/// Blue gradient header + white rounded card (auth screens)


class IconBadge extends StatelessWidget {
  final IconData icon;
  final Color color;
  const IconBadge(this.icon, {super.key, this.color = kPrimary});
  @override
  Widget build(BuildContext context) => Container(
        width: 68,
        height: 68,
        decoration: BoxDecoration(
            color: color.withValues(alpha: .1),
            borderRadius: BorderRadius.circular(22)),
        child: Icon(icon, color: color, size: 32),
      );
}
