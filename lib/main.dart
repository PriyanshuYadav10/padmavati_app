import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import 'core/constants/app_constants.dart';
import 'core/notifications/push_service.dart';
import 'core/providers/app_providers.dart';
import 'core/storage/local_storage.dart';
import 'core/theme/app_theme.dart';
import 'features/splash/presentation/splash_screen.dart';

/// Global navigator key so push-notification taps can open a chat from anywhere.
final navigatorKey = GlobalKey<NavigatorState>();

Future<void> main() async {
  WidgetsFlutterBinding.ensureInitialized();

  // Initialise local storage before the app starts so settings (passcode,
  // templates) are available synchronously to providers.
  final localStorage = await LocalStorage.init();

  runApp(
    ProviderScope(
      overrides: [
        localStorageProvider.overrideWithValue(localStorage),
      ],
      child: const PadmavatiApp(),
    ),
  );
}

class PadmavatiApp extends ConsumerStatefulWidget {
  const PadmavatiApp({super.key});

  @override
  ConsumerState<PadmavatiApp> createState() => _PadmavatiAppState();
}

class _PadmavatiAppState extends ConsumerState<PadmavatiApp> {
  @override
  void initState() {
    super.initState();
    // Fire-and-forget push setup; safely no-ops if Firebase isn't configured.
    WidgetsBinding.instance.addPostFrameCallback((_) {
      ref.read(pushServiceProvider).init(navigatorKey);
    });
  }

  @override
  Widget build(BuildContext context) {
    return MaterialApp(
      title: AppConstants.appName,
      debugShowCheckedModeBanner: false,
      navigatorKey: navigatorKey,
      theme: AppTheme.light,
      themeMode: ThemeMode.light, // Light theme only, as specified.
      home: const SplashScreen(),
    );
  }
}
