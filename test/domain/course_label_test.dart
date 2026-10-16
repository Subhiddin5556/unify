import 'package:flutter_test/flutter_test.dart';
import 'package:unify/domain/course_label.dart';

void main() {
  test('splits the portal\'s em dash', () {
    final ({String? code, String name}) parsed = CourseLabel.parse(
      'SS 205 — Economic Geography of Tajikistan with Fundamentals of Demography',
    );
    expect(parsed.code, 'SS 205');
    expect(
      parsed.name,
      'Economic Geography of Tajikistan with Fundamentals of Demography',
    );
  });

  test('takes a hyphen or an en dash just as happily', () {
    expect(CourseLabel.parse('BIO 108 - Cell Biology').code, 'BIO 108');
    expect(CourseLabel.parse('BIO 108 – Cell Biology').name, 'Cell Biology');
  });

  test('finds a code with no separator at all', () {
    expect(CourseLabel.parse('CHEM 201 Organic Chemistry').code, 'CHEM 201');
    expect(CourseLabel.parse('CS107 Algorithms').code, 'CS107');
  });

  test('a subject that is only a name keeps all of it', () {
    final ({String? code, String name}) parsed = CourseLabel.parse(
      'Physical Education',
    );
    expect(parsed.code, isNull);
    expect(parsed.name, 'Physical Education');
  });

  test('a hyphenated name is not mistaken for a code', () {
    expect(CourseLabel.parse('Russian - Tajik Translation').code, isNull);
  });

  test('empty stays empty', () {
    expect(CourseLabel.parse('   ').name, '');
    expect(CourseLabel.parse('   ').code, isNull);
  });
}
