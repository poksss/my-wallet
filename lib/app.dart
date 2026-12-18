import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';

import 'core/constants/app_constants.dart';
import 'core/providers/core_providers.dart';
import 'core/router/app_router.dart';
import 'core/theme/app_theme.dart';
import 'features/security/presentation/providers/security_providers.dart';
import 'features/security/presentation/screens/lock_screen.dart';
import 'features/transactions/presentation/screens/recurring_transactions_screen.dart';

class MyWalletApp extends ConsumerStatefulWidget {
  const MyWalletApp({super.key});

  @override
  ConsumerState<MyWalletApp> createState() => _MyWalletAppState();
}

class _MyWalletAppState extends ConsumerState<MyWalletApp>
    with WidgetsBindingObserver {
  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addObserver(this);
    // Jalankan catch-up transaksi berulang yang jatuh tempo secara non-blocking.
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (!mounted) return;
      ref.read(recurringRepositoryProvider).processDueRecurring().catchError(
        (_) => 0,
      );
    });
  }

  @override
  void dispose() {
    WidgetsBinding.instance.removeObserver(this);
    super.dispose();
  }

  @override
  void didChangeAppLifecycleState(AppLifecycleState state) {
    if (state == AppLifecycleState.paused ||
        state == AppLifecycleState.inactive) {
      ref.read(securityProvider.notifier).onAppPaused();
    } else if (state == AppLifecycleState.resumed) {
      ref.read(securityProvider.notifier).onAppResumed();
    }
  }

  @override
  Widget build(BuildContext context) {
    final router = ref.watch(appRouterProvider);
    final themeMode = ref.watch(themeModeProvider);
    final security = ref.watch(securityProvider);

    return MaterialApp.router(
      title: AppConstants.appName,
      debugShowCheckedModeBanner: false,
      theme: AppTheme.light(),
      darkTheme: AppTheme.dark(),
      themeMode: themeMode,
      routerConfig: router,
      builder: (context, child) {
        return Stack(
          children: [
            ?child,
            if (security.isLocked) const Positioned.fill(child: LockScreen()),
          ],
        );
      },
    );
  }
}
