import 'dart:convert';
import 'dart:typed_data';

import 'package:pinenacl/ed25519.dart' as ed;
import 'package:pqcrypto/pqcrypto.dart';

import 'hybrid_key.dart';
import 'news_feed.dart';

/// A feed file larger than this is not read at all; bambuddy's own feed has the
/// same ceiling.
const maxFeedBytes = 512 * 1024;

/// The fetched file is not a feed this application accepts. Nothing changes: the
/// caller keeps the last good one.
class FeedRejected implements Exception {
  const FeedRejected(this.reason);

  final String reason;

  @override
  String toString() => 'FeedRejected: $reason';
}

/// The feed in [content] — or [FeedRejected].
///
/// Accepted only when the envelope names a key in [keys], **both** signatures
/// verify under it, the payload is for [appId] (a feed signed for another
/// application of the same publisher is refused), and its `serial` is not below
/// [lastSerial]. The serial only goes up, so an old signed file cannot be
/// served again to bring back a withdrawn post. An equal serial is accepted only
/// as the same feed: when [lastDigest] is given, its payload has to match it.
NewsFeed readFeed(
  Uint8List content, {
  required String appId,
  required Iterable<TrustedKey> keys,
  int? lastSerial,
  String? lastDigest,
}) {
  if (content.length > maxFeedBytes) throw const FeedRejected('too large');
  final Object? decoded;
  try {
    decoded = jsonDecode(utf8.decode(content));
  } on FormatException {
    throw const FeedRejected('not JSON');
  }
  if (decoded is! Map<String, dynamic> || decoded['format'] != feedFormat) {
    throw const FeedRejected('unknown feed format');
  }
  final envelope = decoded;
  // The id is the sender's value, of any type and any depth: printed only once
  // it is known to be a string, and clipped, so a refusal logged for the
  // diagnostic report is not as long as the file.
  final keyId = envelope['key_id'];
  final key = keyId is String
      ? keys.where((k) => k.id == keyId).firstOrNull
      : null;
  if (key == null) {
    throw FeedRejected(
      keyId is String ? 'unknown key ${keyId.clip(40)}' : 'unknown key',
    );
  }
  final payload = envelope['payload'];
  final signatures = envelope['signatures'];
  if (payload is! Map<String, dynamic> || signatures is! Map) {
    throw const FeedRejected('no payload or signatures');
  }

  final Uint8List message;
  final Uint8List edSignature, mlSignature;
  try {
    message = signedMessage(payload);
    edSignature = base64Decode(signatures['ed25519'] as String);
    mlSignature = base64Decode(signatures['ml-dsa-87'] as String);
  } on FormatException {
    throw const FeedRejected('unreadable payload or signature');
  } on ArgumentError {
    throw const FeedRejected('unreadable payload or signature');
  } on TypeError {
    throw const FeedRejected('both signatures are required');
  }
  if (!verifyEd25519(key.ed25519, message, edSignature) ||
      !verifyMlDsa87(key.mlDsa87Key, message, mlSignature)) {
    throw const FeedRejected('signature does not verify');
  }

  if (payload['format'] != feedFormat) {
    throw const FeedRejected('unknown payload format');
  }
  if (payload['app'] != appId) {
    throw FeedRejected('feed is for ${payload['app']}');
  }
  final serial = payload['serial'];
  if (serial is! int || serial < 1) throw const FeedRejected('no serial');
  if (lastSerial != null && serial < lastSerial) {
    throw const FeedRejected('older than the feed already accepted');
  }
  final feed = NewsFeed.fromPayload(payload);
  if (serial == lastSerial && lastDigest != null && feed.digest != lastDigest) {
    throw const FeedRejected(
      'same serial as the feed already accepted, other content',
    );
  }
  return feed;
}

/// pinenacl's `verify` throws on a bad signature instead of returning false, and
/// a forged feed has to be a refusal, not a crash.
bool verifyEd25519(Uint8List publicKey, Uint8List message, Uint8List sig) {
  if (publicKey.length != 32 || sig.length != 64) return false;
  try {
    return ed.VerifyKey(
      publicKey,
    ).verify(signature: ed.Signature(sig), message: message);
  } on Exception {
    return false;
  }
}

bool verifyMlDsa87(Uint8List publicKey, Uint8List message, Uint8List sig) =>
    MlDsa.verify(publicKey, message, sig, mlDsa87);

extension on String {
  String clip(int max) => length <= max ? this : '${substring(0, max)}...';
}
