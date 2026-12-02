import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:intl/date_symbol_data_local.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'core/constants/app_colors.dart';
import 'core/network/network_provider.dart';
import 'core/theme/app_theme.dart';
import 'core/widgets/circular_reveal_transition.dart';
import 'features/auth/provider/auth_provider.dart';
import 'features/home/presentation/home_screen.dart';
import 'features/landing/presentation/mobile_landing_screen.dart';

Future<void> main() async {
  WidgetsFlutterBinding.ensureInitialized();
  await initializeDateFormatting('id_ID', null);

  final prefs = await SharedPreferences.getInstance();

  runApp(
    ProviderScope(
      overrides: [
        sharedPreferencesProvider.overrideWith((ref) => prefs),
      ],
      child: const HrisApp(),
    ),
  );
}

class HrisApp extends StatelessWidget {
  const HrisApp({super.key});

  @override
  Widget build(BuildContext context) {
    return MaterialApp(
      title: 'HR Hub',
      debugShowCheckedModeBanner: false,
      theme: AppTheme.lightTheme,
      home: const AuthGate(),
    );
  }
}

class AuthGate extends ConsumerStatefulWidget {
  const AuthGate({super.key});

  @override
  ConsumerState<AuthGate> createState() => _AuthGateState();
}

class _AuthGateState extends ConsumerState<AuthGate> {
  @override
  void initState() {
    super.initState();
    Future.microtask(() {
      ref.read(authStateProvider.notifier).checkAuth();
    });
  }

  @override
  Widget build(BuildContext context) {
    ref.listen<AuthState>(authStateProvider, (previous, next) {
      if ((next.status == AuthStatus.unauthenticated &&
              previous?.status != AuthStatus.unauthenticated) ||
          (next.status == AuthStatus.authenticated &&
              previous?.status != AuthStatus.authenticated)) {
        Navigator.of(context).popUntil((route) => route.isFirst);
      }
    });

    final authState = ref.watch(authStateProvider);
    final revealOrigin = ref.watch(loginRevealOriginProvider);
    final reduceMotion = MediaQuery.disableAnimationsOf(context);
    final useInstantRevealSwap = reduceMotion ||
        (authState.status == AuthStatus.authenticated && revealOrigin != null);

    final Widget screen = switch (authState.status) {
      AuthStatus.initial => const Scaffold(
          key: ValueKey(AuthStatus.initial),
          backgroundColor: AppColors.canvasLight,
          body: Center(
            child: SizedBox(
              width: 24,
              height: 24,
              child: CircularProgressIndicator(
                strokeWidth: 2,
                valueColor: AlwaysStoppedAnimation<Color>(
                  AppColors.actionAccent,
                ),
              ),
            ),
          ),
        ),
      AuthStatus.authenticated => const HomeScreen(
          key: ValueKey(AuthStatus.authenticated),
        ),
      AuthStatus.unauthenticated => const MobileLandingScreen(
          key: ValueKey(AuthStatus.unauthenticated),
        ),
    };

    return AnimatedSwitcher(
      duration:
          useInstantRevealSwap ? Duration.zero : const Duration(milliseconds: 300),
      switchInCurve: Curves.easeOutCubic,
      switchOutCurve: Curves.easeInCubic,
      transitionBuilder: (child, animation) {
        if (useInstantRevealSwap) return child;
        final curved = CurvedAnimation(
          parent: animation,
          curve: Curves.easeOutCubic,
          reverseCurve: Curves.easeInCubic,
        );
        final scale = Tween<double>(begin: 0.975, end: 1.0).animate(curved);
        final slide = Tween<Offset>(
          begin: const Offset(0.0, 0.025),
          end: Offset.zero,
        ).animate(curved);

        return FadeTransition(
          opacity: curved,
          child: SlideTransition(
            position: slide,
            child: ScaleTransition(
              scale: scale,
              child: child,
            ),
          ),
        );
      },
      child: screen,
    );
  }
}
