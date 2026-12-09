import 'dart:async';
import 'dart:typed_data';

import 'package:app_news_ui/app_news_ui.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';

import 'harness.dart';

// A 1x1 PNG.
final _png = Uint8List.fromList([
  0x89, 0x50, 0x4e, 0x47, 0x0d, 0x0a, 0x1a, 0x0a, 0x00, 0x00, 0x00, 0x0d, //
  0x49, 0x48, 0x44, 0x52, 0x00, 0x00, 0x00, 0x01, 0x00, 0x00, 0x00, 0x01,
  0x08, 0x06, 0x00, 0x00, 0x00, 0x1f, 0x15, 0xc4, 0x89, 0x00, 0x00, 0x00,
  0x0d, 0x49, 0x44, 0x41, 0x54, 0x78, 0x9c, 0x63, 0xf8, 0xcf, 0xc0, 0xf0,
  0x1f, 0x00, 0x05, 0x00, 0x01, 0xff, 0x89, 0x99, 0x3d, 0x1d, 0x00, 0x00,
  0x00, 0x00, 0x49, 0x45, 0x4e, 0x44, 0xae, 0x42, 0x60, 0x82,
]);

Widget card({
  Map<String, Object?>? cover,
  Future<Uint8List> Function()? load,
  bool unread = false,
  String level = 'info',
  VoidCallback? onTap,
  double scale = 1,
  String title = 'Example post with a picture',
}) {
  final post = makePost(cover: cover, level: level, title: title);
  return themed(
    Scaffold(
      body: ListView(
        children: [
          NewsCard(
            post: post,
            text: post.texts['en']!,
            dateText: '9 Dec 2026',
            strings: strings,
            unread: unread,
            loadThumbnail: load,
            onTap: onTap ?? () {},
          ),
        ],
      ),
    ),
    textScale: scale,
  );
}

Map<String, Object?> get cover => fileMap('cover.png', _png);

void main() {
  testWidgets('a post with a picture gets the thumbnail beside the title', (
    tester,
  ) async {
    phoneWindow(tester);
    await tester.pumpWidget(card(cover: cover, load: () async => _png));
    await tester.pump();
    expect(find.byType(NewsThumbnail), findsOneWidget);
    expect(find.byType(Image), findsOneWidget);
    expect(find.text('Example post with a picture'), findsOneWidget);
    // Beside, not above: the picture's centre is level with the title's.
    final thumb = tester.getCenter(find.byType(NewsThumbnail));
    final title = tester.getCenter(find.text('Example post with a picture'));
    expect(thumb.dx, greaterThan(title.dx));
    expect(tester.getSize(find.byType(NewsThumbnail)), const Size(72, 72));
    expect(find.text('DoYouHost news'), findsOneWidget);
  });

  testWidgets('without a picture it is the plain card', (tester) async {
    phoneWindow(tester);
    await tester.pumpWidget(card());
    expect(find.byType(NewsThumbnail), findsNothing);
    // A cover the card was given no way to fetch is not waited for either.
    await tester.pumpWidget(card(cover: cover));
    expect(find.byType(NewsThumbnail), findsNothing);
    expect(find.text('Example post with a picture'), findsOneWidget);
  });

  testWidgets('the picture is fetched once however often the list rebuilds', (
    tester,
  ) async {
    phoneWindow(tester);
    var loads = 0;
    Future<Uint8List> load() async {
      loads++;
      return _png;
    }

    await tester.pumpWidget(card(cover: cover, load: load));
    for (var i = 0; i < 5; i++) {
      await tester.pumpWidget(card(cover: cover, load: load, unread: i.isOdd));
      await tester.pump();
    }
    expect(loads, 1);
  });

  testWidgets(
    'a picture that cannot be fetched is a placeholder, not a fault',
    (tester) async {
      phoneWindow(tester);
      await tester.pumpWidget(
        card(cover: cover, load: () => Future.error(StateError('no'))),
      );
      await tester.pump();
      expect(tester.takeException(), isNull);
      expect(find.byIcon(Icons.broken_image_outlined), findsOneWidget);
      expect(find.byType(Image), findsNothing);
    },
  );

  testWidgets('while it loads there is a placeholder of the same size', (
    tester,
  ) async {
    phoneWindow(tester);
    final never = Completer<Uint8List>();
    await tester.pumpWidget(card(cover: cover, load: () => never.future));
    expect(find.byIcon(Icons.image_outlined), findsOneWidget);
    expect(tester.getSize(find.byType(NewsThumbnail)), const Size(72, 72));
  });

  testWidgets('a video\'s still has a play mark, a picture has none', (
    tester,
  ) async {
    phoneWindow(tester);
    await tester.pumpWidget(
      card(cover: {...cover, 'video': true}, load: () async => _png),
    );
    await tester.pump();
    expect(find.byIcon(Icons.play_arrow), findsOneWidget);
    await tester.pumpWidget(card(cover: cover, load: () async => _png));
    await tester.pump();
    expect(find.byIcon(Icons.play_arrow), findsNothing);
  });

  testWidgets('New and the level show as pills, an info post shows none', (
    tester,
  ) async {
    phoneWindow(tester);
    await tester.pumpWidget(card(unread: true, level: 'important'));
    expect(find.text('New'), findsOneWidget);
    expect(find.text('Important'), findsOneWidget);
    await tester.pumpWidget(card(level: 'critical'));
    expect(find.text('Critical'), findsOneWidget);
    expect(find.text('New'), findsNothing);
    await tester.pumpWidget(card());
    for (final word in ['New', 'Important', 'Critical', 'Info']) {
      expect(find.text(word), findsNothing, reason: word);
    }
  });

  testWidgets('a tap is the card\'s, and it is named for the log', (
    tester,
  ) async {
    phoneWindow(tester);
    var taps = 0;
    await tester.pumpWidget(card(onTap: () => taps++));
    await tester.tap(find.text('Example post with a picture'));
    await tester.tap(find.text('DoYouHost news'));
    expect(taps, 2);
    expect(logIds(tester), contains('news.item'));
  });

  for (final scale in [1.0, 1.5, 2.0]) {
    testWidgets('at text ${(scale * 100).round()} % nothing overflows', (
      tester,
    ) async {
      phoneWindow(tester);
      await tester.pumpWidget(
        card(
          cover: cover,
          load: () async => _png,
          unread: true,
          level: 'important',
          scale: scale,
          title:
              'A long title that has to wrap beside the picture and still fit',
        ),
      );
      await tester.pump();
      expect(tester.takeException(), isNull);
      expect(tester.getSize(find.byType(NewsThumbnail)), const Size(72, 72));
      // The words keep room beside the picture: they wrap, they are not pushed out.
      final title = tester.getRect(
        find.textContaining('A long title that has to wrap'),
      );
      final thumb = tester.getRect(find.byType(NewsThumbnail));
      expect(title.right, lessThanOrEqualTo(thumb.left));
    });
  }
}
