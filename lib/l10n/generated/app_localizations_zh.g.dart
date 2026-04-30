// ignore: unused_import
import 'package:intl/intl.dart' as intl;
import 'app_localizations.g.dart';

// ignore_for_file: type=lint

/// The translations for Chinese (`zh`).
class AppLocalizationsZh extends AppLocalizations {
  AppLocalizationsZh([String locale = 'zh']) : super(locale);

  @override
  String get appName => '基础架构';

  @override
  String get cancel => '取消';

  @override
  String get confirm => '确定';

  @override
  String get save => '保存';

  @override
  String get loading => '加载中...';

  @override
  String get success => '操作成功';

  @override
  String get error => '操作失败';

  @override
  String get retry => '重试';

  @override
  String get noData => '暂无数据';

  @override
  String get tapToRetry => '点击重试';

  @override
  String get tapToRefresh => '点击刷新';

  @override
  String get noMore => '— 没有更多了 —';

  @override
  String get pullToRefresh => '下拉刷新';

  @override
  String get releaseToRefresh => '释放刷新';

  @override
  String get refreshing => '正在刷新...';

  @override
  String get refreshComplete => '刷新完成';

  @override
  String get refreshFailed => '刷新失败';

  @override
  String get pullToLoad => '上拉加载';

  @override
  String get releaseToLoad => '释放加载';

  @override
  String get loadingMore => '正在加载...';

  @override
  String get loadComplete => '加载完成';

  @override
  String get loadFailed => '加载失败';

  @override
  String lastUpdate(String time) {
    return '上次更新 $time';
  }

  @override
  String get login => '登录';

  @override
  String get logout => '退出登录';

  @override
  String get logoutConfirm => '确定要退出登录吗？';

  @override
  String get username => '用户名';

  @override
  String get password => '密码';

  @override
  String get pleaseInputUsername => '请输入用户名';

  @override
  String get pleaseInputPassword => '请输入密码';

  @override
  String get welcome => '欢迎登录';

  @override
  String get loginSuccess => '登录成功';

  @override
  String get loginFailed => '登录失败';

  @override
  String get settings => '设置';

  @override
  String get theme => '主题颜色';

  @override
  String get themeBlue => '蓝色';

  @override
  String get themeGreen => '绿色';

  @override
  String get themeMode => '显示模式';

  @override
  String get themeLight => '浅色模式';

  @override
  String get themeDark => '深色模式';

  @override
  String get themeSystem => '跟随系统';

  @override
  String get language => '语言';

  @override
  String get chinese => '中文';

  @override
  String get english => 'English';

  @override
  String get debugSettings => '调试设置';

  @override
  String get baseUrl => '接口地址';

  @override
  String get home => '首页';

  @override
  String get userId => '用户ID';

  @override
  String get email => '邮箱';

  @override
  String get phone => '手机';

  @override
  String get unknownUser => '未知用户';

  @override
  String get avatar => '头像';

  @override
  String get nickname => '昵称';

  @override
  String get profile => '个人资料';
}
