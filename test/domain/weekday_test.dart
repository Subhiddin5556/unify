import 'package:flutter_test/flutter_test.dart';
import 'package:unify/domain/weekday.dart';

void main() {
  test('parses full names, short names and numbers, in any case', () {
    expect(Weekday.tryParse('Monday'), DateTime.monday);
    expect(Weekday.tryParse('monday'), DateTime.monday);
    expect(Weekday.tryParse('MONDAY'), DateTime.monday);
    expect(Weekday.tryParse('Mon'), DateTime.monday);
    expect(Weekday.tryParse(' sat '), DateTime.saturday);
    expect(Weekday.tryParse('Sunday'), DateTime.sunday);
    expect(Weekday.tryParse('1'), DateTime.monday);
    expect(Weekday.tryParse('6'), DateTime.saturday);
    expect(Weekday.tryParse('7'), DateTime.sunday);
  });

  test('rejects anything it cannot be sure about', () {
    expect(Weekday.tryParse(''), isNull);
    expect(Weekday.tryParse('0'), isNull);
    expect(Weekday.tryParse('8'), isNull);
    expect(Weekday.tryParse('Mo'), isNull);
    expect(Weekday.tryParse('someday'), isNull);
  });

  test('names days for diagnostics and the import preview', () {
    expect(Weekday.name(DateTime.monday), 'Monday');
    expect(Weekday.name(DateTime.sunday), 'Sunday');
  });
}
