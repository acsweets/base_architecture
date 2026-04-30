import 'package:flutter/material.dart';
import 'package:flutter_screenutil/flutter_screenutil.dart';
import 'package:provider/provider.dart';
import 'app/app_init.dart';
import 'app/error_handler.dart';
import 'config/env_config.dart';
import 'providers/theme_provider.dart';
import 'providers/locale_provider.dart';
import 'l10n/generated/app_localizations.g.dart';
import 'router/app_router.dart';
import 'utils/log_util.dart';

void main() async {
  // 初始化所有服务
  await AppInit.init();

  // 打印当前环境信息
  Log.i(EnvConfig.summary);

  // 在受保护的 Zone 中运行应用，捕获所有未处理的异步异常
  GlobalErrorHandler.runGuarded(() {
    runApp(
      MultiProvider(
        providers: [
          ChangeNotifierProvider.value(value: AppInit.themeProvider),
          ChangeNotifierProvider.value(value: AppInit.localeProvider),
        ],
        child: const MyApp(),
      ),
    );
  });
}

class MyApp extends StatelessWidget {
  const MyApp({super.key});

  @override
  Widget build(BuildContext context) {
    final themeProvider = context.watch<ThemeProvider>();
    final localeProvider = context.watch<LocaleProvider>();

    return ScreenUtilInit(
      // 设计稿尺寸 750 x 1624
      designSize: const Size(750, 1624),
      minTextAdapt: true,
      splitScreenMode: true,
      builder: (context, child) {
        return MaterialApp.router(
          title: EnvConfig.appName,
          debugShowCheckedModeBanner: false,
          theme: themeProvider.lightTheme,
          darkTheme: themeProvider.darkTheme,
          themeMode: themeProvider.themeMode,
          locale: localeProvider.locale,
          supportedLocales: AppLocalizations.supportedLocales,
          localizationsDelegates: AppLocalizations.localizationsDelegates,
          routerConfig: AppRouter.router,
        );
      },
    );
  }
}
