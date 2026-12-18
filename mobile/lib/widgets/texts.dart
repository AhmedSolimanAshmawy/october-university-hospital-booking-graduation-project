import 'package:flutter/material.dart' hide Text;
import 'tr_text.dart';
import '../core/l10n/tr.dart';
import '../core/theme.dart';

class Eyebrow extends StatelessWidget {
  final String t;
  final Color color;
  const Eyebrow(this.t, {super.key, this.color = kPrimary});
  @override
  Widget build(BuildContext context) => Text(context.tr(t).toUpperCase(),
      style: TextStyle(
          color: color,
          fontSize: 12,
          fontWeight: FontWeight.w800,
          letterSpacing: 1.6));
}


class H1 extends StatelessWidget {
  final String t;
  const H1(this.t, {super.key});
  @override
  Widget build(BuildContext context) => Text(t,
      style: const TextStyle(fontSize: 30, color: kNavy, height: 1.2));
}


class Sub extends StatelessWidget {
  final String t;
  final TextAlign align;
  const Sub(this.t, {super.key, this.align = TextAlign.start});
  @override
  Widget build(BuildContext context) => Text(t,
      textAlign: align,
      style: const TextStyle(fontSize: 15, color: kGrey, height: 1.45));
}


class LinkText extends StatelessWidget {
  final String t;
  final VoidCallback onTap;
  const LinkText(this.t, this.onTap, {super.key});
  @override
  Widget build(BuildContext context) => Semantics(
        button: true,
        child: GestureDetector(
          behavior: HitTestBehavior.opaque,
          onTap: onTap,
          child: Padding(
            padding: const EdgeInsets.symmetric(vertical: 8),
            child: Text(t,
                style: const TextStyle(
                    color: kPrimary, fontWeight: FontWeight.w800, fontSize: 14)),
          ),
        ),
      );
}


class SectionTitle extends StatelessWidget {
  final String t;
  final VoidCallback? onSeeAll;
  const SectionTitle(this.t, {super.key, this.onSeeAll});
  @override
  Widget build(BuildContext context) => Padding(
        padding: const EdgeInsets.fromLTRB(20, 24, 20, 14),
        child: Row(children: [
          Text(t, style: const TextStyle(fontSize: 22, color: kNavy)),
          const Spacer(),
          if (onSeeAll != null) LinkText('See all', onSeeAll!),
        ]),
      );
}


class SecureNote extends StatelessWidget {
  final String t;
  const SecureNote(this.t, {super.key});
  @override
  Widget build(BuildContext context) =>
      Row(mainAxisAlignment: MainAxisAlignment.center, children: [
        const Icon(Icons.verified_user_outlined, color: kGreen, size: 20),
        const SizedBox(width: 8),
        Flexible(child: Text(t, style: const TextStyle(color: kGrey, fontSize: 13))),
      ]);
}
