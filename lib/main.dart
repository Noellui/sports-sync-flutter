import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import 'core/router/app_router.dart';
import 'core/theme/app_theme.dart';
import 'data/providers.dart';

void main() {
  WidgetsFlutterBinding.ensureInitialized();
  SystemChrome.setPreferredOrientations(const <DeviceOrientation>[
    DeviceOrientation.portraitUp,
  ]);
  AppTheme.applySystemChrome();
  runApp(const ProviderScope(child: TurfArenaApp()));
}

/// Root widget: theme + go_router, wrapped in the Riverpod scope above.
class TurfArenaApp extends ConsumerWidget {
  const TurfArenaApp({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final session = ref.watch(authSessionProvider);
    if (!session.hasValue) {
      return MaterialApp(
        title: 'SportsSync',
        debugShowCheckedModeBanner: false,
        theme: AppTheme.dark,
        home: Scaffold(
          body: Center(
            child: session.hasError
                ? Column(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      const Text('Could not restore your session.'),
                      TextButton(
                        onPressed: () => ref.invalidate(authSessionProvider),
                        child: const Text('Try again'),
                      ),
                    ],
                  )
                : const CircularProgressIndicator(),
          ),
        ),
      );
    }
    final router = ref.watch(appRouterProvider);
    return MaterialApp.router(
      title: 'SportsSync',
      debugShowCheckedModeBanner: false,
      theme: AppTheme.dark,
      routerConfig: router,
    );
  }
}
