import 'dart:convert';
import 'dart:io';

import 'package:app_news_core/app_news_core.dart';
import 'package:app_news_ui/app_news_ui.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  late Directory dir;
  late File file;

  setUp(() async {
    dir = await Directory.systemTemp.createTemp('news_state');
    file = File('${dir.path}/nested/news.json');
  });
  tearDown(() => dir.delete(recursive: true));

  NewsState state(int serial, {String feed = 'f', DateTime? at}) => NewsState(
    serial: serial,
    etag: '"e$serial"',
    etagBase: 'https://a.example',
    checkedAt: at ?? DateTime.utc(2026, 12, 9),
    mirrors: const ['https://m.example'],
    feedText: feed,
  );

  test(
    'nothing stored is the empty state, and loading creates nothing',
    () async {
      final s = await FileNewsStateStore(file).load();
      expect(s.serial, isNull);
      expect(s.feedText, isNull);
      expect(s.mirrors, isEmpty);
      expect(file.parent.existsSync(), isFalse);
    },
  );

  test(
    'what is saved comes back, whole, from a new store over the same file',
    () async {
      await FileNewsStateStore(file).save(state(7, feed: '{"a":"ż😀"}'));
      final back = await FileNewsStateStore(file).load();
      expect(back.serial, 7);
      expect(back.etag, '"e7"');
      expect(back.feedText, '{"a":"ż😀"}');
      expect(back.mirrors, ['https://m.example']);
      expect(back.checkedAt, DateTime.utc(2026, 12, 9));
    },
  );

  test('a large feed is a file, not a preference', () async {
    final big = 'x' * (400 * 1024);
    await FileNewsStateStore(file).save(state(1, feed: big));
    expect(
      (await FileNewsStateStore(file).load()).feedText,
      hasLength(big.length),
    );
  });

  test('a damaged file is the empty state, not an exception', () async {
    await file.parent.create(recursive: true);
    for (final junk in [
      '',
      '{not json',
      '[]',
      '"x"',
      'null',
      '{"serial":"7"}',
    ]) {
      await file.writeAsString(junk);
      final s = await FileNewsStateStore(file).load();
      expect(s.serial, isNull, reason: junk);
    }
  });

  test(
    'no half-written file is left behind, and a leftover one is ignored',
    () async {
      final store = FileNewsStateStore(file);
      await store.save(state(3));
      expect(file.parent.listSync().map((e) => e.path.split('/').last), [
        'news.json',
      ]);
      await File('${file.path}.tmp').writeAsString('{"serial":99}');
      expect((await store.load()).serial, 3);
    },
  );

  group('the serial in the file never goes down', () {
    test('an older feed does not replace a newer one', () async {
      final store = FileNewsStateStore(file);
      await store.save(state(7, feed: 'seven'));
      await store.save(state(5, feed: 'five'));
      final s = await store.load();
      expect((s.serial, s.feedText), (7, 'seven'));
    });

    test('nor does a state with no serial at all', () async {
      final store = FileNewsStateStore(file);
      await store.save(state(7, feed: 'seven'));
      await store.save(const NewsState());
      expect((await store.load()).feedText, 'seven');
    });

    test(
      'the same serial is saved again: the time of the check moves',
      () async {
        final store = FileNewsStateStore(file);
        await store.save(state(7, at: DateTime.utc(2026, 12, 9)));
        await store.save(state(7, at: DateTime.utc(2026, 12, 10)));
        expect((await store.load()).checkedAt, DateTime.utc(2026, 12, 10));
      },
    );

    test('a newer one replaces it', () async {
      final store = FileNewsStateStore(file);
      await store.save(state(7));
      await store.save(state(8, feed: 'eight'));
      expect((await store.load()).feedText, 'eight');
    });

    test(
      'two stores over one file, as the screen and the monitor are',
      () async {
        final screen = FileNewsStateStore(file),
            monitor = FileNewsStateStore(file);
        await screen.save(state(9, feed: 'nine'));
        await monitor.save(state(8, feed: 'eight'));
        expect((await screen.load()).feedText, 'nine');
      },
    );
  });

  test(
    'writers at the same moment never tear the file or share a temp file',
    () async {
      final stores = [FileNewsStateStore(file), FileNewsStateStore(file)];
      final big = 'x' * (300 * 1024);
      await Future.wait([
        for (var i = 1; i <= 30; i++)
          stores[i % 2].save(state(i, feed: '$i$big')),
      ]);
      final s = await stores[0].load();
      expect(s.serial, isNotNull, reason: 'the file still parses');
      expect(
        s.feedText,
        startsWith('${s.serial}x'),
        reason: 'one writer\'s whole state',
      );
      expect(file.parent.listSync().map((e) => e.path.split('/').last), [
        'news.json',
      ], reason: 'no temp file left behind');
    },
  );

  test(
    'a failed write leaves no temp file and does not touch the stored one',
    () async {
      final store = FileNewsStateStore(file);
      await store.save(state(3, feed: 'three'));
      // A directory where the file should go: the rename fails.
      final blocked = File('${dir.path}/blocked/news.json');
      await Directory(blocked.path).create(recursive: true);
      await expectLater(
        FileNewsStateStore(blocked).save(state(4)),
        throwsA(isA<FileSystemException>()),
      );
      expect(
        blocked.parent.listSync().whereType<File>().map((e) => e.path),
        isEmpty,
      );
      expect((await store.load()).feedText, 'three');
    },
  );

  test('the file is plain JSON an older build can still read', () async {
    await FileNewsStateStore(file).save(state(2));
    final json = jsonDecode(await file.readAsString()) as Map;
    expect(json['serial'], 2);
    expect(json['feed'], 'f');
  });
}
