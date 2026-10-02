import 'package:flutter/widgets.dart';

import '../../data/demo/demo_fixtures.dart';
import '../../design/components/buttons.dart';
import '../../design/components/chips.dart';
import '../../design/components/code_input.dart';
import '../../design/components/day_strip.dart';
import '../../design/components/grouped_list.dart';
import '../../design/components/hero_card.dart';
import '../../design/components/lesson_row.dart';
import '../../design/components/progress_ring.dart';
import '../../design/components/segmented_control.dart';
import '../../design/components/sheet.dart';
import '../../design/components/toast.dart';
import '../../design/components/toggle.dart';
import '../../design/squircle.dart';
import '../../design/tokens.dart';
import '../../design/typography.dart';
import '../../domain/models.dart';
import 'gallery_kit.dart';

/// Every interactive component, in every state.
class GalleryComponents extends StatefulWidget {
  const GalleryComponents({super.key});

  @override
  State<GalleryComponents> createState() => _GalleryComponentsState();
}

class _GalleryComponentsState extends State<GalleryComponents> {
  final TextEditingController _idleCode = TextEditingController(text: 'DEM');
  final TextEditingController _errorCode = TextEditingController(text: 'XXXXXX');
  final TextEditingController _longCode =
      TextEditingController(text: 'UNIFYADMIN2026');
  final TextEditingController _acceptedCode =
      TextEditingController(text: 'DEMO26');

  String _segment = 'week';
  bool _toggleOn = true;
  late DateTime _selectedDay = _today;

  DateTime get _today {
    final DateTime now = DateTime.now();
    return DateTime(now.year, now.month, now.day);
  }

  @override
  void dispose() {
    _idleCode.dispose();
    _errorCode.dispose();
    _longCode.dispose();
    _acceptedCode.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) => Column(
    crossAxisAlignment: CrossAxisAlignment.start,
    children: <Widget>[
      _buttons(),
      _chips(),
      _lessonRows(),
      _heroCards(),
      _rings(),
      _controls(),
      _lists(),
      _codeInputs(),
      _overlays(context),
    ],
  );

  Widget _buttons() => GallerySection(
    title: 'Buttons',
    note: 'At most one filled button per screen. Its label is always black.',
    children: <Widget>[
      GallerySpecimen(
        label: 'Primary',
        child: UPrimaryButton(label: 'Continue', onPressed: () {}),
      ),
      const GallerySpecimen(
        label: 'Primary — disabled',
        child: UPrimaryButton(label: 'Continue'),
      ),
      GallerySpecimen(
        label: 'Primary — busy',
        child: UPrimaryButton(label: 'Publishing', busy: true, onPressed: () {}),
      ),
      GallerySpecimen(
        label: 'Primary — destructive',
        child: UPrimaryButton(
          label: 'Leave course',
          destructive: true,
          onPressed: () {},
        ),
      ),
      GallerySpecimen(
        label: 'Secondary',
        child: USecondaryButton(label: 'Preview as student', onPressed: () {}),
      ),
      GallerySpecimen(
        label: 'Text',
        child: Align(
          alignment: Alignment.centerLeft,
          child: UTextButton(label: 'Send a test notification', onPressed: () {}),
        ),
      ),
    ],
  );

  Widget _chips() => const GallerySection(
    title: 'Chips and eyebrows',
    note: 'Eyebrows are the only uppercase text in the app.',
    children: <Widget>[
      GallerySpecimen(
        label: 'Chips',
        child: Wrap(
          spacing: USpace.s8,
          runSpacing: USpace.s8,
          children: <Widget>[
            UChip(label: 'Week 6 · Even'),
            UChip(label: 'Lecture', color: UColor.next),
            UChip(label: '204 → 311', tabularFigures: true),
            UChip(label: 'Main building', tone: UChipTone.neutral),
            UChip(label: 'Cancelled', tone: UChipTone.danger),
          ],
        ),
      ),
      GallerySpecimen(
        label: 'Eyebrows',
        child: Wrap(
          spacing: USpace.s20,
          children: <Widget>[
            UEyebrow('Now', color: UColor.now),
            UEyebrow('Next', color: UColor.next),
            UEyebrow('Tomorrow'),
            UEyebrow('Admin', color: UColor.next),
          ],
        ),
      ),
    ],
  );

  Widget _lessonRows() {
    final DateTime date = _today;
    final ResolvedLesson base = DemoFixtures.sampleDay(date)[1];
    return GallerySection(
      title: 'Lesson rows',
      note: 'The same row on Today, on Week and in the admin editor.',
      children: <Widget>[
        GallerySpecimen(
          label: 'Normal, then a break, then a lab',
          child: USurface(
            padding: const EdgeInsets.symmetric(horizontal: USpace.s16),
            child: Column(
              children: <Widget>[
                ULessonRow(lesson: DemoFixtures.sampleDay(date)[0], onTap: () {}),
                const UBreakRow(minutes: 10),
                ULessonRow(lesson: DemoFixtures.sampleDay(date)[2], onTap: () {}),
              ],
            ),
          ),
        ),
        GallerySpecimen(
          label: 'Past — faded to 40%',
          child: USurface(
            padding: const EdgeInsets.symmetric(horizontal: USpace.s16),
            child: ULessonRow(lesson: base, isPast: true),
          ),
        ),
        GallerySpecimen(
          label: 'Cancelled — struck through, with the note',
          child: USurface(
            padding: const EdgeInsets.symmetric(horizontal: USpace.s16),
            child: ULessonRow(
              lesson: DemoFixtures.cancelled(
                base,
                note: 'Prof. Holt is away at a conference.',
              ),
            ),
          ),
        ),
        GallerySpecimen(
          label: 'Room changed — old → new',
          child: USurface(
            padding: const EdgeInsets.symmetric(horizontal: USpace.s16),
            child: ULessonRow(
              lesson: DemoFixtures.movedRoom(base, newRoom: '311'),
            ),
          ),
        ),
        GallerySpecimen(
          label: 'Extra class',
          child: USurface(
            padding: const EdgeInsets.symmetric(horizontal: USpace.s16),
            child: ULessonRow(
              lesson: DemoFixtures.extra(
                date: date,
                subject: 'Operating Systems',
                start: const LocalTime(15, 0),
                end: const LocalTime(16, 20),
                room: '312',
                teacher: 'Prof. Adrian Holt',
                note: 'Catch-up session before the midterm.',
              ),
            ),
          ),
        ),
      ],
    );
  }

  Widget _heroCards() {
    final DateTime now = DateTime.now();
    final DateTime date = _today;
    // A lesson that is genuinely happening, so the ring shows a real value.
    final ResolvedLesson ongoing = DemoFixtures.lesson(
      key: 'hero-now',
      date: date,
      subject: 'Linear Algebra',
      start: LocalTime.from(now.subtract(const Duration(minutes: 28))),
      end: LocalTime.from(now.add(const Duration(minutes: 22))),
      room: '204',
      teacher: 'Dr. Elena Vasquez',
    );
    final ResolvedLesson upcoming = DemoFixtures.lesson(
      key: 'hero-next',
      date: date,
      subject: 'Data Structures',
      start: LocalTime.from(now.add(const Duration(minutes: 25))),
      end: LocalTime.from(now.add(const Duration(minutes: 105))),
      room: 'Lab 3',
      teacher: 'Marcus Reed',
      type: LessonType.lab,
    );

    return GallerySection(
      title: 'Hero card',
      note: 'Only the ring and the countdown tick. The screen around them does not.',
      children: <Widget>[
        GallerySpecimen(
          label: 'During a class',
          child: UHeroCard(state: UHeroNow(ongoing)),
        ),
        GallerySpecimen(
          label: 'Between classes',
          child: UHeroCard(state: UHeroNext(upcoming)),
        ),
        GallerySpecimen(
          label: 'After the last class',
          child: UHeroCard(
            state: UHeroDone(
              tomorrowFirst: DemoFixtures.sampleDay(
                date.add(const Duration(days: 1)),
              ).first,
            ),
          ),
        ),
      ],
    );
  }

  Widget _rings() => GallerySection(
    title: 'Progress ring',
    children: <Widget>[
      Row(
        children: <double>[0, 0.25, 0.5, 0.75, 1]
            .map(
              (double p) => Padding(
                padding: const EdgeInsets.only(right: USpace.s16),
                child: UProgressRing(
                  progress: p,
                  size: 52,
                  child: Text(
                    '${(p * 100).round()}',
                    style: UText.caption1.tabular,
                  ),
                ),
              ),
            )
            .toList(growable: false),
      ),
    ],
  );

  Widget _controls() {
    final DateTime today = _today;
    final DateTime monday = today.subtract(Duration(days: today.weekday - 1));
    return GallerySection(
      title: 'Controls',
      children: <Widget>[
        GallerySpecimen(
          label: 'Day strip — today is amber, changed days get a dot',
          child: UDayStrip(
            days: List<UDayStripEntry>.generate(
              6,
              (int i) => UDayStripEntry(
                date: monday.add(Duration(days: i)),
                hasChanges: i == 2 || i == 4,
              ),
            ),
            selected: _selectedDay,
            today: today,
            onSelect: (DateTime d) => setState(() => _selectedDay = d),
          ),
        ),
        GallerySpecimen(
          label: 'Segmented control',
          child: USegmentedControl<String>(
            segments: const <({String value, String label})>[
              (value: 'day', label: 'Only this date'),
              (value: 'week', label: 'Every week'),
            ],
            value: _segment,
            onChanged: (String v) => setState(() => _segment = v),
          ),
        ),
        GallerySpecimen(
          label: 'Toggle',
          child: Row(
            children: <Widget>[
              UToggle(
                value: _toggleOn,
                onChanged: (bool v) => setState(() => _toggleOn = v),
              ),
              const SizedBox(width: USpace.s16),
              const UToggle(value: false),
            ],
          ),
        ),
      ],
    );
  }

  Widget _lists() => GallerySection(
    title: 'Grouped list',
    children: <Widget>[
      UListSection(
        header: 'Notifications',
        footer: 'Reminders are planned from the latest timetable, every sync.',
        children: <Widget>[
          UListRow(
            label: 'Daily summary',
            trailing: UToggle(
              value: _toggleOn,
              onChanged: (bool v) => setState(() => _toggleOn = v),
            ),
          ),
          UListRow(label: 'Time', value: '20:00', onTap: () {}),
          UListRow(label: 'Before class', value: '10 min', onTap: () {}),
          UListRow(label: 'Send a test notification', onTap: () {}),
          UListRow(label: 'Leave course', destructive: true, onTap: () {}),
        ],
      ),
    ],
  );

  Widget _codeInputs() => GallerySection(
    title: 'Code input',
    note: 'Past six characters the boxes merge into one wide field — the admin path.',
    children: <Widget>[
      GallerySpecimen(
        label: 'Typing',
        child: UCodeInput(controller: _idleCode, autofocus: false),
      ),
      GallerySpecimen(
        label: 'Rejected — shakes, with an error haptic',
        child: UCodeInput(
          controller: _errorCode,
          status: UCodeStatus.error,
          autofocus: false,
        ),
      ),
      GallerySpecimen(
        label: 'Accepted — fills amber, then a checkmark draws itself',
        child: UCodeInput(
          controller: _acceptedCode,
          status: UCodeStatus.accepted,
          autofocus: false,
        ),
      ),
      GallerySpecimen(
        label: 'Merged — more than six characters',
        child: UCodeInput(controller: _longCode, autofocus: false),
      ),
    ],
  );

  Widget _overlays(BuildContext context) => GallerySection(
    title: 'Overlays',
    children: <Widget>[
      GallerySpecimen(
        label: 'Sheet',
        child: USecondaryButton(
          label: 'Open a sheet',
          onPressed: () => showUSheet<void>(
            context,
            title: 'Linear Algebra',
            builder: (BuildContext context) => Padding(
              padding: const EdgeInsets.fromLTRB(
                USpace.s20,
                0,
                USpace.s20,
                USpace.s20,
              ),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                mainAxisSize: MainAxisSize.min,
                children: <Widget>[
                  Text(
                    '08:00–09:20 · Room 204 · Main',
                    style: UText.body
                        .copyWith(color: UColor.textSecondary)
                        .tabular,
                  ),
                  const SizedBox(height: USpace.s8),
                  Text(
                    'Dr. Elena Vasquez',
                    style: UText.body.copyWith(color: UColor.textSecondary),
                  ),
                ],
              ),
            ),
          ),
        ),
      ),
      GallerySpecimen(
        label: 'Toast',
        child: Row(
          children: <Widget>[
            Expanded(
              child: USecondaryButton(
                label: 'Show toast',
                onPressed: () => showUToast(context, 'Timetable published'),
              ),
            ),
            const SizedBox(width: USpace.s12),
            Expanded(
              child: USecondaryButton(
                label: 'Error toast',
                onPressed: () => showUToast(
                  context,
                  'No connection',
                  isError: true,
                ),
              ),
            ),
          ],
        ),
      ),
    ],
  );
}
