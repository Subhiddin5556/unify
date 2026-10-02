// ignore: unused_import
import 'package:intl/intl.dart' as intl;

import 'app_localizations.dart';

// ignore_for_file: type=lint

/// The translations for English (`en`).
class LEn extends L {
  LEn([String locale = 'en']) : super(locale);

  @override
  String get appName => 'Unify';

  @override
  String get tagline => 'Know what\'s now. Know what\'s next.';

  @override
  String get welcomeTitle => 'Enter your course code';

  @override
  String get welcomeSubtitle => 'Your admin shares this with your group.';

  @override
  String get actionContinue => 'Continue';

  @override
  String get codeNoMatch => 'That code doesn\'t match any course.';

  @override
  String get codeRateLimited => 'Too many tries. Try again in 15 minutes.';

  @override
  String get tabToday => 'Today';

  @override
  String get tabWeek => 'Week';

  @override
  String get tabUpdates => 'Updates';

  @override
  String get tabSettings => 'Settings';

  @override
  String get eyebrowNow => 'Now';

  @override
  String get eyebrowNext => 'Next';

  @override
  String get eyebrowTomorrow => 'Tomorrow';

  @override
  String get eyebrowAdmin => 'Admin';

  @override
  String get lessonCancelled => 'Cancelled';

  @override
  String get typeLecture => 'Lecture';

  @override
  String get typeSeminar => 'Seminar';

  @override
  String get typeLab => 'Lab';

  @override
  String get typePractice => 'Practice';

  @override
  String get typeOther => 'Other';

  @override
  String roomNumber(String room) {
    return 'Room $room';
  }

  @override
  String breakMinutes(int minutes) {
    return '$minutes min break';
  }

  @override
  String changeArrow(String from, String to) {
    return '$from → $to';
  }

  @override
  String get lessonExtra => 'Extra class';

  @override
  String timeRange(String start, String end) {
    return '$start–$end';
  }

  @override
  String countdownMinutes(int minutes) {
    return 'in $minutes min';
  }

  @override
  String countdownHoursMinutes(int hours, int minutes) {
    return 'in $hours h $minutes min';
  }

  @override
  String get minutesShort => 'min';

  @override
  String get doneForToday => 'You\'re done for today';

  @override
  String tomorrowFirstAt(String time, String subject) {
    return 'Tomorrow at $time · $subject';
  }
}
