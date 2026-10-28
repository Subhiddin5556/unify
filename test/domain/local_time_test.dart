import 'package:flutter_test/flutter_test.dart';
import 'package:unify/domain/local_time.dart';

void main() {
  group('LocalTime.tryParse', () {
    test('accepts the formats a timetable is actually written in', () {
      expect(LocalTime.tryParse('08:00'), const LocalTime(8, 0));
      expect(LocalTime.tryParse('8:00'), const LocalTime(8, 0));
      expect(LocalTime.tryParse('8.00'), const LocalTime(8, 0));
      expect(LocalTime.tryParse('08.00'), const LocalTime(8, 0));
      expect(LocalTime.tryParse(' 14:30 '), const LocalTime(14, 30));
      // Spreadsheets love exporting seconds.
      expect(LocalTime.tryParse('09:20:00'), const LocalTime(9, 20));
      expect(LocalTime.tryParse('23:59'), const LocalTime(23, 59));
      expect(LocalTime.tryParse('00:00'), const LocalTime(0, 0));
    });

    test('rejects nonsense rather than guessing', () {
      expect(LocalTime.tryParse(''), isNull);
      expect(LocalTime.tryParse('noon'), isNull);
      expect(LocalTime.tryParse('24:00'), isNull);
      expect(LocalTime.tryParse('08:60'), isNull);
      expect(LocalTime.tryParse('8'), isNull);
      expect(LocalTime.tryParse('8:0'), isNull);
      expect(LocalTime.tryParse('0800'), isNull);
    });
  });

  test('formats as a zero-padded 24-hour time', () {
    expect(const LocalTime(8, 0).format(), '08:00');
    expect(const LocalTime(14, 5).format(), '14:05');
    expect(const LocalTime(0, 0).format(), '00:00');
  });

  test('orders and compares by wall-clock position', () {
    const LocalTime early = LocalTime(8, 0);
    const LocalTime late = LocalTime(14, 30);

    expect(early < late, isTrue);
    expect(late > early, isTrue);
    expect(early <= const LocalTime(8, 0), isTrue);
    expect(early >= const LocalTime(8, 0), isTrue);
    expect(<LocalTime>[late, early]..sort(), <LocalTime>[early, late]);
    expect(minutesBetween(early, late), 390);
  });

  test('equality is by value, so lessons can be compared', () {
    expect(const LocalTime(9, 30), const LocalTime(9, 30));
    expect(const LocalTime(9, 30).hashCode, const LocalTime(9, 30).hashCode);
    expect(const LocalTime(9, 30), isNot(const LocalTime(9, 31)));
  });

  test('fromMinutes and plusMinutes wrap within the day', () {
    expect(LocalTime.fromMinutes(0), const LocalTime(0, 0));
    expect(LocalTime.fromMinutes(570), const LocalTime(9, 30));
    expect(const LocalTime(23, 50).plusMinutes(20), const LocalTime(0, 10));
  });

  test('onDate keeps the calendar day and drops nothing', () {
    final DateTime result = const LocalTime(
      10,
      30,
    ).onDate(DateTime(2026, 10, 2));
    expect(result, DateTime(2026, 10, 2, 10, 30));
  });
}
