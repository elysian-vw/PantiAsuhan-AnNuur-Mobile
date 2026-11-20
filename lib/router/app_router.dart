// lib/router/app_router.dart

import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';
import 'package:annuur_mobile/providers/auth_provider.dart';
import 'package:annuur_mobile/ui/screens/splash_screen.dart';
import 'package:annuur_mobile/ui/screens/auth/login_screen.dart';
import 'package:annuur_mobile/ui/screens/auth/register_screen.dart';
import 'package:annuur_mobile/ui/screens/home/main_scaffold.dart';
import 'package:annuur_mobile/ui/screens/donation/create_donation_screen.dart';
import 'package:annuur_mobile/ui/screens/donation/donation_detail_screen.dart';
import 'package:annuur_mobile/ui/screens/payment/payment_webview_screen.dart';
import 'package:annuur_mobile/ui/screens/profile/edit_profile_screen.dart';
import 'package:annuur_mobile/ui/screens/profile/change_password_screen.dart';

class AppRouter {
  static final _rootKey = GlobalKey<NavigatorState>();

  static GoRouter createRouter(AuthProvider authProvider) {
    return GoRouter(
      navigatorKey: _rootKey,
      refreshListenable: authProvider,
      initialLocation: '/',
      redirect: (context, state) {
        final status = authProvider.status;
        final location = state.matchedLocation;
        final isAtSplash = location == '/';
        final isAtLogin = location == '/login';
        final isAtRegister = location == '/register';
        final requiresAuth =
            location == '/home/edit-profile' ||
            location == '/home/change-password';

        if (status == AuthStatus.initial || status == AuthStatus.unavailable) {
          return isAtSplash ? null : '/';
        }
        if (status == AuthStatus.unauthenticated) {
          if (isAtSplash) return '/home';
          if (requiresAuth) return '/login';
          return null;
        }
        if (status == AuthStatus.authenticated) {
          if (isAtSplash || isAtLogin || isAtRegister) return '/home';
        }
        return null;
      },
      routes: [
        GoRoute(path: '/', builder: (context, state) => const SplashScreen()),
        GoRoute(
          path: '/login',
          pageBuilder: (context, state) => CustomTransitionPage(
            key: state.pageKey,
            child: const LoginScreen(),
            transitionDuration: const Duration(milliseconds: 300),
            transitionsBuilder:
                (context, animation, secondaryAnimation, child) {
                  final curved = CurvedAnimation(
                    parent: animation,
                    curve: Curves.easeOutCubic,
                  );
                  return FadeTransition(
                    opacity: curved,
                    child: SlideTransition(
                      position: Tween<Offset>(
                        begin: const Offset(0, 0.04),
                        end: Offset.zero,
                      ).animate(curved),
                      child: child,
                    ),
                  );
                },
          ),
        ),
        GoRoute(
          path: '/register',
          pageBuilder: (context, state) => CustomTransitionPage(
            key: state.pageKey,
            child: const RegisterScreen(),
            transitionDuration: const Duration(milliseconds: 300),
            transitionsBuilder:
                (context, animation, secondaryAnimation, child) {
                  final curved = CurvedAnimation(
                    parent: animation,
                    curve: Curves.easeOutCubic,
                  );
                  return FadeTransition(
                    opacity: curved,
                    child: SlideTransition(
                      position: Tween<Offset>(
                        begin: const Offset(0, 0.04),
                        end: Offset.zero,
                      ).animate(curved),
                      child: child,
                    ),
                  );
                },
          ),
        ),
        GoRoute(
          path: '/home',
          pageBuilder: (context, state) => CustomTransitionPage(
            key: state.pageKey,
            child: const MainScaffold(),
            transitionDuration: const Duration(milliseconds: 320),
            transitionsBuilder:
                (context, animation, secondaryAnimation, child) {
                  final curved = CurvedAnimation(
                    parent: animation,
                    curve: Curves.easeOutCubic,
                  );
                  return FadeTransition(
                    opacity: curved,
                    child: ScaleTransition(
                      scale: Tween<double>(begin: 0.98, end: 1.0).animate(
                        curved,
                      ),
                      child: child,
                    ),
                  );
                },
          ),
          routes: [
            GoRoute(
              path: 'donate',
              builder: (context, state) => const CreateDonationScreen(),
            ),
            GoRoute(
              path: 'donation/:id',
              builder: (context, state) => DonationDetailScreen(
                donationId: int.parse(state.pathParameters['id']!),
              ),
            ),
            GoRoute(
              path: 'pay',
              builder: (context, state) {
                final extra = state.extra as Map<String, String>;
                return PaymentWebviewScreen(
                  paymentUrl: extra['url']!,
                  returnUrl: extra['returnUrl'],
                  donationId: int.parse(extra['donationId']!),
                );
              },
            ),
            GoRoute(
              path: 'edit-profile',
              builder: (context, state) => const EditProfileScreen(),
            ),
            GoRoute(
              path: 'change-password',
              builder: (context, state) => const ChangePasswordScreen(),
            ),
          ],
        ),
      ],
    );
  }
}
