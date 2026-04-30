import 'package:flutter/material.dart';
import '../l10n/generated/app_localizations.g.dart';

/// 弹窗工具类
class DialogUtil {
  DialogUtil._();

  /// 显示确认弹窗
  static Future<bool?> showConfirm(
    BuildContext context, {
    String? title,
    required String content,
    String? cancelText,
    String? confirmText,
    Color? confirmColor,
    bool barrierDismissible = true,
  }) {
    final l10n = AppLocalizations.of(context);
    return showDialog<bool>(
      context: context,
      barrierDismissible: barrierDismissible,
      builder: (context) => AlertDialog(
        title: title != null ? Text(title) : null,
        content: Text(content),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context, false),
            child: Text(cancelText ?? l10n.cancel),
          ),
          TextButton(
            onPressed: () => Navigator.pop(context, true),
            child: Text(
              confirmText ?? l10n.confirm,
              style: TextStyle(color: confirmColor),
            ),
          ),
        ],
      ),
    );
  }

  /// 显示提示弹窗
  static Future<void> showAlert(
    BuildContext context, {
    String? title,
    required String content,
    String? buttonText,
  }) {
    final l10n = AppLocalizations.of(context);
    return showDialog(
      context: context,
      builder: (context) => AlertDialog(
        title: title != null ? Text(title) : null,
        content: Text(content),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context),
            child: Text(buttonText ?? l10n.confirm),
          ),
        ],
      ),
    );
  }

  /// 显示输入弹窗
  static Future<String?> showInput(
    BuildContext context, {
    String? title,
    String? hintText,
    String? initialValue,
    String? cancelText,
    String? confirmText,
    int maxLines = 1,
    TextInputType? keyboardType,
  }) {
    final l10n = AppLocalizations.of(context);
    final controller = TextEditingController(text: initialValue);

    return showDialog<String>(
      context: context,
      builder: (context) => AlertDialog(
        title: title != null ? Text(title) : null,
        content: TextField(
          controller: controller,
          maxLines: maxLines,
          keyboardType: keyboardType,
          autofocus: true,
          decoration: InputDecoration(
            hintText: hintText,
            border: const OutlineInputBorder(),
          ),
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context),
            child: Text(cancelText ?? l10n.cancel),
          ),
          TextButton(
            onPressed: () => Navigator.pop(context, controller.text),
            child: Text(confirmText ?? l10n.confirm),
          ),
        ],
      ),
    );
  }

  /// 显示加载弹窗
  static Future<void> showLoading(
    BuildContext context, {
    String? message,
    bool barrierDismissible = false,
  }) {
    final l10n = AppLocalizations.of(context);
    return showDialog(
      context: context,
      barrierDismissible: barrierDismissible,
      builder: (context) => PopScope(
        canPop: barrierDismissible,
        child: Center(
          child: Card(
            child: Padding(
              padding: const EdgeInsets.all(24),
              child: Column(
                mainAxisSize: MainAxisSize.min,
                children: [
                  const CircularProgressIndicator(),
                  const SizedBox(height: 16),
                  Text(message ?? l10n.loading),
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }

  /// 关闭加载弹窗
  static void hideLoading(BuildContext context) {
    Navigator.of(context).pop();
  }

  /// 显示底部选择弹窗
  static Future<T?> showBottomSheet<T>(
    BuildContext context, {
    String? title,
    required List<BottomSheetItem<T>> items,
    bool showCancel = true,
  }) {
    final l10n = AppLocalizations.of(context);
    return showModalBottomSheet<T>(
      context: context,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(16)),
      ),
      builder: (context) => SafeArea(
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            if (title != null)
              Padding(
                padding: const EdgeInsets.all(16),
                child: Text(
                  title,
                  style: const TextStyle(
                    fontSize: 16,
                    fontWeight: FontWeight.bold,
                  ),
                ),
              ),
            ...items.map(
              (item) => ListTile(
                leading: item.icon != null ? Icon(item.icon) : null,
                title: Text(item.title),
                onTap: () => Navigator.pop(context, item.value),
              ),
            ),
            if (showCancel) ...[
              const Divider(height: 1),
              ListTile(
                title: Text(
                  l10n.cancel,
                  textAlign: TextAlign.center,
                  style: TextStyle(color: Colors.grey.shade600),
                ),
                onTap: () => Navigator.pop(context),
              ),
            ],
          ],
        ),
      ),
    );
  }

  /// 显示自定义弹窗
  static Future<T?> showCustom<T>(
    BuildContext context, {
    required Widget child,
    bool barrierDismissible = true,
    Color? barrierColor,
  }) {
    return showDialog<T>(
      context: context,
      barrierDismissible: barrierDismissible,
      barrierColor: barrierColor,
      builder: (context) => child,
    );
  }
}

/// 底部弹窗选项
class BottomSheetItem<T> {
  final String title;
  final T value;
  final IconData? icon;

  BottomSheetItem({required this.title, required this.value, this.icon});
}
