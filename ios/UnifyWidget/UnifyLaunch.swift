import Foundation

/// Where a tap on a widget goes.
///
/// Both widgets open Today, and both say so out loud: the URL below goes on
/// `widgetURL`, iOS hands it to the containing app, `home_widget` picks it up,
/// and `WidgetLaunch` in `lib/app/widget_launch.dart` turns it into the
/// `/schedule/today` route. The strings are written twice, here and in
/// `WidgetLaunchUri` in Dart, and there is no third place.
///
/// The `homeWidget` query parameter is not decoration: `home_widget`'s iOS
/// plugin only recognises a URL as *its* launch URL when one is present, and
/// ignores every other URL the app is opened with. Its value says which widget
/// was tapped.
enum UnifyLaunch {

    /// The *Current Lesson* widget.
    static let fromNow = "unify://widget/schedule/today?homeWidget=now"

    /// The *Today's Lessons* widget.
    static let fromToday = "unify://widget/schedule/today?homeWidget=today"
}
