/// A real reply from `GET /api/mobile/schedule/`, trimmed in the middle.
///
/// Copied from a real reply rather than invented, because the point of a
/// parser test
/// is to run against what the portal actually sends — including the parts that
/// look like mistakes. `BIO 108` really does report 17 present out of 96 with
/// 79 not marked, which is what the attendance screen has to make sense of.
///
/// `is_recitation` was added to the call on 17 November 2026, and `SS 207`
/// carries it here exactly as the live reply does: a `Pr` / `practice` slot
/// that is a recitation, with nothing in the label to say so. That pairing is
/// the whole reason the flag had to be read — see `PortalParse`. A reply
/// without the field at all is the shape an older deployment sends, and is
/// covered in `portal_parse_test.dart` rather than here.
const String kScheduleReply = '''
{
    "date_range": { "first": "2026-09-01", "last": "2026-12-25" },
    "active_semester_id": 17,
    "entries": [
        {
            "date": "2026-09-01",
            "day_of_week": 2,
            "start_time": "08:30",
            "end_time": "09:20",
            "course": "SS 201 — Culturology",
            "lesson_type": "Th",
            "lesson_type_code": "theory",
            "teacher": "Safarbekov Osim",
            "room": "404 CS 2",
            "is_locked": true,
            "is_recitation": false,
            "attendance": { "status": "present", "label": "Present", "note": "" }
        },
        {
            "date": "2026-09-01",
            "day_of_week": 2,
            "start_time": "09:25",
            "end_time": "10:15",
            "course": "SS 201 — Culturology",
            "lesson_type": "Th",
            "lesson_type_code": "theory",
            "teacher": "Safarbekov Osim",
            "room": "404 CS 2",
            "is_locked": true,
            "is_recitation": false,
            "attendance": { "status": "absent", "label": "Absent", "note": "Told the dean" }
        },
        {
            "date": "2026-09-02",
            "day_of_week": 3,
            "start_time": "10:20",
            "end_time": "11:10",
            "course": "CHEM 201 — Organic Chemistry",
            "lesson_type": "Lab",
            "lesson_type_code": "laboratory",
            "teacher": "Nazarova Firuza",
            "room": "212",
            "is_locked": false,
            "is_recitation": false,
            "attendance": { "status": null, "label": "Not marked", "note": "" }
        },
        {
            "date": "2026-12-25",
            "day_of_week": 5,
            "start_time": "14:00",
            "end_time": "14:50",
            "course": "SS 207 — Ethics and Aesthetics",
            "lesson_type": "Pr",
            "lesson_type_code": "practice",
            "teacher": "Berdyyev Yazgeldi",
            "room": "404 CS 2",
            "is_locked": true,
            "is_recitation": true,
            "attendance": { "status": null, "label": "Not marked", "note": "" }
        }
    ],
    "attendance_summary": [
        {
            "course_name": "BIO 108 — Fundamentals of Biotechnology",
            "present": 17, "absent": 0, "late": 0, "excused": 0,
            "not_marked": 79, "total": 96,
            "present_pct": 18, "absent_pct": 0, "late_pct": 0,
            "excused_pct": 0, "not_marked_pct": 82
        },
        {
            "course_name": "CHEM 201 — Organic Chemistry",
            "present": 5, "absent": 1, "late": 0, "excused": 0,
            "not_marked": 42, "total": 48,
            "present_pct": 10, "absent_pct": 2, "late_pct": 0,
            "excused_pct": 0, "not_marked_pct": 88
        },
        {
            "course_name": "SS 201 — Culturology",
            "present": 21, "absent": 0, "late": 0, "excused": 0,
            "not_marked": 27, "total": 48,
            "present_pct": 44, "absent_pct": 0, "late_pct": 0,
            "excused_pct": 0, "not_marked_pct": 56
        }
    ],
    "no_data": false
}
''';

/// The same call for a student the portal has nothing for.
const String kEmptyScheduleReply = '''
{
    "date_range": { "first": null, "last": null },
    "active_semester_id": null,
    "entries": [],
    "attendance_summary": [],
    "no_data": true
}
''';
