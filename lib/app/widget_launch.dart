import 'dart:async';

import 'package:flutter/widgets.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:home_widget/home_widget.dart';

import '../features/shell/student_shell.dart';
import '../services/widget/widget_bridge.dart';
import 'providers.dart';
import 'router.dart';

/// Opens the screen a tapped home screen widget was about.
///
/// Both widgets carry a real URI — `unify://widget/schedule/today?homeWidget=…`,
/// written down in [WidgetLaunchUri] and put on the launch intent by
/// `UnifyLaunch.kt` and on `widgetURL` by `UnifyWidget.swift` — and this is the
/// half that reads it back.
///
/// It is read through `home_widget` rather than through Flutter's deep
/// linking, which is switched off for this app in `AndroidManifest.xml` and
/// `Info.plist`. The house style says why in full; the short version is
/// that deep linking hands the router whatever URI happens to be on the launch
/// intent, and on Android that is not always a URI anybody wrote.
///
/// Both ways in are covered, because they are different mechanisms:
///
/// * **cold start** — the app was not running, so the URI is sitting on the
///   launching intent (Android) or in the scene's connection options (iOS).
///   [HomeWidget.initiallyLaunchedFromHomeWidget] is what asks for it, once.
/// * **warm start** — the app was already alive in the background, so there is
///   no launch to inspect and the URI arrives as `onNewIntent` (Android) or
///   `openURLContexts` (iOS). [HomeWidget.widgetClicked] is that, as a stream,
///   and it stays subscribed for as long as the app is running.
///
/// It renders its child and nothing else.
class WidgetLaunch extends ConsumerStatefulWidget {
  const WidgetLaunch({super.key, required this.child});

  final Widget child;

  @override
  ConsumerState<WidgetLaunch> createState() => _WidgetLaunchState();
}

class _WidgetLaunchState extends ConsumerState<WidgetLaunch> {
  StreamSubscription<Uri?>? _clicks;

  @override
  void initState() {
    super.initState();
    unawaited(_openInitial());
    // `onError` rather than nothing: the plugin's event channel is the only
    // thing on it, but a stream that throws and is never caught takes the
    // zone's error handler with it, and a widget tap is not worth that.
    _clicks = HomeWidget.widgetClicked.listen(_open, onError: (Object _) {});
  }

  @override
  void dispose() {
    unawaited(_clicks?.cancel());
    super.dispose();
  }

  /// The cold-start half: was this launch itself a widget tap?
  Future<void> _openInitial() async {
    Uri? uri;
    try {
      uri = await HomeWidget.initiallyLaunchedFromHomeWidget();
    } on Object {
      // No plugin, no activity, or a platform that has never heard of this.
      return;
    }
    if (uri == null) {
      return;
    }
    // After the first frame: at this point the router exists but has not yet
    // built anything, and navigating into a Navigator that has not been laid
    // out is how a cold start ends up on the right route with the wrong screen
    // underneath it.
    WidgetsBinding.instance.addPostFrameCallback((_) => _open(uri));
  }

  void _open(Uri? uri) {
    if (!mounted || uri == null) {
      return;
    }
    ref.read(routerProvider).go(routeForWidgetUri(uri));
    // And Today, out loud, every single time.
    //
    // The route is not enough on its own and cannot be made enough: both
    // widgets land on `/schedule/today`, so every tap after the first one is a
    // navigation to the location the app is already at. Nothing changes,
    // nothing rebuilds, and the shell stays on the tab the student left it on
    // — so the widget worked once per launch and then quietly stopped.
    //
    // Unconditional, including for a URI this app does not recognise: those go
    // to the home screen, which is itself Today on a shell that has just been
    // built. A widget tap means "show me what's now", whatever else it says.
    ref.read(tabRequestProvider.notifier).ask(StudentShell.todayTab);
  }

  @override
  Widget build(BuildContext context) => widget.child;
}

/// Where [uri] should land, which is always somewhere.
///
/// A widget tap is a student asking for the app, and the only thing that could
/// possibly be worth less to them than the screen they asked for is an error
/// about a URI they never saw. So anything unrecognised — an older widget
/// still on the home screen after an update, a URI from some other app, the
/// empty `Uri()` the plugin hands over when the native side sent `true`
/// instead of a string — opens the home screen.
@visibleForTesting
String routeForWidgetUri(Uri uri) {
  if (uri.scheme != WidgetLaunchUri.scheme ||
      uri.host != WidgetLaunchUri.host) {
    return Routes.home;
  }
  return switch (uri.path) {
    Routes.scheduleToday => Routes.scheduleToday,
    _ => Routes.home,
  };
}
