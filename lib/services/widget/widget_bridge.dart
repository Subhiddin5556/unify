import 'dart:convert';

import 'package:home_widget/home_widget.dart';

import '../../l10n/app_localizations.dart';
import 'widget_data.dart';

/// Hands the home screen widget what to draw.
///
/// `docs/portal-api.md`: the widget is native, and fed from Flutter. Everything it shows
/// is worked out here — on top of the same `resolveDay` the screens use — and
/// handed over already worded. Kotlin only draws. That is what stops the widget
/// and the app ever disagreeing about whether a class is on.
class WidgetBridge {
  const WidgetBridge();

  /// The key the Kotlin side reads.
  static const String dataKey = 'unify_widget';

  /// The receiver, named relative to the application id.
  ///
  /// `home_widget` resolves this as `"<applicationId>.$androidReceiver"` and
  /// then `Class.forName`s it, so the `widget.` in front is not decoration: the
  /// receiver sits in a subpackage, and a bare `UnifyWidgetReceiver` resolves to
  /// a class that does not exist. That throws, `publish` swallows it the way it
  /// swallows everything, and the home screen quietly stops keeping up with the
  /// timetable. Relative rather than fully qualified so that changing the
  /// application id cannot break it again.
  static const String androidReceiver = 'widget.UnifyWidgetReceiver';

  /// Publishes [data] and asks Android to redraw.
  ///
  /// Never throws: a device with no widget on its home screen, or none at all,
  /// is the common case, and it must not disturb a sync.
  Future<void> publish(WidgetData data, L l10n) async {
    try {
      await HomeWidget.saveWidgetData<String>(
        dataKey,
        jsonEncode(<String, dynamic>{
          'entries': <Map<String, dynamic>>[
            for (int i = 0; i < data.entries.length; i++)
              <String, dynamic>{
                'subject': data.entries[i].subject,
                'detail': data.entries[i].detail,
                'label': i == 0 ? _label(data.entries[i], l10n) : '',
                'isNow': data.entries[i].isNow,
              },
          ],
          'empty': data.emptyMessage ?? '',
        }),
      );
      await HomeWidget.updateWidget(androidName: androidReceiver);
    } on Object {
      // No widget, no home screen access, or an older Android. Nothing here is
      // worth failing a sync over.
    }
  }

  /// The eyebrow for the first line: NOW if a class is running, TOMORROW once
  /// today is over, NEXT otherwise. Only the first line gets one — a label on
  /// every row would be noise, and the rows below are plainly "after that".
  String _label(WidgetEntry entry, L l10n) {
    if (entry.isNow) {
      return l10n.eyebrowNow;
    }
    if (entry.isTomorrow) {
      return l10n.eyebrowTomorrow;
    }
    return l10n.eyebrowNext;
  }
}
