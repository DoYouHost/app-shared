import 'dart:convert';

import 'package:app_server/app_server.dart';
import 'package:flutter_test/flutter_test.dart';

import 'helpers/fakes.dart';

class _Store implements RegistryStore {
  final values = <String, String>{};

  @override
  String? read(String key) => values[key];

  @override
  Future<void> write(String key, String? value) async {
    // A turn of the event loop, so calls that are not queued would interleave.
    await Future<void>.delayed(Duration.zero);
    value == null ? values.remove(key) : values[key] = value;
  }
}

final _codec = PayloadCodec<String>(
  decode: (json) => json! as String,
  encode: (data) => data,
);

ServerEntry<String> _server(String id, [String data = 'x']) =>
    ServerEntry(id: id, addresses: [remote], data: data);

void main() {
  late _Store store;
  late ServerRegistry<String> registry;

  setUp(() {
    store = _Store();
    registry = ServerRegistry(store: store, codec: _codec);
  });

  Future<List<String>> ids() async => [
    for (final server in (await registry.load()).servers) server.id,
  ];

  test('starts empty', () async {
    final now = await registry.load();
    expect(now.servers, isEmpty);
    expect(now.selected, isNull);
    expect(store.values, isEmpty);
  });

  test('concurrent mutations all land', () async {
    await Future.wait([
      for (var i = 0; i < 10; i++) registry.add(_server('$i')),
    ]);
    expect(await ids(), [for (var i = 0; i < 10; i++) '$i']);
  });

  test('refuses what it cannot do', () async {
    await registry.add(_server('a'));
    expect(await registry.add(_server('a', 'y')), isFalse);
    expect(await registry.update(_server('b')), isFalse);
    expect(await registry.remove('b'), isFalse);
    expect(await registry.select('b'), isFalse);
    for (final order in [
      <String>[],
      ['b'],
      ['a', 'a'],
    ]) {
      expect(await registry.reorder(order), isFalse);
    }
    expect((await registry.load()).servers.single.data, 'x');
  });

  test('update, select and reorder', () async {
    await registry.add(_server('a'));
    await registry.add(_server('b'));
    expect(await registry.update(_server('a', 'y')), isTrue);
    expect(await registry.select('b'), isTrue);
    expect(await registry.reorder(['b', 'a']), isTrue);
    final now = await registry.load();
    expect(now.servers, [_server('b'), _server('a', 'y')]);
    expect(now.selected, _server('b'));
  });

  test('removing the selected one selects the next, then none', () async {
    for (final id in ['a', 'b', 'c']) {
      await registry.add(_server(id));
    }
    await registry.select('b');
    await registry.remove('b');
    expect((await registry.load()).selectedId, 'c');
    await registry.remove('c');
    expect((await registry.load()).selectedId, 'a');
    await registry.remove('a');
    expect((await registry.load()).selectedId, isNull);
    expect(store.values, isNot(contains('servers_selected')));
  });

  test('sees what another writer stored', () async {
    await registry.add(_server('a'));
    final other = ServerRegistry(store: store, codec: _codec);
    await other.add(_server('b'));
    await registry.add(_server('c'));
    expect(await ids(), ['a', 'b', 'c']);
  });

  test('a corrupt list reads as empty and is kept aside', () async {
    for (final raw in ['{oops', '{"id":"a"}', '7']) {
      store.values
        ..clear()
        ..['servers'] = raw;
      expect(await ids(), isEmpty);
      expect(store.values['servers'], raw, reason: 'reading rewrites nothing');
      await registry.add(_server('new'));
      expect(store.values['servers_corrupt'], raw);
      expect(await ids(), ['new']);
    }
  });

  test('one broken record costs only itself, and is kept aside', () async {
    final good = _server('a').toJson(_codec);
    final partly = _server('b').toJson(_codec);
    (partly['addresses'] as List).add({'id': 'bad'});
    for (final list in [
      [
        good,
        {'id': 'broken'},
      ],
      [good, good],
      [partly],
    ]) {
      store.values
        ..clear()
        ..['servers'] = jsonEncode(list);
      expect(await ids(), hasLength(1));
      expect(store.values['servers_corrupt'], jsonEncode(list));
    }
  });

  test('a failed write does not block the next call', () async {
    final failing = ServerRegistry(
      store: store,
      codec: PayloadCodec<String>(
        decode: _codec.decode,
        encode: (data) => data == 'bad' ? throw StateError('no') : data,
      ),
    );
    await expectLater(failing.add(_server('a', 'bad')), throwsStateError);
    expect(await failing.add(_server('b')), isTrue);
  });
}
