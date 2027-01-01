import 'package:app_server/app_server.dart';
import 'package:flutter_test/flutter_test.dart';

import 'helpers/fakes.dart';

final _codec = PayloadCodec<String>(
  decode: (json) => json! as String,
  encode: (data) => data,
);

void main() {
  test('Wi-Fi names are trimmed and blanks dropped, case kept', () {
    final address = ServerAddress(
      id: 'a',
      url: 'http://h',
      wifi: [' Home ', '', 'home', 'Home'],
    );
    expect(address.wifi, ['Home', 'home']);
  });

  test('a conditional address never degrades into an unconditional one', () {
    expect(
      () => ServerAddress(id: 'a', url: 'http://h', wifi: [' ']),
      throwsArgumentError,
    );
    for (final wifi in <Object>[
      'Home',
      [''],
      [1],
    ]) {
      expect(
        ServerAddress.tryParse({'id': 'a', 'url': 'http://h', 'wifi': wifi}),
        isNull,
      );
    }
  });

  test('broken addresses are refused without naming them', () {
    for (final url in ['', 'h:1', 'ftp://h', 'http://', 'http://[']) {
      expect(ServerAddress.tryParse({'id': 'a', 'url': url}), isNull);
    }
    expect(ServerAddress.tryParse({'id': '', 'url': 'http://h'}), isNull);
    expect(ServerAddress.tryParse(null), isNull);
    expect(
      () => ServerAddress(id: 'a', url: 'secret-host'),
      throwsA(
        isA<ArgumentError>().having(
          (e) => '$e',
          'text',
          isNot(contains('secret')),
        ),
      ),
    );
  });

  test('a server needs an unconditional address', () {
    expect(
      () => ServerEntry(id: 's', addresses: [home], data: 'x'),
      throwsArgumentError,
    );
    expect(
      () => ServerEntry(id: 's', addresses: const [], data: 'x'),
      throwsArgumentError,
    );
    expect(
      ServerEntry(id: 's', addresses: [home, remote], data: 'x').defaultAddress,
      remote,
    );
  });

  test('round trip, ignoring unknown keys and dropping broken addresses', () {
    final entry = ServerEntry(
      id: 's',
      label: 'Farm',
      addresses: [home, remote],
      data: 'x',
    );
    final json = entry.toJson(_codec);
    json['future'] = true;
    (json['addresses'] as List).add({'id': 'bad'});
    final read = ServerEntry.tryParse(json, _codec);
    expect(read, entry);
    expect(read.hashCode, entry.hashCode);
    expect(
      ServerEntry.tryParse({...json, 'data': 1}, _codec),
      isNull,
      reason: 'the codec threw',
    );
  });

  test('toString names no SSID, address or label', () {
    final entry = ServerEntry(
      id: 's',
      label: 'Farm',
      addresses: [home, remote],
      data: 'x',
    );
    final text =
        '$entry $home $remote ${const OnWifi('Home')} '
        '${const WifiUnknown(WifiUnknownReason.permission)}';
    for (final secret in ['Home', '192.168', 'example', 'Farm']) {
      expect(text, isNot(contains(secret)));
    }
  });

  test('candidates: conditional only on a listed SSID, then the rest', () {
    final other = ServerAddress(id: 'b', url: 'http://b', wifi: ['Home']);
    final all = [remote, home, other];
    expect(candidates(all, const OnWifi('Home')), [home, other, remote]);
    for (final reading in [
      const OnWifi('home'),
      const OnWifi('Cafe'),
      const NotOnWifi(),
      for (final reason in WifiUnknownReason.values) WifiUnknown(reason),
    ]) {
      expect(candidates(all, reading), [remote]);
    }
    expect(candidates(const [], const OnWifi('Home')), isEmpty);
  });
}
