import 'dart:async';
import 'dart:convert';

import 'models.dart';

/// The application's key-value storage.
abstract interface class RegistryStore {
  /// May be a future, so that a store cached per isolate can reload first.
  FutureOr<String?> read(String key);

  /// Null removes the key.
  Future<void> write(String key, String? value);
}

final class RegistrySnapshot<T> {
  const RegistrySnapshot(this.servers, this.selectedId);

  final List<ServerEntry<T>> servers;

  /// Null, or the id of one of [servers].
  final String? selectedId;

  ServerEntry<T>? get selected => byId(selectedId);

  ServerEntry<T>? byId(String? id) =>
      servers.where((server) => server.id == id).firstOrNull;
}

/// The saved servers and which one is selected.
///
/// Calls on one instance run one after another, and each reads the store again
/// because other isolates write it too. Nothing locks the store across
/// isolates.
///
/// A mutation answers false, and writes nothing, when it is refused.
class ServerRegistry<T> {
  ServerRegistry({
    required this._store,
    required this._codec,
    this.key = 'servers',
  });

  final RegistryStore _store;
  final PayloadCodec<T> _codec;
  final String key;

  String get selectedKey => '${key}_selected';

  /// Where a stored list that could not be read whole is kept as it was.
  String get corruptKey => '${key}_corrupt';

  Future<void> _tail = Future.value();

  Future<R> _inTurn<R>(Future<R> Function() action) {
    final result = _tail.then((_) => action());
    _tail = result.then((_) {}, onError: (Object _) {});
    return result;
  }

  Future<RegistrySnapshot<T>> load() => _inTurn(_load);

  /// Refused for an id already there. Does not select.
  Future<bool> add(ServerEntry<T> entry) => _inTurn(() async {
    final now = await _load();
    if (now.byId(entry.id) != null) return false;
    await _save([...now.servers, entry]);
    return true;
  });

  Future<bool> update(ServerEntry<T> entry) => _inTurn(() async {
    final now = await _load();
    if (now.byId(entry.id) == null) return false;
    await _save([
      for (final server in now.servers) server.id == entry.id ? entry : server,
    ]);
    return true;
  });

  /// Removing the selected server selects the one after it (the first, after
  /// the last), or none.
  Future<bool> remove(String id) => _inTurn(() async {
    final now = await _load();
    final index = now.servers.indexWhere((server) => server.id == id);
    if (index < 0) return false;
    final rest = [...now.servers]..removeAt(index);
    await _save(rest);
    if (now.selectedId == id) {
      await _store.write(
        selectedKey,
        rest.isEmpty ? null : rest[index % rest.length].id,
      );
    }
    return true;
  });

  Future<bool> select(String id) => _inTurn(() async {
    if ((await _load()).byId(id) == null) return false;
    await _store.write(selectedKey, id);
    return true;
  });

  /// [ids] must name every server once.
  Future<bool> reorder(List<String> ids) => _inTurn(() async {
    final now = await _load();
    final byId = {for (final server in now.servers) server.id: server};
    if (ids.length != byId.length ||
        ids.toSet().length != ids.length ||
        !ids.every(byId.containsKey)) {
      return false;
    }
    await _save([for (final id in ids) byId[id]!]);
    return true;
  });

  Future<void> _save(List<ServerEntry<T>> servers) => _store.write(
    key,
    jsonEncode([for (final server in servers) server.toJson(_codec)]),
  );

  Future<RegistrySnapshot<T>> _load() async {
    final raw = await _store.read(key);
    final servers = <String, ServerEntry<T>>{};
    if (raw != null && raw.isNotEmpty) {
      Object? json;
      try {
        json = jsonDecode(raw);
      } on FormatException {
        json = null;
      }
      var lost = json is! List;
      for (final item in json is List ? json : const <Object?>[]) {
        final entry = ServerEntry.tryParse(item, _codec);
        if (entry == null || servers.containsKey(entry.id)) {
          lost = true;
          continue;
        }
        servers[entry.id] = entry;
        lost |= entry.addresses.length != (item as Map)['addresses'].length;
      }
      // Before any mutation can write the shorter list over it.
      if (lost) await _store.write(corruptKey, raw);
    }
    final selected = await _store.read(selectedKey);
    return RegistrySnapshot(
      List.unmodifiable(servers.values),
      servers.containsKey(selected) ? selected : null,
    );
  }
}
