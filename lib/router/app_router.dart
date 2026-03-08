import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';
import '../services/user_manager.dart';
import '../pages/login_page.dart';
import '../pages/main_page.dart';
import '../pages/settings/profile_page.dart';
import '../pages/settings/activate_member_page.dart';
import '../pages/settings/webview_page.dart';
import '../widgets/app_button.dart';
import 'routes.dart';

/// 路由管理
class AppRouter {
  static final GlobalKey<NavigatorState> navigatorKey =
      GlobalKey<NavigatorState>();

  static final GoRouter router = GoRouter(
    navigatorKey: navigatorKey,
    initialLocation: Routes.home,
    debugLogDiagnostics: true,
    redirect: (context, state) {
      final isLoggedIn = UserManager.instance.isLoggedIn;
      final isLoginRoute = state.matchedLocation == Routes.login;

      // 未登录且不在登录页，跳转到登录页
      if (!isLoggedIn && !isLoginRoute) {
        return Routes.login;
      }

      // 已登录且在登录页，跳转到首页
      if (isLoggedIn && isLoginRoute) {
        return Routes.home;
      }

      return null;
    },
    routes: [
      GoRoute(
        path: Routes.login,
        name: Routes.loginName,
        builder: (context, state) => const LoginPage(),
      ),
      GoRoute(
        path: Routes.home,
        name: Routes.homeName,
        builder: (context, state) => const MainPage(),
      ),
      GoRoute(
        path: Routes.profile,
        name: Routes.profileName,
        builder: (context, state) => const ProfilePage(),
      ),
      GoRoute(
        path: Routes.activateMember,
        name: Routes.activateMemberName,
        builder: (context, state) => const ActivateMemberPage(),
      ),
      GoRoute(
        path: Routes.freeCardCode,
        name: Routes.freeCardCodeName,
        builder: (context, state) {
          final extra = state.extra;
          String title = 'Free Card Code';
          String url = '';
          if (extra is Map<String, String>) {
            title = extra['title'] ?? title;
            url = extra['url'] ?? url;
          }
          return WebViewPage(title: title, url: url);
        },
      ),
    ],
    errorBuilder: (context, state) => Scaffold(
      appBar: AppBar(title: const Text('Page Not Found')),
      body: Center(
        child: Column(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            Icon(
              Icons.error_outline,
              size: 64,
              color: Theme.of(context).colorScheme.outline,
            ),
            const SizedBox(height: 16),
            Text(
              'Path ${state.uri} not found',
              style: TextStyle(
                color: Theme.of(context).colorScheme.onSurfaceVariant,
              ),
            ),
            const SizedBox(height: 24),
            AppButton.primary(
              text: 'Back to Home',
              onPressed: () => context.go(Routes.home),
            ),
          ],
        ),
      ),
    ),
  );
}
