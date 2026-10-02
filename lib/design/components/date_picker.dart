import 'package:flutter/cupertino.dart';

import '../../l10n/app_localizations.dart';
import '../tokens.dart';
import '../typography.dart';
import 'buttons.dart';
import 'sheet.dart';

/// Picks a date.
///
/// Readme §4.7 rules out the Material date picker; a dark `CupertinoDatePicker`
/// is the sanctioned alternative. It arrives in Unify's own sheet with Unify's
/// own confirm button, so only the wheel itself is Cupertino's.
Future<DateTime?> showUDatePicker(
  BuildContext context, {
  required DateTime initial,
  DateTime? first,
  DateTime? last,
  String? title,
}) {
  DateTime chosen = initial;

  return showUSheet<DateTime>(
    context,
    title: title,
    builder: (BuildContext sheet) => Padding(
      padding: const EdgeInsets.fromLTRB(
        USpace.screenX,
        0,
        USpace.screenX,
        USpace.s16,
      ),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: <Widget>[
          SizedBox(
            height: 196,
            child: CupertinoTheme(
              data: const CupertinoThemeData(
                brightness: Brightness.dark,
                textTheme: CupertinoTextThemeData(
                  dateTimePickerTextStyle: TextStyle(
                    inherit: false,
                    fontFamily: UFont.text,
                    fontSize: 20,
                    color: UColor.textPrimary,
                  ),
                ),
              ),
              child: CupertinoDatePicker(
                mode: CupertinoDatePickerMode.date,
                initialDateTime: initial,
                minimumDate: first,
                maximumDate: last,
                onDateTimeChanged: (DateTime value) => chosen = value,
              ),
            ),
          ),
          const SizedBox(height: USpace.s16),
          UPrimaryButton(
            label: L.of(context).actionSave,
            onPressed: () => Navigator.of(sheet).pop(
              DateTime(chosen.year, chosen.month, chosen.day),
            ),
          ),
        ],
      ),
    ),
  );
}

/// Picks a time of day, in 24-hour form.
Future<Duration?> showUTimePicker(
  BuildContext context, {
  required Duration initial,
  String? title,
}) {
  Duration chosen = initial;

  return showUSheet<Duration>(
    context,
    title: title,
    builder: (BuildContext sheet) => Padding(
      padding: const EdgeInsets.fromLTRB(
        USpace.screenX,
        0,
        USpace.screenX,
        USpace.s16,
      ),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: <Widget>[
          SizedBox(
            height: 196,
            child: CupertinoTheme(
              data: const CupertinoThemeData(
                brightness: Brightness.dark,
                textTheme: CupertinoTextThemeData(
                  dateTimePickerTextStyle: TextStyle(
                    inherit: false,
                    fontFamily: UFont.text,
                    fontSize: 20,
                    color: UColor.textPrimary,
                  ),
                ),
              ),
              child: CupertinoTimerPicker(
                mode: CupertinoTimerPickerMode.hm,
                initialTimerDuration: initial,
                // Five-minute steps: a timetable is never written to the minute,
                // and a 60-stop wheel is harder to land on than a 12-stop one.
                minuteInterval: 5,
                onTimerDurationChanged: (Duration value) => chosen = value,
              ),
            ),
          ),
          const SizedBox(height: USpace.s16),
          UPrimaryButton(
            label: L.of(context).actionSave,
            onPressed: () => Navigator.of(sheet).pop(chosen),
          ),
        ],
      ),
    ),
  );
}
