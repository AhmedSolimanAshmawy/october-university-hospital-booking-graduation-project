import 'package:flutter/material.dart';
import 'ar.dart';

extension TrContext on BuildContext {
  /// Translates an English UI string to the current language.
  /// Registers a dependency on the locale, so the widget rebuilds when it changes.
  String tr(String s) =>
      Localizations.localeOf(this).languageCode == 'ar' ? translateAr(s) : s;
}
