import 'package:flutter/material.dart';
import '../core/theme.dart';
import '../data/models/specialty.dart';

/// UI-only look for each specialty (icon + color). Matches on the id OR the
/// name, so it works whether the backend ids are slugs ("cardiology") or numbers.
extension SpecialtyStyle on Specialty {
  String get _key => '$id $name'.toLowerCase();
  bool _has(List<String> words) => words.any((w) => _key.contains(w));

  IconData get icon {
    if (_has(['cardio', 'heart', 'قلب'])) return Icons.favorite_border;
    if (_has(['ophthal', 'eye', 'عيون'])) return Icons.visibility_outlined;
    if (_has(['neuro', 'brain', 'مخ'])) return Icons.psychology_outlined;
    if (_has(['pediat', 'child', 'أطفال'])) return Icons.child_care;
    if (_has(['ortho', 'bone', 'عظام'])) return Icons.accessibility_new;
    if (_has(['derma', 'skin', 'جلد'])) return Icons.spa_outlined;
    if (_has(['dent', 'teeth', 'أسنان'])) return Icons.sentiment_satisfied_alt_outlined;
    return Icons.local_hospital_outlined;
  }

  Color get color {
    if (_has(['cardio', 'heart', 'قلب'])) return kPrimary;
    if (_has(['neuro', 'brain', 'مخ'])) return kSky;
    if (_has(['pediat', 'child', 'أطفال'])) return kOrange;
    if (_has(['ophthal', 'eye', 'عيون'])) return kGreen;
    const palette = [kPrimary, kSky, kOrange, kGreen];
    return palette[id.codeUnits.fold<int>(0, (a, b) => a + b) % palette.length];
  }

  String get shortName => _has(['ophthal']) ? 'Eye care' : name;
}
