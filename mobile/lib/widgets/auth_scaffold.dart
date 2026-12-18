import 'package:flutter/material.dart' hide Text;
import 'tr_text.dart';
import '../core/theme.dart';
import 'lang_toggle.dart';
import 'logo.dart';

class AuthScaffold extends StatelessWidget {
  final Widget child;
  final bool back;
  const AuthScaffold({super.key, required this.child, this.back = false});
  @override
  Widget build(BuildContext context) => Scaffold(
        backgroundColor: kBg,
        body: Stack(children: [
          Container(
            height: 300,
            decoration: const BoxDecoration(gradient: kHeaderGradient),
          ),
          SafeArea(
            child: SingleChildScrollView(
              padding: const EdgeInsets.fromLTRB(16, 4, 16, 24),
              child: Column(children: [
                const Align(
                    alignment: AlignmentDirectional.centerEnd,
                    child: LangToggle(color: kNavy)),
                const Logo(size: 96),
                const SizedBox(height: 8),
                const Text('MAPSS',
                    style: TextStyle(
                        color: kNavy,
                        fontSize: 24,
                        fontWeight: FontWeight.w900,
                        letterSpacing: 4)),
                const Text('O6U HOSPITAL',
                    style: TextStyle(
                        color: kNavy,
                        fontSize: 11,
                        letterSpacing: 2,
                        fontWeight: FontWeight.w700)),
                const SizedBox(height: 20),
                Container(
                  width: double.infinity,
                  padding: const EdgeInsets.all(24),
                  decoration: BoxDecoration(
                    color: Colors.white,
                    borderRadius: BorderRadius.circular(32),
                    boxShadow: [
                      BoxShadow(
                          color: Colors.black.withValues(alpha: .08), blurRadius: 24)
                    ],
                  ),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      if (back) ...[
                        GestureDetector(
                          onTap: () => Navigator.maybePop(context),
                          child: const Row(mainAxisSize: MainAxisSize.min, children: [
                            Icon(Icons.arrow_back, color: kGrey),
                            SizedBox(width: 8),
                            Text('Back',
                                style: TextStyle(
                                    color: kGrey, fontWeight: FontWeight.w700)),
                          ]),
                        ),
                        const SizedBox(height: 20),
                      ],
                      child,
                    ],
                  ),
                ),
              ]),
            ),
          ),
        ]),
      );
}
