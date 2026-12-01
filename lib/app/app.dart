import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../core/theme/app_theme.dart';
import '../core/theme/theme_controller.dart';
import '../core/widgets/app_toast.dart';
import '../modules/auth/presentation/providers/auth_provider.dart';
import 'navigation/routes.dart';

/// Root application widget.
/// Wraps the app with ProviderScope (done in main.dart) and
/// MaterialApp.router with GoRouter.
class ClinicApp extends ConsumerStatefulWidget {
  const ClinicApp({super.key});

  @override
  ConsumerState<ClinicApp> createState() => _ClinicAppState();
}

class _ClinicAppState extends ConsumerState<ClinicApp> {
  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addPostFrameCallback((_) {
      ref.read(authNotifierProvider.notifier).checkAuthStatus();
    });
  }

  @override
  Widget build(BuildContext context) {
    final router = ref.watch(routerProvider);

    // AppToast uses the root navigator overlay, so toasts still show
    // even when the screen that triggered them is gone.
    AppToast.navigatorKey = router.routerDelegate.navigatorKey;

    return ValueListenableBuilder<bool>(
      valueListenable: ThemeController.isDark,
      builder: (context, isDark, _) {
        return MaterialApp.router(
          title: 'Clinic Management',
          debugShowCheckedModeBanner: false,
          theme: AppTheme.lightTheme,
          darkTheme: AppTheme.darkTheme,
          themeMode: isDark ? ThemeMode.dark : ThemeMode.light,
          routerConfig: router,
          builder: (context, child) {
            final mediaQuery = MediaQuery.of(context);
            final systemScale = mediaQuery.textScaler.scale(1);
            return MediaQuery(
              data: mediaQuery.copyWith(
                textScaler: TextScaler.linear(systemScale * 1.2),
              ),
              child: child ?? const SizedBox.shrink(),
            );
          },
        );
      },
    );
  }
}
