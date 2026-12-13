import 'package:flutter_test/flutter_test.dart';
import 'package:uparjon/core/utils/server_time.dart';

void main() {
  // `DateTime ==` also compares the UTC flag, so moments are compared with
  // `isAtSameMomentAs`.
  void expectMoment(DateTime? actual, DateTime expected) {
    expect(actual, isNotNull);
    expect(actual!.isUtc, isFalse, reason: 'returned in local time');
    expect(actual.isAtSameMomentAs(expected), isTrue, reason: '$actual');
  }

  // No offset means UTC (mobile API doc §7, corrected 2026-11-19).
  test('a zone-less timestamp is read as UTC', () {
    expectMoment(
      ServerTime.parse('2026-11-11T14:30:00.554528'),
      DateTime.utc(2026, 11, 11, 14, 30, 0, 554, 528),
    );
  });

  test('a timestamp with a zone keeps it', () {
    expectMoment(
      ServerTime.parse('2026-10-02T00:45:27+06:00'),
      DateTime.utc(2026, 10, 1, 18, 45, 27),
    );
    expectMoment(
      ServerTime.parse('2026-10-01T18:45:27Z'),
      DateTime.utc(2026, 10, 1, 18, 45, 27),
    );
  });

  // A Bangladesh calendar day: the same date wherever the device is, never
  // shifted by a zone.
  test('a date without a time keeps its calendar day', () {
    final day = ServerTime.parse('2026-11-19');
    expect(day, DateTime(2026, 11, 19));
    expect(day!.isUtc, isFalse);
  });

  test('blank or malformed values are null', () {
    expect(ServerTime.parse(null), isNull);
    expect(ServerTime.parse(''), isNull);
    expect(ServerTime.parse('N/A'), isNull);
  });
}
