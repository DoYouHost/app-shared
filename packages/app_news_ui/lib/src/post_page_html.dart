import 'dart:convert';
import 'dart:typed_data';

import 'package:app_news_core/app_news_core.dart';

import 'body_html.dart';
import 'news_strings.dart';

const _text = HtmlEscape(HtmlEscapeMode.element);
const _attribute = HtmlEscape(HtmlEscapeMode.attribute);

/// The page a post opens as: the picture, who and when, the title, the post's own
/// HTML cleaned by [prepareBodyHtml], and the link button, as one document for
/// the web view. One scroll view, the web view's, instead of a native header on
/// top of a page whose height only script could measure.
///
/// What this adds is built here from values, escaped; what the post wrote goes
/// through the cleaner. [image] gives the verified bytes of a file of the post by
/// its path.
String composePostPage({
  required NewsPost post,
  required NewsText text,
  required String bodyHtml,
  required String dateText,
  required NewsStrings strings,
  required Uint8List? Function(String path) image,
  required Uint8List? heroBytes,
  required Set<String> linkHosts,
  required String themeCss,
}) {
  final cover = post.cover;
  final heroUri = cover == null || heroBytes == null
      ? null
      : newsImageDataUri(cover.file.path, heroBytes);
  var hero = '';
  if (heroUri != null) {
    final img = '<img class="hero" src="$heroUri" alt="">';
    // A cover that is a video's still plays the first video the post names.
    final video = cover!.video ? bodyFiles(bodyHtml).videos.firstOrNull : null;
    hero = video == null
        ? img
        : '<a class="news-video" href="${newsVideoHref(video)}">$img</a>';
  }

  final pill = switch (post.level) {
    NewsLevel.important =>
      '<span class="pill important">${_text.convert(strings.levelImportant)}</span>',
    NewsLevel.critical =>
      '<span class="pill critical">${_text.convert(strings.levelCritical)}</span>',
    NewsLevel.info => '',
  };
  final meta =
      '<div class="meta">$pill<span class="date">${_text.convert(dateText)}</span></div>';
  final title = '<h1>${_text.convert(text.title)}</h1>';
  final link = allowedLink(post.linkUrl, linkHosts);
  final button = link == null
      ? ''
      : '<a class="btn" href="${_attribute.convert(link.toString())}">'
            '${_text.convert(text.linkLabel ?? strings.readMore)}</a>';

  final page = prepareBodyHtml(
    bodyHtml,
    image: image,
    linkHosts: linkHosts,
    themeCss: themeCss,
  );
  // The cleaner's document has the body in one place; the page's own parts go
  // around what it kept, the picture outside the padding so it runs edge to edge.
  const open = '<body>', close = '</body>';
  final start = page.indexOf(open), end = page.lastIndexOf(close);
  if (start < 0 || end < start) {
    throw StateError('the cleaned page has no body to put the post in');
  }
  return '${page.substring(0, start + open.length)}$hero<div class="pad">$meta$title'
      '${page.substring(start + open.length, end)}$button</div>${page.substring(end)}';
}
