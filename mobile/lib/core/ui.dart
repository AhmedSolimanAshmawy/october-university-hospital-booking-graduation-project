import 'package:flutter/material.dart' hide Text;
import '../widgets/tr_text.dart';
import 'theme.dart';

/// True when [c] belongs to the screen currently on top of the navigator.
/// Used by BlocListeners so screens underneath do not react twice.
bool isTopRoute(BuildContext c) => ModalRoute.of(c)?.isCurrent ?? false;

void showError(BuildContext c, String msg) => _snack(c, msg, Colors.red.shade700);
void showInfo(BuildContext c, String msg) => _snack(c, msg, kNavy);

void _snack(BuildContext c, String msg, Color color) {
  ScaffoldMessenger.of(c)
    ..hideCurrentSnackBar()
    ..showSnackBar(SnackBar(
      content: Text(msg),
      backgroundColor: color,
      behavior: SnackBarBehavior.floating,
    ));
}
