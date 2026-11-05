import SwiftUI
import WidgetKit

/// The extension's entry point.
///
/// Two widgets: the ring that counts the lesson down, and the day as a list.
/// A third would be added here and nowhere else — the Xcode target already
/// knows about every Swift file in this folder.
@main
struct UnifyWidgetBundle: WidgetBundle {
    var body: some Widget {
        UnifyWidget()
        UnifyTodayWidget()
    }
}
