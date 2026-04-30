import 'package:flutter/material.dart';
import 'page_state.dart';
import '../l10n/generated/app_localizations.g.dart';
import '../utils/app_colors.dart';

/// 状态组件
class StateWidget extends StatelessWidget {
  final PageState state;
  final String? errorMsg;
  final VoidCallback? onRetry;
  final Widget child;

  const StateWidget({
    super.key,
    required this.state,
    this.errorMsg,
    this.onRetry,
    required this.child,
  });

  @override
  Widget build(BuildContext context) {
    switch (state) {
      case PageState.initial:
      case PageState.loading:
        return const LoadingWidget();
      case PageState.error:
        return ErrorStateWidget(message: errorMsg, onRetry: onRetry);
      case PageState.empty:
        return EmptyWidget(onRetry: onRetry);
      case PageState.success:
        return child;
    }
  }
}

/// 加载中组件
class LoadingWidget extends StatelessWidget {
  final String? message;

  const LoadingWidget({super.key, this.message});

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    return Center(
      child: Column(
        mainAxisAlignment: MainAxisAlignment.center,
        children: [
          CircularProgressIndicator(color: context.primaryColor),
          const SizedBox(height: 16),
          Text(
            message ?? l10n.loading,
            style: TextStyle(color: context.textSecondaryColor),
          ),
        ],
      ),
    );
  }
}

/// 错误组件（支持点击重试）
class ErrorStateWidget extends StatelessWidget {
  final String? message;
  final VoidCallback? onRetry;

  const ErrorStateWidget({super.key, this.message, this.onRetry});

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    return GestureDetector(
      onTap: onRetry,
      behavior: HitTestBehavior.opaque,
      child: Center(
        child: Column(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            Icon(Icons.error_outline, size: 64, color: context.textHintColor),
            const SizedBox(height: 16),
            Text(
              message ?? l10n.error,
              style: TextStyle(color: context.textSecondaryColor),
              textAlign: TextAlign.center,
            ),
            const SizedBox(height: 16),
            if (onRetry != null)
              Text(
                l10n.tapToRetry,
                style: TextStyle(color: context.primaryColor, fontSize: 14),
              ),
          ],
        ),
      ),
    );
  }
}

/// 空数据组件（支持点击刷新）
class EmptyWidget extends StatelessWidget {
  final String? message;
  final IconData? icon;
  final VoidCallback? onRetry;

  const EmptyWidget({super.key, this.message, this.icon, this.onRetry});

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    return GestureDetector(
      onTap: onRetry,
      behavior: HitTestBehavior.opaque,
      child: Center(
        child: Column(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            Icon(
              icon ?? Icons.inbox_outlined,
              size: 64,
              color: context.textHintColor,
            ),
            const SizedBox(height: 16),
            Text(
              message ?? l10n.noData,
              style: TextStyle(color: context.textSecondaryColor),
            ),
            if (onRetry != null) ...[
              const SizedBox(height: 16),
              Text(
                l10n.tapToRefresh,
                style: TextStyle(color: context.primaryColor, fontSize: 14),
              ),
            ],
          ],
        ),
      ),
    );
  }
}

/// 加载更多组件
class LoadMoreWidget extends StatelessWidget {
  final bool isLoading;
  final bool hasMore;

  const LoadMoreWidget({
    super.key,
    required this.isLoading,
    required this.hasMore,
  });

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);

    if (isLoading) {
      return Padding(
        padding: const EdgeInsets.all(16),
        child: Center(
          child: Row(
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              SizedBox(
                width: 16,
                height: 16,
                child: CircularProgressIndicator(
                  strokeWidth: 2,
                  color: context.primaryColor,
                ),
              ),
              const SizedBox(width: 8),
              Text(
                l10n.loadingMore,
                style: TextStyle(color: context.textSecondaryColor),
              ),
            ],
          ),
        ),
      );
    }

    if (!hasMore) {
      return Padding(
        padding: const EdgeInsets.all(16),
        child: Center(
          child: Text(
            l10n.noMore,
            style: TextStyle(color: context.textHintColor, fontSize: 12),
          ),
        ),
      );
    }

    return const SizedBox.shrink();
  }
}
