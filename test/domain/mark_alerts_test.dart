import 'package:flutter_test/flutter_test.dart';
import 'package:unify/domain/models.dart';
import 'package:unify/services/marks/mark_alerts.dart';

GradeNode _node(String name, double percent, {int? pct}) => GradeNode(
  name: name,
  maxScore: 100,
  percent: percent,
  depth: 0,
  scorePct: pct,
  score: pct?.toDouble(),
);

GradeCourse _course(String code, String title, List<GradeNode> components) =>
    GradeCourse(
      code: code,
      title: title,
      teacher: '',
      section: '',
      controlType: 'exam',
      credits: 4,
      components: components,
    );

GradeBook _book(List<GradeCourse> courses) => GradeBook(
  semesters: <GradeSemester>[
    GradeSemester(
      id: 17,
      name: '2026-2027 · 1',
      isActive: true,
      courses: courses,
    ),
  ],
);

/// Nothing marked yet.
GradeBook _before() => _book(<GradeCourse>[
  _course('CS 105', 'Information technology', <GradeNode>[
    _node('Midterm 1', 30),
    _node('Midterm 2', 30),
    _node('Exam', 40),
  ]),
  _course('MATH 101', 'Calculus', <GradeNode>[
    _node('Midterm 1', 30),
    _node('Midterm 2', 30),
    _node('Exam', 40),
  ]),
]);

/// The first midterm of one course has been marked.
GradeBook _after() => _book(<GradeCourse>[
  _course('CS 105', 'Information technology', <GradeNode>[
    _node('Midterm 1', 30, pct: 83),
    _node('Midterm 2', 30),
    _node('Exam', 40),
  ]),
  _course('MATH 101', 'Calculus', <GradeNode>[
    _node('Midterm 1', 30),
    _node('Midterm 2', 30),
    _node('Exam', 40),
  ]),
]);

void main() {
  group('finding what is new', () {
    test('nothing marked is nothing to announce', () {
      expect(newMarksIn(_before(), <String>{}), isEmpty);
    });

    test('a mark that was not there before is news', () {
      final Set<String> told = allMarkKeys(_before());
      final List<NewMark> fresh = newMarksIn(_after(), told);

      expect(fresh, hasLength(1));
      expect(fresh.single.course.code, 'CS 105');
      expect(fresh.single.node.name, 'Midterm 1');
      expect(fresh.single.node.scorePct, 83);
    });

    test('the same mark is not news twice', () {
      // The whole reason the store exists: without it this midterm would be
      // announced again on every sync until the end of the semester.
      final Set<String> told = allMarkKeys(_after());
      expect(newMarksIn(_after(), told), isEmpty);
    });

    test('a corrected mark is news again', () {
      // 83 revised to 88 is something a student wants to know about, and a
      // key that recorded only "graded" would swallow it.
      final Set<String> told = allMarkKeys(_after());
      final GradeBook corrected = _book(<GradeCourse>[
        _course('CS 105', 'Information technology', <GradeNode>[
          _node('Midterm 1', 30, pct: 88),
          _node('Midterm 2', 30),
          _node('Exam', 40),
        ]),
      ]);

      final List<NewMark> fresh = newMarksIn(corrected, told);
      expect(fresh, hasLength(1));
      expect(fresh.single.node.scorePct, 88);
    });

    test('several marks at once all come back', () {
      final Set<String> told = allMarkKeys(_before());
      final GradeBook many = _book(<GradeCourse>[
        _course('CS 105', 'Information technology', <GradeNode>[
          _node('Midterm 1', 30, pct: 83),
          _node('Midterm 2', 30),
          _node('Exam', 40),
        ]),
        _course('MATH 101', 'Calculus', <GradeNode>[
          _node('Midterm 1', 30, pct: 13),
          _node('Midterm 2', 30),
          _node('Exam', 40),
        ]),
      ]);

      expect(newMarksIn(many, told), hasLength(2));
    });
  });

  group('the key', () {
    test('two components of the same name do not collide', () {
      // `Exam` is both a top-level component and a child of Midterm 1 in the
      // portal's own data. Keying on the name alone would lose one.
      final GradeCourse course = _course('CS 105', 'IT', <GradeNode>[
        _node('Exam', 30, pct: 70),
        _node('Exam', 40, pct: 90),
      ]);
      final Set<String> keys = allMarkKeys(_book(<GradeCourse>[course]));
      expect(keys, hasLength(2));
    });

    test('two courses with the same component name do not collide', () {
      final Set<String> keys = allMarkKeys(
        _book(<GradeCourse>[
          _course('CS 105', 'IT', <GradeNode>[_node('Midterm 1', 30, pct: 83)]),
          _course('MATH 101', 'Calculus', <GradeNode>[
            _node('Midterm 1', 30, pct: 83),
          ]),
        ]),
      );
      expect(keys, hasLength(2));
    });
  });

  group('the shapes that must not crash it', () {
    test('an unavailable book has nothing in it', () {
      expect(newMarksIn(GradeBook.unavailable, <String>{}), isEmpty);
      expect(allMarkKeys(GradeBook.unavailable), isEmpty);
    });

    test('an empty book has nothing in it', () {
      expect(newMarksIn(const GradeBook(), <String>{}), isEmpty);
      expect(allMarkKeys(const GradeBook()), isEmpty);
    });

    test('a pass/fail course has no mark to announce', () {
      final GradeBook book = _book(<GradeCourse>[
        GradeCourse(
          code: 'EA 101',
          title: 'Physical Education',
          teacher: '',
          section: '',
          controlType: 'pass',
          credits: 3,
          components: <GradeNode>[_node('Pass/Fail', 100)],
        ),
      ]);
      expect(newMarksIn(book, <String>{}), isEmpty);
    });

    test('only the active semester is looked at', () {
      // An old semester arriving in the same reply is history, not news.
      final GradeBook book = GradeBook(
        semesters: <GradeSemester>[
          GradeSemester(
            id: 16,
            name: 'last year',
            isActive: false,
            courses: <GradeCourse>[
              _course('OLD 1', 'Old', <GradeNode>[_node('Exam', 100, pct: 77)]),
            ],
          ),
          GradeSemester(
            id: 17,
            name: 'now',
            isActive: true,
            courses: <GradeCourse>[
              _course('CS 105', 'IT', <GradeNode>[_node('Midterm 1', 30)]),
            ],
          ),
        ],
      );

      expect(newMarksIn(book, <String>{}), isEmpty);
    });

    test('between semesters it watches the one that just finished', () {
      // The portal marks none active over the holidays. The Grades screen
      // opens on the last semester; this used to look at the *first* one, so
      // a fourth-year student would have been told about marks from 2023 —
      // and told about them as news, because those keys were never recorded.
      final GradeBook book = GradeBook(
        semesters: <GradeSemester>[
          GradeSemester(
            id: 11,
            name: 'first year',
            isActive: false,
            courses: <GradeCourse>[
              _course('OLD 1', 'Old', <GradeNode>[_node('Exam', 100, pct: 77)]),
            ],
          ),
          GradeSemester(
            id: 17,
            name: 'last term',
            isActive: false,
            courses: <GradeCourse>[
              _course('CS 105', 'IT', <GradeNode>[
                _node('Midterm 1', 30, pct: 83),
              ]),
            ],
          ),
        ],
      );

      expect(book.current?.name, 'last term');
      expect(book.semesters[book.activeIndex].name, book.current?.name);
      expect(
        newMarksIn(book, <String>{}).single.course.code,
        'CS 105',
        reason: 'not the mark from their first year',
      );
    });
  });
}
