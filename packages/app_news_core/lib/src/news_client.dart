import 'dart:async';
import 'dart:convert';
import 'dart:typed_data';

import 'feed_signature.dart';
import 'hybrid_key.dart';
import 'news_feed.dart';
import 'news_state.dart';

/// One answer from a host. [body] is set on a 200 only.
class FeedResponse {
  const FeedResponse(this.status, {this.body, this.etag});

  final int status;
  final Uint8List? body;
  final String? etag;
}

/// The host could not be reached or answered with more than was asked for. The
/// transport throws this and nothing else for a network failure, so that the
/// client can tell "try the next host" from a bug, which must still surface.
class TransportException implements Exception {
  const TransportException(this.message);

  final String message;

  @override
  String toString() => 'TransportException: $message';
}

/// The user's Cancel for a download that has begun.
class NewsCancel {
  final _done = Completer<void>();

  bool get isCancelled => _done.isCompleted;

  /// Completes when [cancel] is called, so a transport can stop at once, not at
  /// the next chunk a stalled host may never send.
  Future<void> get whenCancelled => _done.future;

  void cancel() {
    if (!_done.isCompleted) _done.complete();
  }
}

/// A download stopped by its [NewsCancel]. Not a failure of any host.
class NewsCancelled implements Exception {
  const NewsCancelled();

  @override
  String toString() => 'NewsCancelled';
}

/// A GET. [maxBytes] is a hard ceiling the transport has to enforce while it
/// reads, not after: a host that lies about its size must not be able to fill
/// memory. [etag] goes out as `If-None-Match`. [onProgress] is told the bytes
/// received so far; [cancel] stops the request, which then throws a
/// [TransportException].
typedef NewsTransport =
    Future<FeedResponse> Function(
      Uri uri, {
      String? etag,
      required int maxBytes,
      void Function(int received)? onProgress,
      NewsCancel? cancel,
    });

enum NewsRefreshOutcome {
  /// A newer feed was accepted.
  updated,

  /// Nothing new: the host said so, or it served the feed already held.
  notModified,

  /// Asked again before [NewsClient.minInterval] had passed; nothing was sent.
  tooSoon,

  /// No host gave a feed this application accepts; the last good one stands.
  failed,
}

class NewsRefresh {
  const NewsRefresh(this.outcome, this.feed, [this.failures = const []]);

  final NewsRefreshOutcome outcome;

  /// The feed to show: the new one, or the last good one, or none yet.
  final NewsFeed? feed;

  /// One line per host that was tried and refused, for the diagnostic log.
  final List<String> failures;
}

/// No host had the file with the bytes the signed feed names.
class NewsFileUnavailable implements Exception {
  const NewsFileUnavailable(this.postId, this.path);

  final String postId;
  final String path;

  @override
  String toString() => 'NewsFileUnavailable: $postId/$path';
}

/// Fetches the feed and the files of its posts, from the hosts the last accepted
/// feed named and then from [bases].
///
/// A refresh asks every host at once and takes the feed with the highest
/// `serial`, so a mirror that fell behind cannot hold the client on an old one;
/// a file comes from the first host, in that order, that has it intact.
///
/// A feed past its `valid_until` is not taken from a host: the client goes on to
/// the next one, and when none has a current feed the last good one stays on
/// screen, expired or not. A fresh install with only expired feeds to read shows
/// nothing.
///
/// A host is trusted with nothing: a feed is accepted only through [readFeed]
/// and a file only when its digest is the one the feed carries, so a wrong or
/// hostile host costs a retry, never content.
class NewsClient {
  NewsClient({
    required this.appId,
    required this.keys,
    required this.bases,
    required this.transport,
    required this.store,
    required this.now,
    this.minInterval = const Duration(minutes: 15),
  });

  final String appId;
  final List<TrustedKey> keys;

  /// The hosts built into the application.
  final List<Uri> bases;
  final NewsTransport transport;
  final NewsStateStore store;

  /// The caller's clock; nothing here reads the real one.
  final DateTime Function() now;

  /// A refresh sooner than this after the last answer does nothing, unless
  /// forced. The user pulling to refresh is the case for forcing.
  final Duration minInterval;

  NewsState? _state;
  NewsFeed? _feed;

  /// The last good feed, once [load] or [refresh] has run.
  NewsFeed? get feed => _feed;

  Future<void>? _loading;

  /// The stored feed, checked again as if it had just arrived. The store is read
  /// once per client: a second call, or one made while a refresh is out, returns
  /// the feed as it stands now instead of putting an older snapshot over it.
  ///
  /// A file that no longer verifies (a key rotated out, a damaged write, a feed
  /// older than the serial it claims) is dropped. The mirrors follow the feed
  /// that verified and are cleared when none did; the serial is never lowered:
  /// it stays what the file says, or the verified feed's when that is higher.
  Future<NewsFeed?> load() async {
    final loading = _loading ??= _readStore();
    try {
      await loading;
    } catch (_) {
      // A read that failed is tried again by the next call, not remembered.
      if (identical(_loading, loading)) _loading = null;
      rethrow;
    }
    return _feed;
  }

  Future<void> _readStore() async {
    final state = await store.load();
    NewsFeed? verified;
    final text = state.feedText;
    if (text != null) {
      try {
        verified = readFeed(
          Uint8List.fromList(utf8.encode(text)),
          appId: appId,
          keys: keys,
          lastSerial: state.serial,
        );
      } on FeedRejected {
        verified = null;
      }
    }
    _state = verified == null
        ? state.copyWith(mirrors: const [])
        : state.copyWith(
            serial: verified.serial,
            mirrors: [for (final m in verified.mirrors) m.toString()],
          );
    _feed = verified;
  }

  Future<NewsRefresh>? _running;
  bool _runningForced = false;

  /// Two callers at once (the screen opening while a background check runs)
  /// share one request. A forced call is not answered by an unforced one that
  /// decided "too soon": it goes again once that one is done.
  Future<NewsRefresh> refresh({bool force = false}) {
    final running = _running;
    if (running != null) {
      if (!force || _runningForced) return running;
      return running.then(
        (r) =>
            r.outcome == NewsRefreshOutcome.tooSoon ? refresh(force: true) : r,
      );
    }
    _runningForced = force;
    return _running = _refresh(force).whenComplete(() => _running = null);
  }

  Future<NewsRefresh> _refresh(bool force) async {
    // Read again, not taken from memory: another isolate of the same application
    // (the service's hourly check) writes the same store, and a client that kept
    // the state it read at start would ask again at once and never show what that
    // check found.
    _loading = null;
    await load();
    final state = _state!;
    final checked = state.checkedAt;
    // Only with a feed to show: a stored one that no longer verifies was dropped
    // on load, and the empty screen must not wait out the interval. A clock set
    // back since gives a negative wait, which is not "too soon" either.
    final waited = checked == null ? null : now().difference(checked);
    if (!force &&
        _feed != null &&
        !_feed!.isExpired(now()) &&
        waited != null &&
        !waited.isNegative &&
        waited < minInterval) {
      return NewsRefresh(NewsRefreshOutcome.tooSoon, _feed);
    }

    // Every host is asked, not the first that answers: a stale mirror must not
    // be able to pin the client on an old feed. The answers are judged together,
    // in host order, so a tie goes to the host named first.
    final answers = await Future.wait([
      for (final base in _hosts(state)) _ask(base, state),
    ]);
    final failures = <String>[];
    _Answer? best;
    var unchanged = false;
    for (final a in answers) {
      final feed = a.feed;
      if (a.failure != null) {
        failures.add(a.failure!);
      } else if (feed == null ||
          (_feed != null && feed.serial == state.serial)) {
        // A 304, or the feed already held served again.
        unchanged = true;
      } else if (best == null || feed.serial > best.feed!.serial) {
        best = a;
      }
    }

    if (best != null) {
      final accepted = best.feed!;
      _feed = accepted;
      await _save(
        NewsState(
          serial: accepted.serial,
          etag: best.etag,
          etagBase: _hostKey(best.base),
          checkedAt: now().toUtc(),
          mirrors: [for (final m in accepted.mirrors) m.toString()],
          feedText: utf8.decode(best.body!),
        ),
      );
      return NewsRefresh(NewsRefreshOutcome.updated, accepted);
    }
    if (unchanged) {
      await _save(state.copyWith(checkedAt: now().toUtc()));
      return NewsRefresh(NewsRefreshOutcome.notModified, _feed);
    }
    return NewsRefresh(NewsRefreshOutcome.failed, _feed, failures);
  }

  /// One host's answer, already checked: a feed that verifies and is current, a
  /// 304 (both with [_Answer.failure] unset), or the reason it was refused.
  Future<_Answer> _ask(Uri base, NewsState state) async {
    // Only with a feed in hand to fall back on: a 304 with nothing to show
    // would leave the screen empty for good.
    final sentEtag = _feed != null && state.etagBase == _hostKey(base)
        ? state.etag
        : null;
    final FeedResponse response;
    try {
      response = await transport(
        feedUri(base, appId),
        etag: sentEtag,
        maxBytes: maxFeedBytes,
      );
    } on TransportException catch (e) {
      return _Answer.failed(base, '$base: ${e.message}');
    }

    if (response.status == 304 && sentEtag != null && _feed != null) {
      // "Unchanged" from a host holding a feed that has run out is the host
      // saying it has nothing newer; another one may.
      return _feed!.isExpired(now())
          ? _Answer.failed(base, '$base: unchanged, and the feed has expired')
          : _Answer(base);
    }
    final body = response.body;
    if (response.status != 200 || body == null) {
      return _Answer.failed(base, '$base: HTTP ${response.status}');
    }
    final NewsFeed accepted;
    try {
      accepted = readFeed(
        body,
        appId: appId,
        keys: keys,
        lastSerial: state.serial,
        lastDigest: _feed?.digest,
      );
    } on FeedRejected catch (e) {
      return _Answer.failed(base, '$base: ${e.reason}');
    }
    if (accepted.isExpired(now())) {
      return _Answer.failed(base, '$base: feed ${accepted.serial} has expired');
    }
    return _Answer(base, feed: accepted, body: body, etag: response.etag);
  }

  /// The bytes of [file] of [post], from the first host that has them intact.
  ///
  /// [onProgress] hears the bytes received of the host being read; a host that
  /// fails restarts it from zero. [cancel] ends the whole search with a
  /// [NewsCancelled]: the next host is not tried, a cancelled download is not a
  /// bad one.
  Future<Uint8List> fetchFile(
    NewsPost post,
    NewsFile file, {
    void Function(int received)? onProgress,
    NewsCancel? cancel,
  }) async {
    await load();
    for (final base in _hosts(_state!)) {
      if (cancel?.isCancelled ?? false) throw const NewsCancelled();
      final FeedResponse response;
      try {
        response = await transport(
          postFileUri(base, appId, post, file),
          maxBytes: file.size,
          onProgress: onProgress,
          cancel: cancel,
        );
      } on TransportException {
        if (cancel?.isCancelled ?? false) throw const NewsCancelled();
        continue;
      }
      final body = response.body;
      if (response.status == 200 && body != null && file.matches(body)) {
        return body;
      }
    }
    throw NewsFileUnavailable(post.id, file.path);
  }

  /// Hosts the last accepted feed named come first, then the built-in ones,
  /// each once. A feed that names none leaves only the built-in ones. The stored
  /// names are the verified feed's own, which [load] sets and which went through
  /// [parseMirror] when the feed was read.
  List<Uri> _hosts(NewsState state) {
    final seen = <String>{};
    return [
      for (final m in state.mirrors) Uri.tryParse(m),
      ...bases,
    ].whereType<Uri>().where((u) => seen.add(_hostKey(u))).toList();
  }

  /// A host as one string, with or without a trailing slash: a built-in base and
  /// a mirror naming the same address are one host, and its validator is kept.
  static String _hostKey(Uri base) => base
      .replace(pathSegments: base.pathSegments.where((s) => s.isNotEmpty))
      .toString();

  Future<void> _save(NewsState state) async {
    _state = state;
    await store.save(state);
  }
}

/// What one host said: a verified feed with its bytes and validator, nothing
/// (a 304), or [failure].
class _Answer {
  const _Answer(this.base, {this.feed, this.body, this.etag}) : failure = null;
  const _Answer.failed(this.base, this.failure)
    : feed = null,
      body = null,
      etag = null;

  final Uri base;
  final NewsFeed? feed;
  final Uint8List? body;
  final String? etag;
  final String? failure;
}
