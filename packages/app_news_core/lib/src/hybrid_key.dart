import 'dart:convert';
import 'dart:typed_data';

import 'package:crypto/crypto.dart' as crypto;
import 'package:pinenacl/ed25519.dart' as ed;
import 'package:pqcrypto/pqcrypto.dart';

import 'canonical_json.dart';

final mlDsa87 = DilithiumParams.get(DilithiumParameter.mlDsa87);

const feedFormat = 1;

/// Prefixed to the canonical payload before either algorithm signs it, so a
/// signature made for a feed can never be replayed as one over other data under
/// the same keys.
const _domain = 'doyouhost-news-v1\n';

/// What both signatures cover.
Uint8List signedMessage(Object? payload) =>
    Uint8List.fromList([...utf8.encode(_domain), ...canonicalJson(payload)]);

/// The public half of a signer: an Ed25519 key and an ML-DSA-87 key, which only
/// count together — a feed is accepted when **both** signatures verify, so
/// breaking one algorithm forges nothing.
class TrustedKey {
  TrustedKey({required this.ed25519, required this.mlDsa87Key}) {
    if (ed25519.length != 32) {
      throw ArgumentError.value(ed25519.length, 'ed25519', 'must be 32 bytes');
    }
    if (mlDsa87Key.length != mlDsa87.publicKeyBytes) {
      throw ArgumentError.value(
        mlDsa87Key.length,
        'mlDsa87Key',
        'must be ${mlDsa87.publicKeyBytes} bytes',
      );
    }
  }

  factory TrustedKey.fromBase64({
    required String ed25519,
    required String mlDsa87Key,
  }) => TrustedKey(
    ed25519: base64Decode(ed25519),
    mlDsa87Key: base64Decode(mlDsa87Key),
  );

  final Uint8List ed25519;
  final Uint8List mlDsa87Key;

  /// First 16 hex of SHA-256 over both keys: the `key_id` a feed names, so the
  /// application finds the key without trying them all and a rotation shows up
  /// as a new id.
  String get id => crypto.sha256
      .convert([...ed25519, ...mlDsa87Key])
      .toString()
      .substring(0, 16);
}

/// The secret half, for the publisher and for tests. The application never
/// holds one.
class HybridSigningKey {
  HybridSigningKey({
    required this.ed25519Seed,
    required this.mlDsa87Public,
    required this.mlDsa87Secret,
  });

  factory HybridSigningKey.generate() {
    final (pk, sk) = MlDsa.generateKeyPair(mlDsa87);
    return HybridSigningKey(
      ed25519Seed: Uint8List.fromList(
        ed.SigningKey.generate().seed.asTypedList,
      ),
      mlDsa87Public: pk,
      mlDsa87Secret: sk,
    );
  }

  factory HybridSigningKey.fromJson(Map<String, dynamic> json) =>
      HybridSigningKey(
        ed25519Seed: base64Decode(json['ed25519_seed'] as String),
        mlDsa87Public: base64Decode(json['ml_dsa_87_public'] as String),
        mlDsa87Secret: base64Decode(json['ml_dsa_87_secret'] as String),
      );

  Map<String, String> toJson() => {
    'ed25519_seed': base64Encode(ed25519Seed),
    'ml_dsa_87_public': base64Encode(mlDsa87Public),
    'ml_dsa_87_secret': base64Encode(mlDsa87Secret),
  };

  final Uint8List ed25519Seed;
  final Uint8List mlDsa87Public;
  final Uint8List mlDsa87Secret;

  TrustedKey get publicKey => TrustedKey(
    ed25519: Uint8List.fromList(
      ed.SigningKey.fromSeed(ed25519Seed).verifyKey.asTypedList,
    ),
    mlDsa87Key: mlDsa87Public,
  );

  /// The envelope a feed file holds: [payload] and both signatures over it.
  Map<String, Object?> sign(Map<String, Object?> payload) {
    final message = signedMessage(payload);
    final edSignature = ed.SigningKey.fromSeed(
      ed25519Seed,
    ).sign(message).signature.asTypedList;
    return {
      'format': feedFormat,
      'key_id': publicKey.id,
      'signatures': {
        'ed25519': base64Encode(edSignature),
        'ml-dsa-87': base64Encode(MlDsa.sign(mlDsa87Secret, message, mlDsa87)),
      },
      'payload': payload,
    };
  }
}
