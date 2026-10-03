#!/usr/bin/env python3
"""Builds the import file for the 2026 timetables, from the published grids.

    .tooling/venv/bin/python tool/make_timetable.py

Writes timetables/unify-timetable-2026.xlsx and .csv, in the shape
`supabase`-side `publish_timetable` expects and `tool/make_template.dart`
documents: course, day, start, end, subject, type, room, building, teacher,
week, subgroup, notes.

Two things here are inferred rather than read off the grids, and both are one
edit away if they are wrong:

  * LESSON_MINUTES. The grids give start times only. 50 minutes is what the university runs
    the published slots line up — 08:30+45 leaves a 10 minute break before
    09:25, 09:25+45 leaves 15 before 10:25, and so on, with lunch between 12:05
    and 13:00. Change the constant and rerun.

  * The badge mapping. Th/Pr/Lb/Sp are the grid's own labels for theory,
    practice, lab and what looks like a spoken-language session; Unify's five
    types are lecture/seminar/lab/practice/other. `Recit` is a separate yellow
    tag rather than a type, so it goes in the notes.
"""

import csv
from pathlib import Path

import openpyxl
from openpyxl.styles import Alignment, Font, PatternFill

# Slot start times, in grid order.
SLOTS = ['08:30', '09:25', '10:25', '11:20', '13:00', '14:00']
LESSON_MINUTES = 50

DAYS = ['Monday', 'Tuesday', 'Wednesday', 'Thursday', 'Friday', 'Saturday']

# The grid writes "MATH 105 — Advanced Mathematics". The code is stable and
# short, so cells below name only the code and this expands it.
SUBJECTS = {
    'MATH 101': 'Mathematical analysis (Calculus)',
    'MATH 103': 'Algebra and number theory',
    'MATH 105': 'Advanced Mathematics',
    'MATH 108': 'Linear algebra',
    'MATH 109': 'Analytic Geometry',
    'MATH 111': 'Mathematics for Business',
    'SS 101': 'Russian language by specialty',
    'SS 103': 'Tajik language by specialty',
    'SS 105': 'Foreign language by specialty (English)',
    'SS 108': 'Modern history of Tajikistan',
    'SS 110': 'Sociology',
    'SS 201': 'Culturology',
    'SS 203': 'Scientific Study of Religion',
    'CS 105': 'Information technology',
    'CS 107': 'Fundamentals of Algorithms and Programming',
    'ECO 101': 'Economic Theory',
    'ECO 103': 'Fundamentals of Entrepreneurship',
    'ECO 105': 'Micro and Macroeconomics',
    'ECO 107': 'Microeconomics',
    'BIO 107': 'Botany',
    'BIO 108': 'Fundamentals of Biotechnology',
    'CHEM 103': 'General chemistry',
    'CHEM 105': 'General and Inorganic Chemistry',
    'PHYS 101': 'General physics',
    'EA 101': 'Physical Education',
}

TYPES = {'Th': 'Lecture', 'Pr': 'Practice', 'Lb': 'Lab', 'Sp': 'Seminar'}

# Each cell is 'CODE|BADGE|Teacher|Room', with '|R' appended where the grid
# shows the yellow Recit tag. An empty string is a free slot.
PROGRAMMES = [
    ('ANEC', 'Analytical Economics', {
        'Monday': [
            'MATH 105|Pr|Malikov Shuhrat|402 PHYS',
            'MATH 105|Pr|Malikov Shuhrat|402 PHYS',
            'SS 105|Pr|Aaron Woolner|411 LANG COMM',
            'SS 101|Pr|Pirakova Muharram|407 SOCIAL',
            'CS 105|Pr|Someone for IT|414 CS LAB 2',
            'SS 101|Pr|Pirakova Muharram|407 SOCIAL|R',
        ],
        'Tuesday': [
            'SS 203|Th|Berdyyev Yazgeldi|407 SOCIAL|R',
            'SS 101|Pr|Pirakova Muharram|407 SOCIAL',
            'SS 110|Pr|Shajiei Shadi|408 BIO CHEM',
            'CS 105|Th|Sultonov Behruz|403 CS 1',
            'CS 105|Th|Sultonov Behruz|403 CS 1',
            'ECO 107|Th|Someone for ECO 1|406 BUS ECO',
        ],
        'Wednesday': [
            'ECO 107|Th|Someone for ECO 1|406 BUS ECO',
            'ECO 107|Th|Someone for ECO 1|406 BUS ECO',
            'MATH 105|Th|Malikov Shuhrat|402 PHYS',
            'MATH 105|Th|Malikov Shuhrat|402 PHYS',
            'SS 203|Th|Berdyyev Yazgeldi|407 SOCIAL',
            'CS 105|Pr|Someone for IT|413 CS LAB 1',
        ],
        'Thursday': [
            'CS 105|Lb|Someone for IT|413 CS LAB 1',
            'SS 203|Pr|Berdyyev Yazgeldi|407 SOCIAL',
            'SS 110|Th|Shajiei Shadi|407 SOCIAL',
            'SS 110|Th|Shajiei Shadi|407 SOCIAL|R',
            'SS 105|Pr|Aaron Woolner|411 LANG COMM',
            'SS 101|Sp|Pirakova Muharram|408 BIO CHEM|R',
        ],
        'Friday': [
            'SS 101|Sp|Pirakova Muharram|407 SOCIAL|R',
            'SS 101|Sp|Pirakova Muharram|407 SOCIAL',
            'ECO 107|Pr|Someone for ECO 1|403 CS 1',
            'SS 105|Sp|Aaron Woolner|411 LANG COMM',
            'MATH 105|Th|Malikov Shuhrat|402 PHYS',
            'MATH 105|Th|Malikov Shuhrat|402 PHYS',
        ],
        'Saturday': [
            'EA 101|Pr|Safarbekov Osim|SPORTS HALL',
            'EA 101|Pr|Safarbekov Osim|SPORTS HALL',
            'EA 101|Pr|Safarbekov Osim|SPORTS HALL',
            '', '', '',
        ],
    }),
    ('AI', 'Artificial Intelligence', {
        'Monday': [
            'CS 107|Pr|Sherov Eraj|413 CS LAB 1',
            'CS 107|Pr|Sherov Eraj|413 CS LAB 1',
            'SS 103|Th|Gafforov Mizrob|407 SOCIAL',
            'MATH 108|Pr|Hasanov Muhammadfiruz|412 MATHS 2',
            'CS 105|Th|Kholiqov Odina|403 CS 1',
            'MATH 101|Th|Sitamov Malik|410 MATHS 1',
        ],
        'Tuesday': [
            'SS 105|Sp|Aaron Woolner|411 LANG COMM',
            'SS 201|Pr|Shajiei Shadi|408 BIO CHEM',
            'CS 107|Lb|Sherov Eraj|413 CS LAB 1',
            'MATH 101|Pr|Sitamov Malik|410 MATHS 1',
            'SS 108|Th|Khojaev Mehrovar|407 SOCIAL',
            'CS 105|Lb|Kholiqov Odina|413 CS LAB 1',
        ],
        'Wednesday': [
            'SS 108|Pr|Khojaev Mehrovar|403 CS 1',
            'CS 107|Th|Sherov Eraj|403 CS 1',
            'CS 107|Th|Sherov Eraj|403 CS 1',
            'CS 105|Pr|Kholiqov Odina|413 CS LAB 1',
            'SS 105|Pr|Aaron Woolner|411 LANG COMM',
            'SS 103|Pr|Gafforov Mizrob|407 SOCIAL|R',
        ],
        'Thursday': [
            'SS 105|Pr|Aaron Woolner|411 LANG COMM',
            'MATH 108|Th|Hasanov Muhammadfiruz|412 MATHS 2',
            'SS 103|Th|Gafforov Mizrob|408 BIO CHEM',
            'MATH 101|Pr|Sitamov Malik|410 MATHS 1',
            'CS 107|Pr|Sherov Eraj|413 CS LAB 1',
            'SS 108|Th|Khojaev Mehrovar|406 BUS ECO|R',
        ],
        'Friday': [
            'MATH 108|Th|Hasanov Muhammadfiruz|412 MATHS 2',
            'SS 201|Th|Shajiei Shadi|403 CS 1',
            'SS 201|Th|Shajiei Shadi|408 BIO CHEM|R',
            'CS 105|Th|Kholiqov Odina|403 CS 1',
            'MATH 101|Th|Sitamov Malik|410 MATHS 1',
            'MATH 101|Th|Sitamov Malik|410 MATHS 1',
        ],
        'Saturday': [
            'EA 101|Pr|Safarbekov Osim|SPORTS HALL',
            'EA 101|Pr|Safarbekov Osim|SPORTS HALL',
            'EA 101|Pr|Safarbekov Osim|SPORTS HALL',
            '', '', '',
        ],
    }),
    ('BIOT', 'Biology (Biotechnology)', {
        'Monday': [
            'CS 105|Th|Sultonov Behruz|403 CS 1',
            'SS 201|Pr|Shajiei Shadi|406 BUS ECO',
            'MATH 105|Th|Malikov Shuhrat|402 PHYS',
            'BIO 108|Th|Akhmedov Aziz|408 BIO CHEM',
            'SS 108|Th|Khojaev Mehrovar|407 SOCIAL',
            'CHEM 103|Lb|Yusupov Bekhzod|416 CHEM LAB',
        ],
        'Tuesday': [
            'BIO 108|Th|Akhmedov Aziz|408 BIO CHEM',
            'CS 105|Pr|Sultonov Behruz|413 CS LAB 1',
            'SS 103|Th|Gafforov Mizrob|407 SOCIAL',
            'SS 201|Th|Shajiei Shadi|406 BUS ECO',
            'MATH 105|Th|Malikov Shuhrat|402 PHYS',
            'SS 108|Pr|Khojaev Mehrovar|407 SOCIAL|R',
        ],
        'Wednesday': [
            'SS 103|Th|Gafforov Mizrob|407 SOCIAL',
            'CS 105|Pr|Sultonov Behruz|413 CS LAB 1',
            'CS 105|Pr|Sultonov Behruz|413 CS LAB 1',
            'SS 105|Sp|Aaron Woolner|411 LANG COMM',
            'MATH 105|Pr|Malikov Shuhrat|402 PHYS',
            'BIO 108|Pr|Akhmedov Aziz|408 BIO CHEM',
        ],
        'Thursday': [
            'BIO 108|Th|Akhmedov Aziz|416 CHEM LAB',
            'BIO 108|Th|Akhmedov Aziz|416 CHEM LAB',
            'SS 105|Pr|Aaron Woolner|411 LANG COMM',
            'CS 105|Th|Sultonov Behruz|403 CS 1',
            'SS 108|Th|Khojaev Mehrovar|407 SOCIAL',
            'SS 103|Pr|Gafforov Mizrob|407 SOCIAL|R',
        ],
        'Friday': [
            'SS 201|Th|Shajiei Shadi|408 BIO CHEM|R',
            'MATH 105|Th|Malikov Shuhrat|402 PHYS',
            'SS 105|Pr|Aaron Woolner|411 LANG COMM',
            'BIO 108|Pr|Akhmedov Aziz|408 BIO CHEM',
            'CHEM 103|Th|Yusupov Bekhzod|416 CHEM LAB',
            'CHEM 103|Th|Yusupov Bekhzod|416 CHEM LAB',
        ],
        'Saturday': [
            'EA 101|Pr|Safarbekov Osim|SPORTS HALL',
            'EA 101|Pr|Safarbekov Osim|SPORTS HALL',
            'EA 101|Pr|Safarbekov Osim|SPORTS HALL',
            '', '', '',
        ],
    }),
    ('BA', 'Business Administration', {
        'Monday': [
            'ECO 103|Th|Nurov Giyosiddin|406 BUS ECO',
            'CS 105|Lb|Sultonov Behruz|403 CS 1',
            'MATH 111|Th|Hasanov Muhammadfiruz|412 MATHS 2',
            'ECO 101|Th|Nurov Giyosiddin|406 BUS ECO',
            'SS 101|Sp|Pirakova Muharram|406 BUS ECO',
            'SS 101|Pr|Pirakova Muharram|415 PHYS ROBO LAB|R',
        ],
        'Tuesday': [
            'SS 203|Th|Berdyyev Yazgeldi|407 SOCIAL|R',
            'SS 105|Pr|Aaron Woolner|411 LANG COMM',
            'SS 110|Pr|Shajiei Shadi|408 BIO CHEM',
            'CS 105|Th|Sultonov Behruz|403 CS 1',
            'CS 105|Th|Sultonov Behruz|403 CS 1',
            'MATH 111|Th|Hasanov Muhammadfiruz|412 MATHS 2',
        ],
        'Wednesday': [
            'MATH 111|Th|Hasanov Muhammadfiruz|412 MATHS 2',
            'ECO 103|Pr|Nurov Giyosiddin|408 BIO CHEM',
            'SS 105|Sp|Aaron Woolner|411 LANG COMM',
            'ECO 101|Pr|Nurov Giyosiddin|406 BUS ECO',
            'SS 203|Th|Berdyyev Yazgeldi|407 SOCIAL',
            'SS 101|Pr|Pirakova Muharram|406 BUS ECO|R',
        ],
        'Thursday': [
            'SS 101|Pr|Pirakova Muharram|403 CS 1',
            'SS 203|Pr|Berdyyev Yazgeldi|407 SOCIAL',
            'SS 110|Th|Shajiei Shadi|407 SOCIAL',
            'SS 110|Th|Shajiei Shadi|407 SOCIAL|R',
            'CS 105|Pr|Sultonov Behruz|404 CS 2',
            'CS 105|Pr|Sultonov Behruz|404 CS 2',
        ],
        'Friday': [
            'SS 105|Pr|Aaron Woolner|411 LANG COMM',
            'ECO 103|Th|Nurov Giyosiddin|406 BUS ECO',
            'ECO 101|Th|Nurov Giyosiddin|406 BUS ECO',
            'SS 101|Sp|Pirakova Muharram|406 BUS ECO|R',
            'SS 101|Sp|Pirakova Muharram|406 BUS ECO',
            'MATH 111|Pr|Hasanov Muhammadfiruz|412 MATHS 2',
        ],
        'Saturday': [
            'EA 101|Pr|Safarbekov Osim|SPORTS HALL',
            'EA 101|Pr|Safarbekov Osim|SPORTS HALL',
            'EA 101|Pr|Safarbekov Osim|SPORTS HALL',
            '', '', '',
        ],
    }),
    ('CHBIO', 'Chemistry. Biology', {
        'Monday': [
            'CS 105|Th|Sultonov Behruz|403 CS 1',
            'SS 201|Pr|Shajiei Shadi|406 BUS ECO',
            'CHEM 105|Lb|Yusupov Bekhzod|416 CHEM LAB',
            'MATH 105|Pr|Malikov Shuhrat|402 PHYS',
            'SS 108|Th|Khojaev Mehrovar|407 SOCIAL',
            'BIO 107|Th|Ishmirzoev Rahmonqul|403 CS 1',
        ],
        'Tuesday': [
            'MATH 105|Th|Malikov Shuhrat|402 PHYS',
            'CS 105|Pr|Sultonov Behruz|413 CS LAB 1',
            'SS 103|Th|Gafforov Mizrob|407 SOCIAL',
            'SS 201|Th|Shajiei Shadi|406 BUS ECO',
            'CHEM 105|Th|Yusupov Bekhzod|406 BUS ECO',
            'SS 108|Pr|Khojaev Mehrovar|407 SOCIAL|R',
        ],
        'Wednesday': [
            'SS 103|Th|Gafforov Mizrob|407 SOCIAL',
            'CS 105|Pr|Sultonov Behruz|413 CS LAB 1',
            'CS 105|Pr|Sultonov Behruz|413 CS LAB 1',
            'SS 105|Pr|Aaron Woolner|411 LANG COMM',
            'BIO 107|Pr|Ishmirzoev Rahmonqul|416 CHEM LAB',
            'BIO 107|Pr|Ishmirzoev Rahmonqul|416 CHEM LAB',
        ],
        'Thursday': [
            'CHEM 105|Th|Yusupov Bekhzod|402 PHYS',
            'BIO 107|Th|Ishmirzoev Rahmonqul|408 BIO CHEM',
            'SS 105|Pr|Aaron Woolner|411 LANG COMM',
            'CS 105|Th|Sultonov Behruz|403 CS 1',
            'SS 108|Th|Khojaev Mehrovar|407 SOCIAL',
            'SS 103|Pr|Gafforov Mizrob|407 SOCIAL|R',
        ],
        'Friday': [
            'SS 201|Th|Shajiei Shadi|408 BIO CHEM|R',
            'CHEM 105|Lb|Yusupov Bekhzod|416 CHEM LAB',
            'SS 105|Pr|Aaron Woolner|411 LANG COMM',
            'MATH 105|Th|Malikov Shuhrat|402 PHYS',
            'BIO 107|Th|Ishmirzoev Rahmonqul|408 BIO CHEM',
            'BIO 107|Th|Ishmirzoev Rahmonqul|408 BIO CHEM',
        ],
        'Saturday': [
            'EA 101|Pr|Safarbekov Osim|SPORTS HALL',
            'EA 101|Pr|Safarbekov Osim|SPORTS HALL',
            'EA 101|Pr|Safarbekov Osim|SPORTS HALL',
            '', '', '',
        ],
    }),
    ('CS', 'Computer science', {
        'Monday': [
            'CS 107|Pr|Sherov Eraj|413 CS LAB 1',
            'CS 107|Pr|Sherov Eraj|413 CS LAB 1',
            'SS 108|Pr|Khojaev Mehrovar|403 CS 1',
            'MATH 101|Th|Sitamov Malik|410 MATHS 1',
            'CS 105|Th|Kholiqov Odina|403 CS 1',
            'SS 103|Pr|Gafforov Mizrob|406 BUS ECO|R',
        ],
        'Tuesday': [
            'MATH 101|Th|Sitamov Malik|410 MATHS 1',
            'MATH 101|Pr|Sitamov Malik|410 MATHS 1',
            'CS 107|Lb|Sherov Eraj|413 CS LAB 1',
            'SS 103|Th|Gafforov Mizrob|408 BIO CHEM',
            'SS 201|Pr|Safarbekov Osim|408 BIO CHEM',
            'CS 105|Lb|Kholiqov Odina|413 CS LAB 1',
        ],
        'Wednesday': [
            'SS 105|Sp|Aaron Woolner|411 LANG COMM',
            'CS 107|Th|Sherov Eraj|403 CS 1',
            'CS 107|Th|Sherov Eraj|403 CS 1',
            'CS 105|Pr|Kholiqov Odina|413 CS LAB 1',
            'SS 103|Th|Gafforov Mizrob|403 CS 1',
            'MATH 108|Pr|Hasanov Muhammadfiruz|412 MATHS 2',
        ],
        'Thursday': [
            'MATH 101|Pr|Sitamov Malik|410 MATHS 1',
            'MATH 108|Th|Hasanov Muhammadfiruz|412 MATHS 2',
            'SS 108|Th|Khojaev Mehrovar|402 PHYS',
            'SS 108|Th|Khojaev Mehrovar|402 PHYS|R',
            'CS 107|Pr|Sherov Eraj|413 CS LAB 1',
            'SS 105|Pr|Aaron Woolner|411 LANG COMM',
        ],
        'Friday': [
            'MATH 108|Th|Hasanov Muhammadfiruz|412 MATHS 2',
            'SS 201|Th|Safarbekov Osim|404 CS 2',
            'MATH 101|Th|Sitamov Malik|410 MATHS 1',
            'CS 105|Th|Kholiqov Odina|403 CS 1',
            'SS 105|Pr|Aaron Woolner|411 LANG COMM',
            'SS 201|Th|Safarbekov Osim|403 CS 1|R',
        ],
        'Saturday': [
            'EA 101|Pr|Safarbekov Osim|SPORTS HALL',
            'EA 101|Pr|Safarbekov Osim|SPORTS HALL',
            'EA 101|Pr|Safarbekov Osim|SPORTS HALL',
            '', '', '',
        ],
    }),
    ('DIGEC', 'Digital Economy', {
        'Monday': [
            'MATH 105|Pr|Malikov Shuhrat|402 PHYS',
            'MATH 105|Pr|Malikov Shuhrat|402 PHYS',
            'SS 105|Pr|Aaron Woolner|411 LANG COMM',
            'SS 101|Pr|Pirakova Muharram|407 SOCIAL',
            'CS 105|Pr|Sultonov Behruz|414 CS LAB 2',
            'SS 101|Pr|Pirakova Muharram|407 SOCIAL|R',
        ],
        'Tuesday': [
            'SS 203|Th|Berdyyev Yazgeldi|407 SOCIAL|R',
            'SS 101|Pr|Pirakova Muharram|407 SOCIAL',
            'SS 110|Pr|Shajiei Shadi|408 BIO CHEM',
            'CS 105|Th|Sultonov Behruz|403 CS 1',
            'CS 105|Th|Sultonov Behruz|403 CS 1',
            'ECO 105|Th|Karimov Muhammadjon|406 BUS ECO',
        ],
        'Wednesday': [
            'ECO 105|Th|Karimov Muhammadjon|406 BUS ECO',
            'ECO 105|Th|Karimov Muhammadjon|406 BUS ECO',
            'MATH 105|Th|Malikov Shuhrat|402 PHYS',
            'MATH 105|Th|Malikov Shuhrat|402 PHYS',
            'SS 203|Th|Berdyyev Yazgeldi|407 SOCIAL',
            'CS 105|Pr|Sultonov Behruz|413 CS LAB 1',
        ],
        'Thursday': [
            'CS 105|Lb|Sultonov Behruz|413 CS LAB 1',
            'SS 203|Pr|Berdyyev Yazgeldi|407 SOCIAL',
            'SS 110|Th|Shajiei Shadi|407 SOCIAL',
            'SS 110|Th|Shajiei Shadi|407 SOCIAL|R',
            'SS 105|Pr|Aaron Woolner|411 LANG COMM',
            'SS 101|Sp|Pirakova Muharram|408 BIO CHEM|R',
        ],
        'Friday': [
            'SS 101|Sp|Pirakova Muharram|407 SOCIAL|R',
            'SS 101|Sp|Pirakova Muharram|407 SOCIAL',
            'ECO 105|Pr|Karimov Muhammadjon|403 CS 1',
            'SS 105|Sp|Aaron Woolner|411 LANG COMM',
            'MATH 105|Th|Malikov Shuhrat|402 PHYS',
            'MATH 105|Th|Malikov Shuhrat|402 PHYS',
        ],
        'Saturday': [
            'EA 101|Pr|Safarbekov Osim|SPORTS HALL',
            'EA 101|Pr|Safarbekov Osim|SPORTS HALL',
            'EA 101|Pr|Safarbekov Osim|SPORTS HALL',
            '', '', '',
        ],
    }),
    ('ICTIS', 'Intelligent Computer Technologies for Information Security', {
        'Monday': [
            'MATH 103|Th|Hasanov Muhammadfiruz|412 MATHS 2',
            'MATH 103|Th|Hasanov Muhammadfiruz|412 MATHS 2',
            'SS 103|Th|Gafforov Mizrob|407 SOCIAL',
            'CS 105|Th|Saidzoda Bahodur|403 CS 1',
            'CS 107|Lb|Sherov Eraj|413 CS LAB 1',
            'MATH 101|Th|Sitamov Malik|410 MATHS 1',
        ],
        'Tuesday': [
            'SS 105|Sp|Aaron Woolner|411 LANG COMM',
            'SS 201|Pr|Shajiei Shadi|408 BIO CHEM',
            'MATH 101|Pr|Sitamov Malik|410 MATHS 1',
            'CS 107|Th|Sherov Eraj|404 CS 2',
            'SS 108|Th|Khojaev Mehrovar|407 SOCIAL',
            'CS 105|Lb|Saidzoda Bahodur|403 CS 1',
        ],
        'Wednesday': [
            'SS 108|Pr|Khojaev Mehrovar|403 CS 1',
            'CS 105|Pr|Saidzoda Bahodur|414 CS LAB 2',
            'CS 105|Pr|Saidzoda Bahodur|412 MATHS 2',
            'MATH 103|Pr|Hasanov Muhammadfiruz|412 MATHS 2',
            'SS 105|Pr|Aaron Woolner|411 LANG COMM',
            'SS 103|Pr|Gafforov Mizrob|407 SOCIAL|R',
        ],
        'Thursday': [
            'SS 105|Pr|Aaron Woolner|411 LANG COMM',
            'CS 107|Pr|Sherov Eraj|413 CS LAB 1',
            'SS 103|Th|Gafforov Mizrob|408 BIO CHEM',
            'CS 107|Pr|Sherov Eraj|404 CS 2',
            'MATH 101|Pr|Sitamov Malik|410 MATHS 1',
            'SS 108|Th|Khojaev Mehrovar|406 BUS ECO|R',
        ],
        'Friday': [
            'CS 105|Th|Saidzoda Bahodur|403 CS 1',
            'SS 201|Th|Shajiei Shadi|403 CS 1',
            'SS 201|Th|Shajiei Shadi|408 BIO CHEM|R',
            'MATH 103|Th|Hasanov Muhammadfiruz|412 MATHS 2',
            'MATH 101|Th|Sitamov Malik|410 MATHS 1',
            'MATH 101|Th|Sitamov Malik|410 MATHS 1',
        ],
        'Saturday': [
            'EA 101|Pr|Safarbekov Osim|SPORTS HALL',
            'EA 101|Pr|Safarbekov Osim|SPORTS HALL',
            'EA 101|Pr|Safarbekov Osim|SPORTS HALL',
            '', '', '',
        ],
    }),
    ('MATHCS', 'Mathematics. Computer science', {
        'Monday': [
            'MATH 109|Pr|Sitamov Malik|410 MATHS 1',
            'SS 203|Th|Berdyyev Yazgeldi|407 SOCIAL',
            'MATH 101|Th|Sitamov Malik|410 MATHS 1',
            'CS 105|Th|Saidzoda Bahodur|403 CS 1',
            'CS 107|Lb|Sherov Eraj|413 CS LAB 1',
            'SS 101|Sp|Pirakova Muharram|415 PHYS ROBO LAB|R',
        ],
        'Tuesday': [
            'CS 105|Pr|Saidzoda Bahodur|414 CS LAB 2',
            'CS 105|Pr|Saidzoda Bahodur|414 CS LAB 2',
            'SS 105|Pr|Aaron Woolner|411 LANG COMM',
            'CS 107|Th|Sherov Eraj|404 CS 2',
            'MATH 101|Pr|Sitamov Malik|410 MATHS 1',
            'MATH 109|Th|Sitamov Malik|410 MATHS 1',
        ],
        'Wednesday': [
            'SS 101|Pr|Pirakova Muharram|408 BIO CHEM|R',
            'SS 105|Pr|Aaron Woolner|411 LANG COMM',
            'SS 110|Th|Shajiei Shadi|407 SOCIAL',
            'SS 110|Th|Shajiei Shadi|407 SOCIAL',
            'SS 101|Pr|Pirakova Muharram|406 BUS ECO',
            'SS 101|Pr|Pirakova Muharram|406 BUS ECO|R',
        ],
        'Thursday': [
            'SS 203|Pr|Berdyyev Yazgeldi|407 SOCIAL|R',
            'CS 107|Pr|Sherov Eraj|413 CS LAB 1',
            'MATH 109|Th|Sitamov Malik|410 MATHS 1',
            'SS 101|Sp|Pirakova Muharram|408 BIO CHEM',
            'CS 105|Pr|Saidzoda Bahodur|414 CS LAB 2',
            'MATH 101|Th|Sitamov Malik|410 MATHS 1',
        ],
        'Friday': [
            'CS 105|Th|Saidzoda Bahodur|403 CS 1',
            'MATH 101|Th|Sitamov Malik|410 MATHS 1',
            'SS 101|Sp|Pirakova Muharram|407 SOCIAL',
            'SS 110|Pr|Shajiei Shadi|407 SOCIAL|R',
            'SS 203|Th|Berdyyev Yazgeldi|407 SOCIAL',
            'SS 105|Sp|Aaron Woolner|411 LANG COMM',
        ],
        'Saturday': [
            'EA 101|Pr|Safarbekov Osim|SPORTS HALL',
            'EA 101|Pr|Safarbekov Osim|SPORTS HALL',
            'EA 101|Pr|Safarbekov Osim|SPORTS HALL',
            '', '', '',
        ],
    }),
    ('PHYSCS', 'Physics. Computer science', {
        'Monday': [
            'SS 101|Pr|Pirakova Muharram|407 SOCIAL|R',
            'SS 203|Th|Berdyyev Yazgeldi|407 SOCIAL',
            'MATH 101|Th|Sitamov Malik|410 MATHS 1',
            'CS 105|Th|Saidzoda Bahodur|403 CS 1',
            'MATH 101|Th|Sitamov Malik|410 MATHS 1',
            'PHYS 101|Th|Malikov Shuhrat|402 PHYS',
        ],
        'Tuesday': [
            'SS 101|Sp|Pirakova Muharram|406 BUS ECO|R',
            'PHYS 101|Th|Malikov Shuhrat|402 PHYS',
            'PHYS 101|Th|Malikov Shuhrat|402 PHYS',
            'PHYS 101|Th|Malikov Shuhrat|402 PHYS',
            'SS 105|Pr|Aaron Woolner|411 LANG COMM',
            'SS 105|Pr|Aaron Woolner|411 LANG COMM',
        ],
        'Wednesday': [
            'SS 101|Pr|Pirakova Muharram|402 PHYS|R',
            'SS 101|Pr|Pirakova Muharram|402 PHYS',
            'SS 110|Th|Shajiei Shadi|407 SOCIAL',
            'SS 110|Th|Shajiei Shadi|407 SOCIAL',
            'CS 105|Lb|Saidzoda Bahodur|413 CS LAB 1',
            'PHYS 101|Pr|Malikov Shuhrat|415 PHYS ROBO LAB',
        ],
        'Thursday': [
            'SS 203|Pr|Berdyyev Yazgeldi|407 SOCIAL|R',
            'CS 105|Th|Saidzoda Bahodur|403 CS 1',
            'CS 105|Pr|Saidzoda Bahodur|404 CS 2',
            'SS 105|Sp|Aaron Woolner|411 LANG COMM',
            'SS 101|Sp|Pirakova Muharram|408 BIO CHEM',
            'MATH 101|Th|Sitamov Malik|410 MATHS 1',
        ],
        'Friday': [
            'CS 105|Th|Saidzoda Bahodur|403 CS 1',
            'MATH 101|Th|Sitamov Malik|410 MATHS 1',
            'PHYS 101|Pr|Malikov Shuhrat|415 PHYS ROBO LAB',
            'SS 110|Pr|Shajiei Shadi|407 SOCIAL|R',
            'SS 203|Th|Berdyyev Yazgeldi|407 SOCIAL',
            'SS 101|Sp|Pirakova Muharram|407 SOCIAL|R',
        ],
        'Saturday': [
            'EA 101|Pr|Safarbekov Osim|SPORTS HALL',
            'EA 101|Pr|Safarbekov Osim|SPORTS HALL',
            'EA 101|Pr|Safarbekov Osim|SPORTS HALL',
            '', '', '',
        ],
    }),
]

HEADERS = ['course', 'day', 'start', 'end', 'subject', 'type', 'room',
           'building', 'teacher', 'week', 'subgroup', 'notes']


def end_time(start: str) -> str:
    hour, minute = (int(part) for part in start.split(':'))
    minute += LESSON_MINUTES
    hour, minute = hour + minute // 60, minute % 60
    return f'{hour:02d}:{minute:02d}'


def mark_shared(data: list) -> None:
    """Notes which other groups sit in the same lesson.

    The grids show a padlock on lessons two or more groups attend together. The
    padlock itself says only *that* a lesson is shared, not with whom — so the
    partners are recovered instead by looking for the same subject, teacher and
    room in the same slot across programmes. That agrees with the padlocks on
    the grids, and has the advantage of naming the other group.

    Its one limit: it can only see the ten grids transcribed here. A lesson
    shared with a programme outside them is not detected.
    """
    by_slot = {}
    for row in data:
        key = (row[1], row[2], row[6], row[4], row[8])  # day, start, room, subject, teacher
        by_slot.setdefault(key, []).append(row)

    for group in by_slot.values():
        if len(group) < 2:
            continue
        names = sorted({row[0] for row in group})
        for row in group:
            others = [n for n in names if n != row[0]]
            if not others:
                continue
            with_whom = (
                ', '.join(others) if len(others) <= 3
                else f'{len(others)} other groups'
            )
            row[11] = f'{row[11]} · With {with_whom}'


def rows():
    out = []
    for short_name, _title, week in PROGRAMMES:
        for day in DAYS:
            for slot, cell in zip(SLOTS, week[day]):
                if not cell:
                    continue
                parts = cell.split('|')
                code, badge, teacher, room = parts[:4]
                recitation = len(parts) > 4 and parts[4] == 'R'
                if code not in SUBJECTS:
                    raise SystemExit(f'unknown subject code {code!r}')
                if badge not in TYPES:
                    raise SystemExit(f'unknown badge {badge!r} in {cell!r}')
                notes = f'{code} · Recitation' if recitation else code
                out.append([
                    short_name, day, slot, end_time(slot), SUBJECTS[code],
                    TYPES[badge], room, '', teacher, 'all', 'all', notes,
                ])
    mark_shared(out)
    return out


def main() -> None:
    target = Path(__file__).resolve().parent.parent / 'timetables'
    target.mkdir(exist_ok=True)
    data = rows()

    book = openpyxl.Workbook()
    sheet = book.active
    sheet.title = 'Timetable'
    sheet.append(HEADERS)
    for cell in sheet[1]:
        cell.font = Font(bold=True)
        cell.fill = PatternFill('solid', fgColor='FFF2D9')
        cell.alignment = Alignment(horizontal='left')
    for row in data:
        sheet.append(row)
    sheet.freeze_panes = 'A2'
    for column, width in zip('ABCDEFGHIJKL',
                             [9, 11, 7, 7, 42, 10, 20, 10, 24, 6, 9, 22]):
        sheet.column_dimensions[column].width = width

    xlsx = target / 'unify-timetable-2026.xlsx'
    book.save(xlsx)

    csv_path = target / 'unify-timetable-2026.csv'
    with csv_path.open('w', newline='', encoding='utf-8') as handle:
        writer = csv.writer(handle)
        writer.writerow(HEADERS)
        writer.writerows(data)

    courses = {row[0] for row in data}
    print(f'{len(data)} lessons across {len(courses)} courses')
    print(f'  {xlsx}')
    print(f'  {csv_path}')


if __name__ == '__main__':
    main()
