import 'dart:convert';

import 'package:app_news_core/app_news_core.dart';
import 'package:flutter_test/flutter_test.dart';

import 'support.dart';

void main() {
  group('a post', () {
    test('is read with all its parts', () {
      final feed = feedOf([
        postJson(
          texts: {
            'en': {
              'title': 'Zoom',
              'summary': 'Pinch it',
              'link_label': 'Read',
              'body': fileJson('en.html'),
            },
            'pl': {'title': 'Zoom PL', 'body': fileJson('pl.html')},
          },
          extra: {
            'level': 'important',
            'not_before': '2026-11-01T00:00:00Z',
            'not_after': '2027-01-01T00:00:00Z',
            'link_url': 'https://doyouhost.dev/x',
            'cover': {...fileJson('cover.jpg'), 'video': true},
            'assets': [fileJson('media/a.mp4')],
            'target': {'min_version': '1.0.0'},
          },
        ),
      ]);
      final p = feed.posts.single;
      expect(p.level, NewsLevel.important);
      expect(p.texts.keys, ['en', 'pl']);
      expect(p.texts['en']!.summary, 'Pinch it');
      expect(p.texts['en']!.linkLabel, 'Read');
      expect(p.cover!.video, isTrue);
      expect(p.assets.single.path, 'media/a.mp4');
      expect(p.linkUrl, 'https://doyouhost.dev/x');
      expect(p.notBefore, DateTime.utc(2026, 11));
      expect(p.notAfter, DateTime.utc(2027));
    });

    test('an unknown level reads as info', () {
      final feed = feedOf([
        postJson(extra: {'level': 'apocalyptic'}),
      ]);
      expect(feed.posts.single.level, NewsLevel.info);
    });

    test('a picture that is not a video has no play mark', () {
      final feed = feedOf([
        postJson(extra: {'cover': fileJson('c.jpg')}),
      ]);
      expect(feed.posts.single.cover!.video, isFalse);
    });

    test('without a cover has none', () {
      expect(feedOf([postJson()]).posts.single.cover, isNull);
    });

    test('a broken cover or asset is dropped, the post stays', () {
      final feed = feedOf([
        postJson(
          extra: {
            'cover': {'path': '../c.jpg', 'sha256': 'x', 'size': 1},
            'assets': [
              fileJson('ok.png'),
              {'path': 'bad.png', 'sha256': 'short', 'size': 1},
            ],
          },
        ),
      ]);
      expect(feed.posts.single.cover, isNull);
      expect(feed.posts.single.assets.map((a) => a.path), ['ok.png']);
    });
  });

  group('a post that cannot be shown is skipped without hiding the others', () {
    final good = postJson(id: 'good');

    void expectSkipped(Map<String, Object?> bad, [String? why]) {
      expect(feedOf([bad, good]).posts.map((p) => p.id), ['good'], reason: why);
    }

    test('an id that is not a plain name', () {
      for (final id in ['../x', 'a/b', '', 'a b', 'x' * 65, 'é']) {
        expectSkipped(postJson(id: id), id);
      }
    });

    test('no readable publish date', () {
      expectSkipped(postJson(published: 'yesterday'));
      expectSkipped({...postJson(), 'published_at': null});
    });

    test('no English text', () {
      expectSkipped(
        postJson(
          texts: {
            'pl': {'title': 'T', 'body': fileJson('pl.html')},
          },
        ),
      );
    });

    test('an English text without a title or a usable body', () {
      expectSkipped(
        postJson(
          texts: {
            'en': {'title': '', 'body': fileJson('en.html')},
          },
        ),
      );
      expectSkipped(
        postJson(
          texts: {
            'en': {
              'title': 'T',
              'body': {
                'path': '../en.html',
                'sha256': sha256Of([1]),
                'size': 1,
              },
            },
          },
        ),
      );
    });

    test('something that is not an object', () {
      expect(feedOf(['x', 3, null, good]).posts.length, 1);
    });
  });

  test('a broken translation is dropped and English still shows', () {
    final feed = feedOf([
      postJson(
        texts: {
          'en': {'title': 'T', 'body': fileJson('en.html')},
          'pl': {'title': 'T', 'body': 'not a file'},
        },
      ),
    ]);
    expect(feed.posts.single.texts.keys, ['en']);
  });

  group('a file path', () {
    NewsFile? parse(String path) => NewsFile.tryFromJson(fileJson(path));

    test('is relative and stays inside the post folder', () {
      expect(parse('a.html'), isNotNull);
      expect(parse('media/clip-1.mp4'), isNotNull);
      for (final bad in [
        '',
        '/abs.html',
        '../up.html',
        'a/../b.html',
        './a.html',
        'a//b.html',
        r'a\b.html',
        'https://evil/x.js',
        'a:b',
        'a?x=1',
        'a#f',
        '%2e%2e/a',
        'a\n.html',
        'a/',
        'x' * 201,
      ]) {
        expect(parse(bad), isNull, reason: bad);
      }
    });

    test('needs a 64-hex digest and a size', () {
      expect(
        NewsFile.tryFromJson({'path': 'a', 'sha256': 'ab' * 32, 'size': 1}),
        isNotNull,
      );
      for (final bad in [
        {'path': 'a', 'sha256': 'ab' * 31, 'size': 1},
        {'path': 'a', 'sha256': 'zz' * 32, 'size': 1},
        {'path': 'a', 'sha256': 'ab' * 32, 'size': -1},
        {'path': 'a', 'sha256': 'ab' * 32, 'size': '1'},
        {'path': 'a', 'sha256': 'ab' * 32},
        'a',
        null,
      ]) {
        expect(NewsFile.tryFromJson(bad), isNull, reason: '$bad');
      }
    });

    test('matches the bytes it names and no others', () {
      final bytes = utf8.encode('<p>hi</p>');
      final file = NewsFile.tryFromJson(fileJson('a.html', bytes: bytes))!;
      expect(file.matches(bytes), isTrue);
      expect(file.matches(utf8.encode('<p>ho</p>')), isFalse);
      expect(file.matches([...bytes, 0]), isFalse);
      expect(file.matches(const []), isFalse);
    });

    test('an upper-case digest is read as lower case', () {
      final bytes = utf8.encode('x');
      final json = {
        ...fileJson('a', bytes: bytes),
        'sha256': sha256Of(bytes).toUpperCase(),
      };
      expect(NewsFile.tryFromJson(json)!.matches(bytes), isTrue);
    });
  });

  group('the list', () {
    test('is newest first', () {
      final feed = feedOf([
        postJson(id: 'old', published: '2026-01-01T00:00:00Z'),
        postJson(id: 'new', published: '2026-12-01T00:00:00Z'),
        postJson(id: 'mid', published: '2026-06-01T00:00:00Z'),
      ]);
      expect(feed.posts.map((p) => p.id), ['new', 'mid', 'old']);
    });

    test('keeps a fixed order for posts of one instant', () {
      final posts = [
        for (final id in ['c', 'a', 'd', 'b'])
          postJson(id: id, published: '2026-06-01T00:00:00Z'),
      ];
      final expected = ['a', 'b', 'c', 'd'];
      expect(feedOf(posts).posts.map((p) => p.id), expected);
      expect(feedOf(posts.reversed.toList()).posts.map((p) => p.id), expected);
    });

    test('keeps the first of two posts with one id', () {
      final feed = feedOf([
        postJson(id: 'a', published: '2026-01-01T00:00:00Z'),
        postJson(id: 'a', published: '2026-12-01T00:00:00Z'),
      ]);
      expect(feed.posts.single.publishedAt, DateTime.utc(2026));
    });

    test('is empty for no posts, or a posts field that is not a list', () {
      expect(feedOf([]).posts, isEmpty);
      final feed = NewsFeed.fromPayload({'serial': 1, 'posts': 'nope'});
      expect(feed.posts, isEmpty);
    });
  });

  group('valid_until', () {
    final now = DateTime.utc(2026, 12, 9, 12);

    test('is no limit when absent or null', () {
      expect(feedOf([]).validUntil, isNull);
      expect(feedOf([], extra: {'valid_until': null}).validUntil, isNull);
      expect(feedOf([]).isExpired(DateTime.utc(2099)), isFalse);
    });

    test('runs out at the instant it names', () {
      final feed = feedOf([], extra: {'valid_until': '2026-12-09T12:00:00Z'});
      expect(feed.validUntil, now);
      expect(feed.isExpired(now.subtract(const Duration(seconds: 1))), isFalse);
      expect(feed.isExpired(now), isTrue);
      expect(feed.isExpired(now.add(const Duration(days: 1))), isTrue);
    });

    test('reads an offset into UTC', () {
      final feed = feedOf(
        [],
        extra: {'valid_until': '2026-12-09T14:00:00+02:00'},
      );
      expect(feed.validUntil, now);
    });

    test('that is there but unreadable counts as already passed', () {
      for (final bad in <Object>[
        'someday',
        '',
        5,
        true,
        [1],
      ]) {
        final feed = feedOf([], extra: {'valid_until': bad});
        expect(feed.isExpired(DateTime.utc(2026)), isTrue, reason: '$bad');
      }
    });
  });

  group('digest', () {
    test('is the same for one payload and differs for any change', () {
      final a = feedOf([postJson()]);
      expect(feedOf([postJson()]).digest, a.digest);
      expect(feedOf([postJson(id: 'p2')]).digest, isNot(a.digest));
      expect(
        feedOf([postJson()], mirrors: ['https://m.example']).digest,
        isNot(a.digest),
      );
      expect(a.digest, matches(RegExp(r'^[0-9a-f]{64}$')));
    });

    test('does not depend on the order keys were written in', () {
      final one = NewsFeed.fromPayload({'serial': 1, 'a': 1, 'b': 2});
      final two = NewsFeed.fromPayload({'b': 2, 'serial': 1, 'a': 1});
      expect(one.digest, two.digest);
    });
  });

  group('mirrors', () {
    test('keep https hosts and drop what could carry something along', () {
      final feed = feedOf(
        [],
        mirrors: [
          'https://a.example',
          'https://b.example/news',
          'http://c.example',
          'https://user:pw@d.example',
          'https://e.example:8443',
          'https://f.example?x=1',
          'https://g.example#frag',
          'https://',
          'not a url',
          5,
        ],
      );
      expect(feed.mirrors.map((m) => m.toString()), [
        'https://a.example',
        'https://b.example/news',
      ]);
    });

    test('are capped', () {
      final feed = feedOf(
        [],
        mirrors: [for (var i = 0; i < 9; i++) 'https://m$i.example'],
      );
      expect(feed.mirrors.length, NewsFeed.maxMirrors);
      expect(feed.mirrors.first.host, 'm0.example');
    });
  });

  group('archiving', () {
    test('by the flag, or by the expiry having passed', () {
      final flagged = feedOf([
        postJson(extra: {'archived': true}),
      ]).posts.single;
      final expiring = feedOf([
        postJson(extra: {'not_after': '2026-12-10T00:00:00Z'}),
      ]).posts.single;
      final open = feedOf([postJson()]).posts.single;
      final now = DateTime.utc(2026, 12, 9);

      expect(flagged.isArchived(now), isTrue);
      expect(open.isArchived(now), isFalse);
      expect(expiring.isArchived(now), isFalse);
      expect(expiring.isArchived(DateTime.utc(2026, 12, 10)), isTrue);
      expect(expiring.isArchived(DateTime.utc(2026, 12, 11)), isTrue);
    });
  });

  group('the window of a post', () {
    final start = DateTime.utc(2026, 12, 10, 8);
    final end = DateTime.utc(2026, 12, 20, 8);
    NewsPost windowed({
      Object? notBefore,
      Object? notAfter,
      bool archived = false,
    }) => feedOf([
      postJson(
        extra: {
          'not_before': ?notBefore,
          'not_after': ?notAfter,
          'archived': archived,
        },
      ),
    ]).posts.single;
    final v = AppVersion.tryParse('1.0.0')!;

    test('a post is not shown before its start, and is from the start on', () {
      final feed = feedOf([
        postJson(extra: {'not_before': start.toIso8601String()}),
      ]);
      final before = start.subtract(const Duration(seconds: 1));
      expect(feed.posts.single.isScheduled(before), isTrue);
      expect(feed.forVersion(v, before), isEmpty);
      expect(feed.posts.single.isScheduled(start), isFalse);
      expect(feed.forVersion(v, start), hasLength(1));
    });

    test('the end is history from that instant on, not before', () {
      final p = windowed(notAfter: end.toIso8601String());
      expect(p.isArchived(end.subtract(const Duration(seconds: 1))), isFalse);
      expect(p.isArchived(end), isTrue);
    });

    test('inside the window it is shown and live', () {
      final p = windowed(
        notBefore: start.toIso8601String(),
        notAfter: end.toIso8601String(),
      );
      final mid = DateTime.utc(2026, 12, 15);
      expect(p.isScheduled(mid), isFalse);
      expect(p.isArchived(mid), isFalse);
    });

    test('no bounds means always live', () {
      final p = windowed();
      expect(p.isScheduled(DateTime.utc(1990)), isFalse);
      expect(p.isArchived(DateTime.utc(2999)), isFalse);
    });

    test('a scheduled post stays hidden even when flagged as archived', () {
      final feed = feedOf([
        postJson(
          extra: {'not_before': start.toIso8601String(), 'archived': true},
        ),
      ]);
      expect(feed.forVersion(v, DateTime.utc(2026, 12, 9)), isEmpty);
    });

    test(
      'an unreadable start hides the post, an unreadable end archives it',
      () {
        final feed = feedOf([
          postJson(id: 'a', extra: {'not_before': 'soon'}),
          postJson(id: 'b', extra: {'not_after': 'later'}),
          postJson(id: 'c', extra: {'not_before': 5}),
        ]);
        final far = DateTime.utc(2100);
        expect(feed.forVersion(v, far).map((p) => p.id), ['b']);
        expect(
          feed.posts
              .firstWhere((p) => p.id == 'b')
              .isArchived(DateTime.utc(2026)),
          isTrue,
        );
      },
    );

    test('the window and the version both have to allow it', () {
      final feed = feedOf([
        postJson(
          extra: {
            'not_before': start.toIso8601String(),
            'target': {'min_version': '2.0.0'},
          },
        ),
      ]);
      expect(feed.forVersion(v, end), isEmpty);
      expect(feed.forVersion(AppVersion.tryParse('2.0.0')!, end), hasLength(1));
      expect(
        feed.forVersion(
          AppVersion.tryParse('2.0.0')!,
          DateTime.utc(2026, 12, 9),
        ),
        isEmpty,
      );
    });
  });

  group('who sees a post', () {
    NewsFeed withTargets() => feedOf([
      postJson(id: 'all'),
      postJson(
        id: 'from2',
        extra: {
          'target': {'min_version': '2.0.0'},
        },
      ),
      postJson(
        id: 'upto1',
        extra: {
          'target': {'max_version': '1.9.9'},
        },
      ),
      postJson(
        id: 'range',
        extra: {
          'target': {'min_version': '1.2.0', 'max_version': '1.4.0'},
        },
      ),
      postJson(
        id: 'only132',
        extra: {
          'target': {'min_version': '1.3.2', 'max_version': '1.3.2'},
        },
      ),
      postJson(
        id: 'broken',
        extra: {
          'target': {'min_version': 'soon'},
        },
      ),
    ]);

    List<String> idsFor(String version) =>
        withTargets()
            .forVersion(
              AppVersion.tryParse(version)!,
              DateTime.utc(2026, 12, 9),
            )
            .map((p) => p.id)
            .toList()
          ..sort();

    test('by version', () {
      expect(idsFor('1.0.0'), ['all', 'upto1']);
      expect(idsFor('1.3.2'), ['all', 'only132', 'range', 'upto1']);
      expect(idsFor('1.3.3'), ['all', 'range', 'upto1']);
      expect(idsFor('1.9.9'), ['all', 'upto1']);
      expect(idsFor('2.0.0'), ['all', 'from2']);
    });

    test('a dev build reads as its release', () {
      expect(idsFor('1.3.2-dev.7+1300207'), [
        'all',
        'only132',
        'range',
        'upto1',
      ]);
    });

    test('a post with an unreadable bound is shown to nobody', () {
      expect(idsFor('0.0.1'), isNot(contains('broken')));
      expect(idsFor('99.0.0'), isNot(contains('broken')));
    });
  });

  group('addresses', () {
    final base = Uri.parse('https://news.example');
    final post = feedOf([postJson(id: 'p1')]).posts.single;

    test('of the feed', () {
      expect(
        feedUri(base, 'app.x').toString(),
        'https://news.example/app.x/feed.json',
      );
      expect(
        feedUri(Uri.parse('https://news.example/'), 'app.x').toString(),
        'https://news.example/app.x/feed.json',
      );
      expect(
        feedUri(Uri.parse('https://m.example/v1/'), 'app.x').toString(),
        'https://m.example/v1/app.x/feed.json',
      );
    });

    test('of a file inside a post', () {
      final file = NewsFile.tryFromJson(fileJson('media/clip.mp4'))!;
      expect(
        postFileUri(base, 'app.x', post, file).toString(),
        'https://news.example/app.x/posts/p1/media/clip.mp4',
      );
    });
  });

  test('textFor picks the language and falls back to English', () {
    final post = feedOf([
      postJson(
        texts: {
          'en': {'title': 'Hello', 'body': fileJson('en.html')},
          'pl': {'title': 'Cześć', 'body': fileJson('pl.html')},
        },
      ),
    ]).posts.single;
    expect(post.textFor('pl-PL').title, 'Cześć');
    expect(post.textFor('de').title, 'Hello');
    expect(post.textFor('').title, 'Hello');
  });
}
