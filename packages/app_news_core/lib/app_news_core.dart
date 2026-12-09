/// The signed news feed an application reads from news.doyouhost.dev.
///
/// Nothing here reaches the network, the disk or the clock by itself: the
/// application passes in what differs — its own id, the keys it trusts, the
/// hosts a link may point to, the language and version it runs as, and for
/// `NewsClient` a transport, a state store and a clock.
library;

export 'src/app_version.dart';
export 'src/canonical_json.dart' show canonicalJson;
export 'src/feed_signature.dart' show FeedRejected, maxFeedBytes, readFeed;
export 'src/hybrid_key.dart' show HybridSigningKey, TrustedKey;
export 'src/language.dart';
export 'src/links.dart';
export 'src/news_client.dart';
export 'src/news_feed.dart';
export 'src/news_state.dart';
