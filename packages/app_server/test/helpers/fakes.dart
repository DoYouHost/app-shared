import 'dart:async';

import 'package:app_server/app_server.dart';

final home = ServerAddress(
  id: 'local',
  url: 'http://192.168.1.2:8000',
  wifi: ['Home'],
);
final remote = ServerAddress(id: 'remote', url: 'https://example.test');

/// A network the test moves by hand; [move] signals synchronously.
class FakeNetwork implements NetworkSource {
  WifiReading reading = const OnWifi('Home');
  int reads = 0;
  int listens = 0;

  /// Set to hold every read until it completes.
  Completer<WifiReading>? gate;

  late final controller = StreamController<void>.broadcast(
    sync: true,
    onListen: () => listens++,
  );

  @override
  Stream<void> get changes => controller.stream;

  @override
  Future<WifiReading> read() {
    reads++;
    return gate?.future ?? Future.value(reading);
  }

  void move(WifiReading to) {
    reading = to;
    controller.add(null);
  }
}
