import 'dart:async';
import 'dart:ui';
import 'package:flutter/material.dart';
import 'app.dart';
import 'core/config.dart';
import 'core/logger.dart';
import 'data/local/session_storage.dart';
import 'data/repositories/api_mapss_repository.dart';
import 'data/repositories/fake_mapss_repository.dart';
import 'data/repositories/mapss_repository.dart';

Future<void> main() async {
  // Every uncaught error (Flutter, platform, async) goes through AppLog.error.
  // To enable crash reporting, set AppLog.reporter here (Sentry / Crashlytics).
  await runZonedGuarded(() async {
    WidgetsFlutterBinding.ensureInitialized();

    FlutterError.onError = (details) {
      FlutterError.presentError(details);
      AppLog.error(details.exception, details.stack, 'flutter');
    };
    PlatformDispatcher.instance.onError = (error, stack) {
      AppLog.error(error, stack, 'platform');
      return true;
    };

    if (!kUseFakeApi && kBaseUrl.contains('example.com')) {
      AppLog.info('WARNING: BASE_URL is still the placeholder. '
          'Run with --dart-define=BASE_URL=https://your-api/v1');
    }

    final storage = await SessionStorage.create();
    final MapssRepository repository =
        kUseFakeApi ? FakeMapssRepository(storage) : ApiMapssRepository(storage: storage);
    runApp(MapssApp(repository: repository, storage: storage));
  }, (error, stack) => AppLog.error(error, stack, 'zone'));
}
