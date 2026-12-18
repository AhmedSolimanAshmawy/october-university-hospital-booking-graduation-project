import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import '../core/theme.dart';
import '../logic/settings/locale_cubit.dart';

/// Small "EN / ع" switch. Available on every screen that needs it, including
/// the login and registration screens.
class LangToggle extends StatelessWidget {
  final Color color;
  const LangToggle({super.key, this.color = kNavy});

  @override
  Widget build(BuildContext context) {
    final isAr = Localizations.localeOf(context).languageCode == 'ar';
    return Semantics(
      button: true,
      label: isAr ? 'Switch to English' : 'التبديل إلى العربية',
      child: GestureDetector(
        behavior: HitTestBehavior.opaque,
        onTap: () => context.read<LocaleCubit>().toggle(),
        child: Padding(
          padding: const EdgeInsets.all(8),
          child: Row(mainAxisSize: MainAxisSize.min, children: [
            Icon(Icons.language, color: color),
            Text(isAr ? ' EN' : ' ع', style: TextStyle(color: color, fontSize: 16)),
          ]),
        ),
      ),
    );
  }
}
