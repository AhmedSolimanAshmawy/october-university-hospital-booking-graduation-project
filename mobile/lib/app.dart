import 'package:flutter/material.dart' hide Text;
import 'widgets/tr_text.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:flutter_localizations/flutter_localizations.dart';
import 'core/navigation.dart';
import 'core/session.dart';
import 'core/theme.dart';
import 'data/local/session_storage.dart';
import 'data/repositories/mapss_repository.dart';
import 'logic/appointments/appointments_cubit.dart';
import 'logic/auth/auth_bloc.dart';
import 'logic/booking/booking_bloc.dart';
import 'logic/doctors/doctors_cubit.dart';
import 'logic/home/home_cubit.dart';
import 'logic/notifications/notifications_cubit.dart';
import 'logic/profile/profile_cubit.dart';
import 'logic/queue/queue_cubit.dart';
import 'logic/settings/locale_cubit.dart';
import 'screens/auth/login_screen.dart';
import 'screens/splash_screen.dart';

class MapssApp extends StatelessWidget {
  final MapssRepository repository;
  final SessionStorage storage;
  const MapssApp({super.key, required this.repository, required this.storage});

  @override
  Widget build(BuildContext context) => RepositoryProvider<MapssRepository>.value(
        value: repository,
        child: MultiBlocProvider(
          providers: [
            BlocProvider(create: (_) => LocaleCubit(storage, repository)),
            BlocProvider(create: (_) => AuthBloc(repository)),
            BlocProvider(create: (_) => HomeCubit(repository)),
            BlocProvider(create: (_) => DoctorsCubit(repository)),
            BlocProvider(create: (_) => BookingBloc(repository)),
            BlocProvider(create: (_) => AppointmentsCubit(repository)),
            BlocProvider(create: (_) => QueueCubit(repository)),
            BlocProvider(create: (_) => ProfileCubit(repository)),
            BlocProvider(create: (_) => NotificationsCubit(repository)),
          ],
          // The server rejected the saved token (HTTP 401) → wipe in-memory
          // data and go back to the login screen from anywhere in the app.
          child: BlocListener<AuthBloc, AuthState>(
            listenWhen: (p, c) =>
                p.status != c.status && c.status == AuthStatus.sessionExpired,
            listener: (context, s) {
              resetSessionState(context);
              navigatorKey.currentState?.pushAndRemoveUntil(
                  MaterialPageRoute(builder: (_) => const LoginScreen()), (r) => false);
              messengerKey.currentState?.showSnackBar(SnackBar(
                  content: Text(s.error ?? 'Your session expired. Please sign in again.'),
                  behavior: SnackBarBehavior.floating));
            },
            child: BlocBuilder<LocaleCubit, Locale>(
              builder: (context, locale) => MaterialApp(
                title: 'MAPSS',
                debugShowCheckedModeBanner: false,
                navigatorKey: navigatorKey,
                scaffoldMessengerKey: messengerKey,
                locale: locale,
                supportedLocales: const [Locale('en'), Locale('ar')],
                localizationsDelegates: const [
                  GlobalMaterialLocalizations.delegate,
                  GlobalWidgetsLocalizations.delegate,
                  GlobalCupertinoLocalizations.delegate,
                ],
                theme: ThemeData(
                  useMaterial3: true,
                  scaffoldBackgroundColor: Colors.white,
                  colorScheme: ColorScheme.fromSeed(seedColor: kPrimary),
                  // Roboto has no Arabic glyphs → bundled Tajawal for Arabic.
                  fontFamily: locale.languageCode == 'ar' ? 'Tajawal' : 'Roboto',
                ),
                onGenerateInitialRoutes: (initialRoute) =>
                    [MaterialPageRoute<void>(builder: (_) => const SplashScreen())],
                // Any other link opened from outside is ignored.
                onUnknownRoute: (_) =>
                    MaterialPageRoute<void>(builder: (_) => const _CloseImmediately()),
              ),
            ),
          ),
        ),
      );
}

class _CloseImmediately extends StatefulWidget {
  const _CloseImmediately();
  @override
  State<_CloseImmediately> createState() => _CloseImmediatelyState();
}

class _CloseImmediatelyState extends State<_CloseImmediately> {
  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (mounted) Navigator.of(context).pop();
    });
  }

  @override
  Widget build(BuildContext context) => const SizedBox.shrink();
}
