import 'package:app_usage/app_usage.dart';

class FakeStorage implements UsageStorage {
  String? value;
  int writes = 0;

  @override
  Future<String?> read() async => value;

  @override
  Future<void> write(String v) async {
    value = v;
    writes++;
  }
}

class FakeTransport implements UsageTransport {
  final sent = <(String, String)>[];
  int discards = 0;

  /// Throws on the n-th send (1-based, counting successes) when set.
  int? failOnSend;

  @override
  Future<void> send(String id, {required String day}) async {
    if (failOnSend == sent.length + 1) throw StateError('offline');
    sent.add((id, day));
  }

  @override
  Future<void> discardQueued() async => discards++;
}
