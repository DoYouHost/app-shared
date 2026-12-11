import 'package:app_usage/app_usage.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  final monday = DateTime(2026, 12, 7, 9);
  final tuesday = DateTime(2026, 12, 8, 9);

  group('isValidId', () {
    test('accepts a screen id', () {
      expect(UsageLedger.isValidId('screen:/orders/:id/edit'), isTrue);
    });

    test('refuses empty, a space, a query string and a name', () {
      expect(UsageLedger.isValidId(''), isFalse);
      expect(UsageLedger.isValidId('screen:/a b'), isFalse);
      expect(UsageLedger.isValidId('screen:/x?model=P1S'), isFalse);
      expect(UsageLedger.isValidId('Kitchen printer'), isFalse);
    });

    test('a server is numbers, never a name or an address', () {
      expect(UsageLedger.isValidId('server:1.3.3'), isTrue);
      expect(UsageLedger.isValidId('server:1.2.5.1'), isTrue);
      expect(UsageLedger.isValidId('server:'), isFalse);
      expect(UsageLedger.isValidId('server:home.example.com'), isFalse);
      expect(UsageLedger.isValidId('server:my-printer-farm'), isFalse);
      expect(UsageLedger.isValidId('server:192.168.1.50:8000'), isFalse);
      expect(UsageLedger.isValidId('server:1'), isFalse);
    });

    test(
      'a fork names its family before the numbers, and nothing else does',
      () {
        expect(UsageLedger.isValidId('server:printbuddy:0.2.5.7'), isTrue);
        expect(UsageLedger.isValidId('server:abc:1.2.3'), isTrue);
        expect(
          UsageLedger.isValidId('server:ab:1.2.3'),
          isFalse,
          reason: 'short',
        );
        expect(
          UsageLedger.isValidId('server:${'a' * 17}:1.2.3'),
          isFalse,
          reason: 'long',
        );
        expect(UsageLedger.isValidId('server:Printbuddy:1.2.3'), isFalse);
        expect(UsageLedger.isValidId('server:print-buddy:1.2.3'), isFalse);
        expect(UsageLedger.isValidId('server:print1:1.2.3'), isFalse);
        expect(UsageLedger.isValidId('server:printbuddy:'), isFalse);
        expect(UsageLedger.isValidId('server:printbuddy:1'), isFalse);
        expect(
          UsageLedger.isValidId('server:printbuddy:home.example.com'),
          isFalse,
        );
        expect(UsageLedger.isValidId('server:a.b:1.2.3'), isFalse);
        expect(
          UsageLedger.isValidId('server:printbuddy:printbuddy:1.2.3'),
          isFalse,
        );
        expect(UsageLedger.isValidId('server:192.168.1.50:8000'), isFalse);
      },
    );

    test('an action, a screen and a tap have the shape of their kind', () {
      expect(UsageLedger.isValidId('action:POST:/queue/:id/start'), isTrue);
      expect(UsageLedger.isValidId('action:POST:'), isFalse);
      expect(UsageLedger.isValidId('action:post:/queue'), isFalse);
      expect(UsageLedger.isValidId('screen:/queue'), isTrue);
      expect(UsageLedger.isValidId('screen:queue'), isFalse);
      expect(UsageLedger.isValidId('tap:queue.add'), isTrue);
      expect(UsageLedger.isValidId('tap:'), isFalse);
    });

    test('limit 60 chars, limit+1 refused', () {
      expect(UsageLedger.isValidId('a' * 60), isTrue);
      expect(UsageLedger.isValidId('a' * 61), isFalse);
    });
  });

  group('mark', () {
    test('a repeat the same day changes nothing', () {
      final ledger = UsageLedger.empty();
      expect(ledger.mark('screen:/queue', monday), isTrue);
      expect(ledger.mark('screen:/queue', monday), isFalse);
    });

    test('an invalid id is refused and leaves the ledger empty', () {
      final ledger = UsageLedger.empty();
      expect(ledger.mark('has space', monday), isFalse);
      expect(ledger.isEmpty, isTrue);
    });

    test('stops at the per-day ceiling, one past it is refused', () {
      final ledger = UsageLedger.empty();
      for (var i = 0; i < UsageLedger.maxIdsPerDay; i++) {
        expect(ledger.mark('id$i', monday), isTrue);
      }
      expect(ledger.mark('one_more', monday), isFalse);
    });

    test('keeps at most maxDays days, dropping the oldest', () {
      final ledger = UsageLedger.empty();
      for (var d = 0; d <= UsageLedger.maxDays; d++) {
        ledger.mark('a', DateTime(2026, 11, 1 + d, 9));
      }
      final days = ledger.finishedDays(DateTime(2026, 12, 31));
      expect(days, hasLength(UsageLedger.maxDays));
      expect(days.first.day, '2026-11-02');
    });
  });

  group('finishedDays', () {
    test("today's set is not finished, yesterday's is, sorted", () {
      final ledger = UsageLedger.empty()
        ..mark('screen:/stats', monday)
        ..mark('screen:/queue', monday)
        ..mark('screen:/today', tuesday);

      final finished = ledger.finishedDays(tuesday);

      expect(finished, hasLength(1));
      expect(finished.single.day, '2026-12-07');
      expect(finished.single.ids, ['screen:/queue', 'screen:/stats']);
    });

    test('the day changes at local midnight, not at the hour of the call', () {
      final ledger = UsageLedger.empty()
        ..mark('a', DateTime(2026, 12, 7, 23, 59));
      expect(ledger.finishedDays(DateTime(2026, 12, 7, 23, 59)), isEmpty);
      expect(ledger.finishedDays(DateTime(2026, 12, 8, 0, 0)), hasLength(1));
    });

    test('drop forgets the day', () {
      final ledger = UsageLedger.empty()..mark('a', monday);
      ledger.drop('2026-12-07');
      expect(ledger.isEmpty, isTrue);
    });
  });

  group('persistence', () {
    test('round trips', () {
      final ledger = UsageLedger.empty()
        ..mark('screen:/b', monday)
        ..mark('screen:/a', monday);
      final back = UsageLedger.fromJson(ledger.toJson());
      expect(back.finishedDays(tuesday).single.ids, ['screen:/a', 'screen:/b']);
    });

    test('garbage, wrong types and invalid ids read as what is left', () {
      expect(UsageLedger.decode(null).isEmpty, isTrue);
      expect(UsageLedger.decode('not json').isEmpty, isTrue);
      expect(UsageLedger.decode('[1,2]').isEmpty, isTrue);
      final ledger = UsageLedger.decode(
        '{"2026-12-07":["ok","has space",3],"2026-12-06":"x","bad":null}',
      );
      expect(ledger.finishedDays(tuesday).single.ids, ['ok']);
    });
  });
}
