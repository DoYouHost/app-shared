import 'dart:async';
import 'dart:convert';
import 'dart:typed_data';

import 'package:app_news_core/app_news_core.dart';
import 'package:dash_kit/dash_kit.dart';
import 'package:material_ui/material_ui.dart';
import 'package:webview_flutter/webview_flutter.dart';
import 'package:webview_flutter_android/webview_flutter_android.dart';

import 'body_html.dart';
import 'news_strings.dart';
import 'news_theme.dart';
import 'post_page_html.dart';

/// Puts the prepared [html] on screen. [allowNavigation] is asked about every
/// address the page wants to go to and answers whether it may: the real view
/// calls it from its navigation delegate, a test calls it directly.
typedef NewsBodyViewBuilder =
    Widget Function(
      BuildContext context,
      String html,
      bool Function(String url) allowNavigation,
    );

/// A post opened as its own screen: its page fetched file by file, each verified
/// against the signed feed, put together by [composePostPage] and shown in a web
/// view that cannot run script or load from the network.
class NewsPostPage extends StatefulWidget {
  const NewsPostPage({
    super.key,
    required this.client,
    required this.post,
    required this.languageTag,
    required this.dateText,
    required this.strings,
    required this.linkHosts,
    required this.onOpenLink,
    required this.onPlayVideo,
    this.bodyView = webBodyView,
  });

  final NewsClient client;
  final NewsPost post;
  final String languageTag;
  final String dateText;
  final NewsStrings strings;

  /// Hosts a link of the post may name, for [allowedLink].
  final Set<String> linkHosts;

  /// A tap on an allowed link: the application opens it outside.
  final void Function(Uri uri) onOpenLink;

  /// A tap on a video's poster: the application opens its screen.
  final void Function(NewsFile video) onPlayVideo;

  final NewsBodyViewBuilder bodyView;

  @override
  State<NewsPostPage> createState() => _NewsPostPageState();
}

class _Parts {
  const _Parts(this.text, this.html, this.images, this.hero);

  final NewsText text;
  final String html;
  final Map<String, Uint8List> images;
  final Uint8List? hero;
}

class _NewsPostPageState extends State<NewsPostPage> {
  late Future<_Parts> _parts = _fetch();
  String? _page;
  String? _pageCss;
  _Parts? _pageOf;

  NewsFile? _byPath(String path) {
    final post = widget.post;
    for (final f in [?post.cover?.file, ...post.assets]) {
      if (f.path == path) return f;
    }
    return null;
  }

  /// A file of the post, or `null` when no host has it intact: a picture that
  /// is missing is left out of the page, it does not fail the page.
  Future<Uint8List?> _file(NewsFile file) async {
    try {
      return await widget.client.fetchFile(widget.post, file);
    } on NewsFileUnavailable {
      return null;
    }
  }

  Future<_Parts> _fetch() async {
    try {
      final text = widget.post.textFor(widget.languageTag);
      final raw = await widget.client.fetchFile(widget.post, text.body);
      final html = utf8.decode(raw, allowMalformed: true);
      final images = <String, Uint8List>{};
      await Future.wait([
        for (final path in bodyFiles(html).images)
          if (_byPath(path) case final file?)
            _file(file).then((bytes) {
              if (bytes != null) images[path] = bytes;
            }),
      ]);
      final cover = widget.post.cover;
      return _Parts(
        text,
        html,
        images,
        cover == null ? null : await _file(cover.file),
      );
    } catch (e, stack) {
      // What a host or a post can do is the error view; anything else is a bug
      // and goes where the bug report finds it.
      if (e is! NewsFileUnavailable && e is! BodyRejected) {
        Zone.current.handleUncaughtError(e, stack);
      }
      rethrow;
    }
  }

  String _compose(BuildContext context, _Parts parts) {
    final css = newsThemeCss(
      DashTokens.of(context),
      scale: MediaQuery.textScalerOf(context).scale(1),
    );
    if (_page != null && _pageCss == css && identical(_pageOf, parts)) {
      return _page!;
    }
    _pageOf = parts;
    _pageCss = css;
    return _page = composePostPage(
      post: widget.post,
      text: parts.text,
      bodyHtml: parts.html,
      dateText: widget.dateText,
      strings: widget.strings,
      image: (path) => parts.images[path],
      heroBytes: parts.hero,
      linkHosts: widget.linkHosts,
      themeCss: css,
    );
  }

  /// The page never navigates by itself: its own first load is let through, and
  /// every tap is judged by [classifyBodyTap] and handed to the application.
  bool _allow(String url) {
    if (url == 'about:blank' || url.startsWith('data:text/html')) return true;
    switch (classifyBodyTap(url, widget.linkHosts)) {
      case PlayVideo(:final path):
        if (_byPath(path) case final file?) widget.onPlayVideo(file);
      case OpenLink(:final uri):
        widget.onOpenLink(uri);
      case null:
        break;
    }
    return false;
  }

  @override
  Widget build(BuildContext context) => DashBackground(
    child: Scaffold(
      backgroundColor: Colors.transparent,
      appBar: dashAppBar(context, title: widget.strings.sourceName),
      body: FutureBuilder<_Parts>(
        future: _parts,
        builder: (context, snapshot) {
          if (snapshot.hasError) {
            return AsyncErrorView(
              message: widget.strings.loadFailed,
              retryLabel: widget.strings.retry,
              onRetry: () => setState(() {
                _parts = _fetch();
              }),
            );
          }
          final parts = snapshot.data;
          if (parts == null) {
            return const Center(child: CircularProgressIndicator());
          }
          return widget.bodyView(context, _compose(context, parts), _allow);
        },
      ),
    ),
  );
}

/// The real view: a web view with script off, the system text zoom held at
/// 100 % (the stylesheet applies the scale), and no way to leave the page.
Widget webBodyView(
  BuildContext context,
  String html,
  bool Function(String url) allowNavigation,
) => _NewsWebView(html: html, allowNavigation: allowNavigation);

class _NewsWebView extends StatefulWidget {
  const _NewsWebView({required this.html, required this.allowNavigation});

  final String html;
  final bool Function(String url) allowNavigation;

  @override
  State<_NewsWebView> createState() => _NewsWebViewState();
}

class _NewsWebViewState extends State<_NewsWebView> {
  late final WebViewController _controller;

  @override
  void initState() {
    super.initState();
    _controller = WebViewController()
      ..setJavaScriptMode(JavaScriptMode.disabled)
      ..setBackgroundColor(Colors.transparent)
      ..setNavigationDelegate(
        NavigationDelegate(
          onNavigationRequest: (request) => widget.allowNavigation(request.url)
              ? NavigationDecision.navigate
              : NavigationDecision.prevent,
        ),
      )
      ..loadHtmlString(widget.html);
    final platform = _controller.platform;
    if (platform is AndroidWebViewController) {
      unawaited(platform.setTextZoom(100));
      unawaited(platform.setAllowFileAccess(false));
    }
  }

  @override
  void didUpdateWidget(_NewsWebView old) {
    super.didUpdateWidget(old);
    if (old.html != widget.html) _controller.loadHtmlString(widget.html);
  }

  @override
  Widget build(BuildContext context) => WebViewWidget(controller: _controller);
}
