import 'dart:typed_data';

import 'package:app_news_core/app_news_core.dart';
import 'package:app_news_ui/app_news_ui.dart';
import 'package:dash_kit/dash_kit.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:html/parser.dart' as html_parser;
import 'package:material_ui/material_ui.dart';

import 'harness.dart';

final _pic = Uint8List.fromList([1, 2, 3, 4]);
const _hosts = {'github.com'};

String page(
  NewsPost post, {
  String body = '<p>Body</p>',
  Uint8List? hero,
  Map<String, Uint8List> images = const {},
  String? title,
}) => composePostPage(
  post: post,
  text: post.texts['en']!,
  bodyHtml: body,
  dateText: '9 Dec 2026',
  strings: strings,
  image: (p) => images[p],
  heroBytes: hero,
  linkHosts: _hosts,
  themeCss: 'p{margin:0}',
);

void main() {
  group('the page a post opens as', () {
    test('the picture, who and when, the title, the body, in that order', () {
      final out = page(
        makePost(cover: fileMap('cover.png', _pic), level: 'important'),
        hero: _pic,
      );
      final doc = html_parser.parse(out);
      expect(doc.querySelector('img.hero'), isNotNull);
      final marks = ['class="hero"', 'class="meta"', '<h1>', '<p>Body</p>'];
      final at = [for (final m in marks) out.indexOf(m)];
      expect(at, orderedEquals([...at]..sort()));
      expect(at, isNot(contains(-1)));
      expect(doc.querySelector('.pill.important')!.text, 'Important');
      expect(doc.querySelector('.date')!.text, '9 Dec 2026');
      expect(doc.querySelector('h1')!.text, 'Hello');
    });

    test('the picture runs outside the padding, the words inside it', () {
      final doc = html_parser.parse(
        page(makePost(cover: fileMap('c.png', _pic)), hero: _pic),
      );
      expect(doc.querySelector('.pad img.hero'), isNull);
      expect(doc.querySelector('.pad h1'), isNotNull);
    });

    test(
      'a cover that is a video\'s still plays the first video of the body',
      () {
        final post = makePost(
          cover: {...fileMap('c.png', _pic), 'video': true},
        );
        final out = page(
          post,
          hero: _pic,
          body: '<video src="a/clip.mp4"></video><video src="b.mp4"></video>',
        );
        final link = html_parser.parse(out).querySelector('a.news-video')!;
        expect(link.attributes['href'], 'news-video:a/clip.mp4');
        expect(link.querySelector('img.hero'), isNotNull);
      },
    );

    test('a video cover with no video in the body is only a picture', () {
      final post = makePost(cover: {...fileMap('c.png', _pic), 'video': true});
      final out = page(post, hero: _pic, body: '<p>none</p>');
      expect(html_parser.parse(out).querySelector('.hero')!.localName, 'img');
      expect(out, isNot(contains('news-video:')));
    });

    test(
      'no picture bytes, no picture; a file that is no picture type either',
      () {
        expect(
          page(makePost(cover: fileMap('c.png', _pic))),
          isNot(contains('class="hero"')),
        );
        expect(
          page(makePost(cover: fileMap('c.svg', _pic)), hero: _pic),
          isNot(contains('class="hero"')),
        );
      },
    );

    test('the title and the date are text, never markup', () {
      final out = composePostPage(
        post: makePost(title: '<script>alert(1)</script> & "q"'),
        text: makePost(title: '<script>alert(1)</script> & "q"').texts['en']!,
        bodyHtml: '<p>x</p>',
        dateText: '<b>9 Dec</b>',
        strings: strings,
        image: (_) => null,
        heroBytes: null,
        linkHosts: _hosts,
        themeCss: '',
      );
      final doc = html_parser.parse(out);
      expect(doc.querySelectorAll('script'), isEmpty);
      expect(doc.querySelector('h1')!.text, '<script>alert(1)</script> & "q"');
      expect(doc.querySelector('.date')!.text, '<b>9 Dec</b>');
      expect(doc.querySelector('.date b'), isNull);
    });

    test('the body is cleaned like any other', () {
      final out = page(
        makePost(),
        body:
            '<script>alert(1)</script><p onclick="x()">ok</p><iframe src="https://e.example"></iframe>',
      );
      expect(out, isNot(contains('alert')));
      expect(out, isNot(contains('onclick')));
      expect(out, isNot(contains('iframe')));
      expect(out, contains('ok'));
    });

    test(
      'the link button only for an allowed host, with the post\'s own label',
      () {
        var out = page(
          makePost(link: 'https://github.com/x', linkLabel: 'Open <it>'),
        );
        var btn = html_parser.parse(out).querySelector('a.btn')!;
        expect(btn.attributes['href'], 'https://github.com/x');
        expect(btn.text, 'Open <it>');
        out = page(makePost(link: 'https://github.com/x'));
        expect(
          html_parser.parse(out).querySelector('a.btn')!.text,
          'Read more',
        );
        for (final bad in [
          'https://evil.example/',
          'http://github.com/',
          'javascript:alert(1)',
        ]) {
          expect(
            page(makePost(link: bad)),
            isNot(contains('class="btn"')),
            reason: bad,
          );
        }
        expect(page(makePost()), isNot(contains('class="btn"')));
      },
    );

    test('the page stays closed: the policy is there and nothing loads', () {
      final out = page(makePost(), hero: null);
      expect(out, contains("default-src 'none'"));
      expect(out, isNot(contains('http://')));
    });
  });

  group('the screen', () {
    late Net net;
    late NewsClient client;
    late String html;
    late bool Function(String) allow;
    final opened = <Uri>[];
    final played = <NewsFile>[];

    Future<void> open(
      WidgetTester tester,
      NewsPost post, {
      double scale = 1,
    }) async {
      phoneWindow(tester);
      opened.clear();
      played.clear();
      await tester.pumpWidget(
        themed(
          NewsPostPage(
            client: client,
            post: post,
            languageTag: 'en',
            dateText: '9 Dec 2026',
            strings: strings,
            linkHosts: _hosts,
            onOpenLink: opened.add,
            onPlayVideo: played.add,
            bodyView: (context, h, a) {
              html = h;
              allow = a;
              return const SizedBox(key: Key('body'));
            },
          ),
          textScale: scale,
        ),
      );
      await tester.pump();
      await tester.pump();
    }

    setUp(() {
      net = Net();
      client = net.client();
    });

    NewsPost withBody(
      String body, {
      Map<String, Object?>? cover,
      List<Map<String, Object?>> assets = const [],
      String? link,
    }) {
      net.files['en.html'] = bytes(body);
      return makePost(
        body: bytes(body),
        cover: cover,
        assets: assets,
        link: link,
      );
    }

    testWidgets('fetches the body, the pictures it names and the cover', (
      tester,
    ) async {
      net.files['a.png'] = _pic;
      net.files['cover.png'] = _pic;
      final post = withBody(
        '<p>x</p><img src="a.png">',
        cover: fileMap('cover.png', _pic),
        assets: [fileMap('a.png', _pic)],
      );
      await open(tester, post);
      expect(find.byKey(const Key('body')), findsOneWidget);
      expect(net.calls..sort(), ['a.png', 'cover.png', 'en.html']);
      expect(html, contains('class="hero"'));
      expect(html, contains('data:image/png;base64'));
      expect(html, contains('<h1>Hello</h1>'));
    });

    testWidgets(
      'a picture the feed does not list is not fetched and not shown',
      (tester) async {
        net.files['other.png'] = _pic;
        await open(tester, withBody('<img src="other.png"><p>x</p>'));
        expect(net.calls, [
          'en.html',
        ], reason: 'only what the signed feed names');
        expect(html, isNot(contains('<img src="data')));
      },
    );

    testWidgets('a picture no host has leaves the page, not the page failing', (
      tester,
    ) async {
      final post = withBody(
        '<p>text</p><img src="a.png">',
        assets: [fileMap('a.png', _pic)],
      );
      await open(tester, post);
      expect(find.byKey(const Key('body')), findsOneWidget);
      expect(html, contains('text'));
      expect(html, isNot(contains('data:image')));
    });

    testWidgets('a picture whose bytes are not the signed ones is dropped', (
      tester,
    ) async {
      net.files['a.png'] = Uint8List.fromList([9, 9, 9]);
      final post = withBody(
        '<p>t</p><img src="a.png">',
        assets: [fileMap('a.png', _pic)],
      );
      await open(tester, post);
      expect(html, isNot(contains('data:image')));
    });

    testWidgets(
      'a body that cannot be fetched is the error view, and Try again works',
      (tester) async {
        net.down.add('en.html');
        final post = withBody('<p>second try</p>');
        await open(tester, post);
        expect(find.byType(AsyncErrorView), findsOneWidget);
        expect(find.text('Could not load this post'), findsOneWidget);
        net.down.clear();
        await tester.tap(find.text('Try again'));
        await tester.pump();
        await tester.pump();
        expect(find.byType(AsyncErrorView), findsNothing);
        expect(html, contains('second try'));
      },
    );

    testWidgets('a body too big to try is the error view too', (tester) async {
      await open(tester, withBody('<br>' * (maxBodyTags + 1)));
      expect(find.byType(AsyncErrorView), findsOneWidget);
    });

    testWidgets('the app bar says who it is from', (tester) async {
      await open(tester, withBody('<p>x</p>'));
      expect(find.text('DoYouHost news'), findsOneWidget);
    });

    testWidgets('the text scale reaches the page\'s stylesheet', (
      tester,
    ) async {
      await open(tester, withBody('<p>x</p>'), scale: 2);
      expect(html, contains('font-size:30.0px'));
    });

    group('where the page may go', () {
      Future<void> ready(WidgetTester tester) async {
        net.files['clip.mp4'] = _pic;
        final post = withBody(
          '<video src="clip.mp4"></video>',
          assets: [fileMap('clip.mp4', _pic)],
        );
        await open(tester, post);
      }

      testWidgets('its own first load is let through, nothing else is', (
        tester,
      ) async {
        await ready(tester);
        expect(allow('about:blank'), isTrue);
        expect(allow('data:text/html;charset=utf-8,<p>x</p>'), isTrue);
        for (final bad in [
          'https://evil.example/',
          'https://github.com.evil.example/',
          'http://github.com/x',
          'javascript:alert(1)',
          'file:///etc/passwd',
          'intent://x#Intent;end',
          '',
        ]) {
          expect(allow(bad), isFalse, reason: bad);
        }
        expect(opened, isEmpty);
        expect(played, isEmpty);
      });

      testWidgets('an allowed link is opened by the app, the page stays', (
        tester,
      ) async {
        await ready(tester);
        expect(allow('https://github.com/x/y'), isFalse);
        expect(opened.single.toString(), 'https://github.com/x/y');
      });

      testWidgets(
        'a video poster is the app\'s to play, with the signed file',
        (tester) async {
          await ready(tester);
          expect(allow('news-video:clip.mp4'), isFalse);
          expect(played.single.path, 'clip.mp4');
          expect(played.single.sha256, fileMap('clip.mp4', _pic)['sha256']);
        },
      );

      testWidgets('a video the post does not list is not played', (
        tester,
      ) async {
        await ready(tester);
        expect(allow('news-video:other.mp4'), isFalse);
        expect(allow('news-video:../clip.mp4'), isFalse);
        expect(allow('news-video:%2e%2e%2fclip.mp4'), isFalse);
        expect(played, isEmpty);
      });
    });
  });
}
