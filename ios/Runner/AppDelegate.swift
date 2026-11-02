import Flutter
import UIKit
import UserNotifications
import workmanager_apple

@main
@objc class AppDelegate: FlutterAppDelegate, FlutterImplicitEngineDelegate {
  /// The background task, named identically in three places and nowhere else:
  /// `kSyncTaskName` in `lib/services/background/background_sync.dart`,
  /// `BGTaskSchedulerPermittedIdentifiers` in `Info.plist`, and here. iOS
  /// matches them as strings, and a mismatch fails at runtime on a real phone
  /// rather than at build time.
  private static let syncTaskIdentifier = "unify.sync"

  /// The same six hours `kSyncInterval` asks for, in seconds. On iOS it is a
  /// hint and nothing more — the system decides when, or whether, a background
  /// task ever runs.
  private static let syncEarliestBeginInSeconds = NSNumber(value: 6 * 60 * 60)

  override func application(
    _ application: UIApplication,
    didFinishLaunchingWithOptions launchOptions: [UIApplication.LaunchOptionsKey: Any]?
  ) -> Bool {
    // Everything below has to happen before this method returns.
    //
    // `BGTaskScheduler.register(forTaskWithIdentifier:)` may only be called
    // during launch; afterwards it throws "All launch handlers must be
    // registered before application finishes launching". And submitting a
    // request for an identifier that has no handler throws
    // "No launch handler registered for task with identifier unify.sync" —
    // which is what crashed the app on a real iPhone the first time Dart
    // scheduled the sync. Both are Objective-C exceptions, so the plugin's
    // Swift `do/catch` around `BGTaskScheduler.shared.submit` cannot catch
    // them and the process dies.
    //
    // Under the UIScene lifecycle this app uses, Flutter registers plugins
    // after `didFinishLaunching` returns — during scene connection — so the
    // plugin's own `application` callback is too late to do this for us. The
    // plugin's documentation says so in as many words.

    // Lets the background isolate reach the other plugins it needs: the
    // keystore, shared preferences, the timetable cache.
    WorkmanagerPlugin.setPluginRegistrantCallback { registry in
      GeneratedPluginRegistrant.register(with: registry)
    }

    // Registers the launch handler for the one task this app has. Safe to call
    // alongside the Dart side's own scheduling: both funnel into
    // `registerLaunchHandlerOnce`, which keeps a set of identifiers it has
    // already registered and returns early for a repeat.
    WorkmanagerPlugin.registerPeriodicTask(
      withIdentifier: AppDelegate.syncTaskIdentifier,
      earliestBeginInSeconds: AppDelegate.syncEarliestBeginInSeconds
    )

    // And re-registers anything a previous session persisted. Today that is
    // the same single identifier, which the guard above has already claimed,
    // so this is a no-op — but it is what keeps a second task working on the
    // day one is added, instead of failing the way this one did.
    WorkmanagerPlugin.registerLaunchHandlers()

    // Local notifications. `flutter_local_notifications` does NOT do this for
    // itself: it registers as an *application* delegate, and FlutterAppDelegate
    // forwards the `UNUserNotificationCenterDelegate` callbacks on to it — but
    // only once something has made FlutterAppDelegate the notification centre's
    // delegate, which is this line and nothing else. The plugin's own example
    // app has it in exactly this place, and its README asks for it in as many
    // words.
    //
    // Without it iOS has no delegate at all, and two things quietly stop
    // working: a reminder that fires while Unify is on screen is delivered to
    // the app and shown to nobody, and tapping a notification never reaches
    // `didReceiveNotificationResponse` — so `NotificationService.onTapped`
    // never fires and the router never opens the day it was about. Neither
    // fails loudly, and neither can be caught by a test on this side.
    //
    // It belongs here rather than in `didInitializeImplicitFlutterEngine`
    // alongside the plugin registration: the delegate is the application's,
    // not the engine's, and under the UIScene lifecycle this app uses, launch
    // is the only moment guaranteed to come before the first notification can
    // arrive.
    UNUserNotificationCenter.current().delegate = self as UNUserNotificationCenterDelegate

    return super.application(application, didFinishLaunchingWithOptions: launchOptions)
  }

  func didInitializeImplicitFlutterEngine(_ engineBridge: FlutterImplicitEngineBridge) {
    GeneratedPluginRegistrant.register(with: engineBridge.pluginRegistry)
  }
}
