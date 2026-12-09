import 'dart:convert';
import 'dart:io';
import 'dart:typed_data';

import 'package:app_news_core/app_news_core.dart';
import 'package:app_news_core/src/feed_signature.dart'
    show verifyEd25519, verifyMlDsa87;
import 'package:app_news_core/src/hybrid_key.dart' show mlDsa87;
import 'package:flutter_test/flutter_test.dart';
import 'package:pinenacl/ed25519.dart' as ed;
import 'package:pqcrypto/pqcrypto.dart';

import 'support.dart';

final _key = HybridSigningKey.generate();
final _other = HybridSigningKey.generate();

Uint8List signed([Map<String, Object?>? payload, HybridSigningKey? by]) =>
    encodeEnvelope((by ?? _key).sign(payload ?? payloadJson()));

NewsFeed read(
  Uint8List bytes, {
  int? last,
  List<TrustedKey>? keys,
  String? digest,
}) => readFeed(
  bytes,
  appId: appId,
  keys: keys ?? [_key.publicKey],
  lastSerial: last,
  lastDigest: digest,
);

Matcher rejected(String reason) => throwsA(
  isA<FeedRejected>().having((e) => e.reason, 'reason', contains(reason)),
);

Map<String, dynamic> envelopeOf(Uint8List bytes) =>
    jsonDecode(utf8.decode(bytes)) as Map<String, dynamic>;

Uint8List text(String s) => Uint8List.fromList(utf8.encode(s));

void main() {
  group('a feed that verifies', () {
    test('is read', () {
      expect(read(signed()).serial, 5);
    });

    test('with the spare key, when both keys are trusted', () {
      final feed = read(
        signed(null, _other),
        keys: [_key.publicKey, _other.publicKey],
      );
      expect(feed.serial, 5);
    });

    test('survives the key being written out and read back', () {
      final restored = HybridSigningKey.fromJson(
        jsonDecode(jsonEncode(_key.toJson())) as Map<String, dynamic>,
      );
      expect(restored.publicKey.id, _key.publicKey.id);
      expect(read(encodeEnvelope(restored.sign(payloadJson()))).serial, 5);
    });
  });

  group('is refused when', () {
    test('the key is not one the application trusts', () {
      expect(() => read(signed(null, _other)), rejected('unknown key'));
    });

    test(
      'the key id is a list nested so deep that printing it would overflow',
      () {
        final deep = '[' * 100000 + ']' * 100000;
        expect(
          () => read(text('{"format":1,"key_id":$deep}')),
          rejected('unknown key'),
        );
      },
    );

    test('the key id is not a string at all', () {
      for (final id in <Object?>[
        5,
        true,
        null,
        {'a': 1},
        [1],
      ]) {
        final env = envelopeOf(signed())..['key_id'] = id;
        expect(
          () => read(encodeEnvelope(env)),
          rejected('unknown key'),
          reason: '$id',
        );
      }
    });

    test('the key id is a huge string, and the reason stays short', () {
      final env = envelopeOf(signed())..['key_id'] = 'x' * 100000;
      expect(
        () => read(encodeEnvelope(env)),
        throwsA(
          isA<FeedRejected>().having(
            (e) => e.reason.length,
            'length',
            lessThan(80),
          ),
        ),
      );
    });

    test('the payload was changed after signing', () {
      final env = envelopeOf(signed());
      (env['payload'] as Map)['serial'] = 99;
      expect(() => read(encodeEnvelope(env)), rejected('does not verify'));
    });

    test('the Ed25519 signature is missing', () {
      final env = envelopeOf(signed());
      (env['signatures'] as Map).remove('ed25519');
      expect(() => read(encodeEnvelope(env)), rejected('both signatures'));
    });

    test('the ML-DSA signature is missing', () {
      final env = envelopeOf(signed());
      (env['signatures'] as Map).remove('ml-dsa-87');
      expect(() => read(encodeEnvelope(env)), rejected('both signatures'));
    });

    test('only the Ed25519 signature is forged', () {
      final env = envelopeOf(signed());
      final stranger = envelopeOf(signed(null, _other));
      (env['signatures'] as Map)['ed25519'] =
          (stranger['signatures'] as Map)['ed25519'];
      expect(() => read(encodeEnvelope(env)), rejected('does not verify'));
    });

    test('only the ML-DSA signature is forged', () {
      final env = envelopeOf(signed());
      final stranger = envelopeOf(signed(null, _other));
      (env['signatures'] as Map)['ml-dsa-87'] =
          (stranger['signatures'] as Map)['ml-dsa-87'];
      expect(() => read(encodeEnvelope(env)), rejected('does not verify'));
    });

    test('a signature is the wrong length', () {
      final env = envelopeOf(signed());
      final sigs = env['signatures'] as Map;
      sigs['ed25519'] = base64Encode(
        base64Decode(sigs['ed25519'] as String).sublist(1),
      );
      expect(() => read(encodeEnvelope(env)), rejected('does not verify'));
    });

    test('a signature is not base64', () {
      final env = envelopeOf(signed());
      (env['signatures'] as Map)['ed25519'] = '***';
      expect(() => read(encodeEnvelope(env)), rejected('unreadable'));
    });

    test('both signatures were made without the domain prefix', () {
      final payload = payloadJson();
      final bare = canonicalJson(payload);
      final edSig = ed.SigningKey.fromSeed(
        _key.ed25519Seed,
      ).sign(bare).signature.asTypedList;
      final env = {
        'format': 1,
        'key_id': _key.publicKey.id,
        'signatures': {
          'ed25519': base64Encode(edSig),
          'ml-dsa-87': base64Encode(
            MlDsa.sign(_key.mlDsa87Secret, bare, mlDsa87),
          ),
        },
        'payload': payload,
      };
      expect(() => read(encodeEnvelope(env)), rejected('does not verify'));
    });

    test('the payload holds a float, which has no canonical form', () {
      final changed = utf8
          .decode(signed())
          .replaceFirst('"serial":5', '"serial":5.0');
      expect(() => read(text(changed)), rejected('unreadable'));
    });

    test('the payload is nested so deep it would overflow the stack', () {
      final deep = '[' * 200000 + ']' * 200000;
      final env =
          '{"format":1,"key_id":"${_key.publicKey.id}",'
          '"signatures":{"ed25519":"AA==","ml-dsa-87":"AA=="},'
          '"payload":{"x":$deep}}';
      expect(() => read(text(env)), rejected('unreadable'));
    });

    test('it is signed for another application', () {
      expect(
        () => read(signed(payloadJson(app: 'app.other'))),
        rejected('feed is for app.other'),
      );
    });

    test('the file is not JSON, empty, or not an object', () {
      expect(() => read(text('garbage')), rejected('not JSON'));
      expect(() => read(Uint8List(0)), rejected('not JSON'));
      expect(() => read(text('[1]')), rejected('unknown feed format'));
    });

    test('the file is over the size limit', () {
      expect(() => read(Uint8List(maxFeedBytes + 1)), rejected('too large'));
    });

    test('a format is one we do not know', () {
      final env = envelopeOf(signed())..['format'] = 2;
      expect(() => read(encodeEnvelope(env)), rejected('unknown feed format'));
      final inner = payloadJson()..['format'] = 2;
      expect(() => read(signed(inner)), rejected('unknown payload format'));
    });
  });

  group('the serial', () {
    test('may not go down', () {
      expect(
        () => read(signed(payloadJson(serial: 4)), last: 5),
        rejected('older'),
      );
    });

    test('may stay the same: that is the same file', () {
      expect(read(signed(payloadJson(serial: 5)), last: 5).serial, 5);
    });

    test('may go up, and is not checked on the first read', () {
      expect(read(signed(payloadJson(serial: 9)), last: 5).serial, 9);
      expect(read(signed(payloadJson(serial: 1))).serial, 1);
    });

    test('may repeat for the same feed, though every signature is new', () {
      final first = read(signed(payloadJson(serial: 5)));
      final again = signed(payloadJson(serial: 5));
      expect(read(again, last: 5, digest: first.digest).digest, first.digest);
    });

    test('may not repeat for other content', () {
      final first = read(signed(payloadJson(serial: 5)));
      final other = signed(payloadJson(serial: 5, posts: [postJson()]));
      expect(
        () => read(other, last: 5, digest: first.digest),
        rejected('same serial'),
      );
    });

    test('may carry other content once it is higher', () {
      final first = read(signed(payloadJson(serial: 5)));
      final next = signed(payloadJson(serial: 6, posts: [postJson()]));
      expect(read(next, last: 5, digest: first.digest).serial, 6);
    });

    test('is not compared by content when no digest is known', () {
      expect(
        read(
          signed(payloadJson(serial: 5, posts: [postJson()])),
          last: 5,
        ).serial,
        5,
      );
    });

    test('must be a positive integer', () {
      for (final bad in <Object?>[0, -1, '5', true, null]) {
        expect(
          () => read(signed(payloadJson(serial: bad))),
          rejected('no serial'),
          reason: '$bad',
        );
      }
    });
  });

  group('TrustedKey', () {
    test('has a 16 hex id that follows the keys', () {
      expect(_key.publicKey.id, matches(RegExp(r'^[0-9a-f]{16}$')));
      expect(_key.publicKey.id, isNot(_other.publicKey.id));
    });

    test('refuses a key of the wrong size', () {
      expect(
        () =>
            TrustedKey(ed25519: Uint8List(31), mlDsa87Key: _key.mlDsa87Public),
        throwsArgumentError,
      );
      expect(
        () => TrustedKey(ed25519: Uint8List(32), mlDsa87Key: Uint8List(10)),
        throwsArgumentError,
      );
    });
  });

  group('ML-DSA-87 against signatures OpenSSL 3.6.5 made', () {
    final v =
        jsonDecode(
              File('test/fixtures/openssl_mldsa87.json').readAsStringSync(),
            )
            as Map<String, dynamic>;
    final pk = base64Decode(v['public_key'] as String);

    for (final vector in v['vectors'] as List) {
      final name = (vector as Map)['name'] as String;
      final message = base64Decode(vector['message'] as String);
      final sig = base64Decode(vector['signature'] as String);
      final context = vector['context'] != null;

      test(name, () {
        // A signature made under a context is for that context only; ours
        // verifies with none, so it has to be refused.
        expect(verifyMlDsa87(pk, message, sig), !context);
      });

      if (!context) {
        test('$name: refused for another message or a flipped bit', () {
          expect(
            verifyMlDsa87(pk, Uint8List.fromList([...message, 0]), sig),
            isFalse,
          );
          expect(
            verifyMlDsa87(pk, message, Uint8List.fromList(sig)..[100] ^= 1),
            isFalse,
          );
        });
      }
    }
  });

  test('Ed25519 refuses a short key or signature without throwing', () {
    expect(verifyEd25519(Uint8List(31), Uint8List(1), Uint8List(64)), isFalse);
    expect(verifyEd25519(Uint8List(32), Uint8List(1), Uint8List(63)), isFalse);
  });
}
