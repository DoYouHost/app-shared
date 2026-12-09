import 'dart:convert';
import 'dart:typed_data';

import 'package:app_news_core/app_news_core.dart';
import 'package:crypto/crypto.dart' as crypto;

const appId = 'app.test';

String sha256Of(List<int> bytes) => crypto.sha256.convert(bytes).toString();

Map<String, Object?> fileJson(String path, {List<int>? bytes}) {
  final data = bytes ?? utf8.encode(path);
  return {'path': path, 'sha256': sha256Of(data), 'size': data.length};
}

Map<String, Object?> postJson({
  String id = 'p1',
  String published = '2026-12-01T10:00:00Z',
  Map<String, Object?>? texts,
  Map<String, Object?> extra = const {},
}) => {
  'id': id,
  'published_at': published,
  'texts':
      texts ??
      {
        'en': {'title': 'Hello', 'body': fileJson('en.html')},
      },
  ...extra,
};

Map<String, Object?> payloadJson({
  String app = appId,
  Object? serial = 5,
  List<Object?> posts = const [],
  List<Object?> mirrors = const [],
  Map<String, Object?> extra = const {},
}) => {
  'format': 1,
  'app': app,
  'serial': serial,
  'published_at': '2026-12-09T12:00:00Z',
  'mirrors': mirrors,
  'posts': posts,
  ...extra,
};

Uint8List encodeEnvelope(Map<String, Object?> envelope) =>
    Uint8List.fromList(utf8.encode(jsonEncode(envelope)));

NewsFeed feedOf(
  List<Object?> posts, {
  List<Object?> mirrors = const [],
  Map<String, Object?> extra = const {},
}) => NewsFeed.fromPayload(
  jsonDecode(
        jsonEncode(payloadJson(posts: posts, mirrors: mirrors, extra: extra)),
      )
      as Map<String, dynamic>,
);
