import 'dart:typed_data';

import 'package:app_news_ui/app_news_ui.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:html/parser.dart' as html_parser;

const hosts = {'github.com', 'doyouhost.dev'};

/// Every path the page asked a picture for.
final asked = <String>[];

String prep(
  String html, {
  Map<String, List<int>> images = const {},
  String theme = 'body{margin:0}',
}) {
  asked.clear();
  return prepareBodyHtml(
    html,
    image: (p) {
      asked.add(p);
      final b = images[p];
      return b == null ? null : Uint8List.fromList(b);
    },
    linkHosts: hosts,
    themeCss: theme,
  );
}

String bodyOf(String page) =>
    page.substring(page.indexOf('<body>') + 6, page.indexOf('</body>'));

void main() {
  group('what stays', () {
    test('text, structure and the tables of a post', () {
      final out = bodyOf(
        prep(
          '<h1>Hi</h1><p>a <b>b</b> <i>c</i></p><ul><li>x</li></ul>'
          '<table><tr><th colspan="2">h</th></tr><tr><td>1</td><td>2</td></tr></table>',
        ),
      );
      expect(out, contains('<h1>Hi</h1>'));
      expect(out, contains('<b>b</b>'));
      expect(out, contains('<li>x</li>'));
      expect(out, contains('<th colspan="2">h</th>'));
    });

    test('text is escaped, so markup written as text stays text', () {
      final out = bodyOf(
        prep('<p>&lt;script&gt;alert(1)&lt;/script&gt; &amp; "q"</p>'),
      );
      expect(out, contains('&lt;script&gt;'));
      expect(out, isNot(contains('<script')));
    });

    test('an unknown wrapper keeps its words and loses the tag', () {
      final out = bodyOf(
        prep('<custom-tag>hello</custom-tag><font color="red">x</font>'),
      );
      expect(out, 'hellox');
    });

    test('only the listed attributes stay', () {
      final out = bodyOf(
        prep(
          '<p class="a" id="i" data-x="y" onclick="z()" style="color:red" lang="pl">t</p>',
        ),
      );
      expect(out, contains('class="a"'));
      expect(out, contains('lang="pl"'));
      expect(out, contains('style="color:red"'));
      for (final gone in ['id=', 'data-x', 'onclick']) {
        expect(out, isNot(contains(gone)));
      }
    });

    test(
      'the page is closed: a policy that allows no network, and the theme first',
      () {
        final page = prep('<p>x</p>', theme: 'p{color:blue}');
        expect(page, contains("default-src 'none'"));
        expect(page, contains("img-src data:"));
        expect(page, contains('<style>p{color:blue}</style>'));
      },
    );

    test('a stylesheet in the theme cannot close its own element', () {
      final page = prep(
        '<p>x</p>',
        theme: 'a{}</style><script>alert(1)</script>',
      );
      final parsed = html_parser.parse(page);
      expect(parsed.querySelectorAll('script'), isEmpty);
      expect(parsed.querySelectorAll('style'), hasLength(2));
    });
  });

  group('what goes', () {
    test('a script, with everything in it', () {
      final out = bodyOf(prep('<p>x</p><script>alert(1)</script><p>y</p>'));
      expect(out, '<p>x</p><p>y</p>');
    });

    test('frames, objects, forms, SVG, MathML and page-level tags', () {
      for (final bad in [
        '<iframe src="https://evil.example"></iframe>',
        '<object data="x"></object>',
        '<embed src="x">',
        '<form action="https://evil.example"><input name="a"><button>go</button></form>',
        '<svg onload="alert(1)"><circle/></svg>',
        '<math><mi>x</mi></math>',
        '<meta http-equiv="refresh" content="0;url=https://evil.example">',
        '<base href="https://evil.example/">',
        '<link rel="stylesheet" href="https://evil.example/a.css">',
        '<audio src="x"></audio>',
        '<canvas></canvas>',
      ]) {
        final page = prep('<p>ok</p>$bad');
        expect(bodyOf(page), '<p>ok</p>', reason: bad);
        expect(page, isNot(contains('evil.example')), reason: bad);
        expect(page.toLowerCase(), isNot(contains('refresh')), reason: bad);
      }
    });

    test('event handlers, on any tag, in any case', () {
      final out = bodyOf(
        prep(
          '<p onclick="a()">1</p><div ONMOUSEOVER="b()">2</div>'
          '<a href="https://github.com/x" onclick="c()">3</a>',
          images: {
            'a.png': [1],
          },
        ),
      );
      expect(out.toLowerCase(), isNot(contains('on')), reason: out);
    });

    test('comments', () {
      expect(
        bodyOf(prep('<p>a</p><!-- secret --><p>b</p>')),
        '<p>a</p><p>b</p>',
      );
    });

    test('mutated-markup tricks do not produce a live element', () {
      for (final trick in [
        '<svg><p><style><a title="</style><img src=x onerror=alert(1)>">',
        '<math><mtext><table><mglyph><style><!--</style><img title="--&gt;&lt;img src=1 onerror=alert(1)&gt;">',
        '<noscript><p title="</noscript><img src=x onerror=alert(1)>">',
        '<p title="a"><img alt="\'"><script>alert(1)</script>">',
      ]) {
        final page = prep(trick);
        expect(page, isNot(contains('onerror')), reason: trick);
        expect(page, isNot(contains('<script')), reason: trick);
        expect(page, isNot(contains('<img')), reason: trick);
      }
    });

    test('a quote in an attribute cannot break out of it', () {
      final out = bodyOf(
        prep(
          '<img src="a.png" alt=\'"><script>alert(1)</script>\'>',
          images: {
            'a.png': [1],
          },
        ),
      );
      expect(out, isNot(contains('<script')));
      expect(out, contains('&quot;'));
    });

    test('nesting without end is cut, it cannot take the stack down', () {
      for (final depth in [150, 4000]) {
        final out = prep('${'<div>' * depth}deep${'</div>' * depth}');
        expect(out, isNot(contains('deep')), reason: '$depth levels');
        expect(out.length, lessThan(2000), reason: '$depth levels');
      }
      expect(prep('${'<div>' * 50}deep${'</div>' * 50}'), contains('deep'));
    });
  });

  group('a body too big to try', () {
    test('too many tags is refused before it is parsed, and fast', () {
      final started = DateTime.now();
      for (final depth in [maxBodyTags + 1, 300000]) {
        expect(
          () => prep('${'<div>' * depth}x'),
          throwsA(isA<BodyRejected>()),
          reason: '$depth tags',
        );
      }
      expect(
        DateTime.now().difference(started),
        lessThan(const Duration(seconds: 2)),
      );
    });

    test('the limit itself is allowed, one over is not', () {
      expect(prep('<br>' * maxBodyTags), isNotEmpty);
      expect(
        () => prep('<br>' * (maxBodyTags + 1)),
        throwsA(isA<BodyRejected>()),
      );
    });

    test('too many bytes, however few tags', () {
      expect(
        () => prep('x' * (maxBodyBytes + 1)),
        throwsA(isA<BodyRejected>()),
      );
      expect(prep('x' * maxBodyBytes), isNotEmpty);
    });

    test('the list of files to fetch is guarded the same way', () {
      expect(() => bodyFiles('<div>' * 300000), throwsA(isA<BodyRejected>()));
    });
  });

  group('links', () {
    String link(String href) =>
        bodyOf(prep('<a href="$href" target="_blank">words</a>'));

    test('an allowed host stays, without target or other attributes', () {
      expect(
        link('https://github.com/x/y'),
        '<a href="https://github.com/x/y">words</a>',
      );
      expect(link('https://docs.doyouhost.dev/a'), contains('<a href='));
    });

    test('everything else keeps its words and loses the link', () {
      for (final bad in [
        'https://evil.example/',
        'https://github.com.evil.example/',
        'https://evilgithub.com/',
        'http://github.com/x',
        'https://user:pw@github.com/',
        'https://github.com:8443/',
        'javascript:alert(1)',
        'JaVaScRiPt:alert(1)',
        'java\tscript:alert(1)',
        '&#106;avascript:alert(1)',
        'data:text/html,<script>alert(1)</script>',
        '//github.com/x',
        '/relative',
        '#top',
        'mailto:a@b.c',
        'intent://x#Intent;end',
        '',
      ]) {
        expect(link(bad), 'words', reason: bad);
      }
    });
  });

  group('pictures', () {
    test('the own file is inlined as a data URI, and nothing is fetched', () {
      final out = bodyOf(
        prep(
          '<img src="img/a.png" alt="A" width="10">',
          images: {
            'img/a.png': [1, 2, 3],
          },
        ),
      );
      expect(out, contains('src="data:image/png;base64,AQID"'));
      expect(out, contains('alt="A"'));
      expect(out, contains('width="10"'));
      expect(out, isNot(contains('img/a.png')));
    });

    test(
      'the type comes from the extension, and only picture types are inlined',
      () {
        for (final (name, mime) in [
          ('a.jpg', 'image/jpeg'),
          ('a.JPEG', 'image/jpeg'),
          ('a.gif', 'image/gif'),
          ('a.webp', 'image/webp'),
        ]) {
          expect(
            prep(
              '<img src="$name">',
              images: {
                name: [1],
              },
            ),
            contains('data:$mime;base64,'),
            reason: name,
          );
        }
        for (final name in ['a.svg', 'a.html', 'a', 'a.png.exe']) {
          expect(
            bodyOf(
              prep(
                '<img src="$name">',
                images: {
                  name: [1],
                },
              ),
            ),
            '',
            reason: name,
          );
        }
      },
    );

    test('./ is the same file as without it', () {
      prep(
        '<img src="./img/a.png">',
        images: {
          'img/a.png': [1],
        },
      );
      expect(asked, ['img/a.png']);
    });

    test(
      'a picture that is not there is dropped, not left as a broken link',
      () {
        expect(bodyOf(prep('<p>x</p><img src="gone.png">')), '<p>x</p>');
      },
    );

    test(
      'a path that leaves the post, or names another host, is never even asked for',
      () {
        for (final bad in [
          '../x.png',
          '/etc/x.png',
          'a/../../x.png',
          'a%2e.png',
          r'a\b.png',
          'C:x.png',
          'https://evil.example/p.png',
          '//evil.example/p.png',
          'data:image/png;base64,AQID',
          'file:///etc/passwd',
          'a?x=1.png',
          'a#b.png',
          '',
        ]) {
          final out = bodyOf(
            prep(
              '<img src="$bad">',
              images: {
                bad: [1],
              },
            ),
          );
          expect(out, '', reason: bad);
          expect(asked, isEmpty, reason: 'asked for $bad');
        }
      },
    );
  });

  group('video', () {
    test(
      'the poster, linked to the file; a tap is the application\'s to handle',
      () {
        final out = bodyOf(
          prep(
            '<video controls poster="p.jpg" src="clip.mp4" autoplay></video>',
            images: {
              'p.jpg': [9],
            },
          ),
        );
        expect(
          out,
          startsWith('<a class="news-video" href="news-video:clip.mp4"'),
        );
        expect(out, contains('<img src="data:image/jpeg;base64,CQ=="'));
        expect(out, isNot(contains('<video')));
        expect(out, isNot(contains('autoplay')));
      },
    );

    test(
      'a file name with a space or a letter outside ASCII survives the round trip',
      () {
        for (final name in [
          'film ź.mp4',
          'wideo/ząb końca.mp4',
          'a b.mp4',
          'ñ.mp4',
        ]) {
          final out = bodyOf(prep('<video src="$name"></video>'));
          final href = RegExp(r'href="([^"]+)"').firstMatch(out)!.group(1)!;
          expect(href, isNot(contains(' ')), reason: name);
          expect(
            href.codeUnits.every((c) => c < 0x7f),
            isTrue,
            reason: 'ASCII only: $href',
          );
          expect(
            (classifyBodyTap(href, hosts) as PlayVideo).path,
            name,
            reason: name,
          );
          // an engine that leaves the characters as written gets the same file
          expect(
            (classifyBodyTap('news-video:$name', hosts) as PlayVideo).path,
            name,
          );
        }
      },
    );

    test('the file may be named by a source element', () {
      final out = bodyOf(
        prep('<video><source src="a/b.mp4" type="video/mp4"></video>'),
      );
      expect(out, contains('href="news-video:a/b.mp4"'));
    });

    test('without a poster the title is the link text', () {
      final out = bodyOf(
        prep('<video src="c.mp4" title="Demo &amp; more"></video>'),
      );
      expect(out, contains('>Demo &amp; more</a>'));
    });

    test('a video from elsewhere, or outside the post, is dropped', () {
      for (final bad in [
        'https://evil.example/v.mp4',
        '../v.mp4',
        '/v.mp4',
        'file:///v.mp4',
      ]) {
        expect(
          bodyOf(prep('<p>x</p><video src="$bad"></video>')),
          '<p>x</p>',
          reason: bad,
        );
      }
      expect(bodyOf(prep('<p>x</p><video></video>')), '<p>x</p>');
    });
  });

  group('style', () {
    test('plain author CSS stays', () {
      final page = prep(
        '<style>h1{color:red;font-size:2em}</style><h1 style="margin:0">x</h1>',
      );
      expect(page, contains('h1{color:red;font-size:2em}'));
      expect(bodyOf(page), contains('style="margin:0"'));
    });

    test(
      'CSS that names a resource by a string, not by url(), is refused too',
      () {
        for (final bad in [
          'a{background-image:image-set("https://evil.example/t.png" 1x)}',
          'a{background-image:-webkit-image-set("t.png" 1x)}',
          'a{background-image:image-set("data:image/svg+xml;base64,PHN2Zy8+" 1x)}',
          'a{background-image:image("t.png")}',
          'a{background-image:src("t.png")}',
          'a{background-image:cross-fade(red, blue)}',
          'a{background-image:element(#x)}',
          'a{background-image:paint(worklet)}',
          'a{content:"https://evil.example/x"}',
          'a{content:"data:text/html,x"}',
          'a{background:IMAGE-SET( "t.png" 1x )}',
        ]) {
          final page = prep("<style>$bad</style><p style='$bad'>x</p>");
          expect(page, isNot(contains('image-set')), reason: bad);
          expect(page, isNot(contains('evil.example')), reason: bad);
          expect(bodyOf(page), '<p>x</p>', reason: 'style attribute: $bad');
        }
      },
    );

    test('CSS that could fetch or run anything is refused whole', () {
      for (final bad in [
        '@import url(https://evil.example/a.css);',
        '@import "https://evil.example/a.css";',
        'a{background:url(https://evil.example/x)}',
        'a{background:URL( "x" )}',
        'a{width:expression(alert(1))}',
        'a{background:\\75rl(x)}',
        'a{behavior:url(x.htc)}',
        'a{-moz-binding:url(x)}',
        'a{x:y}/* hide */',
        '@font-face{font-family:x;src:local(y)}',
        'a{color:red}</style><script>alert(1)</script>',
      ]) {
        final page = prep('<style>$bad</style><p style="$bad">x</p>');
        expect(page, isNot(contains('evil.example')), reason: bad);
        expect(bodyOf(page), '<p>x</p>', reason: 'style attribute: $bad');
        expect(page, isNot(contains('expression')), reason: bad);
      }
    });
  });

  group('files a body names', () {
    test('pictures and posters to fetch now, videos only on a tap', () {
      final f = bodyFiles(
        '<img src="a.png"><img src="./b/c.jpg"><video poster="p.jpg" src="v.mp4"></video>'
        '<video><source src="w.mp4"></video><img src="https://evil.example/x.png"><img src="../x.png">',
      );
      expect(f.images, {'a.png', 'b/c.jpg', 'p.jpg'});
      expect(f.videos, {'v.mp4', 'w.mp4'});
    });

    test('nothing in a body that names no file', () {
      final f = bodyFiles('<p>x</p>');
      expect(f.images, isEmpty);
      expect(f.videos, isEmpty);
    });
  });

  group('a tap in the page', () {
    BodyTap? tap(String url) => classifyBodyTap(url, hosts);

    test('a video poster plays that file', () {
      expect((tap('news-video:clip.mp4') as PlayVideo).path, 'clip.mp4');
      expect((tap('news-video:a/b.mp4') as PlayVideo).path, 'a/b.mp4');
    });

    test('an allowed link opens outside', () {
      expect((tap('https://github.com/x') as OpenLink).uri.host, 'github.com');
    });

    test('an encoded way out of the post is judged as what it stands for', () {
      for (final bad in [
        'news-video:..%2Fx.mp4',
        'news-video:%2e%2e/x.mp4',
        'news-video:%2E%2E%2Fx.mp4',
        'news-video:a%2F..%2F..%2Fx.mp4',
        'news-video:%252e%252e%252fx.mp4',
        'news-video:a%5Cb.mp4',
        'news-video:a%00b.mp4',
        'news-video:a%3Ab.mp4',
        'news-video:a%3Fb.mp4',
        'news-video:a%23b.mp4',
        'news-video:%2Fabs.mp4',
        'news-video:%zz.mp4',
        'news-video:%',
        'news-video:%C3.mp4',
      ]) {
        expect(tap(bad), isNull, reason: bad);
      }
    });

    test('everything else is refused, the page itself never navigates', () {
      for (final bad in [
        'news-video:../x.mp4',
        'news-video:',
        'news-video:/abs.mp4',
        'news-video:https://evil.example/v.mp4',
        'https://evil.example/',
        'javascript:alert(1)',
        'about:blank',
        'data:text/html,x',
        'file:///etc/passwd',
        '',
      ]) {
        expect(tap(bad), isNull, reason: bad);
      }
    });
  });
}
