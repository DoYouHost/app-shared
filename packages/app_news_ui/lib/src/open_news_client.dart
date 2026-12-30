import 'dart:io';

import 'package:app_news_core/app_news_core.dart';
import 'package:clock/clock.dart';
import 'package:path_provider/path_provider.dart';

import 'dio_transport.dart';
import 'file_state_store.dart';
import 'news_keys.dart';

/// The host that serves the feeds of the DoYouHost applications, each at
/// `<base>/<app>/feed.json`.
final newsBase = Uri.parse('https://news.doyouhost.dev');

/// The client of the feed published for [appId]: the `app` of the publisher's
/// `app.json`. The two have to agree, a feed signed for another id is refused.
///
/// The id is also the only name the application gives the host. A version in it
/// would tell the host more than the feed needs: targeting by version happens
/// here, on the phone.
///
/// The state file sits in the application support directory and not in a cache:
/// it holds the last feed that was accepted, which the system must not empty to
/// make room. Installed applications already have one under this name.
Future<NewsClient> openNewsClient(String appId) async {
  final dir = await getApplicationSupportDirectory();
  return NewsClient(
    appId: appId,
    keys: newsTrustedKeys,
    bases: [newsBase],
    transport: DioNewsTransport(userAgent: appId).call,
    store: FileNewsStateStore(File('${dir.path}/news_state.json')),
    now: () => clock.now(),
  );
}
