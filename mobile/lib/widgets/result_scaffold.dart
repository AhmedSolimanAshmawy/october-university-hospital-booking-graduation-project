import 'package:flutter/material.dart' hide Text;
import 'tr_text.dart';
import '../core/theme.dart';
import 'texts.dart';

class ResultScaffold extends StatelessWidget {
  final IconData icon;
  final Color color;
  final String eyebrow, title;
  final List<Widget> body;
  const ResultScaffold(
      {super.key,
      required this.icon,
      required this.color,
      required this.eyebrow,
      required this.title,
      required this.body});
  @override
  Widget build(BuildContext context) => Scaffold(
        body: SafeArea(
          child: ListView(padding: const EdgeInsets.all(24), children: [
            const SizedBox(height: 30),
            Center(
              child: Container(
                width: 96,
                height: 96,
                decoration: BoxDecoration(
                    color: color.withValues(alpha: .12), shape: BoxShape.circle),
                child: Icon(icon, color: color, size: 48),
              ),
            ),
            const SizedBox(height: 24),
            Center(child: Eyebrow(eyebrow, color: color)),
            const SizedBox(height: 12),
            Text(title,
                textAlign: TextAlign.center,
                style: const TextStyle(fontSize: 30, color: kNavy, height: 1.2)),
            const SizedBox(height: 20),
            ...body,
          ]),
        ),
      );
}
