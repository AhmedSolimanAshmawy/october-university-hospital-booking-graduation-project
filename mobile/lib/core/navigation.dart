import 'package:flutter/material.dart';
import '../screens/main_shell.dart';

/// Global keys so code outside the widget tree (session expiry, deep links)
/// can navigate and show snack bars.
final GlobalKey<NavigatorState> navigatorKey = GlobalKey<NavigatorState>();
final GlobalKey<ScaffoldMessengerState> messengerKey = GlobalKey<ScaffoldMessengerState>();

void push(BuildContext c, Widget w) =>
    Navigator.push(c, MaterialPageRoute(builder: (_) => w));

void pushReplace(BuildContext c, Widget w) =>
    Navigator.pushReplacement(c, MaterialPageRoute(builder: (_) => w));

/// Clears the stack and opens the main shell on [tab]
/// (0 Home, 1 Clinics, 2 Appointments, 3 Profile).
void goHome(BuildContext c, {int tab = 0}) => Navigator.pushAndRemoveUntil(
    c,
    MaterialPageRoute(builder: (_) => MainShell(initialIndex: tab)),
    (r) => false);
