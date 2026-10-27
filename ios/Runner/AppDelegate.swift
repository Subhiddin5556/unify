import Flutter
import UIKit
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

    return super.application(application, didFinishLaunchingWithOptions: launchOptions)
  }

  func didInitializeImplicitFlutterEngine(_ engineBridge: FlutterImplicitEngineBridge) {
    GeneratedPluginRegistrant.register(with: engineBridge.pluginRegistry)
  }
}
