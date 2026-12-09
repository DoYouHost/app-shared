import 'package:crypto/crypto.dart' as crypto;

import 'app_version.dart';
import 'canonical_json.dart';
import 'language.dart';

enum NewsLevel {
  info,
  important,
  critical;

  /// A level a newer publisher invents reads as `info` on an older application.
  static NewsLevel parse(Object? raw) => switch (raw) {
    'critical' => critical,
    'important' => important,
    _ => info,
  };
}

final _sha256 = RegExp(r'^[0-9a-fA-F]{64}$');
final _postId = RegExp(r'^[A-Za-z0-9_-]{1,64}$');

/// A path relative to the post's own folder. Nothing that could leave it, name
/// another host or smuggle a scheme or an encoded `..`.
bool isSafeFilePath(String p) {
  if (p.isEmpty || p.length > 200 || p.startsWith('/')) return false;
  if (p.codeUnits.any((c) => c < 0x20 || c == 0x7f)) return false;
  if (p.contains(RegExp(r'[\\:?#%]'))) return false;
  return p.split('/').every((s) => s.isNotEmpty && s != '.' && s != '..');
}

/// One file of a post, with the digest the signed feed vouches for: a file that
/// does not match it is not shown, whatever host served it.
class NewsFile {
  const NewsFile({
    required this.path,
    required this.sha256,
    required this.size,
  });

  static NewsFile? tryFromJson(Object? json) {
    if (json is! Map) return null;
    final path = json['path'], digest = json['sha256'], size = json['size'];
    if (path is! String || !isSafeFilePath(path)) return null;
    if (digest is! String || !_sha256.hasMatch(digest)) return null;
    if (size is! int || size < 0) return null;
    return NewsFile(path: path, sha256: digest.toLowerCase(), size: size);
  }

  final String path;
  final String sha256;
  final int size;

  bool matches(List<int> bytes) =>
      bytes.length == size && crypto.sha256.convert(bytes).toString() == sha256;
}

class NewsText {
  const NewsText({
    required this.title,
    required this.body,
    this.summary,
    this.linkLabel,
  });

  static NewsText? tryFromJson(Object? json) {
    if (json is! Map) return null;
    final title = json['title'];
    final body = NewsFile.tryFromJson(json['body']);
    if (title is! String || title.isEmpty || body == null) return null;
    String? text(String key) {
      final v = json[key];
      return v is String && v.isNotEmpty ? v : null;
    }

    return NewsText(
      title: title,
      body: body,
      summary: text('summary'),
      linkLabel: text('link_label'),
    );
  }

  final String title;

  /// The HTML of the post in this language.
  final NewsFile body;
  final String? summary;
  final String? linkLabel;
}

/// The picture on a post's card; [video] marks a still taken from a video, which
/// the card shows with a play mark.
class NewsCover {
  const NewsCover({required this.file, required this.video});

  static NewsCover? tryFromJson(Object? json) {
    final file = NewsFile.tryFromJson(json);
    if (file == null) return null;
    return NewsCover(file: file, video: (json as Map)['video'] == true);
  }

  final NewsFile file;
  final bool video;
}

class NewsPost {
  const NewsPost({
    required this.id,
    required this.level,
    required this.publishedAt,
    required this.texts,
    required this.target,
    this.notBefore,
    this.notAfter,
    this.archived = false,
    this.linkUrl,
    this.cover,
    this.assets = const [],
  });

  /// `null` for a post the application cannot show: an id that is not a plain
  /// name, no readable date, or no English text. One such post does not hide the
  /// rest of a feed that verified.
  static NewsPost? tryFromJson(Object? json) {
    if (json is! Map) return null;
    final id = json['id'];
    final published = _date(json['published_at']);
    if (id is! String || !_postId.hasMatch(id) || published == null) {
      return null;
    }
    final rawTexts = json['texts'];
    final texts = <String, NewsText>{
      if (rawTexts is Map)
        for (final e in rawTexts.entries)
          if (e.key is String) e.key as String: ?NewsText.tryFromJson(e.value),
    };
    if (!texts.containsKey('en')) return null;
    final rawAssets = json['assets'];
    return NewsPost(
      id: id,
      level: NewsLevel.parse(json['level']),
      publishedAt: published,
      notBefore: _bound(json['not_before'], _never),
      notAfter: _bound(json['not_after'], _epoch),
      archived: json['archived'] == true,
      texts: texts,
      linkUrl: json['link_url'] is String ? json['link_url'] as String : null,
      cover: NewsCover.tryFromJson(json['cover']),
      assets: [
        if (rawAssets is List)
          for (final a in rawAssets) ?NewsFile.tryFromJson(a),
      ],
      target: NewsTarget.fromJson(json['target']),
    );
  }

  final String id;
  final NewsLevel level;
  final DateTime publishedAt;

  /// The window the post is for, as in a certificate. Before [notBefore] it is
  /// not shown at all (the publisher can schedule it ahead); from [notAfter] on
  /// it is history, like an archived one. Either may be absent.
  ///
  /// The feed is public, so a post ahead of its start is not a secret: the
  /// client only holds it back. The device clock decides.
  final DateTime? notBefore;
  final DateTime? notAfter;

  /// Kept as history by the publisher; never unread, never a banner.
  final bool archived;

  /// Keyed by language tag; `en` is always there.
  final Map<String, NewsText> texts;
  final String? linkUrl;
  final NewsCover? cover;

  /// Files the HTML refers to, besides its own body and the cover.
  final List<NewsFile> assets;
  final NewsTarget target;

  NewsText textFor(String languageTag) =>
      pickByLanguage(texts, languageTag) ?? texts['en']!;

  /// Not started yet: [now] is the caller's, never read here. The start itself
  /// counts as started.
  bool isScheduled(DateTime now) =>
      notBefore != null && now.isBefore(notBefore!);

  /// Past the end of its window as well as flagged. The end itself counts as
  /// past.
  bool isArchived(DateTime now) =>
      archived || (notAfter != null && !now.isBefore(notAfter!));
}

class NewsFeed {
  const NewsFeed({
    required this.serial,
    required this.publishedAt,
    required this.posts,
    required this.mirrors,
    required this.digest,
    this.validUntil,
  });

  factory NewsFeed.fromPayload(Map<String, dynamic> payload) {
    final seen = <String>{};
    final posts =
        <NewsPost>[
          if (payload['posts'] is List)
            for (final p in payload['posts'] as List)
              if (NewsPost.tryFromJson(p) case final post?
                  when seen.add(post.id))
                post,
        ]..sort((a, b) {
          final byDate = b.publishedAt.compareTo(a.publishedAt);
          // `sort` is not stable: two posts of one instant must not swap places
          // between one refresh and the next.
          return byDate != 0 ? byDate : a.id.compareTo(b.id);
        });
    final mirrors = <Uri>[
      if (payload['mirrors'] is List)
        for (final m in payload['mirrors'] as List) ?parseMirror(m),
    ];
    return NewsFeed(
      serial: payload['serial'] as int,
      publishedAt: _date(payload['published_at']),
      posts: posts,
      mirrors: mirrors.take(maxMirrors).toList(),
      validUntil: _bound(payload['valid_until'], _epoch),
      digest: crypto.sha256.convert(canonicalJson(payload)).toString(),
    );
  }

  static const maxMirrors = 5;

  final int serial;
  final DateTime? publishedAt;

  /// Newest first.
  final List<NewsPost> posts;

  /// Other hosts serving the same tree. The files are verified by digest and the
  /// list is itself signed, so any of them is as good as the first.
  final List<Uri> mirrors;

  /// Until when the publisher vouches that this is the current feed; `null` is
  /// no limit. Past it, a host serving this file is serving an old one, and the
  /// client asks another host instead of believing it.
  final DateTime? validUntil;

  /// SHA-256 of the canonical payload: what makes two feeds of one `serial` the
  /// same feed. The signature bytes cannot do that, ML-DSA signs with fresh
  /// randomness every time.
  final String digest;

  bool isExpired(DateTime now) =>
      validUntil != null && !now.isBefore(validUntil!);

  /// Posts meant for [version] that have started by [now]. [now] has no default:
  /// a caller that forgot it would show every scheduled post early.
  List<NewsPost> forVersion(AppVersion version, DateTime now) => posts
      .where((p) => p.target.matches(version) && !p.isScheduled(now))
      .toList();
}

/// `<base>/<app>/feed.json`
Uri feedUri(Uri base, String appId) => _under(base, [appId, 'feed.json']);

/// Where [file] of [post] lives under [base].
Uri postFileUri(Uri base, String appId, NewsPost post, NewsFile file) =>
    _under(base, [appId, 'posts', post.id, ...file.path.split('/')]);

Uri _under(Uri base, List<String> segments) => base.replace(
  pathSegments: [...base.pathSegments.where((s) => s.isNotEmpty), ...segments],
);

/// https, a host, the default port, nothing after the path: a mirror is a place
/// to fetch from, not a way to pass anything along.
Uri? parseMirror(Object? raw) {
  final uri = raw is String ? Uri.tryParse(raw) : null;
  if (uri == null || uri.scheme != 'https' || uri.host.isEmpty) return null;
  if (uri.userInfo.isNotEmpty || uri.hasQuery || uri.hasFragment) return null;
  if (uri.hasPort && uri.port != 443) return null;
  return uri;
}

final _epoch = DateTime.fromMillisecondsSinceEpoch(0, isUtc: true);
final _never = DateTime.utc(9999);

/// A bound that is there but unreadable takes [ifUnreadable], the reading that
/// hides the most, never "no limit": the publisher meant to set one.
DateTime? _bound(Object? raw, DateTime ifUnreadable) =>
    raw == null ? null : _date(raw) ?? ifUnreadable;

DateTime? _date(Object? raw) =>
    raw is String ? DateTime.tryParse(raw)?.toUtc() : null;
