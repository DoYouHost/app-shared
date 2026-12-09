import 'dart:async';
import 'dart:typed_data';

import 'package:app_news_core/app_news_core.dart';
import 'package:app_news_ui/app_news_ui.dart';
import 'package:crypto/crypto.dart' as crypto;
import 'package:dash_kit/dash_kit.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';

const brand = DashBrand(
  dark: DashAccent(fill: Color(0xFF5FE08A), ink: Color(0xFF5FE08A)),
  light: DashAccent(fill: Color(0xFF34C46E), ink: Color(0xFF18733D)),
  onAccent: Color(0xFF0A0C08),
);

const strings = NewsStrings(
  sourceName: 'DoYouHost news',
  newLabel: 'New',
  levelImportant: 'Important',
  levelCritical: 'Critical',
  readMore: 'Read more',
  loadFailed: 'Could not load this post',
  retry: 'Try again',
  cancel: 'Cancel',
  videoFailed: 'Could not download the video',
  downloading: _downloading,
);
String _downloading(int received, int total) => '$received of $total B';

/// A themed app with a phone-sized window, at [textScale].
Widget themed(Widget child, {double textScale = 1}) => MaterialApp(
  theme: buildDashThemeData(Brightness.dark, brand: brand),
  builder: (context, home) => MediaQuery(
    data: MediaQuery.of(
      context,
    ).copyWith(textScaler: TextScaler.linear(textScale)),
    child: home!,
  ),
  home: child,
);

void phoneWindow(WidgetTester tester) {
  tester.view.physicalSize = const Size(390 * 3, 844 * 3);
  tester.view.devicePixelRatio = 3;
  addTearDown(tester.view.reset);
}

Map<String, Object?> fileMap(String path, List<int> bytes) => {
  'path': path,
  'sha256': crypto.sha256.convert(bytes).toString(),
  'size': bytes.length,
};

NewsPost makePost({
  List<int> body = const [],
  Map<String, Object?>? cover,
  List<Map<String, Object?>> assets = const [],
  String level = 'info',
  String? link,
  String? linkLabel,
  String title = 'Hello',
}) => NewsPost.tryFromJson({
  'id': 'p1',
  'published_at': '2026-12-09T10:00:00Z',
  'level': level,
  'texts': {
    'en': {
      'title': title,
      'body': fileMap('en.html', body),
      'link_label': ?linkLabel,
    },
  },
  'cover': ?cover,
  'assets': assets,
  'link_url': ?link,
})!;

/// The files a fake host serves, keyed by their path in the post's folder.
class Net {
  final files = <String, Uint8List>{};
  final calls = <String>[];
  final down = <String>{};

  /// Held until completed, so a test can look at a download in the middle.
  final gates = <String, Completer<void>>{};
  final reported = <String, int>{};

  /// The files whose download was stopped by the user's Cancel.
  final cancelled = <String>{};

  Future<FeedResponse> call(
    Uri uri, {
    String? etag,
    required int maxBytes,
    void Function(int received)? onProgress,
    NewsCancel? cancel,
  }) async {
    final key = uri.path.split('/posts/p1/').last;
    calls.add(key);
    if (down.contains(key)) throw const TransportException('down');
    final bytes = files[key];
    if (bytes == null) return const FeedResponse(404);
    final gate = gates[key];
    if (gate != null) {
      onProgress?.call(bytes.length ~/ 2);
      reported[key] = bytes.length ~/ 2;
      await Future.any([
        gate.future,
        cancel?.whenCancelled ?? Completer<void>().future,
      ]);
      if (cancel?.isCancelled ?? false) {
        cancelled.add(key);
        throw const TransportException('cancelled');
      }
    }
    onProgress?.call(bytes.length);
    return FeedResponse(200, body: bytes);
  }

  NewsClient client() => NewsClient(
    appId: 'app.test',
    keys: const [],
    bases: [Uri.parse('https://news.test')],
    transport: call,
    store: MemoryNewsStateStore(),
    now: DateTime.now,
  );
}

Uint8List bytes(String text) => Uint8List.fromList(text.codeUnits);

Iterable<String> logIds(WidgetTester tester) => tester
    .widgetList<Semantics>(find.byType(Semantics))
    .map((s) => s.properties.identifier)
    .whereType<String>();
