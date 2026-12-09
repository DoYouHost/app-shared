import 'dart:async';
import 'dart:convert';
import 'dart:typed_data';

import 'package:app_news_core/app_news_core.dart';
import 'package:flutter_test/flutter_test.dart';

import 'support.dart';

final _key = HybridSigningKey.generate();
final _stranger = HybridSigningKey.generate();

final _a = Uri.parse('https://a.example');
final _b = Uri.parse('https://b.example');
final _moved = Uri.parse('https://new.example');

Uint8List feedBytes({
  int serial = 5,
  List<Object?> posts = const [],
  List<Object?> mirrors = const [],
  String? validUntil,
  HybridSigningKey? by,
}) => encodeEnvelope(
  (by ?? _key).sign(
    payloadJson(
      serial: serial,
      posts: posts,
      mirrors: mirrors,
      extra: {'valid_until': ?validUntil},
    ),
  ),
);

class Call {
  Call(this.uri, this.etag, this.maxBytes);

  final Uri uri;
  final String? etag;
  final int maxBytes;
}

/// Answers by host. A value that is a function is called, so a test can throw.
class FakeNet {
  final calls = <Call>[];
  final answers = <String, Object>{};

  /// What the last request was handed to report progress and to be stopped.
  void Function(int received)? progress;
  NewsCancel? cancelled;

  Future<FeedResponse> call(
    Uri uri, {
    String? etag,
    required int maxBytes,
    void Function(int received)? onProgress,
    NewsCancel? cancel,
  }) async {
    calls.add(Call(uri, etag, maxBytes));
    progress = onProgress;
    cancelled = cancel;
    final answer = answers[uri.toString()] ?? answers[uri.origin];
    if (answer == null) throw const TransportException('no route');
    final value = answer is Object Function() ? answer() : answer;
    if (value is Exception) throw value;
    return value as FeedResponse;
  }

  List<String> get hosts => [for (final c in calls) c.uri.host];
}

class Fixture {
  Fixture({List<Uri>? bases}) : bases = bases ?? [_a, _b] {
    clock = DateTime.utc(2026, 12, 9, 12);
    client = NewsClient(
      appId: appId,
      keys: [_key.publicKey],
      bases: this.bases,
      transport: net.call,
      store: store,
      now: () => clock,
    );
  }

  final List<Uri> bases;
  final net = FakeNet();
  final store = MemoryNewsStateStore();
  late DateTime clock;
  late NewsClient client;

  /// A second run of the application over the same storage.
  NewsClient restart() => NewsClient(
    appId: appId,
    keys: [_key.publicKey],
    bases: bases,
    transport: net.call,
    store: store,
    now: () => clock,
  );
}

FeedResponse ok(Uint8List body, {String? etag}) =>
    FeedResponse(200, body: body, etag: etag);

void main() {
  group('refresh', () {
    test(
      'fetches from the first host, stores the feed and answers with it',
      () async {
        final f = Fixture(bases: [_a]);
        f.net.answers[_a.origin] = ok(feedBytes(serial: 7), etag: '"e1"');

        final r = await f.client.refresh();

        expect(r.outcome, NewsRefreshOutcome.updated);
        expect(r.feed!.serial, 7);
        expect(f.client.feed!.serial, 7);
        expect(f.net.hosts, ['a.example']);
        expect(
          f.net.calls.single.uri.toString(),
          'https://a.example/app.test/feed.json',
        );
        expect(f.net.calls.single.maxBytes, maxFeedBytes);
        final s = f.store.state;
        expect(s.serial, 7);
        expect(s.etag, '"e1"');
        expect(s.checkedAt, f.clock);
      },
    );

    test(
      'a refresh sees what another client of the same store has written',
      () async {
        final f = Fixture(bases: [_a]);
        f.net.answers[_a.origin] = ok(feedBytes(serial: 1));
        await f.client.refresh();

        // The service's isolate, an hour on.
        f.clock = f.clock.add(const Duration(hours: 1));
        final other = f.restart();
        f.net.answers[_a.origin] = ok(feedBytes(serial: 2));
        await other.refresh();
        final asked = f.net.calls.length;

        f.clock = f.clock.add(const Duration(minutes: 5));
        final r = await f.client.refresh();

        expect(r.outcome, NewsRefreshOutcome.tooSoon);
        expect(r.feed!.serial, 2, reason: 'what the other one found');
        expect(f.net.calls.length, asked, reason: 'and nobody is asked again');
      },
    );

    test('does nothing sooner than the interval, unless forced', () async {
      final f = Fixture(bases: [_a]);
      f.net.answers[_a.origin] = ok(feedBytes());
      await f.client.refresh();

      f.clock = f.clock.add(const Duration(minutes: 14, seconds: 59));
      final soon = await f.client.refresh();
      expect(soon.outcome, NewsRefreshOutcome.tooSoon);
      expect(soon.feed, isNotNull);
      expect(f.net.calls.length, 1);

      await f.client.refresh(force: true);
      expect(f.net.calls.length, 2);

      f.clock = f.clock.add(const Duration(minutes: 15));
      await f.client.refresh();
      expect(f.net.calls.length, 3);
    });

    test('asks again with the validator and keeps the feed on a 304', () async {
      final f = Fixture(bases: [_a]);
      f.net.answers[_a.origin] = ok(feedBytes(serial: 7), etag: '"e1"');
      await f.client.refresh();

      f.clock = f.clock.add(const Duration(hours: 1));
      f.net.answers[_a.origin] = const FeedResponse(304);
      final r = await f.client.refresh();

      expect(r.outcome, NewsRefreshOutcome.notModified);
      expect(r.feed!.serial, 7);
      expect(f.net.calls.last.etag, '"e1"');
      expect(f.store.state.checkedAt, f.clock);
      expect(f.store.state.serial, 7);
    });

    test(
      'sends the validator to the host that issued it and to no other',
      () async {
        final f = Fixture();
        f.net.answers[_a.origin] = const TransportException('down');
        f.net.answers[_b.origin] = ok(feedBytes(), etag: '"from-b"');
        await f.client.refresh();
        f.net.calls.clear();

        f.clock = f.clock.add(const Duration(hours: 1));
        f.net.answers[_a.origin] = ok(feedBytes(serial: 6), etag: '"from-a"');
        await f.client.refresh();
        String? sentTo(String host) =>
            f.net.calls.singleWhere((c) => c.uri.host == host).etag;
        expect(sentTo('a.example'), isNull);
        expect(sentTo('b.example'), '"from-b"');
      },
    );

    test('a 304 nobody asked for is a failure, not a feed', () async {
      final f = Fixture();
      f.net.answers[_a.origin] = const FeedResponse(304);
      f.net.answers[_b.origin] = const FeedResponse(304);
      final r = await f.client.refresh();
      expect(r.outcome, NewsRefreshOutcome.failed);
      expect(r.feed, isNull);
    });

    test('shares one request between two callers', () async {
      final f = Fixture(bases: [_a]);
      f.net.answers[_a.origin] = ok(feedBytes());
      final both = await Future.wait([f.client.refresh(), f.client.refresh()]);
      expect(f.net.calls.length, 1);
      expect(both.first.outcome, NewsRefreshOutcome.updated);
    });
  });

  group('every host is asked', () {
    test(
      'the feed with the highest serial wins, whoever answers first',
      () async {
        final f = Fixture();
        f.net.answers[_a.origin] = ok(feedBytes(serial: 5), etag: '"a"');
        f.net.answers[_b.origin] = ok(feedBytes(serial: 9), etag: '"b"');

        final r = await f.client.refresh();

        expect(f.net.hosts, ['a.example', 'b.example']);
        expect(r.outcome, NewsRefreshOutcome.updated);
        expect(r.feed!.serial, 9);
        expect(f.store.state.serial, 9);
        expect(f.store.state.etag, '"b"');
        expect(f.store.state.etagBase, _b.toString());
      },
    );

    test('a mirror that fell behind cannot hold the client back', () async {
      final f = Fixture();
      f.net.answers[_a.origin] = ok(feedBytes(serial: 7), etag: '"a"');
      f.net.answers[_b.origin] = ok(feedBytes(serial: 7), etag: '"b"');
      await f.client.refresh();

      f.clock = f.clock.add(const Duration(hours: 1));
      f.net.answers[_a.origin] = ok(feedBytes(serial: 8), etag: '"a8"');
      f.net.answers[_b.origin] = ok(feedBytes(serial: 7), etag: '"b"');
      final r = await f.client.refresh();

      expect(r.outcome, NewsRefreshOutcome.updated);
      expect(r.feed!.serial, 8);
      expect(f.store.state.serial, 8);
    });

    test('a tie goes to the host named first', () async {
      final f = Fixture();
      f.net.answers[_a.origin] = ok(feedBytes(serial: 5), etag: '"a"');
      f.net.answers[_b.origin] = ok(feedBytes(serial: 5), etag: '"b"');

      await f.client.refresh();

      expect(f.store.state.etagBase, _a.toString());
    });

    test('a 304 from one host does not hide a newer feed on another', () async {
      final f = Fixture();
      f.net.answers[_a.origin] = ok(feedBytes(serial: 7), etag: '"a"');
      f.net.answers[_b.origin] = const TransportException('down');
      await f.client.refresh();

      f.clock = f.clock.add(const Duration(hours: 1));
      f.net.answers[_a.origin] = const FeedResponse(304);
      f.net.answers[_b.origin] = ok(feedBytes(serial: 8), etag: '"b"');
      final r = await f.client.refresh();

      expect(r.outcome, NewsRefreshOutcome.updated);
      expect(r.feed!.serial, 8);
    });

    test('one host down and the other stale is still not a failure', () async {
      final f = Fixture();
      f.net.answers[_a.origin] = ok(feedBytes(serial: 7), etag: '"a"');
      f.net.answers[_b.origin] = const TransportException('down');
      await f.client.refresh();

      f.clock = f.clock.add(const Duration(hours: 1));
      f.net.answers[_a.origin] = const FeedResponse(304);
      final r = await f.client.refresh();

      expect(r.outcome, NewsRefreshOutcome.notModified);
      expect(f.store.state.checkedAt, f.clock);
      expect(f.store.state.etag, '"a"');
    });

    test('an older feed on one host is reported, not taken', () async {
      final f = Fixture();
      f.net.answers[_a.origin] = ok(feedBytes(serial: 7), etag: '"a"');
      f.net.answers[_b.origin] = const TransportException('down');
      await f.client.refresh();

      f.clock = f.clock.add(const Duration(hours: 1));
      f.net.answers[_a.origin] = const FeedResponse(304);
      f.net.answers[_b.origin] = ok(feedBytes(serial: 3));
      final r = await f.client.refresh();

      expect(r.outcome, NewsRefreshOutcome.notModified);
      expect(r.feed!.serial, 7);
      expect(f.store.state.serial, 7);
    });
  });

  group('when a host is no good', () {
    Future<NewsRefresh> second(Fixture f) async {
      f.net.answers[_b.origin] = ok(feedBytes(serial: 9));
      return f.client.refresh();
    }

    test('unreachable', () async {
      final f = Fixture();
      f.net.answers[_a.origin] = const TransportException('timeout');
      final r = await second(f);
      expect(r.outcome, NewsRefreshOutcome.updated);
      expect(f.net.hosts, ['a.example', 'b.example']);
    });

    test('an error status or a missing feed', () async {
      for (final status in [404, 500, 503, 403]) {
        final f = Fixture();
        f.net.answers[_a.origin] = FeedResponse(status);
        expect(
          (await second(f)).outcome,
          NewsRefreshOutcome.updated,
          reason: '$status',
        );
      }
    });

    test('an empty 200', () async {
      final f = Fixture();
      f.net.answers[_a.origin] = const FeedResponse(200);
      expect((await second(f)).outcome, NewsRefreshOutcome.updated);
    });

    test('a feed signed by somebody else', () async {
      final f = Fixture();
      f.net.answers[_a.origin] = ok(feedBytes(by: _stranger));
      expect((await second(f)).feed!.serial, 9);
    });

    test('a feed for another application', () async {
      final f = Fixture();
      f.net.answers[_a.origin] = ok(
        encodeEnvelope(_key.sign(payloadJson(app: 'app.other'))),
      );
      expect((await second(f)).feed!.serial, 9);
    });

    test('a stale mirror serving an older feed', () async {
      final f = Fixture();
      f.net.answers[_a.origin] = ok(feedBytes(serial: 9));
      await f.client.refresh();
      f.clock = f.clock.add(const Duration(hours: 1));
      f.net.answers[_a.origin] = ok(feedBytes(serial: 3));
      f.net.answers[_b.origin] = ok(feedBytes(serial: 10));

      final r = await f.client.refresh();

      expect(r.feed!.serial, 10);
      expect(f.store.state.serial, 10);
    });

    test(
      'every host: the last good feed stands and the reasons are listed',
      () async {
        final f = Fixture();
        f.net.answers[_a.origin] = ok(feedBytes(serial: 7));
        await f.client.refresh();
        f.clock = f.clock.add(const Duration(hours: 1));
        f.net.answers[_a.origin] = const TransportException('timeout');
        f.net.answers[_b.origin] = ok(feedBytes(by: _stranger));

        final r = await f.client.refresh();

        expect(r.outcome, NewsRefreshOutcome.failed);
        expect(r.feed!.serial, 7);
        expect(f.client.feed!.serial, 7);
        expect(r.failures.length, 2);
        expect(r.failures.first, contains('timeout'));
        expect(r.failures.last, contains('unknown key'));
        expect(f.store.state.serial, 7);
      },
    );

    test('a bug in the transport is not swallowed', () async {
      final f = Fixture();
      f.net.answers[_a.origin] = () => throw StateError('bug');
      expect(f.client.refresh(), throwsStateError);
    });
  });

  group('a feed that has run out', () {
    test('is fetched again at once, however recently it was checked', () async {
      final f = Fixture(bases: [_a]);
      f.net.answers[_a.origin] = ok(
        feedBytes(serial: 5, validUntil: '2026-12-09T12:05:00Z'),
      );
      await f.client.refresh();

      f.clock = f.clock.add(const Duration(minutes: 6));
      f.net.answers[_a.origin] = ok(
        feedBytes(serial: 6, validUntil: '2027-01-01T00:00:00Z'),
      );
      final r = await f.client.refresh();

      expect(r.outcome, NewsRefreshOutcome.updated);
      expect(f.net.calls.length, 2);
    });

    // The fixture's clock reads 2026-12-09 12:00 UTC.
    const past = '2026-12-09T11:59:59Z';
    const soon = '2026-12-10T12:00:00Z';

    test('is not taken from a host while another has a current one', () async {
      final f = Fixture();
      f.net.answers[_a.origin] = ok(feedBytes(serial: 9, validUntil: past));
      f.net.answers[_b.origin] = ok(feedBytes(serial: 6, validUntil: soon));

      final r = await f.client.refresh();

      expect(r.outcome, NewsRefreshOutcome.updated);
      expect(r.feed!.serial, 6, reason: 'the lower serial is the current one');
      expect(f.store.state.serial, 6);
      expect(f.net.hosts, ['a.example', 'b.example']);
    });

    test('runs out at the second it names', () async {
      final f = Fixture();
      f.net.answers[_a.origin] = ok(
        feedBytes(validUntil: '2026-12-09T12:00:00Z'),
      );
      final r = await f.client.refresh();
      expect(r.outcome, NewsRefreshOutcome.failed);
      expect(r.failures.first, contains('has expired'));
    });

    test(
      'on a fresh install with nothing else to read shows nothing',
      () async {
        final f = Fixture();
        f.net.answers[_a.origin] = ok(feedBytes(validUntil: past));
        f.net.answers[_b.origin] = ok(feedBytes(validUntil: past));

        final r = await f.client.refresh();

        expect(r.outcome, NewsRefreshOutcome.failed);
        expect(r.feed, isNull);
        expect(f.store.state.serial, isNull);
      },
    );

    test(
      'that was good once stays on screen when no host has a newer one',
      () async {
        final f = Fixture();
        f.net.answers[_a.origin] = ok(
          feedBytes(serial: 7, validUntil: soon),
          etag: '"e1"',
        );
        await f.client.refresh();

        f.clock = f.clock.add(const Duration(days: 2));
        f.net.answers[_a.origin] = const FeedResponse(304);
        f.net.answers[_b.origin] = const FeedResponse(404);
        final r = await f.client.refresh();

        expect(r.outcome, NewsRefreshOutcome.failed);
        expect(r.feed!.serial, 7);
        expect(f.client.feed!.serial, 7);
        expect(r.failures.first, contains('expired'));
      },
    );

    test('and survives a restart, still readable', () async {
      final f = Fixture();
      f.net.answers[_a.origin] = ok(feedBytes(serial: 7, validUntil: soon));
      await f.client.refresh();
      f.clock = f.clock.add(const Duration(days: 2));

      final feed = await f.restart().load();

      expect(feed!.serial, 7);
      expect(feed.isExpired(f.clock), isTrue);
    });

    test('is not kept alive by a host answering 304', () async {
      final f = Fixture();
      f.net.answers[_a.origin] = ok(
        feedBytes(serial: 7, validUntil: soon),
        etag: '"e1"',
      );
      await f.client.refresh();

      f.clock = f.clock.add(const Duration(days: 2));
      f.net.answers[_a.origin] = const FeedResponse(304);
      f.net.answers[_b.origin] = ok(
        feedBytes(serial: 8, validUntil: '2027-01-01T00:00:00Z'),
      );
      final r = await f.client.refresh();

      expect(r.outcome, NewsRefreshOutcome.updated);
      expect(r.feed!.serial, 8);
      expect(f.net.hosts.last, 'b.example');
    });

    test('is never reached by a feed with no date, however old', () async {
      final f = Fixture();
      f.net.answers[_a.origin] = ok(feedBytes(serial: 7), etag: '"e1"');
      await f.client.refresh();

      f.clock = f.clock.add(const Duration(days: 3650));
      f.net.answers[_a.origin] = const FeedResponse(304);
      final r = await f.client.refresh();

      expect(r.outcome, NewsRefreshOutcome.notModified);
    });
  });

  group('a serial seen again', () {
    test('is the same feed when the content is, though signed anew', () async {
      final f = Fixture();
      f.net.answers[_a.origin] = ok(feedBytes(serial: 5, posts: [postJson()]));
      await f.client.refresh();

      f.net.answers[_a.origin] = const TransportException('down');
      f.net.answers[_b.origin] = ok(feedBytes(serial: 5, posts: [postJson()]));
      final r = await f.client.refresh(force: true);

      expect(r.outcome, NewsRefreshOutcome.notModified);
    });

    test(
      'is refused with other content, and the feed on screen stays',
      () async {
        final f = Fixture();
        f.net.answers[_a.origin] = ok(
          feedBytes(serial: 5, posts: [postJson()]),
        );
        await f.client.refresh();

        f.net.answers[_a.origin] = const TransportException('down');
        f.net.answers[_b.origin] = ok(
          feedBytes(serial: 5, posts: [postJson(id: 'p2')]),
        );
        final r = await f.client.refresh(force: true);

        expect(r.outcome, NewsRefreshOutcome.failed);
        expect(r.failures.last, contains('same serial'));
        expect(r.feed!.posts.single.id, 'p1');
      },
    );

    test('is not compared when the stored feed was dropped', () async {
      final f = Fixture();
      f.net.answers[_a.origin] = ok(feedBytes(serial: 5, posts: [postJson()]));
      await f.client.refresh();
      f.store.state = NewsState(
        serial: 5,
        feedText: f.store.state.feedText!.replaceFirst(
          '"serial":5',
          '"serial":6',
        ),
      );

      final again = f.restart();
      await again.load();
      f.net.answers[_a.origin] = ok(
        feedBytes(serial: 5, posts: [postJson(id: 'p2')]),
      );
      final r = await again.refresh(force: true);

      expect(r.outcome, NewsRefreshOutcome.updated);
    });
  });

  group('the same feed served again', () {
    test(
      'is not reported as an update, so nothing is announced twice',
      () async {
        final f = Fixture();
        f.net.answers[_a.origin] = ok(
          feedBytes(serial: 5, posts: [postJson()]),
        );
        final first = await f.client.refresh();
        expect(first.outcome, NewsRefreshOutcome.updated);

        f.clock = f.clock.add(const Duration(hours: 1));
        final again = await f.client.refresh();

        expect(again.outcome, NewsRefreshOutcome.notModified);
        expect(again.feed!.serial, 5);
        expect(f.store.state.checkedAt, f.clock);
      },
    );

    test('is an update when nothing was held', () async {
      final f = Fixture();
      f.net.answers[_a.origin] = ok(feedBytes(serial: 5));
      await f.client.refresh();
      f.store.state = NewsState(
        serial: 5,
        feedText: f.store.state.feedText!.replaceFirst(
          '"serial":5',
          '"serial":6',
        ),
      );
      final again = f.restart();
      await again.load();

      final r = await again.refresh(force: true);

      expect(r.outcome, NewsRefreshOutcome.updated);
    });
  });

  group('callers at the same time', () {
    test(
      'a pull to refresh is not answered by a "too soon" meant for a background check',
      () async {
        final f = Fixture(bases: [_a]);
        f.net.answers[_a.origin] = ok(feedBytes(serial: 5), etag: '"e1"');
        await f.client.refresh();
        f.net.answers[_a.origin] = ok(feedBytes(serial: 6), etag: '"e2"');

        final background = f.client.refresh();
        final pulled = f.client.refresh(force: true);

        expect((await background).outcome, NewsRefreshOutcome.tooSoon);
        expect((await pulled).outcome, NewsRefreshOutcome.updated);
        expect(f.net.calls.length, 2);
      },
    );

    test(
      'a screen loading while a refresh is out does not roll it back',
      () async {
        final store = _GateStore();
        final first = Fixture();
        first.net.answers[_a.origin] = ok(feedBytes(serial: 5));
        await first.client.refresh();
        store.state = first.store.state;

        final answer = Completer<FeedResponse>();
        final client = NewsClient(
          appId: appId,
          keys: [_key.publicKey],
          bases: [_a],
          transport: (uri, {etag, required maxBytes, onProgress, cancel}) =>
              answer.future,
          store: store,
          now: () => first.clock,
        );
        await client.load();
        final refreshing = client.refresh(force: true);
        await Future<void>.delayed(Duration.zero);

        store.gate = Completer<void>();
        final screen = client.load();
        await Future<void>.delayed(Duration.zero);
        answer.complete(ok(feedBytes(serial: 6)));
        await refreshing;
        store.gate!.complete();
        await screen;

        expect(client.feed!.serial, 6);
        expect(store.state.serial, 6);
      },
    );
  });

  group('a store that fails to read', () {
    test('is read again by the next call', () async {
      final store = _GateStore()..failNext = true;
      final client = NewsClient(
        appId: appId,
        keys: [_key.publicKey],
        bases: [_a],
        transport: FakeNet().call,
        store: store,
        now: () => DateTime.utc(2026, 12, 9),
      );

      await expectLater(client.load(), throwsStateError);
      expect(await client.load(), isNull);
    });
  });

  group('a base written with a trailing slash', () {
    test('is one host with the same address without it', () async {
      final f = Fixture(bases: [Uri.parse('https://a.example/')]);
      f.net.answers[_a.origin] = ok(
        feedBytes(mirrors: ['https://a.example']),
        etag: '"e1"',
      );
      await f.client.refresh();
      f.net.calls.clear();

      f.clock = f.clock.add(const Duration(hours: 1));
      f.net.answers[_a.origin] = const FeedResponse(304);
      final r = await f.client.refresh();

      expect(r.outcome, NewsRefreshOutcome.notModified);
      expect(f.net.calls.length, 1);
      expect(f.net.calls.single.etag, '"e1"');
    });
  });

  group('a clock set back', () {
    test('does not hold refreshes off until it catches up', () async {
      final f = Fixture(bases: [_a]);
      f.net.answers[_a.origin] = ok(feedBytes());
      await f.client.refresh();

      f.clock = f.clock.subtract(const Duration(days: 22));
      final r = await f.client.refresh();

      expect(r.outcome, isNot(NewsRefreshOutcome.tooSoon));
      expect(f.net.calls.length, 2);
    });
  });

  group('what is stored is checked again, not believed', () {
    final post = feedOf([postJson()]).posts.single;
    final file = NewsFile.tryFromJson(fileJson('en.html'))!;

    Future<void> tryFile(NewsClient c) =>
        c.fetchFile(post, file).then((_) {}, onError: (_) {});

    test(
      'a file that says a higher serial than its feed drops the feed',
      () async {
        final f = Fixture();
        f.net.answers[_a.origin] = ok(feedBytes(serial: 5));
        await f.client.refresh();
        f.store.state = NewsState(serial: 10, feedText: f.store.state.feedText);

        expect(await f.restart().load(), isNull);
      },
    );

    test('hosts come from the feed that verified, not from the file', () async {
      final f = Fixture(bases: [_a]);
      f.net.answers[_a.origin] = ok(feedBytes(serial: 5));
      await f.client.refresh();
      f.store.state = NewsState(
        serial: 5,
        feedText: f.store.state.feedText,
        mirrors: ['https://evil.example'],
      );

      final again = f.restart();
      await again.load();
      f.net.calls.clear();
      await again.refresh(force: true);

      expect(f.net.hosts, ['a.example']);
    });

    test('mirrors with no feed to vouch for them are dropped', () async {
      final f = Fixture(bases: [_a]);
      f.store.state = NewsState(mirrors: ['https://evil.example']);
      f.net.answers[_a.origin] = ok(feedBytes());

      await f.client.refresh();

      expect(f.net.hosts, ['a.example']);
    });

    test('fetching a file first still loads the stored feed', () async {
      final f = Fixture();
      f.net.answers[_a.origin] = ok(feedBytes(serial: 7));
      await f.client.refresh();

      final again = f.restart();
      f.net.answers[_a.origin] = const TransportException('down');
      await tryFile(again);
      final r = await again.refresh(force: true);

      expect(again.feed?.serial, 7);
      expect(r.feed?.serial, 7);
    });
  });

  group('storage', () {
    test(
      'a restarted application shows the stored feed before any request',
      () async {
        final f = Fixture(bases: [_a]);
        f.net.answers[_a.origin] = ok(
          feedBytes(serial: 7, posts: [postJson()]),
        );
        await f.client.refresh();

        final again = f.restart();
        final feed = await again.load();

        expect(feed!.serial, 7);
        expect(feed.posts.single.id, 'p1');
        expect(f.net.calls.length, 1);
      },
    );

    test('a restarted application still refuses an older feed', () async {
      final f = Fixture();
      f.net.answers[_a.origin] = ok(feedBytes(serial: 7));
      await f.client.refresh();

      final again = f.restart();
      f.net.answers[_a.origin] = ok(feedBytes(serial: 6));
      f.net.answers[_b.origin] = const FeedResponse(404);
      final r = await again.refresh(force: true);

      expect(r.outcome, NewsRefreshOutcome.failed);
      expect(r.feed!.serial, 7);
    });

    test(
      'a stored feed that no longer verifies is dropped, and refetched',
      () async {
        final f = Fixture(bases: [_a]);
        f.net.answers[_a.origin] = ok(feedBytes(serial: 7), etag: '"e1"');
        await f.client.refresh();
        final damaged = f.store.state.feedText!.replaceFirst(
          '"serial":7',
          '"serial":8',
        );
        f.store.state = NewsState(
          serial: 7,
          etag: '"e1"',
          etagBase: _a.toString(),
          checkedAt: f.clock,
          feedText: damaged,
        );

        final again = f.restart();
        expect(await again.load(), isNull);
        f.net.answers[_a.origin] = ok(feedBytes(serial: 8), etag: '"e2"');
        f.net.calls.clear();
        final r = await again.refresh(force: true);

        expect(r.outcome, NewsRefreshOutcome.updated);
        expect(
          f.net.calls.single.etag,
          isNull,
          reason: 'nothing to fall back on',
        );
      },
    );

    test(
      'a dropped stored feed does not make the screen wait out the interval',
      () async {
        final f = Fixture(bases: [_a]);
        f.net.answers[_a.origin] = ok(feedBytes(serial: 7));
        await f.client.refresh();
        f.store.state = NewsState(
          serial: 7,
          checkedAt: f.clock,
          feedText: f.store.state.feedText!.replaceFirst(
            '"serial":7',
            '"serial":8',
          ),
        );

        final again = f.restart();
        await again.load();
        f.net.calls.clear();
        f.net.answers[_a.origin] = ok(feedBytes(serial: 8));
        final r = await again.refresh();

        expect(r.outcome, NewsRefreshOutcome.updated);
        expect(f.net.calls.length, 1);
      },
    );

    test('a damaged state file gives the empty state', () {
      expect(NewsState.decode('{not json').feedText, isNull);
      expect(NewsState.decode(null).serial, isNull);
      expect(NewsState.fromJson([1, 2]).mirrors, isEmpty);
      final s = NewsState.fromJson({
        'serial': 'x',
        'mirrors': [1, 'https://a.example'],
        'checked_at': 'never',
      });
      expect(s.serial, isNull);
      expect(s.mirrors, ['https://a.example']);
      expect(s.checkedAt, isNull);
    });

    test('the state survives being written and read', () {
      final s = NewsState(
        serial: 4,
        etag: '"x"',
        etagBase: 'https://a.example',
        checkedAt: DateTime.utc(2026, 12, 9, 12),
        mirrors: ['https://m.example'],
        feedText: '{}',
      );
      final back = NewsState.decode(s.encode());
      expect(back.serial, 4);
      expect(back.etag, '"x"');
      expect(back.checkedAt, DateTime.utc(2026, 12, 9, 12));
      expect(back.mirrors, ['https://m.example']);
      expect(back.feedText, '{}');
    });
  });

  group('fetchFile progress and cancel', () {
    late Fixture f;
    late NewsPost post;
    late NewsFile file;
    late Uint8List bytes;

    setUp(() async {
      f = Fixture();
      bytes = Uint8List.fromList(List.generate(2000, (i) => i % 256));
      file = NewsFile(
        path: 'clip.bin',
        sha256: sha256Of(bytes),
        size: bytes.length,
      );
      final feed = feedOf([
        postJson(
          texts: {
            'en': {'title': 'Hello', 'body': fileJson('en.html')},
          },
        ),
      ]);
      post = feed.posts.single;
      f.net.answers[_a.origin] = ok(feedBytes(serial: 5, posts: [postJson()]));
      await f.client.refresh();
    });

    test('hands the callbacks to the transport it reads from', () async {
      var seen = -1;
      final cancel = NewsCancel();
      f.net.answers[_a.origin] = ok(bytes);
      await f.client.fetchFile(
        post,
        file,
        onProgress: (n) => seen = n,
        cancel: cancel,
      );
      expect(f.net.progress, isNotNull);
      f.net.progress!(500);
      expect(seen, 500);
      expect(identical(f.net.cancelled, cancel), isTrue);
    });

    test(
      'a download cancelled while it runs ends the search at once',
      () async {
        final cancel = NewsCancel();
        f.net.calls.clear();
        f.net.answers[_a.origin] = () {
          cancel.cancel();
          throw const TransportException('cancelled');
        };
        f.net.answers[_b.origin] = ok(bytes);
        await expectLater(
          f.client.fetchFile(post, file, cancel: cancel),
          throwsA(isA<NewsCancelled>()),
        );
        expect(f.net.hosts, [
          'a.example',
        ], reason: 'the next host is not asked');
      },
    );

    test(
      'cancelled while the last host is read is a cancel, not a failure',
      () async {
        final cancel = NewsCancel();
        f.net.answers[_a.origin] = const TransportException('down');
        f.net.answers[_b.origin] = () {
          cancel.cancel();
          throw const TransportException('cancelled');
        };
        await expectLater(
          f.client.fetchFile(post, file, cancel: cancel),
          throwsA(isA<NewsCancelled>()),
        );
      },
    );

    test('cancelled before it starts, nothing is requested', () async {
      final cancel = NewsCancel()..cancel();
      f.net.calls.clear();
      await expectLater(
        f.client.fetchFile(post, file, cancel: cancel),
        throwsA(isA<NewsCancelled>()),
      );
      expect(f.net.calls, isEmpty);
    });

    test('a failing host is still gone past when nobody cancelled', () async {
      final cancel = NewsCancel();
      f.net.calls.clear();
      f.net.answers[_a.origin] = const TransportException('down');
      f.net.answers[_b.origin] = ok(bytes);
      final got = await f.client.fetchFile(post, file, cancel: cancel);
      expect(got, bytes);
      expect(f.net.hosts, ['a.example', 'b.example']);
    });
  });

  group('mirrors', () {
    test(
      'named by an accepted feed come first, the built-in ones after',
      () async {
        final f = Fixture();
        f.net.answers[_a.origin] = ok(
          feedBytes(serial: 5, mirrors: [_moved.toString()]),
        );
        await f.client.refresh();
        expect(f.store.state.mirrors, ['https://new.example']);
        f.net.calls.clear();

        f.clock = f.clock.add(const Duration(hours: 1));
        f.net.answers[_moved.origin] = const TransportException('down');
        f.net.answers[_a.origin] = ok(
          feedBytes(serial: 6, mirrors: [_moved.toString()]),
        );
        await f.client.refresh();

        expect(f.net.hosts, ['new.example', 'a.example', 'b.example']);
      },
    );

    test('are replaced, not merged, by the next accepted feed', () async {
      final f = Fixture();
      f.net.answers[_a.origin] = ok(
        feedBytes(serial: 5, mirrors: [_moved.toString()]),
      );
      await f.client.refresh();
      f.clock = f.clock.add(const Duration(hours: 1));
      f.net.answers[_moved.origin] = ok(feedBytes(serial: 6));
      await f.client.refresh();
      expect(f.store.state.mirrors, isEmpty);
    });

    test('are not taken from a feed that was refused', () async {
      final f = Fixture();
      f.net.answers[_a.origin] = ok(
        feedBytes(by: _stranger, mirrors: ['https://evil.example']),
      );
      f.net.answers[_b.origin] = ok(feedBytes());
      await f.client.refresh();
      expect(f.store.state.mirrors, isEmpty);
    });

    test('are not repeated when they are also built in', () async {
      final f = Fixture();
      f.net.answers[_a.origin] = ok(feedBytes(mirrors: [_a.toString()]));
      await f.client.refresh();
      f.net.calls.clear();
      f.clock = f.clock.add(const Duration(hours: 1));
      f.net.answers[_a.origin] = const TransportException('down');
      f.net.answers[_b.origin] = ok(feedBytes(serial: 6));
      await f.client.refresh();
      expect(f.net.hosts, ['a.example', 'b.example']);
    });
  });

  group('fetchFile', () {
    final bytes = utf8.encode('<p>hi</p>');
    final post = feedOf([postJson()]).posts.single;
    final file = NewsFile.tryFromJson(fileJson('en.html', bytes: bytes))!;
    FeedResponse body(List<int> b) =>
        FeedResponse(200, body: Uint8List.fromList(b));

    test(
      'returns bytes that match the digest, asking for no more than its size',
      () async {
        final f = Fixture();
        f.net.answers[_a.origin] = body(bytes);
        expect(await f.client.fetchFile(post, file), bytes);
        expect(
          f.net.calls.single.uri.toString(),
          'https://a.example/app.test/posts/p1/en.html',
        );
        expect(f.net.calls.single.maxBytes, bytes.length);
        expect(f.net.calls.single.etag, isNull);
      },
    );

    test(
      'goes on to the next host when a copy is wrong, short or missing',
      () async {
        final f = Fixture();
        f.net.answers[_a.origin] = body(utf8.encode('<p>HI</p>'));
        f.net.answers[_b.origin] = body(bytes);
        expect(await f.client.fetchFile(post, file), bytes);
        expect(f.net.hosts, ['a.example', 'b.example']);

        for (final bad in <Object>[
          body(bytes.sublist(1)),
          const FeedResponse(404),
          const FeedResponse(200),
          const TransportException('reset'),
        ]) {
          final g = Fixture();
          g.net.answers[_a.origin] = bad;
          g.net.answers[_b.origin] = body(bytes);
          expect(await g.client.fetchFile(post, file), bytes, reason: '$bad');
        }
      },
    );

    test('says so when no host has it intact', () async {
      final f = Fixture();
      f.net.answers[_a.origin] = body(utf8.encode('<p>HI</p>'));
      f.net.answers[_b.origin] = const FeedResponse(404);
      expect(
        f.client.fetchFile(post, file),
        throwsA(
          isA<NewsFileUnavailable>().having((e) => e.path, 'path', 'en.html'),
        ),
      );
    });

    test(
      'tries the mirrors a stored feed named, even before any refresh',
      () async {
        final f = Fixture();
        f.net.answers[_a.origin] = ok(feedBytes(mirrors: [_moved.toString()]));
        await f.client.refresh();
        f.net.calls.clear();

        final again = f.restart();
        f.net.answers[_moved.origin] = body(bytes);
        await again.fetchFile(post, file);
        expect(f.net.hosts, ['new.example']);
      },
    );
  });
}

/// A store whose reads can be held back, to put a load between a refresh's
/// request and its save.
class _GateStore implements NewsStateStore {
  NewsState state = const NewsState();
  Completer<void>? gate;
  bool failNext = false;

  @override
  Future<NewsState> load() async {
    if (failNext) {
      failNext = false;
      throw StateError('read failed');
    }
    final snapshot = state;
    final held = gate;
    if (held != null) await held.future;
    return snapshot;
  }

  @override
  Future<void> save(NewsState value) async => state = value;
}
