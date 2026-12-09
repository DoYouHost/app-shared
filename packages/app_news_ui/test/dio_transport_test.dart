import 'dart:async';
import 'dart:convert';
import 'dart:io';

import 'package:app_news_core/app_news_core.dart';
import 'package:app_news_ui/app_news_ui.dart';
import 'package:flutter_test/flutter_test.dart';

/// A real server on the loopback: the point of the transport is what happens on
/// the wire, and a mock adapter would only repeat what the code believes.
class Server {
  late final HttpServer http;
  final seen = <HttpRequest>[];
  bool stopped = false;
  final headers = <String, String>{};
  Future<void> Function(HttpRequest)? handler;

  Future<void> start() async {
    http = await HttpServer.bind(InternetAddress.loopbackIPv4, 0);
    http.listen((r) async {
      seen.add(r);
      headers.addAll({
        'user-agent': r.headers.value('user-agent') ?? '',
        'if-none-match': r.headers.value('if-none-match') ?? '',
      });
      try {
        await handler!(r);
      } catch (_) {
        // The client hung up on purpose; nothing to report.
      }
    });
  }

  Uri get uri => Uri.parse('http://127.0.0.1:${http.port}/feed.json');
  Future<void> stop() {
    stopped = true;
    return http.close(force: true);
  }
}

void main() {
  late Server server;
  late DioNewsTransport transport;

  setUp(() async {
    server = Server();
    await server.start();
    transport = DioNewsTransport(
      userAgent: 'test-app/1.0',
      allowPlainHttp: true,
      timeout: const Duration(seconds: 5),
    );
  });
  tearDown(() => server.stop());

  test('a 200 gives the bytes and the validator', () async {
    server.handler = (r) async {
      r.response
        ..headers.set('etag', '"e1"')
        ..write('hello');
      await r.response.close();
    };
    final r = await transport(server.uri, maxBytes: 100);
    expect(r.status, 200);
    expect(utf8.decode(r.body!), 'hello');
    expect(r.etag, '"e1"');
  });

  test(
    'it names the application and sends the validator it was given',
    () async {
      server.handler = (r) async => r.response.close();
      await transport(server.uri, etag: '"abc"', maxBytes: 100);
      expect(server.headers['user-agent'], 'test-app/1.0');
      expect(server.headers['if-none-match'], '"abc"');
      server.headers.clear();
      await transport(server.uri, maxBytes: 100);
      expect(
        server.headers['if-none-match'],
        '',
        reason: 'none when none is held',
      );
    },
  );

  test('a 304 and a 404 are answers, not exceptions', () async {
    server.handler = (r) async {
      r.response.statusCode = 304;
      await r.response.close();
    };
    expect((await transport(server.uri, maxBytes: 100)).status, 304);
    server.handler = (r) async {
      r.response
        ..statusCode = 404
        ..write('nothing here');
      await r.response.close();
    };
    final r = await transport(server.uri, maxBytes: 100);
    expect((r.status, r.body), (404, null));
  });

  test('a host that says it is too big is not read at all', () async {
    server.handler = (r) async {
      r.response.contentLength = 5000000;
      r.response.add(List.filled(100, 0));
      await r.response.flush();
      await Completer<void>().future.timeout(
        const Duration(seconds: 3),
        onTimeout: () {},
      );
      await r.response.close();
    };
    final started = DateTime.now();
    await expectLater(
      transport(server.uri, maxBytes: 1000),
      throwsA(isA<TransportException>()),
    );
    expect(
      DateTime.now().difference(started),
      lessThan(const Duration(seconds: 2)),
      reason: 'refused on the header, without waiting for the body',
    );
  });

  test('a host that lies about its size is cut off while reading', () async {
    // No Content-Length: chunked and endless. Only the ceiling can stop it.
    server.handler = (r) async {
      r.response.headers.chunkedTransferEncoding = true;
      while (!server.stopped) {
        r.response.add(List.filled(4096, 65));
        await r.response.flush();
        // Back to the event loop, or the client's cancel is never seen.
        await Future<void>.delayed(Duration.zero);
      }
    };
    final started = DateTime.now();
    await expectLater(
      transport(server.uri, maxBytes: 20000),
      throwsA(
        isA<TransportException>().having(
          (e) => e.message,
          'message',
          contains('larger'),
        ),
      ),
    );
    expect(
      DateTime.now().difference(started),
      lessThan(const Duration(seconds: 3)),
      reason: 'it gave up at the ceiling and did not wait for an end',
    );
  });

  test('a body at the ceiling is accepted, one byte over is not', () async {
    server.handler = (r) async {
      r.response.headers.chunkedTransferEncoding = true;
      r.response.add(List.filled(1000, 66));
      await r.response.close();
    };
    expect((await transport(server.uri, maxBytes: 1000)).body, hasLength(1000));
    await expectLater(
      transport(server.uri, maxBytes: 999),
      throwsA(isA<TransportException>()),
    );
  });

  test('a compressed body that expands past the ceiling is stopped', () async {
    final bomb = gzip.encode(List.filled(20 * 1024 * 1024, 0));
    expect(bomb.length, lessThan(100 * 1024), reason: 'small on the wire');
    server.handler = (r) async {
      r.response.headers.set('content-encoding', 'gzip');
      r.response.add(bomb);
      await r.response.close();
    };
    await expectLater(
      transport(server.uri, maxBytes: 50000),
      throwsA(isA<TransportException>()),
    );
  });

  test('a redirect is a refusal, and is not followed', () async {
    var followed = false;
    server.handler = (r) async {
      if (r.uri.path == '/elsewhere') {
        followed = true;
        r.response.write('x');
      } else {
        r.response
          ..statusCode = 302
          ..headers.set('location', '/elsewhere');
      }
      await r.response.close();
    };
    final r = await transport(server.uri, maxBytes: 100);
    expect(r.status, 302);
    expect(followed, isFalse);
  });

  test('plain http is refused unless a test allows it', () async {
    final real = DioNewsTransport(userAgent: 'x');
    await expectLater(
      real(server.uri, maxBytes: 100),
      throwsA(isA<TransportException>()),
    );
    expect(server.seen, isEmpty, reason: 'nothing was sent');
  });

  test('a host that is down is a TransportException, not a crash', () async {
    final uri = server.uri;
    await server.stop();
    await expectLater(
      transport(uri, maxBytes: 100),
      throwsA(isA<TransportException>()),
    );
    server = Server()
      ..http = await HttpServer.bind(InternetAddress.loopbackIPv4, 0);
  });

  test('a host that stalls is timed out', () async {
    server.handler = (r) async {
      r.response.headers.chunkedTransferEncoding = true;
      r.response.add([65]);
      await r.response.flush();
      await Future<void>.delayed(const Duration(seconds: 6));
      await r.response.close();
    };
    final slow = DioNewsTransport(
      userAgent: 'x',
      allowPlainHttp: true,
      timeout: const Duration(milliseconds: 800),
    );
    await expectLater(
      slow(server.uri, maxBytes: 100),
      throwsA(isA<TransportException>()),
    );
  });

  group('what a hostile or broken host does mid-way', () {
    // Whether the connection is really closed, as the server's own count of them
    // says: a client that only stops listening leaves it open and Dio drains it.
    Future<bool> closedByClient() async {
      for (var i = 0; i < 50; i++) {
        if (server.http.connectionsInfo().total == 0) return true;
        await Future<void>.delayed(const Duration(milliseconds: 100));
      }
      return false;
    }

    Future<void> endlessBody(
      HttpRequest r, {
      int status = 200,
      int? declared,
    }) async {
      r.response.statusCode = status;
      if (declared != null) {
        r.response.contentLength = declared;
      } else {
        r.response.headers.chunkedTransferEncoding = true;
      }
      try {
        while (!server.stopped) {
          r.response.add(List.filled(8192, 65));
          await r.response.flush();
          await Future<void>.delayed(Duration.zero);
        }
      } catch (_) {
        // the write failed because the client is gone
      }
    }

    test('a body that passed the ceiling is not left downloading', () async {
      server.handler = endlessBody;
      await expectLater(
        transport(server.uri, maxBytes: 20000),
        throwsA(isA<TransportException>()),
      );
      expect(await closedByClient(), isTrue);
    });

    test('nor is one that was declared too big', () async {
      server.handler = (r) => endlessBody(r, declared: 500 * 1024 * 1024);
      await expectLater(
        transport(server.uri, maxBytes: 1000),
        throwsA(isA<TransportException>()),
      );
      expect(await closedByClient(), isTrue);
    });

    test('nor the body of an answer that is not a 200', () async {
      server.handler = (r) => endlessBody(r, status: 404);
      expect((await transport(server.uri, maxBytes: 1000)).status, 404);
      expect(await closedByClient(), isTrue);
    });

    test(
      'a body cut short of its declared length is a TransportException',
      () async {
        server.handler = (r) async {
          r.response.contentLength = 5000;
          r.response.add(List.filled(100, 65));
          await r.response.flush();
          final socket = await r.response.detachSocket(writeHeaders: false);
          socket.destroy();
        };
        await expectLater(
          transport(server.uri, maxBytes: 100000),
          throwsA(isA<TransportException>()),
        );
      },
    );

    test(
      'a connection reset in the middle of the body is a TransportException',
      () async {
        server.handler = (r) async {
          r.response.headers.chunkedTransferEncoding = true;
          r.response.add(List.filled(100, 65));
          await r.response.flush();
          final socket = await r.response.detachSocket(writeHeaders: false);
          socket.destroy();
        };
        await expectLater(
          transport(server.uri, maxBytes: 100000),
          throwsA(isA<TransportException>()),
        );
      },
    );

    test('a corrupt compressed body is a TransportException', () async {
      server.handler = (r) async {
        r.response.headers.set('content-encoding', 'gzip');
        r.response.add([
          0x1f,
          0x8b,
          8,
          0,
          1,
          2,
          3,
          4,
          5,
          6,
          7,
          8,
          9,
          10,
          11,
          12,
        ]);
        await r.response.close();
      };
      await expectLater(
        transport(server.uri, maxBytes: 100000),
        throwsA(isA<TransportException>()),
      );
    });

    test('a slow but steady download is not cut off by the timeout', () async {
      // 8 chunks 250 ms apart: two seconds in all, against a timeout of 800 ms.
      // The timeout is the gap between chunks, not the length of the download.
      // (Chunks of 16 KiB: dart:io's server holds smaller ones back.)
      server.handler = (r) async {
        r.response.headers.chunkedTransferEncoding = true;
        for (var i = 0; i < 8; i++) {
          r.response.add(List.filled(16384, 65));
          await r.response.flush();
          await Future<void>.delayed(const Duration(milliseconds: 250));
        }
        await r.response.close();
      };
      final patient = DioNewsTransport(
        userAgent: 'x',
        allowPlainHttp: true,
        timeout: const Duration(milliseconds: 800),
      );
      final r = await patient(server.uri, maxBytes: 200000);
      expect(r.body, hasLength(8 * 16384));
    });

    test('progress is the running total, ending at the whole body', () async {
      server.handler = (r) async {
        r.response.headers.chunkedTransferEncoding = true;
        for (var i = 0; i < 4; i++) {
          r.response.add(List.filled(16384, 65));
          await r.response.flush();
          await Future<void>.delayed(const Duration(milliseconds: 30));
        }
        await r.response.close();
      };
      final seen = <int>[];
      final r = await transport(
        server.uri,
        maxBytes: 200000,
        onProgress: seen.add,
      );
      expect(seen, isNotEmpty);
      expect(seen, orderedEquals([...seen]..sort()), reason: 'never goes back');
      expect(seen.last, r.body!.length);
      expect(r.body, hasLength(4 * 16384));
    });

    test(
      'a Cancel while the body arrives stops it and closes the socket',
      () async {
        server.handler = endlessBody;
        final cancel = NewsCancel();
        var received = 0;
        final run = transport(
          server.uri,
          maxBytes: 1 << 30,
          cancel: cancel,
          onProgress: (n) {
            received = n;
            if (n > 50000) cancel.cancel();
          },
        );
        await expectLater(
          run,
          throwsA(
            isA<TransportException>().having(
              (e) => e.message,
              'message',
              'cancelled',
            ),
          ),
        );
        expect(received, greaterThan(50000));
        expect(await closedByClient(), isTrue);
      },
    );

    test(
      'a Cancel while the host has not yet answered stops the wait',
      () async {
        final quiet = await ServerSocket.bind(InternetAddress.loopbackIPv4, 0);
        final held = <Socket>[];
        quiet.listen(held.add);
        final cancel = NewsCancel();
        final run = transport(
          Uri.parse('http://127.0.0.1:${quiet.port}/x'),
          maxBytes: 100,
          cancel: cancel,
        );
        await Future<void>.delayed(const Duration(milliseconds: 200));
        cancel.cancel();
        await expectLater(run, throwsA(isA<TransportException>()));
        for (final s in held) {
          s.destroy();
        }
        await quiet.close();
      },
    );

    test('already cancelled: nothing is sent', () async {
      final cancel = NewsCancel()..cancel();
      await expectLater(
        transport(server.uri, maxBytes: 100, cancel: cancel),
        throwsA(isA<TransportException>()),
      );
      expect(server.seen, isEmpty);
    });

    test('two ETag headers are not a crash', () async {
      server.handler = (r) async {
        r.response.headers.add('etag', '"a"');
        r.response.headers.add('etag', '"b"');
        r.response.write('ok');
        await r.response.close();
      };
      final r = await transport(server.uri, maxBytes: 100);
      expect(r.status, 200);
      expect(utf8.decode(r.body!), 'ok');
    });

    test('a host that accepts and never answers is timed out', () async {
      final quiet = await ServerSocket.bind(InternetAddress.loopbackIPv4, 0);
      final held = <Socket>[];
      quiet.listen(held.add);
      final impatient = DioNewsTransport(
        userAgent: 'x',
        allowPlainHttp: true,
        timeout: const Duration(milliseconds: 700),
      );
      final started = DateTime.now();
      await expectLater(
        impatient(
          Uri.parse('http://127.0.0.1:${quiet.port}/feed.json'),
          maxBytes: 100,
        ),
        throwsA(isA<TransportException>()),
      );
      expect(
        DateTime.now().difference(started),
        lessThan(const Duration(seconds: 3)),
      );
      for (final s in held) {
        s.destroy();
      }
      await quiet.close();
    });
  });

  test('it works as the transport of a NewsClient', () async {
    // Not a signed feed: the point is that the client takes the function and
    // reports a refusal from the host as a failure, not a crash.
    server.handler = (r) async {
      r.response.write('not a feed');
      await r.response.close();
    };
    final client = NewsClient(
      appId: 'x',
      keys: const [],
      bases: [Uri.parse('http://127.0.0.1:${server.http.port}')],
      transport: transport.call,
      store: MemoryNewsStateStore(),
      now: DateTime.now,
    );
    final r = await client.refresh();
    expect(r.outcome, NewsRefreshOutcome.failed);
    expect(r.failures.single, contains('not JSON'));
  });
}
