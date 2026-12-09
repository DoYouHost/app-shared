import 'dart:async';
import 'dart:io';
import 'dart:typed_data';

import 'package:app_news_core/app_news_core.dart';
import 'package:app_news_ui/app_news_ui.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';

import 'harness.dart';

final _clip = Uint8List.fromList(List.generate(1000, (i) => i % 251));

void main() {
  late Net net;
  late NewsClient client;
  late NewsPost post;
  late NewsFile file;
  late Directory cache;

  setUp(() async {
    net = Net();
    client = net.client();
    net.files['clip.mp4'] = _clip;
    post = makePost(assets: [fileMap('clip.mp4', _clip)], title: 'Video test');
    file = post.assets.single;
    cache = Directory.systemTemp.createTempSync('news_video');
    addTearDown(() => cache.deleteSync(recursive: true));
  });

  File stored() => File('${cache.path}/${file.sha256}.mp4');

  Widget page({double scale = 1, Directory? dir}) => themed(
    NewsVideoPage(
      client: client,
      post: post,
      file: file,
      cacheDir: dir ?? cache,
      strings: strings,
      title: post.texts['en']!.title,
      surface: (context, f) => Text('playing ${f.uri.pathSegments.last}'),
    ),
    textScale: scale,
  );

  /// Real IO happens outside the fake clock: let it run, then paint.
  Future<void> until(WidgetTester tester, Finder finder) async {
    for (var i = 0; i < 100 && finder.evaluate().isEmpty; i++) {
      await tester.runAsync(
        () => Future<void>.delayed(const Duration(milliseconds: 15)),
      );
      await tester.pump();
    }
    expect(finder, findsWidgets);
  }

  Finder playing() => find.textContaining('playing ');

  testWidgets('fetches, keeps the verified file and plays it', (tester) async {
    phoneWindow(tester);
    await tester.pumpWidget(page());
    await until(tester, playing());
    expect(stored().readAsBytesSync(), _clip);
    expect(cache.listSync().map((e) => e.path.split('/').last), [
      '${file.sha256}.mp4',
    ], reason: 'no half-written file is left');
    expect(find.text('Video test'), findsOneWidget);
    expect(find.text('DoYouHost news'), findsOneWidget);
  });

  testWidgets('while it downloads: the percentage, the size and Cancel', (
    tester,
  ) async {
    phoneWindow(tester);
    net.gates['clip.mp4'] = Completer<void>();
    await tester.pumpWidget(page());
    await tester.pump();
    await tester.pump();
    expect(find.text('50%'), findsOneWidget);
    expect(find.text('500 of 1000 B'), findsOneWidget);
    expect(find.text('Cancel'), findsOneWidget);
    expect(playing(), findsNothing);
    expect(logIds(tester), contains('news.video.cancel'));
    net.gates['clip.mp4']!.complete();
    await until(tester, playing());
  });

  testWidgets('Cancel stops the download and leaves the screen', (
    tester,
  ) async {
    phoneWindow(tester);
    net.gates['clip.mp4'] = Completer<void>();
    await tester.pumpWidget(
      themed(
        Builder(
          builder: (context) => Scaffold(
            body: TextButton(
              onPressed: () => Navigator.of(context).push(
                MaterialPageRoute<void>(
                  builder: (_) => NewsVideoPage(
                    client: client,
                    post: post,
                    file: file,
                    cacheDir: cache,
                    strings: strings,
                  ),
                ),
              ),
              child: const Text('open'),
            ),
          ),
        ),
      ),
    );
    await tester.tap(find.text('open'));
    await tester.pumpAndSettle();
    expect(find.byType(NewsVideoPage), findsOneWidget);
    await tester.tap(find.text('Cancel'));
    await tester.pumpAndSettle();
    expect(find.byType(NewsVideoPage), findsNothing);
    expect(find.text('open'), findsOneWidget);
    expect(stored().existsSync(), isFalse);
    expect(net.cancelled, {'clip.mp4'});
    expect(net.calls, ['clip.mp4'], reason: 'no second host, no retry');
  });

  testWidgets('leaving by the back button cancels the download too', (
    tester,
  ) async {
    phoneWindow(tester);
    net.gates['clip.mp4'] = Completer<void>();
    await tester.pumpWidget(page());
    await tester.pump();
    await tester.pump();
    await tester.pumpWidget(themed(const SizedBox()));
    await tester.pump();
    await tester.runAsync(
      () => Future<void>.delayed(const Duration(milliseconds: 50)),
    );
    expect(tester.takeException(), isNull);
    expect(stored().existsSync(), isFalse);
    expect(net.cancelled, {'clip.mp4'}, reason: 'the transfer was stopped');
  });

  testWidgets('a failed download says so, and Try again goes again', (
    tester,
  ) async {
    phoneWindow(tester);
    net.down.add('clip.mp4');
    await tester.pumpWidget(page());
    await tester.pump();
    await tester.pump();
    expect(find.text('Could not download the video'), findsOneWidget);
    expect(logIds(tester), contains('news.video.retry'));
    net.down.clear();
    await tester.tap(find.text('Try again'));
    await until(tester, playing());
    expect(net.calls, ['clip.mp4', 'clip.mp4']);
    expect(stored().readAsBytesSync(), _clip);
  });

  testWidgets('bytes that are not the signed ones are refused and not kept', (
    tester,
  ) async {
    phoneWindow(tester);
    net.files['clip.mp4'] = Uint8List.fromList([...List.of(_clip)..[0] ^= 1]);
    await tester.pumpWidget(page());
    await tester.pump();
    await tester.pump();
    expect(find.text('Could not download the video'), findsOneWidget);
    expect(playing(), findsNothing);
    expect(cache.listSync(), isEmpty);
  });

  testWidgets('the second play uses the file on disk, no host is asked', (
    tester,
  ) async {
    phoneWindow(tester);
    await tester.pumpWidget(page());
    await until(tester, playing());
    expect(net.calls, hasLength(1));
    await tester.pumpWidget(themed(const SizedBox()));
    await tester.pumpWidget(page());
    await until(tester, playing());
    expect(net.calls, hasLength(1));
  });

  testWidgets('a damaged copy on disk is fetched again, not played', (
    tester,
  ) async {
    phoneWindow(tester);
    stored().writeAsBytesSync([1, 2, 3]);
    await tester.pumpWidget(page());
    await until(tester, playing());
    expect(net.calls, ['clip.mp4']);
    expect(stored().readAsBytesSync(), _clip);
  });

  testWidgets('a disk that cannot be written is a failure, not a crash', (
    tester,
  ) async {
    phoneWindow(tester);
    final notADirectory = File('${cache.path}/blocked')..writeAsStringSync('x');
    await tester.pumpWidget(page(dir: Directory(notADirectory.path)));
    await tester.pump();
    await tester.pump();
    for (
      var i = 0;
      i < 20 && find.text('Could not download the video').evaluate().isEmpty;
      i++
    ) {
      await tester.runAsync(
        () => Future<void>.delayed(const Duration(milliseconds: 15)),
      );
      await tester.pump();
    }
    expect(find.text('Could not download the video'), findsOneWidget);
    expect(tester.takeException(), isNull);
  });

  for (final scale in [1.0, 1.5, 2.0]) {
    testWidgets('at text ${(scale * 100).round()} % the overlays fit', (
      tester,
    ) async {
      phoneWindow(tester);
      net.gates['clip.mp4'] = Completer<void>();
      await tester.pumpWidget(page(scale: scale));
      await tester.pump();
      await tester.pump();
      expect(tester.takeException(), isNull);
      expect(find.text('Cancel'), findsOneWidget);
      net.gates['clip.mp4']!.complete();
      net.down.add('clip.mp4');
      await tester.pumpWidget(themed(const SizedBox()));
      await tester.pumpWidget(page(scale: scale));
      await tester.pump();
      await tester.pump();
      expect(find.text('Try again'), findsOneWidget);
      expect(tester.takeException(), isNull);
    });
  }
}
