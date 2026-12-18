import 'package:flutter/material.dart' hide Text;
import 'tr_text.dart';
import '../core/theme.dart';
import '../core/validators.dart';

/// Strength bar + the 4 password rules (shared by register / reset / change).
class PasswordChecklist extends StatelessWidget {
  final String password;
  const PasswordChecklist(this.password, {super.key});

  Widget _rule(String t, bool ok) => Expanded(
        child: Row(children: [
          Icon(ok ? Icons.check_circle : Icons.info_outline,
              size: 18, color: ok ? kGreen : const Color(0xFF9CA3AF)),
          const SizedBox(width: 8),
          Flexible(
              child: Text(t, style: TextStyle(color: ok ? kGreen : kGrey, fontSize: 12))),
        ]),
      );

  @override
  Widget build(BuildContext context) {
    final rules = passwordRules(password);
    final score = rules.where((r) => r).length;
    final barColor = score <= 1 ? Colors.red : (score <= 3 ? kOrange : kGreen);
    return Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
      Row(children: [
        ...List.generate(
            4,
            (i) => Expanded(
                  child: Container(
                      height: 5,
                      margin: const EdgeInsetsDirectional.only(end: 6),
                      decoration: BoxDecoration(
                          color: i < score ? barColor : kBorder,
                          borderRadius: BorderRadius.circular(4))),
                )),
        const Text('Password strength', style: TextStyle(color: kGrey, fontSize: 12)),
      ]),
      const SizedBox(height: 14),
      Container(
        padding: const EdgeInsets.all(16),
        decoration: BoxDecoration(
            color: const Color(0xFFF9FAFB), borderRadius: BorderRadius.circular(20)),
        child: Column(children: [
          Row(children: [
            _rule('At least 8 characters', rules[0]),
            _rule('One uppercase letter', rules[1]),
          ]),
          const SizedBox(height: 12),
          Row(children: [
            _rule('One lowercase letter', rules[2]),
            _rule('One number', rules[3]),
          ]),
        ]),
      ),
    ]);
  }
}
