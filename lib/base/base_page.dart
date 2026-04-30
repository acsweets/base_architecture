import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import 'package:easy_refresh/easy_refresh.dart';
import 'base_controller.dart';
import 'state_widgets.dart';
import '../l10n/generated/app_localizations.g.dart';

/// 基础页面
class BasePage<T extends BaseController> extends StatelessWidget {
  final T controller;
  final Widget Function(BuildContext context, T controller) builder;
  final String? title;
  final List<Widget>? actions;
  final Widget? floatingActionButton;
  final bool autoLoad;

  const BasePage({
    super.key,
    required this.controller,
    required this.builder,
    this.title,
    this.actions,
    this.floatingActionButton,
    this.autoLoad = true,
  });

  @override
  Widget build(BuildContext context) {
    return ChangeNotifierProvider.value(
      value: controller,
      child: _BasePageContent<T>(
        builder: builder,
        title: title,
        actions: actions,
        floatingActionButton: floatingActionButton,
        autoLoad: autoLoad,
      ),
    );
  }
}

class _BasePageContent<T extends BaseController> extends StatefulWidget {
  final Widget Function(BuildContext context, T controller) builder;
  final String? title;
  final List<Widget>? actions;
  final Widget? floatingActionButton;
  final bool autoLoad;

  const _BasePageContent({
    required this.builder,
    this.title,
    this.actions,
    this.floatingActionButton,
    this.autoLoad = true,
  });

  @override
  State<_BasePageContent<T>> createState() => _BasePageContentState<T>();
}

class _BasePageContentState<T extends BaseController>
    extends State<_BasePageContent<T>> {
  @override
  void initState() {
    super.initState();
    if (widget.autoLoad) {
      WidgetsBinding.instance.addPostFrameCallback((_) {
        context.read<T>().loadData();
      });
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: widget.title != null
          ? AppBar(title: Text(widget.title!), actions: widget.actions)
          : null,
      floatingActionButton: widget.floatingActionButton,
      body: Consumer<T>(
        builder: (context, controller, _) {
          return StateWidget(
            state: controller.state,
            errorMsg: controller.errorMsg,
            onRetry: controller.loadData,
            child: widget.builder(context, controller),
          );
        },
      ),
    );
  }
}

/// 基础列表页面（支持下拉刷新和上拉加载）
class BaseListPage<T extends BaseListController> extends StatelessWidget {
  final T controller;
  final Widget Function(BuildContext context, T controller) builder;
  final String? title;
  final List<Widget>? actions;
  final Widget? floatingActionButton;
  final bool autoLoad;
  final bool enableRefresh;
  final bool enableLoadMore;

  const BaseListPage({
    super.key,
    required this.controller,
    required this.builder,
    this.title,
    this.actions,
    this.floatingActionButton,
    this.autoLoad = true,
    this.enableRefresh = true,
    this.enableLoadMore = true,
  });

  @override
  Widget build(BuildContext context) {
    return ChangeNotifierProvider.value(
      value: controller,
      child: _BaseListPageContent<T>(
        builder: builder,
        title: title,
        actions: actions,
        floatingActionButton: floatingActionButton,
        autoLoad: autoLoad,
        enableRefresh: enableRefresh,
        enableLoadMore: enableLoadMore,
      ),
    );
  }
}

class _BaseListPageContent<T extends BaseListController>
    extends StatefulWidget {
  final Widget Function(BuildContext context, T controller) builder;
  final String? title;
  final List<Widget>? actions;
  final Widget? floatingActionButton;
  final bool autoLoad;
  final bool enableRefresh;
  final bool enableLoadMore;

  const _BaseListPageContent({
    required this.builder,
    this.title,
    this.actions,
    this.floatingActionButton,
    this.autoLoad = true,
    this.enableRefresh = true,
    this.enableLoadMore = true,
  });

  @override
  State<_BaseListPageContent<T>> createState() =>
      _BaseListPageContentState<T>();
}

class _BaseListPageContentState<T extends BaseListController>
    extends State<_BaseListPageContent<T>> {
  late EasyRefreshController _refreshController;

  @override
  void initState() {
    super.initState();
    _refreshController = EasyRefreshController(
      controlFinishRefresh: true,
      controlFinishLoad: true,
    );
    if (widget.autoLoad) {
      WidgetsBinding.instance.addPostFrameCallback((_) {
        context.read<T>().loadData();
      });
    }
  }

  @override
  void dispose() {
    _refreshController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);

    return Scaffold(
      appBar: widget.title != null
          ? AppBar(title: Text(widget.title!), actions: widget.actions)
          : null,
      floatingActionButton: widget.floatingActionButton,
      body: Consumer<T>(
        builder: (context, controller, _) {
          return StateWidget(
            state: controller.state,
            errorMsg: controller.errorMsg,
            onRetry: controller.loadData,
            child: EasyRefresh(
              controller: _refreshController,
              header: widget.enableRefresh
                  ? ClassicHeader(
                      dragText: l10n.pullToRefresh,
                      armedText: l10n.releaseToRefresh,
                      readyText: l10n.refreshing,
                      processingText: l10n.refreshing,
                      processedText: l10n.refreshComplete,
                      failedText: l10n.refreshFailed,
                      noMoreText: l10n.noMore,
                      messageText: l10n.lastUpdate('%T'),
                    )
                  : null,
              footer: widget.enableLoadMore
                  ? ClassicFooter(
                      dragText: l10n.pullToLoad,
                      armedText: l10n.releaseToLoad,
                      readyText: l10n.loadingMore,
                      processingText: l10n.loadingMore,
                      processedText: l10n.loadComplete,
                      failedText: l10n.loadFailed,
                      noMoreText: l10n.noMore,
                      messageText: l10n.lastUpdate('%T'),
                    )
                  : null,
              onRefresh: widget.enableRefresh
                  ? () async {
                      await controller.refresh();
                      _refreshController.finishRefresh();
                      _refreshController.resetFooter();
                    }
                  : null,
              onLoad: widget.enableLoadMore && controller.hasMore
                  ? () async {
                      await controller.loadMore();
                      _refreshController.finishLoad(
                        controller.hasMore
                            ? IndicatorResult.success
                            : IndicatorResult.noMore,
                      );
                    }
                  : null,
              child: widget.builder(context, controller),
            ),
          );
        },
      ),
    );
  }
}
