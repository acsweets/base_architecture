import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';
import '../services/user_manager.dart';
import '../pages/login_page.dart';
import '../pages/home/home_page.dart';
import '../pages/settings_page.dart';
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
      // 暂时跳过登录验证，直接访问首页
      return null;

      // final isLoggedIn = UserManager.instance.isLoggedIn;
      // final isLoginRoute = state.matchedLocation == Routes.login;

      // // 未登录且不在登录页，跳转到登录页
      // if (!isLoggedIn && !isLoginRoute) {
      //   return Routes.login;
      // }

      // // 已登录且在登录页，跳转到首页
      // if (isLoggedIn && isLoginRoute) {
      //   return Routes.home;
      // }

      // return null;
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
        builder: (context, state) => const HomePage(),
      ),
      GoRoute(
        path: Routes.settings,
        name: Routes.settingsName,
        builder: (context, state) => const SettingsPage(),
      ),
    ],
    errorBuilder: (context, state) => Scaffold(
      appBar: AppBar(title: const Text('页面不存在')),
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
              '路径 ${state.uri} 不存在',
              style: TextStyle(
                color: Theme.of(context).colorScheme.onSurfaceVariant,
              ),
            ),
            const SizedBox(height: 24),
            AppButton.primary(
              text: '返回首页',
              onPressed: () => context.go(Routes.home),
            ),
          ],
        ),
      ),
    ),
  );
}
