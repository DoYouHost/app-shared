import 'dart:convert';

/// What survives between runs: the last accepted feed and the facts needed to
/// ask for the next one cheaply and to refuse an older one.
class NewsState {
  const NewsState({
    this.serial,
    this.etag,
    this.etagBase,
    this.checkedAt,
    this.mirrors = const [],
    this.feedText,
  });

  /// Anything unreadable gives the empty state: starting again costs one fetch,
  /// trusting a damaged file could cost more.
  factory NewsState.fromJson(Object? json) {
    if (json is! Map) return const NewsState();
    String? text(String key) =>
        json[key] is String ? json[key] as String : null;
    final serial = json['serial'];
    final mirrors = json['mirrors'];
    return NewsState(
      serial: serial is int && serial >= 1 ? serial : null,
      etag: text('etag'),
      etagBase: text('etag_base'),
      checkedAt: DateTime.tryParse(text('checked_at') ?? '')?.toUtc(),
      mirrors: [
        if (mirrors is List)
          for (final m in mirrors)
            if (m is String) m,
      ],
      feedText: text('feed'),
    );
  }

  /// Highest serial accepted. Only ever goes up.
  final int? serial;

  /// The validator the host named by [etagBase] gave for the stored feed. It is
  /// sent to that host alone: another host's copy has its own.
  final String? etag;
  final String? etagBase;

  /// The last time a host answered that nothing is newer, or gave a newer feed.
  final DateTime? checkedAt;

  /// Hosts the last accepted feed named, in its order. Replaced, not merged, on
  /// every accepted feed: the signed list is the whole truth.
  final List<String> mirrors;

  /// The verified feed file as received. It is verified again when loaded, so
  /// what sits on disk is never trusted on its own.
  final String? feedText;

  NewsState copyWith({
    int? serial,
    String? etag,
    String? etagBase,
    DateTime? checkedAt,
    List<String>? mirrors,
    String? feedText,
  }) => NewsState(
    serial: serial ?? this.serial,
    etag: etag ?? this.etag,
    etagBase: etagBase ?? this.etagBase,
    checkedAt: checkedAt ?? this.checkedAt,
    mirrors: mirrors ?? this.mirrors,
    feedText: feedText ?? this.feedText,
  );

  Map<String, Object?> toJson() => {
    'serial': ?serial,
    'etag': ?etag,
    'etag_base': ?etagBase,
    'checked_at': ?checkedAt?.toIso8601String(),
    'mirrors': mirrors,
    'feed': ?feedText,
  };

  String encode() => jsonEncode(toJson());

  static NewsState decode(String? raw) {
    if (raw == null) return const NewsState();
    try {
      return NewsState.fromJson(jsonDecode(raw));
    } on FormatException {
      return const NewsState();
    }
  }
}

/// Where the application keeps its [NewsState]: a preferences key, a file.
abstract interface class NewsStateStore {
  Future<NewsState> load();
  Future<void> save(NewsState state);
}

class MemoryNewsStateStore implements NewsStateStore {
  MemoryNewsStateStore([this.state = const NewsState()]);

  NewsState state;

  @override
  Future<NewsState> load() async => state;

  @override
  Future<void> save(NewsState value) async => state = value;
}
