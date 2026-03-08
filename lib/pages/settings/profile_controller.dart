import '../../base/base.dart';
import '../../models/user_model.dart';
import '../../http/http.dart';

/// 个人资料控制器 - 从 /profile?group=default 接口加载用户资料
/// 服务端返回 HTML 页面，从中解析用户信息、VIP 状态和阅读历史。
///
/// HTML 结构关键节点：
/// - .profile-info > h2: 用户名
/// - .profile-email: 邮箱
/// - .status-value: VIP 状态文本
/// - .vip-expiry > span: 到期时间
/// - .profile-join-date: 加入时间
/// - .profile-last-login: 最后登录时间
/// - .history-item: 阅读历史条目（含 .history-title, .history-url, .history-time）
class ProfileController extends BaseController<UserModel> {
  @override
  Future<void> loadData() async {
    setLoading();

    try {
      final response = await Http.userApi.getProfile();
      final html = response.data?.toString() ?? '';

      if (html.isEmpty) {
        setError('Empty response');
        return;
      }

      // 从 HTML 中解析用户信息
      final user = _parseProfileHtml(html);
      if (user != null) {
        setSuccess(user);
      } else {
        setError('Failed to parse profile');
      }
    } catch (e) {
      setError(e.toString());
    }
  }

  /// 从 profile HTML 页面中解析用户信息
  UserModel? _parseProfileHtml(String html) {
    // 用户名：.profile-info 内的 <h2>xxx</h2>
    final username =
        _extractByClass(html, 'profile-info', r'<h2>([^<]+)</h2>') ??
        _extractText(html, r'欢迎，([^！!]+)[！!]') ??
        '';

    if (username.isEmpty) return null;

    // 邮箱：<p class="profile-email">xxx</p>
    final email = _extractText(html, r'class="profile-email"[^>]*>([^<]+)<');

    // VIP 状态：<span class="status-value ...">xxx</span>
    final vipStatus = _extractText(
      html,
      r'class="status-value[^"]*"[^>]*>([^<]+)<',
    );

    // VIP 到期时间：vip-expiry 内的 <span>到期时间：xxx</span>
    final vipExpiry = _extractText(html, r'到期时间[：:]\s*([^<]+)<');

    // 加入时间：<p class="profile-join-date">...加入时间：xxx</p>
    final joinDate = _extractText(html, r'加入时间[：:]\s*([^<]+)<');

    // 最后登录：<p class="profile-last-login">...最后登录：xxx</p>
    final lastLogin = _extractText(html, r'最后登录[：:]\s*([^<]+)<');

    // 阅读历史
    final history = _parseReadingHistory(html);

    return UserModel(
      id: 0,
      username: username.trim(),
      email: email?.trim(),
      vipStatus: vipStatus?.trim(),
      vipExpiry: vipExpiry?.trim(),
      joinDate: joinDate?.trim(),
      lastLogin: lastLogin?.trim(),
      readingHistory: history,
    );
  }

  /// 解析阅读历史列表
  /// 每个 .history-item 包含 .history-title, .history-url, .history-time
  List<ReadingHistory> _parseReadingHistory(String html) {
    final items = <ReadingHistory>[];

    // 匹配每个 history-item 块
    final itemRegex = RegExp(
      r'class="history-item"(.*?)(?=class="history-item"|</div>\s*</div>\s*</div>\s*</main>)',
      dotAll: true,
    );

    for (final match in itemRegex.allMatches(html)) {
      final block = match.group(1) ?? '';

      final title = _extractText(block, r'class="history-title"[^>]*>([^<]+)<');
      final url = _extractText(block, r'class="history-url"[^>]*>([^<]+)<');
      final time = _extractText(
        block,
        r'class="history-time"[^>]*>[^<]*<[^>]*>\s*([^<]+)<',
      );

      if (title != null && title.isNotEmpty) {
        items.add(
          ReadingHistory(
            title: title.trim(),
            url: _decodeHtmlEntities(url?.trim() ?? ''),
            time: time?.trim(),
          ),
        );
      }
    }

    return items;
  }

  /// 在指定 class 的元素内提取文本
  String? _extractByClass(String html, String className, String innerPattern) {
    // 先找到包含该 class 的区域
    final classRegex = RegExp(
      'class="$className"[^>]*>(.*?)</div>',
      dotAll: true,
    );
    final classMatch = classRegex.firstMatch(html);
    if (classMatch == null) return null;

    final innerHtml = classMatch.group(1) ?? '';
    return _extractText(innerHtml, innerPattern);
  }

  /// 从 HTML 中用正则提取文本
  String? _extractText(String html, String pattern) {
    final regex = RegExp(pattern, caseSensitive: false);
    final match = regex.firstMatch(html);
    return match?.group(1);
  }

  /// 解码 HTML 实体（&amp; 等）
  String _decodeHtmlEntities(String text) {
    return text
        .replaceAll('&amp;', '&')
        .replaceAll('&lt;', '<')
        .replaceAll('&gt;', '>')
        .replaceAll('&quot;', '"')
        .replaceAll('&#39;', "'");
  }
}
