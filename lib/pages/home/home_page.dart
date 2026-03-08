import 'dart:convert';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_screenutil/flutter_screenutil.dart';
import '../../l10n/app_localizations.dart';
import '../../http/http.dart';
import '../../utils/crypto_util.dart';
import '../../utils/app_colors.dart';
import '../../theme/app_dimens.dart';
import '../../theme/app_text_styles.dart';

/// 首页 - 输入故事链接，加密请求后解密展示内容
/// 服务端 API 需要 X-Sig-Token 防护，从 dashboard 页面 HTML 中提取
class HomePage extends StatefulWidget {
  const HomePage({super.key});

  @override
  State<HomePage> createState() => _HomePageState();
}

class _HomePageState extends State<HomePage> with WidgetsBindingObserver {
  final _urlController = TextEditingController();
  final _formKey = GlobalKey<FormState>();
  final _scrollController = ScrollController();
  bool _isLoading = false;

  /// 从 dashboard 页面提取的 sig token
  String? _sigToken;

  /// 解密后的故事标题
  String? _title;

  /// 解密后的故事正文
  String? _text;

  /// 错误信息
  String? _errorMsg;

  /// 上次检测到的剪贴板内容，避免重复提示
  String? _lastClipboardUrl;

  /// 内容区域的 key，用于定位滚动位置
  final _contentKey = GlobalKey();

  /// 是否显示"回到顶部"浮动按钮（滚动超过一定距离后显示）
  bool _showScrollToTop = false;

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addObserver(this);
    _scrollController.addListener(_onScroll);
    _loadSigToken();
    // 首次进入页面时也检测一次剪贴板
    WidgetsBinding.instance.addPostFrameCallback((_) {
      _checkClipboard();
    });
  }

  @override
  void dispose() {
    WidgetsBinding.instance.removeObserver(this);
    _scrollController.removeListener(_onScroll);
    _urlController.dispose();
    _scrollController.dispose();
    super.dispose();
  }

  /// 监听滚动位置，控制"回到顶部"按钮的显示/隐藏
  void _onScroll() {
    final shouldShow = _scrollController.offset > 300;
    if (shouldShow != _showScrollToTop) {
      setState(() => _showScrollToTop = shouldShow);
    }
  }

  /// App 从后台回到前台时检测剪贴板
  @override
  void didChangeAppLifecycleState(AppLifecycleState state) {
    if (state == AppLifecycleState.resumed) {
      _checkClipboard();
    }
  }

  /// 检测剪贴板中是否有链接
  /// 如果检测到新的链接（与上次不同），弹出提示让用户确认
  Future<void> _checkClipboard() async {
    if (_isLoading) return;

    try {
      final data = await Clipboard.getData(Clipboard.kTextPlain);
      var text = data?.text?.trim() ?? '';
      if (text.isEmpty) return;

      // 修复 iOS 剪贴板可能出现的 UTF-16 字节序问题
      // 某些情况下剪贴板返回的文本高低字节互换，导致 ASCII 字符
      // 被映射到 CJK 区域（如 'h' -> '栀'，'t' -> '琀'）
      text = _fixClipboardEncoding(text);

      // 简单判断是否为 URL
      final isUrl = text.startsWith('http://') || text.startsWith('https://');
      if (!isUrl) return;

      // 跟当前输入框内容相同则不提示
      if (text == _urlController.text.trim()) return;

      // 跟上次检测到的相同则不重复提示
      if (text == _lastClipboardUrl) return;

      _lastClipboardUrl = text;

      if (!mounted) return;
      _showClipboardDialog(text);
    } catch (_) {
      // 剪贴板读取失败（权限等原因）静默忽略
    }
  }

  /// 修复 iOS 剪贴板 UTF-16 字节序错乱问题
  /// 当检测到文本中大量字符的高低字节互换时，尝试还原为正确的 ASCII/URL 文本
  String _fixClipboardEncoding(String text) {
    // 检测是否存在字节交换特征：
    // 正常 ASCII 字符码点 < 0x80，交换后码点会在 0x6100-0x7A00 等范围
    // 如果前几个字符都在这个异常范围内，说明需要修复
    if (text.length < 4) return text;

    int swappedCount = 0;
    final checkLength = text.length < 10 ? text.length : 10;
    for (int i = 0; i < checkLength; i++) {
      final code = text.codeUnitAt(i);
      // 字节交换后的 ASCII 可打印字符范围：高字节为原 ASCII 值，低字节为 0
      // 例如 'h'(0x0068) -> 0x6800, 't'(0x0074) -> 0x7400
      if (code >= 0x2000 && code <= 0x7F00 && code % 0x100 == 0) {
        swappedCount++;
      }
    }

    // 如果超过一半的采样字符符合字节交换特征，执行修复
    if (swappedCount < checkLength ~/ 2) return text;

    final buffer = StringBuffer();
    for (int i = 0; i < text.length; i++) {
      final code = text.codeUnitAt(i);
      // 交换高低字节还原
      final swapped = ((code & 0xFF) << 8) | ((code >> 8) & 0xFF);
      // 还原后应该是合法的 ASCII/URL 字符
      if (swapped >= 0x20 && swapped <= 0x7E) {
        buffer.writeCharCode(swapped);
      } else if (code >= 0x20 && code <= 0x7E) {
        // 本身就是正常 ASCII（如混合情况），保留原字符
        buffer.writeCharCode(code);
      } else {
        // 无法还原的字符保留原样
        buffer.writeCharCode(code);
      }
    }

    final result = buffer.toString();
    // 验证修复结果是否像一个 URL
    if (result.startsWith('http://') || result.startsWith('https://')) {
      return result;
    }
    // 修复结果不像 URL，返回原文
    return text;
  }

  /// 弹出剪贴板链接确认对话框
  void _showClipboardDialog(String url) {
    final l10n = AppLocalizations.of(context);
    showDialog<bool>(
      context: context,
      builder: (ctx) => AlertDialog(
        title: Text(
          l10n.clipboardLinkDetected,
          style: TextStyle(fontSize: 28.sp),
        ),
        content: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(l10n.clipboardUseLink, style: TextStyle(fontSize: 28.sp)),
            SizedBox(height: 8.h),
            Text(
              url,
              style: TextStyle(fontSize: 22.sp, color: context.textHintColor),
              maxLines: 3,
              overflow: TextOverflow.ellipsis,
            ),
          ],
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.of(ctx).pop(false),
            child: Text(l10n.cancel),
          ),
          TextButton(
            onPressed: () => Navigator.of(ctx).pop(true),
            child: Text(l10n.clipboardConfirm),
          ),
        ],
      ),
    ).then((confirmed) {
      if (confirmed == true && mounted) {
        _urlController.text = url;
        _handleRead();
      }
    });
  }

  /// 从 dashboard 页面加载 sigToken
  Future<void> _loadSigToken() async {
    try {
      final response = await Http.userApi.getDashboardPage();
      final html = response.data?.toString() ?? '';
      if (html.isNotEmpty) {
        final tokenRegex = RegExp(r"sigToken\s*=\s*'([^']+)'");
        final match = tokenRegex.firstMatch(html);
        _sigToken = match?.group(1);
      }
    } catch (_) {
      // sigToken 加载失败不阻塞页面，后续请求可能会失败
    }
  }

  Future<void> _handleRead() async {
    final formState = _formKey.currentState;
    if (formState == null || !formState.validate()) return;

    setState(() {
      _isLoading = true;
      _title = null;
      _text = null;
      _errorMsg = null;
    });

    try {
      // 加密请求体 {"url": "xxx"}
      final encrypted = CryptoUtil.encryptAES({
        'url': _urlController.text.trim(),
      });

      // 发送请求（携带 sigToken）
      final response = await Http.userApi.readStory(
        encrypted,
        sigToken: _sigToken,
      );

      if (!mounted) return;

      final responseData = response.data;
      if (responseData == null) {
        setState(() => _errorMsg = AppLocalizations.of(context).readFailed);
        return;
      }

      // 解析响应数据
      final Map<String, dynamic>? jsonData = _parseResponseData(responseData);
      if (jsonData == null) {
        setState(() => _errorMsg = AppLocalizations.of(context).readFailed);
        return;
      }

      // 更新 sigToken（服务端可能返回新的）
      final newToken = jsonData['sig_token'];
      if (newToken is String && newToken.isNotEmpty) {
        _sigToken = newToken;
      }

      // 检查响应中是否有 encrypted 字段需要解密
      final encryptedResponse = jsonData['encrypted'];
      if (encryptedResponse is String && encryptedResponse.isNotEmpty) {
        // 解密响应
        final decrypted = CryptoUtil.decryptAsJson(encryptedResponse);
        if (decrypted != null) {
          _handleDecryptedData(decrypted);
        } else {
          // 解密结果不是 JSON，尝试作为纯文本展示
          final plainText = CryptoUtil.decryptAES(encryptedResponse);
          setState(() {
            _title = null;
            _text = plainText;
          });
          // 纯文本也需要滚动到内容区域
          _scrollToContent();
        }
      } else {
        // 响应本身就是明文 JSON
        _handleDecryptedData(jsonData);
      }
    } catch (e) {
      if (!mounted) return;
      setState(() {
        _errorMsg = e.toString();
      });
    } finally {
      if (mounted) {
        setState(() => _isLoading = false);
      }
    }
  }

  /// 安全解析响应数据为 Map
  Map<String, dynamic>? _parseResponseData(dynamic data) {
    if (data is Map<String, dynamic>) {
      return data;
    }
    if (data is String) {
      try {
        final decoded = json.decode(data);
        if (decoded is Map<String, dynamic>) {
          return decoded;
        }
      } catch (_) {
        // 非 JSON 响应
      }
    }
    return null;
  }

  /// 处理解密后的数据
  void _handleDecryptedData(Map<String, dynamic> data) {
    final success = data['success'];
    if (success == false) {
      setState(() {
        _errorMsg = (data['error'] ?? data['message'] ?? '').toString();
      });
      return;
    }

    setState(() {
      _title = data['title']?.toString();
      _text = data['text']?.toString();
    });

    // 滚动到内容区域顶部，方便阅读
    _scrollToContent();
  }

  /// 滚动到内容区域顶部
  /// 使用 _contentKey 定位内容 Card 的位置，确保内容可见
  void _scrollToContent() {
    WidgetsBinding.instance.addPostFrameCallback((_) {
      final contentContext = _contentKey.currentContext;
      if (contentContext != null) {
        Scrollable.ensureVisible(
          contentContext,
          duration: const Duration(milliseconds: 300),
          curve: Curves.easeOut,
          alignment: 0.0, // 0.0 = 内容顶部对齐到可视区域顶部
        );
      }
    });
  }

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);

    return Scaffold(
      appBar: AppBar(title: Text(l10n.home)),
      floatingActionButton: _showScrollToTop
          ? FloatingActionButton(
              mini: true,
              backgroundColor: context.primaryColor,
              onPressed: () {
                _scrollController.animateTo(
                  0,
                  duration: const Duration(milliseconds: 300),
                  curve: Curves.easeOut,
                );
              },
              child: const Icon(Icons.arrow_upward, color: Colors.white),
            )
          : null,
      body: SingleChildScrollView(
        controller: _scrollController,
        padding: EdgeInsets.all(AppDimens.space24),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            // 输入表单
            _buildInputForm(l10n),

            // 加载中
            if (_isLoading) ...[
              SizedBox(height: AppDimens.space32),
              _buildLoading(l10n),
            ],

            // 错误信息
            if (_errorMsg != null && !_isLoading) ...[
              SizedBox(height: AppDimens.space24),
              _buildError(),
            ],

            // 故事内容（在输入框下方展示）
            if (_text != null && !_isLoading) ...[
              SizedBox(height: AppDimens.space24),
              _buildContent(),
            ],
          ],
        ),
      ),
    );
  }

  /// 胶囊形输入框装饰（与登录页风格一致，iOS 风格）
  InputDecoration _capsuleDecoration({
    required String hintText,
    Widget? prefixIcon,
  }) {
    return InputDecoration(
      hintText: hintText,
      hintStyle: TextStyle(fontSize: 28.sp, color: context.textHintColor),
      filled: false,
      contentPadding: EdgeInsets.symmetric(
        horizontal: AppDimens.space24,
        vertical: 18.h,
      ),
      prefixIcon: prefixIcon,
      border: OutlineInputBorder(
        borderRadius: BorderRadius.circular(AppDimens.radius32),
        borderSide: BorderSide(color: context.dividerColor),
      ),
      enabledBorder: OutlineInputBorder(
        borderRadius: BorderRadius.circular(AppDimens.radius32),
        borderSide: BorderSide(color: context.dividerColor),
      ),
      focusedBorder: OutlineInputBorder(
        borderRadius: BorderRadius.circular(AppDimens.radius32),
        borderSide: BorderSide(color: context.primaryColor, width: 1.5),
      ),
      errorBorder: OutlineInputBorder(
        borderRadius: BorderRadius.circular(AppDimens.radius32),
        borderSide: BorderSide(color: context.errorColor),
      ),
      focusedErrorBorder: OutlineInputBorder(
        borderRadius: BorderRadius.circular(AppDimens.radius32),
        borderSide: BorderSide(color: context.errorColor, width: 1.5),
      ),
    );
  }

  Widget _buildInputForm(AppLocalizations l10n) {
    return Form(
      key: _formKey,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          TextFormField(
            controller: _urlController,
            style: TextStyle(fontSize: 28.sp),
            keyboardType: TextInputType.url,
            decoration: _capsuleDecoration(
              hintText: l10n.storyLinkHint,
              prefixIcon: Icon(
                Icons.link,
                color: context.textHintColor,
                size: 22.w,
              ),
            ),
            validator: (value) {
              if (value == null || value.trim().isEmpty) {
                return l10n.pleaseInputLink;
              }
              return null;
            },
          ),
          SizedBox(height: 24.h),
          SizedBox(
            width: double.infinity,
            height: 96.h,
            child: ElevatedButton.icon(
              onPressed: _isLoading ? null : _handleRead,
              icon: _isLoading
                  ? SizedBox(
                      width: 22.w,
                      height: 22.w,
                      child: const CircularProgressIndicator(
                        strokeWidth: 2,
                        color: Colors.white,
                      ),
                    )
                  : Icon(Icons.menu_book, size: 22.w),
              label: Text(
                l10n.startReading,
                style: TextStyle(fontSize: 28.sp, fontWeight: FontWeight.w500),
              ),
              style: ElevatedButton.styleFrom(
                backgroundColor: context.primaryColor,
                foregroundColor: Colors.white,
                disabledBackgroundColor: context.primaryColor.withValues(
                  alpha: 0.5,
                ),
                disabledForegroundColor: Colors.white70,
                elevation: 0,
                shape: RoundedRectangleBorder(
                  borderRadius: BorderRadius.circular(AppDimens.radius32),
                ),
              ),
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildLoading(AppLocalizations l10n) {
    return Center(
      child: Column(
        children: [
          CircularProgressIndicator(color: context.primaryColor),
          SizedBox(height: AppDimens.space16),
          Text(
            l10n.readingLoading,
            style: AppTextStyles.bodyMedium.secondary(context),
          ),
        ],
      ),
    );
  }

  Widget _buildError() {
    return Card(
      color: context.errorColor.withAlpha(25),
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(AppDimens.radius8),
      ),
      child: Padding(
        padding: EdgeInsets.all(AppDimens.space16),
        child: Row(
          children: [
            Icon(Icons.error_outline, color: context.errorColor),
            SizedBox(width: AppDimens.space12),
            Expanded(
              child: Text(
                _errorMsg ?? '',
                style: AppTextStyles.bodyMedium.withColor(context.errorColor),
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildContent() {
    return Card(
      key: _contentKey,
      color: context.cardColor,
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(AppDimens.radius12),
      ),
      child: Padding(
        padding: EdgeInsets.all(AppDimens.space24),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            if (_title != null && (_title ?? '').isNotEmpty) ...[
              Text(
                _title ?? '',
                style: TextStyle(
                  fontSize: 32.sp,
                  fontWeight: FontWeight.w600,
                  color: context.textPrimaryColor,
                ),
              ),
              SizedBox(height: AppDimens.space4),
              Divider(color: context.dividerColor),
              SizedBox(height: AppDimens.space16),
            ],
            SelectableText(
              _text ?? '',
              style: TextStyle(
                fontSize: 28.sp,
                height: 1.8,
                color: context.textPrimaryColor,
              ),
            ),
          ],
        ),
      ),
    );
  }
}
