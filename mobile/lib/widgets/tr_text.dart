import 'package:flutter/material.dart' hide Text;
import 'package:flutter/material.dart' as m show Text;
import '../core/l10n/tr.dart';

/// Drop-in replacement for Flutter's [Text] that translates its string
/// according to the current locale. Files import material.dart with
/// `hide Text` and use this one instead, so every `Text('...')` is translated.
class Text extends StatelessWidget {
  final String data;
  final TextStyle? style;
  final TextAlign? textAlign;
  final TextOverflow? overflow;
  final int? maxLines;
  final bool? softWrap;

  const Text(this.data,
      {super.key, this.style, this.textAlign, this.overflow, this.maxLines, this.softWrap});

  @override
  Widget build(BuildContext context) => m.Text(
        context.tr(data),
        style: style,
        textAlign: textAlign,
        overflow: overflow,
        maxLines: maxLines,
        softWrap: softWrap,
      );
}
