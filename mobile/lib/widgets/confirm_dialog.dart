import 'package:flutter/material.dart' hide Text;
import 'tr_text.dart';
import '../core/theme.dart';

/// Yes/No dialog. Returns true only if the user confirms.
Future<bool> confirmDialog(
  BuildContext context, {
  required String title,
  required String message,
  required String confirmLabel,
  String cancelLabel = 'Keep it',
  bool danger = false,
}) async {
  final r = await showDialog<bool>(
    context: context,
    builder: (ctx) => AlertDialog(
      title: Text(title, style: const TextStyle(color: kNavy, fontWeight: FontWeight.w800)),
      content: Text(message, style: const TextStyle(color: kGrey)),
      actions: [
        TextButton(onPressed: () => Navigator.pop(ctx, false), child: Text(cancelLabel)),
        TextButton(
          onPressed: () => Navigator.pop(ctx, true),
          child: Text(confirmLabel,
              style: TextStyle(
                  color: danger ? Colors.red : kPrimary, fontWeight: FontWeight.w800)),
        ),
      ],
    ),
  );
  return r ?? false;
}
