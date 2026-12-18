import 'package:flutter/material.dart';
import 'package:url_launcher/url_launcher.dart';
import 'config.dart';
import 'ui.dart';

/// Opens the maps app with the hospital location.
Future<void> openDirections(BuildContext context, {String? query}) async {
  final uri = Uri.https('www.google.com', '/maps/search/', {
    'api': '1',
    'query': query ?? kHospitalMapQuery,
  });
  var ok = false;
  try {
    ok = await launchUrl(uri, mode: LaunchMode.externalApplication);
  } catch (_) {}
  if (!ok && context.mounted) showError(context, 'Could not open maps');
}
