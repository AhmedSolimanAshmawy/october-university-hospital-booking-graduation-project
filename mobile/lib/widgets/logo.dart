import 'package:flutter/material.dart';

/// October 6 University Hospital logo, shown as a white circle.
class Logo extends StatelessWidget {
  final double size;
  const Logo({super.key, this.size = 56});
  @override
  Widget build(BuildContext context) => Container(
        width: size,
        height: size,
        padding: EdgeInsets.all(size * .03),
        decoration: BoxDecoration(
          color: Colors.white,
          shape: BoxShape.circle,
          boxShadow: [
            BoxShadow(color: Colors.black.withValues(alpha: .15), blurRadius: 16)
          ],
        ),
        child: ClipOval(
          child: Image.asset('assets/images/logo.png', fit: BoxFit.cover),
        ),
      );
}
