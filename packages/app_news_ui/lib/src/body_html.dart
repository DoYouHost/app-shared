import 'dart:convert';
import 'dart:typed_data';

import 'package:app_news_core/app_news_core.dart';
import 'package:html/dom.dart' as dom;
import 'package:html/parser.dart' as html_parser;

/// Scheme of the link a video's poster becomes: `news-video:<path of the file>`.
/// The page cannot play anything itself (no script, no remote loads), so a tap on
/// the poster is handed to the application, which downloads the file and plays it.
const newsVideoScheme = 'news-video';

/// The link a video's poster carries. Encoded per segment, as a URL: the engine
/// would do it anyway, and what comes back through [classifyBodyTap] is then what
/// was written here.
String newsVideoHref(String path) =>
    '$newsVideoScheme:${path.split('/').map(Uri.encodeComponent).join('/')}';

/// What a navigation inside the prepared page asks for.
sealed class BodyTap {
  const BodyTap();
}

/// Play the video file at [path], relative to the post's folder.
class PlayVideo extends BodyTap {
  const PlayVideo(this.path);
  final String path;
}

/// Open [uri] outside the page. Already checked against the allow-list.
class OpenLink extends BodyTap {
  const OpenLink(this.uri);
  final Uri uri;
}

/// What to do with a navigation request from the page, or `null` to refuse it.
/// The page itself never navigates: every request is judged here.
BodyTap? classifyBodyTap(String url, Set<String> linkHosts) {
  if (url.startsWith('$newsVideoScheme:')) {
    // The page's engine may have percent-encoded what `_video` wrote (a space, a
    // letter outside ASCII). The decoded path is the one that is checked, so an
    // encoded `..%2F` or `%252e` is judged as what it stands for.
    final String path;
    try {
      final raw = url.substring(newsVideoScheme.length + 1);
      // Only what is encoded is decoded: a letter outside ASCII that arrives as
      // written is not a valid escape, and is checked as it is.
      path = raw.contains('%') ? Uri.decodeComponent(raw) : raw;
    } on FormatException {
      return null;
    } on ArgumentError {
      return null;
    }
    return isSafeFilePath(path) ? PlayVideo(path) : null;
  }
  final uri = allowedLink(url, linkHosts);
  return uri == null ? null : OpenLink(uri);
}

/// Files a body names, so the application can fetch them before it prepares the
/// page: [images] are shown inline, [videos] only on a tap.
class BodyFiles {
  const BodyFiles({required this.images, required this.videos});
  final Set<String> images;
  final Set<String> videos;
}

BodyFiles bodyFiles(String source) {
  _guard(source);
  final images = <String>{}, videos = <String>{};
  final doc = html_parser.parse(source);
  for (final img in doc.querySelectorAll('img')) {
    if (_localPath(img.attributes['src']) case final p?) images.add(p);
  }
  for (final v in doc.querySelectorAll('video')) {
    if (_localPath(v.attributes['poster']) case final p?) images.add(p);
    if (_videoPath(v) case final p?) videos.add(p);
  }
  return BodyFiles(images: images, videos: videos);
}

/// The page [source] (the HTML of a post, which is signed but still only data)
/// becomes: a closed document that can show text, tables, links and the post's
/// own pictures, and nothing else.
///
/// Cleaning is by what may stay, not by what is known to be bad. A tag or an
/// attribute that is not on the list is dropped (script, frames, forms, SVG and
/// every `on…` handler among them); an unknown wrapper keeps its children. Pictures
/// are inlined from [image], the verified bytes of the post's own file at a
/// relative path, so the page loads nothing from the network. A link survives only
/// when [allowedLink] accepts it against [linkHosts]; otherwise its text stays.
/// Author CSS survives unless it could fetch something. The Content-Security-Policy
/// is the second lock, in case the first misses.
///
/// [themeCss] is the application's own and goes first, so a post can override it.
String prepareBodyHtml(
  String source, {
  required Uint8List? Function(String path) image,
  required Set<String> linkHosts,
  required String themeCss,
}) {
  _guard(source);
  final doc = html_parser.parse(source);
  final author = StringBuffer();
  for (final style in doc.querySelectorAll('style')) {
    final css = style.text;
    if (_cssIsSafe(css)) author.writeln(css);
  }
  final body = StringBuffer();
  final root = doc.body;
  if (root != null) {
    for (final child in root.nodes) {
      _write(child, body, image, linkHosts);
    }
  }
  return '<!doctype html><html><head><meta charset="utf-8">'
      '<meta name="viewport" content="width=device-width,initial-scale=1">'
      '<meta http-equiv="Content-Security-Policy" content="default-src \'none\'; '
      'img-src data:; style-src \'unsafe-inline\'">'
      '<style>${_noStyleEnd(themeCss)}</style><style>${_noStyleEnd(author.toString())}</style>'
      '</head><body>$body</body></html>';
}

// What the page may contain. Anything else is unwrapped (children kept) or, for
// the second list, dropped with everything inside it.
const _allowed = {
  'a',
  'abbr',
  'article',
  'aside',
  'b',
  'blockquote',
  'br',
  'caption',
  'code',
  'dd',
  'del',
  'details',
  'div',
  'dl',
  'dt',
  'em',
  'figcaption',
  'figure',
  'footer',
  'h1',
  'h2',
  'h3',
  'h4',
  'h5',
  'h6',
  'header',
  'hr',
  'i',
  'img',
  'ins',
  'kbd',
  'li',
  'mark',
  'ol',
  'p',
  'pre',
  'q',
  's',
  'section',
  'small',
  'span',
  'strong',
  'sub',
  'summary',
  'sup',
  'table',
  'tbody',
  'td',
  'tfoot',
  'th',
  'thead',
  'tr',
  'u',
  'ul',
};
const _droppedWithContent = {
  'script',
  'style',
  'iframe',
  'frame',
  'frameset',
  'object',
  'embed',
  'applet',
  'noscript',
  'template',
  'form',
  'select',
  'textarea',
  'button',
  'svg',
  'math',
  'title',
  'head',
  'audio',
  'canvas',
  'dialog',
  'link',
  'meta',
  'base',
};
const _voidTags = {'br', 'hr', 'img'};
// Per tag, besides the ones every tag has.
const _attributes = <String, Set<String>>{
  'img': {'alt', 'width', 'height'},
  'td': {'colspan', 'rowspan'},
  'th': {'colspan', 'rowspan'},
  'ol': {'start'},
  'details': {'open'},
};
const _everyTag = {'class', 'title', 'lang', 'dir'};

const _elementEscape = HtmlEscape(HtmlEscapeMode.element);
const _attributeEscape = HtmlEscape(HtmlEscapeMode.attribute);

const _mime = {
  'png': 'image/png',
  'jpg': 'image/jpeg',
  'jpeg': 'image/jpeg',
  'gif': 'image/gif',
  'webp': 'image/webp',
};

/// A body this application will not try to show.
class BodyRejected implements Exception {
  const BodyRejected(this.reason);
  final String reason;

  @override
  String toString() => 'BodyRejected: $reason';
}

/// More than any post is written with. The parser's cost grows with the square of
/// the nesting, so a file of a few hundred thousand open tags would hold the
/// screen for minutes: it is refused before it is parsed.
const maxBodyBytes = 256 * 1024;
const maxBodyTags = 10000;

void _guard(String source) {
  if (source.length > maxBodyBytes) throw const BodyRejected('too large');
  var tags = 0;
  for (var i = source.indexOf('<'); i >= 0; i = source.indexOf('<', i + 1)) {
    if (++tags > maxBodyTags) throw const BodyRejected('too many tags');
  }
}

/// Deeper than any post is written. A page that nests further is cut there
/// instead of taking the stack with it.
const _maxDepth = 100;

void _write(
  dom.Node node,
  StringBuffer out,
  Uint8List? Function(String) image,
  Set<String> linkHosts, [
  int depth = 0,
]) {
  if (node is dom.Text) {
    out.write(_elementEscape.convert(node.data));
    return;
  }
  if (node is! dom.Element || depth > _maxDepth) return; // also comments
  final tag = node.localName ?? '';
  if (_droppedWithContent.contains(tag)) return;

  void children() {
    for (final c in node.nodes) {
      _write(c, out, image, linkHosts, depth + 1);
    }
  }

  switch (tag) {
    case 'video':
      _video(node, out, image);
      return;
    case 'img':
      final uri = _dataUri(node.attributes['src'], image);
      if (uri == null) return;
      out.write('<img src="$uri"${_attrs(node, tag)}>');
      return;
    case 'a':
      final link = allowedLink(node.attributes['href'], linkHosts);
      if (link == null) return children(); // the words stay, the link does not
      out.write(
        '<a href="${_attributeEscape.convert(link.toString())}"${_attrs(node, tag)}>',
      );
      children();
      out.write('</a>');
      return;
  }
  if (!_allowed.contains(tag)) return children();
  out.write('<$tag${_attrs(node, tag)}>');
  if (_voidTags.contains(tag)) return;
  children();
  out.write('</$tag>');
}

String _attrs(dom.Element e, String tag) {
  final keep = {..._everyTag, ...?_attributes[tag]};
  final out = StringBuffer();
  for (final entry in e.attributes.entries) {
    final name = entry.key.toString().toLowerCase();
    final value = entry.value;
    if (name == 'style') {
      if (_cssIsSafe(value)) {
        out.write(' style="${_attributeEscape.convert(value)}"');
      }
    } else if (keep.contains(name)) {
      out.write(' $name="${_attributeEscape.convert(value)}"');
    }
  }
  return out.toString();
}

/// The poster, linked to the video file, or the words when there is no poster to
/// show. A video the application cannot name safely is dropped.
void _video(
  dom.Element v,
  StringBuffer out,
  Uint8List? Function(String) image,
) {
  final path = _videoPath(v);
  if (path == null) return;
  final poster = _dataUri(v.attributes['poster'], image);
  final label = _attributeEscape.convert(v.attributes['title'] ?? 'Play video');
  // Encoded per segment, as a URL: the engine would do it anyway, and what comes
  // back through [classifyBodyTap] is then what was written here.
  out.write(
    '<a class="news-video" href="${newsVideoHref(path)}" title="$label">',
  );
  out.write(
    poster == null
        ? _elementEscape.convert(v.attributes['title'] ?? 'Play video')
        : '<img src="$poster" alt="$label">',
  );
  out.write('</a>');
}

String? _videoPath(dom.Element v) {
  final candidates = [
    v.attributes['src'],
    for (final s in v.querySelectorAll('source')) s.attributes['src'],
  ];
  for (final c in candidates) {
    if (_localPath(c) case final p?) return p;
  }
  return null;
}

/// A path inside the post's folder, as the feed names its files: no scheme, no
/// host, nothing that climbs out. `./a.png` is `a.png`.
String? _localPath(String? raw) {
  if (raw == null) return null;
  var p = raw.trim();
  while (p.startsWith('./')) {
    p = p.substring(2);
  }
  return isSafeFilePath(p) ? p : null;
}

String? _dataUri(String? raw, Uint8List? Function(String) image) {
  final path = _localPath(raw);
  if (path == null) return null;
  final bytes = image(path);
  return bytes == null ? null : newsImageDataUri(path, bytes);
}

/// [bytes] of the picture file at [path] as a `data:` URI the page can show, or
/// `null` when the extension is not a picture type the page takes (SVG is not).
String? newsImageDataUri(String path, Uint8List bytes) {
  final mime = _mime[path.split('.').last.toLowerCase()];
  return mime == null ? null : 'data:$mime;base64,${base64Encode(bytes)}';
}

/// CSS that could make the page fetch something, or run something, is refused whole.
/// Blunt on purpose: a picture is an `<img>`, not a background.
bool _cssIsSafe(String css) {
  final c = css.toLowerCase().replaceAll(RegExp(r'\s+'), '');
  const banned = [
    '@import',
    'url(',
    // The other ways CSS names a resource: by a bare string, not by url().
    'image-set(',
    'image(',
    'src(',
    'cross-fade(',
    'element(',
    'paint(',
    '://',
    'data:',
    'expression(',
    'javascript:',
    'behavior',
    '-moz-binding',
    '@font-face',
    '<',
    '/*',
    '\\',
  ];
  return !banned.any(c.contains);
}

/// Keeps a stylesheet from closing its own element.
String _noStyleEnd(String css) => css.replaceAll('</', '<\\/');
